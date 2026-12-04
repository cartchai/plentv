import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:provider/provider.dart';

import '../connection/connection.dart';
import '../exceptions/media_server_exceptions.dart';
import '../focus/focusable_text_field.dart';
import '../i18n/app_locale_utils.dart';
import '../i18n/strings.g.dart';
import '../media/ids.dart';
import '../media/iptv_client.dart';
import '../media/media_item.dart';
import '../media/media_kind.dart';
import '../media/media_library.dart';
import '../media/media_item_merge.dart';
import '../media/media_person.dart';
import '../media/search_hit.dart';
import '../mixins/debounced_media_search.dart';
import '../mixins/mounted_set_state_mixin.dart';
import '../mixins/refreshable.dart';
import '../providers/hidden_libraries_provider.dart';
import '../providers/libraries_provider.dart';
import '../providers/multi_server_provider.dart';
import '../services/data_aggregation_service.dart';
import '../services/iptv/iptv_search_index.dart';
import '../services/settings_service.dart';
import '../utils/app_logger.dart';
import '../utils/platform_detector.dart';
import '../utils/provider_extensions.dart';
import '../utils/snackbar_helper.dart';
import '../utils/media_server_http_client.dart';
import '../utils/search_relevance.dart';
import '../utils/search_sections.dart';
import '../widgets/desktop_app_bar.dart';
import '../widgets/loading_indicator_box.dart';
import '../widgets/search_input_field.dart';
import '../widgets/focusable_media_card.dart';
import '../widgets/focusable_tab_chip.dart';
import '../widgets/person_search_row.dart';
import 'settings/iptv_categories_screen.dart';
import '../utils/focus_utils.dart';
import 'libraries/state_messages.dart';
import 'main_screen.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen>
    with
        Refreshable,
        ManualRefreshable,
        FullRefreshable,
        SearchInputFocusable,
        FocusableTab,
        MountedSetStateMixin,
        DebouncedMediaSearch<SearchScreen, SearchHit> {
  String? _focusResultsForQuery;
  final _tvTextInputController = TvTextInputController();
  AbortController? _activeSearchAbort;
  ({String query, SearchAggregationResult result})? _pendingSearchOutcome;

  /// Whether the last started search was an explicit submit (build
  /// v1.0.11, R2.0 — the SEARCH RULE): typing searches are local-only and
  /// their rows defer artwork; a submit may go online, so its rows load
  /// artwork. Also the re-run guard (R2.3): only a submit re-runs when
  /// the sync it kicked off lands.
  bool _lastSearchSubmitted = false;

  /// Indexed IPTV rows at the last submit (R2.3): the sync re-run fires
  /// only when the sync the submit kicked off actually GREW the index —
  /// a failed sync (rows unchanged) never loops.
  int _submitIndexRows = 0;

  /// IPTV index-state notifiers this screen is listening to (R2.3).
  /// Subscribed in [didChangeDependencies] (the provider is optional),
  /// removed in [dispose].
  final Set<ValueNotifier<IptvSearchIndexState>> _indexNotifiers = {};

  /// Filter over the current results: everything, one media kind, or only
  /// people. Chips and the filtered views derive from [_searchCandidates] and
  /// [_searchPeople] — the pre-rank pools behind the ranked [searchResults] —
  /// so a kind ranked out of the "All" top-N still gets a chip, and selecting
  /// a chip shows everything the servers returned for it.
  _SearchFilter _selectedFilter = const _AllResults();
  List<MediaItem> _searchCandidates = const [];
  List<MediaPerson> _searchPeople = const [];
  List<MediaKind> _candidateKinds = const [];
  List<SearchHit>? _filteredResults;
  late final FocusNode _allChipFocusNode = FocusNode(debugLabel: 'SearchKindChipAll');
  late final FocusNode _peopleChipFocusNode = FocusNode(debugLabel: 'SearchPeopleChip');
  final Map<MediaKind, FocusNode> _kindChipFocusNodes = {};

  /// Library scope for the search (build #9 Task 1b): null = all
  /// libraries. The scope strip under the search field always offers every
  /// visible library — even before a search runs or when the scoped library
  /// returns nothing — so the option is never hidden. Selecting a scope
  /// re-runs the query scoped to that library; the scope survives query
  /// refinements and clearing the field, and resets only via "All
  /// libraries". Hidden libraries are never offered as a scope.
  ///
  /// 1.6.56: the Live TV scope ([liveTvScopeKey]) is not a real library
  /// — no live [MediaLibrary] exists — so it is a sentinel, filtered
  /// locally in [onSearchCompleted] to candidates whose libraryId ends
  /// with `:live`. The search-execution guards already exclude it (they
  /// validate the scope against loaded libraries), so the aggregation
  /// runs unscoped and the filter applies on the returned pool.
  static const String liveTvScopeKey = '__live_tv__';

  String? _selectedLibraryKey;
  late final FocusNode _allLibrariesScopeFocusNode = FocusNode(debugLabel: 'SearchScopeChipAll');
  final Map<String, FocusNode> _libraryScopeFocusNodes = {};

  HiddenLibrariesProvider? _hiddenLibraries;
  Set<String> _lastSeenHiddenKeys = const {};

  @override
  void initState() {
    super.initState();
    FocusUtils.requestFocusAfterBuild(this, searchFocusNode);
    unawaited(_bindHiddenLibraries());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _subscribeIptvIndexNotifiers();
  }

  /// Listen to every IPTV client's index state (R2.3): when the sync a
  /// submit kicked off lands, the screen re-runs the submitted search
  /// against the warm index. The provider is optional — the screen is
  /// also pumped in tests that only provide the hidden/libraries
  /// providers — so a missing provider just means no subscription. The
  /// set guards against double-subscribing when dependencies change.
  void _subscribeIptvIndexNotifiers() {
    MultiServerProvider? multiServer;
    try {
      multiServer = context.read<MultiServerProvider>();
    } on ProviderNotFoundException {
      return;
    }
    for (final id in multiServer.serverIds) {
      final client = multiServer.getClientForServer(ServerId(id));
      if (client is! IptvClient) continue;
      final notifier = client.searchIndexStateNotifier;
      if (_indexNotifiers.add(notifier)) {
        notifier.addListener(_onIptvIndexStateChanged);
      }
    }
  }

  /// Total indexed IPTV rows across all clients on this screen.
  int _currentIptvIndexRows() {
    var total = 0;
    for (final notifier in _indexNotifiers) {
      total += notifier.value.totalRows;
    }
    return total;
  }

  /// True while any IPTV sync/seed is running on this screen.
  bool _isIptvSyncBusy() => _indexNotifiers.any((notifier) => notifier.value.isBusy);

  /// R2.3 re-run: the sync the submit kicked off just finished AND grew
  /// the index. Only then — a failed sync (rows unchanged) never loops,
  /// a typing search never re-runs, and a changed query (the user kept
  /// typing) is left alone. The snapshot updates on every re-run, so a
  /// second sync landing more rows re-runs once more. Known gap: if the
  /// sync finishes while the submit search itself is still running
  /// (isSearching), this pass is skipped and nothing re-fires it — in
  /// practice the sync's fetch + write outlasts the local search in
  /// every path where a re-run is needed (a sync that fast grew nothing).
  void _onIptvIndexStateChanged() {
    if (!mounted) return;
    if (!_lastSearchSubmitted || _isIptvSyncBusy() || isSearching) return;
    if (_currentIptvIndexRows() <= _submitIndexRows) return;
    final query = searchController.text.trim();
    if (query.isEmpty || query != lastSearchedQuery) return;
    _submitIndexRows = _currentIptvIndexRows();
    unawaited(runSearch(query, onlineAllowed: true));
  }

  @override
  void dispose() {
    for (final notifier in _indexNotifiers) {
      notifier.removeListener(_onIptvIndexStateChanged);
    }
    _indexNotifiers.clear();
    // Build #21 (close-after-use): stop the in-flight search, if any —
    // the user has left this screen, so its sweep must stop talking to
    // the panel. (The tab is kept alive in an IndexedStack, so this
    // rarely fires on a tab switch; the background path in main.dart
    // covers that. This is the safety net for when the screen really is
    // torn down.)
    _activeSearchAbort?.abort();
    _hiddenLibraries?.removeListener(_onHiddenLibrariesChanged);
    _allChipFocusNode.dispose();
    _peopleChipFocusNode.dispose();
    for (final node in _kindChipFocusNodes.values) {
      node.dispose();
    }
    _allLibrariesScopeFocusNode.dispose();
    for (final node in _libraryScopeFocusNodes.values) {
      node.dispose();
    }
    super.dispose();
  }

  /// Re-run the visible query when a library is hidden or unhidden while
  /// results are on screen. The listener is attached only after the provider
  /// has hydrated, so its initial load notification cannot race the first
  /// query — which awaits that same hydration — into running twice.
  Future<void> _bindHiddenLibraries() async {
    final hiddenLibraries = context.read<HiddenLibrariesProvider>();
    await hiddenLibraries.ensureInitialized();
    if (!mounted) return;
    _lastSeenHiddenKeys = Set.of(hiddenLibraries.hiddenLibraryKeys);
    _hiddenLibraries = hiddenLibraries..addListener(_onHiddenLibrariesChanged);
  }

  void _onHiddenLibrariesChanged() {
    final hiddenLibraries = _hiddenLibraries;
    if (hiddenLibraries == null || !mounted) return;
    final currentKeys = hiddenLibraries.hiddenLibraryKeys;
    if (currentKeys.length == _lastSeenHiddenKeys.length && currentKeys.containsAll(_lastSeenHiddenKeys)) {
      return;
    }
    _lastSeenHiddenKeys = Set.of(currentKeys);
    final query = searchController.text.trim();
    if (query.isEmpty || !hasSearched) return;
    unawaited(runSearch(query));
  }

  @override
  String get searchDebugLabel => 'Search';

  @override
  Future<List<SearchHit>> performSearchQuery(String query, {bool onlineAllowed = false}) async {
    // Build v1.0.11 (R2.0 — the SEARCH RULE): typing is local-only, only
    // an explicit submit may go online. The flag is recorded before the
    // await so the artwork deferral + the sync re-run (R2.3) follow the
    // search that is actually running, not the one that landed last.
    // The row snapshot (R2.3) is taken at the same moment — before the
    // sync the submit kicks off can grow the index.
    _lastSearchSubmitted = onlineAllowed;
    if (onlineAllowed) _submitIndexRows = _currentIptvIndexRows();
    final multiServerProvider = Provider.of<MultiServerProvider>(context, listen: false);
    if (!multiServerProvider.hasConnectedServers) {
      throw const _SearchUnavailableException();
    }

    // Hidden-library keys must be hydrated before the first query, or a cold
    // start would filter nothing. Read before any await: the profile subtree
    // can be torn down mid-search.
    final hiddenLibraries = context.read<HiddenLibrariesProvider>();
    final librariesProvider = context.read<LibrariesProvider>();
    await hiddenLibraries.ensureInitialized();
    if (!mounted) return const [];

    // Library scope (build #9 Task 1b): a selected library keeps only
    // itself visible — every other loaded library joins the hidden set for
    // this query, so the aggregation drops its candidates and hits and the
    // IPTV client skips its sections entirely. A stale scope (library no
    // longer loaded) behaves as All rather than hiding everything.
    final hiddenKeys = {...hiddenLibraries.hiddenLibraryKeys};
    final scope = _selectedLibraryKey;
    final libraries = librariesProvider.libraries;
    if (scope != null && libraries.any((library) => library.globalKey == scope)) {
      for (final library in libraries) {
        if (library.globalKey != scope) hiddenKeys.add(library.globalKey);
      }
    }
    // The scope is ALSO conveyed explicitly (build #19): the hidden set
    // alone cannot enforce it — it is only as complete as the loaded
    // library list (a server whose libraries are missing from it leaks
    // attributed rows), and unattributed rows survive a hide by design.
    // The aggregation drops every title row not attributable to this key.
    final scopedKey =
        scope != null && libraries.any((library) => library.globalKey == scope) ? scope : null;

    final abort = AbortController();
    _activeSearchAbort = abort;
    try {
      final result = await multiServerProvider.aggregationService.searchAcrossServers(
        query,
        hiddenLibraryKeys: hiddenKeys,
        scopedLibraryKey: scopedKey,
        abort: abort,
        onlineAllowed: onlineAllowed,
      );
      abort.throwIfAborted();
      if (result.succeededServerIds.isEmpty && result.failedServerIds.isNotEmpty) {
        throw const _SearchUnavailableException();
      }
      if (result.succeededServerIds.isEmpty && result.cancelledServerIds.isNotEmpty) {
        throw MediaServerHttpException(
          type: MediaServerHttpErrorType.cancelled,
          message: 'Search was cancelled before any server completed',
        );
      }
      _pendingSearchOutcome = (query: query, result: result);
      return result.hits;
    } finally {
      if (identical(_activeSearchAbort, abort)) _activeSearchAbort = null;
    }
  }

  @override
  void onSearchInvalidated() {
    _activeSearchAbort?.abort();
    _activeSearchAbort = null;
    _pendingSearchOutcome = null;
  }

  @override
  void onSearchError(Object error) {
    _focusResultsForQuery = null;
    _pendingSearchOutcome = null;
    _resetFilter();
    final message = error is _SearchUnavailableException
        ? t.errors.searchUnavailable
        : t.errors.searchFailed(error: error);
    showErrorSnackBar(context, message);
  }

  @override
  void onSearchCleared() {
    _focusResultsForQuery = null;
    _pendingSearchOutcome = null;
    _resetFilter();
  }

  @override
  void onSearchCompleted(String query, List<SearchHit> results) {
    final outcome = _pendingSearchOutcome;
    _pendingSearchOutcome = null;
    final matched = outcome != null && outcome.query == query ? outcome.result : null;

    // Committed alongside the results the pending setState renders (build has
    // not run yet): the pre-rank pools the filter chips derive from. A selected
    // filter survives a refined query as long as it still has candidates;
    // otherwise it falls back to "All".
    _searchCandidates =
        matched?.candidates ??
        [
          for (final hit in results)
            if (hit case MediaSearchHit(:final item)) item,
        ];
    _searchPeople =
        matched?.people ??
        [
          for (final hit in results)
            if (hit case PersonSearchHit(:final person)) person,
        ];
    _candidateKinds = _kindsIn(_searchCandidates);
    // 1.6.56: the Live TV scope filters the pool to live channels
    // (libraryId ending `:live`) and drops people — the scope is a
    // sentinel, not a library, so the aggregation cannot scope it.
    // A live channel ranked out of the aggregation top-N stays
    // unreachable this way (local filtering only sees the pool).
    if (_selectedLibraryKey == liveTvScopeKey) {
      _searchCandidates = [
        for (final item in _searchCandidates)
          if (item.libraryId?.endsWith(':live') ?? false) item,
      ];
      _searchPeople = const [];
      _candidateKinds = _kindsIn(_searchCandidates);
    }
    if (!_hasCandidatesFor(_selectedFilter)) _selectedFilter = const _AllResults();
    _filteredResults = _rankFilteredResults(_selectedFilter, query);
    if (_selectedLibraryKey == liveTvScopeKey) {
      // The All filter ranks nothing (null = show the aggregation's
      // hits), so the live-only pool must be ranked explicitly here —
      // otherwise the unfiltered hits would show under the Live TV chip.
      _filteredResults = [
        for (final item in rankMediaSearchResults(_searchCandidates, query, limit: defaultMediaSearchLimit))
          MediaSearchHit(item),
      ];
    }

    if (matched != null && matched.failedServerIds.isNotEmpty) {
      showAppSnackBar(context, t.messages.searchPartialResults);
    }

    if (_focusResultsForQuery == null || _focusResultsForQuery != query) return;
    _focusResultsForQuery = null;
    if (results.isEmpty) return;
    if (searchController.text.trim() != query) return; // user kept editing
    FocusUtils.requestFocusAfterBuild(this, firstResultFocusNode);
  }

  /// OSK "Search" / hardware Enter on TV additionally focuses the results
  /// when the forced search lands.
  @override
  void handleSearchSubmit() {
    final query = searchController.text.trim();
    if (query.isEmpty) return;
    if (searchResults.isEmpty || isSearching || query != lastSearchedQuery) {
      _focusResultsForQuery = query;
    }
    super.handleSearchSubmit();
  }

  @override
  void refresh() {
    if (!mounted) return;
    runSearch(searchController.text.trim());
  }

  /// Cmd+R / Ctrl+R re-runs the query currently on screen; `runSearch` no-ops
  /// on an empty field.
  @override
  void manualRefresh() => refresh();

  /// Focus the search input field
  @override
  void focusSearchInput() {
    if (!mounted) return;
    searchFocusNode.requestFocus();
  }

  @override
  void focusActiveTabIfReady() {
    if (!mounted) return;
    searchFocusNode.requestFocus();
  }

  /// Apply a complete query submitted from the Plezy companion remote: set the
  /// text, dismiss any open on-screen keyboard, land focus on the input without
  /// (re)opening the OSK, and run the search now — the first result takes focus
  /// when it lands (via onSearchCompleted). The user already typed the query on
  /// their phone, so the TV keyboard must never be up afterwards.
  @override
  void submitSearchQuery(String query) {
    if (!mounted) return;
    final trimmed = query.trim();
    searchController.text = trimmed; // listener arms the debounce / resets state

    // Focusing the field normally auto-opens the OSK; a remote search must not
    // show it, and must dismiss one the TV user already had open (the phone's
    // Search chip sends tabSearch before the query arrives).
    _tvTextInputController.closeTextInput();
    if (trimmed.isEmpty) return;

    // Land focus on the (visible) input immediately so the D-pad remote is
    // never stranded on the hidden previous tab — while the search is in
    // flight, when it fails, and when it returns nothing.
    _tvTextInputController.focusInputWithoutOpening();

    // Same path as the OSK Search key: jumps straight to already-matching
    // results, or cancels the debounce and runs now; the screen override arms
    // _focusResultsForQuery so results take focus when they land.
    handleSearchSubmit();
  }

  // Public method to fully reload all content (for profile switches)
  @override
  void fullRefresh() {
    if (!mounted) return;
    appLogger.d('SearchScreen.fullRefresh() called - clearing search and reloading');
    // Clearing the field resets the search state through the text listener.
    _focusResultsForQuery = null;
    searchController.clear();
  }

  Future<void> updateItem(MediaItem source) async {
    if (!mounted) return;
    final serverId = source.serverId;
    if (serverId == null) return;

    try {
      final multiServer = context.read<MultiServerProvider>();
      final updated = await multiServer.getClientForServer(ServerId(serverId))?.fetchItem(source.id);
      if (!mounted || updated == null) return;
      // A fresh Jellyfin `fetchItem` carries no library field, and a
      // library-less row would lose its label (#1970); keep the identity
      // and library context the search stamped on the original row.
      final merged = mergeFetchedMediaItem(fetched: updated, fallbackServerId: ServerId(serverId), existing: source);
      // The same row can sit in the ranked "All" list, the filtered view,
      // and the candidate pool; refresh every copy so a later chip switch
      // cannot resurrect the stale row.
      var replaced = _replaceHitByGlobalKey(searchResults, source.globalKey, merged);
      replaced = _replaceByGlobalKey(_searchCandidates, source.globalKey, merged) || replaced;
      final filtered = _filteredResults;
      if (filtered != null) {
        replaced = _replaceHitByGlobalKey(filtered, source.globalKey, merged) || replaced;
      }
      if (replaced) setState(() {});
    } catch (e) {
      appLogger.d('Search item refresh skipped for ${source.globalKey}', error: e);
    }
  }

  void _navigateToSidebar() {
    MainScreenFocusScope.focusSidebarOf(context);
  }

  /// Chip display order. `folder`/`unknown` are never search kinds, and
  /// `clip`/`photo` rows (Plex extras, Jellyfin/Emby home and music videos)
  /// stay reachable under "All" without a chip of their own.
  static const List<MediaKind> _kindFilterOrder = [
    MediaKind.movie,
    MediaKind.show,
    MediaKind.season,
    MediaKind.episode,
    MediaKind.artist,
    MediaKind.album,
    MediaKind.track,
    MediaKind.collection,
    MediaKind.playlist,
  ];

  static List<MediaKind> _kindsIn(List<MediaItem> candidates) {
    if (candidates.isEmpty) return const [];
    final present = {for (final item in candidates) item.kind};
    return [
      for (final kind in _kindFilterOrder)
        if (present.contains(kind)) kind,
    ];
  }

  static bool _replaceByGlobalKey(List<MediaItem> items, String globalKey, MediaItem replacement) {
    final index = items.indexWhere((item) => item.globalKey == globalKey);
    if (index == -1) return false;
    items[index] = replacement;
    return true;
  }

  static bool _replaceHitByGlobalKey(List<SearchHit> hits, String globalKey, MediaItem replacement) {
    final index = hits.indexWhere((hit) => hit is MediaSearchHit && hit.globalKey == globalKey);
    if (index == -1) return false;
    hits[index] = MediaSearchHit(replacement);
    return true;
  }

  /// The list the results sliver renders: the aggregation's ranked list, or
  /// the selected filter's pool re-ranked with the full display budget.
  List<SearchHit> get _visibleResults => _filteredResults ?? searchResults;

  /// Chip order: All, the media kinds present, then People.
  List<_SearchFilter> get _filterOptions => [
    const _AllResults(),
    for (final kind in _candidateKinds) _KindResults(kind),
    if (_searchPeople.isNotEmpty) const _PeopleResults(),
  ];

  /// "All" plus a single other option (one kind, or only people) has nothing
  /// to filter.
  bool get _showFilterChips => _candidateKinds.length + (_searchPeople.isEmpty ? 0 : 1) > 1;

  bool _hasCandidatesFor(_SearchFilter filter) => switch (filter) {
    _AllResults() => true,
    _KindResults(:final kind) => _candidateKinds.contains(kind),
    _PeopleResults() => _searchPeople.isNotEmpty,
  };

  /// The selected filter's pool re-ranked with the full display budget, or
  /// null for "All" (the aggregation's ranked list).
  List<SearchHit>? _rankFilteredResults(_SearchFilter filter, String query) {
    switch (filter) {
      case _AllResults():
        return null;
      case _KindResults(:final kind):
        final ofKind = [
          for (final candidate in _searchCandidates)
            if (candidate.kind == kind) candidate,
        ];
        return [
          for (final item in rankMediaSearchResults(ofKind, query, limit: defaultMediaSearchLimit))
            MediaSearchHit(item),
        ];
      case _PeopleResults():
        return [
          for (final person in rankPeopleSearchResults(_searchPeople, query, limit: defaultMediaSearchLimit))
            PersonSearchHit(person),
        ];
    }
  }

  void _selectFilter(_SearchFilter filter) {
    if (filter == _selectedFilter) return;
    setState(() {
      _selectedFilter = filter;
      _filteredResults = _rankFilteredResults(filter, lastSearchedQuery);
    });
  }

  void _resetFilter() {
    _selectedFilter = const _AllResults();
    _searchCandidates = const [];
    _searchPeople = const [];
    _candidateKinds = const [];
    _filteredResults = null;
  }

  FocusNode _chipFocusNode(_SearchFilter filter) => switch (filter) {
    _AllResults() => _allChipFocusNode,
    _KindResults(:final kind) => _kindChipFocusNodes.putIfAbsent(
      kind,
      () => FocusNode(debugLabel: 'SearchKindChip_${kind.id}'),
    ),
    _PeopleResults() => _peopleChipFocusNode,
  };

  /// D-pad landing point for the chip row: the chip that is currently active.
  void _focusFilterChips() => _chipFocusNode(_selectedFilter).requestFocus();

  void _focusFirstResult() {
    if (_visibleResults.isNotEmpty) firstResultFocusNode.requestFocus();
  }

  String _filterLabel(_SearchFilter filter) => switch (filter) {
    _AllResults() => t.libraries.groupings.all,
    _KindResults(:final kind) => _kindFilterLabel(kind),
    _PeopleResults() => t.search.people,
  };

  String _kindFilterLabel(MediaKind kind) => switch (kind) {
    MediaKind.movie => t.libraries.groupings.movies,
    MediaKind.show => t.libraries.groupings.shows,
    MediaKind.season => t.libraries.groupings.seasons,
    MediaKind.episode => t.libraries.groupings.episodes,
    MediaKind.artist => t.libraries.groupings.artists,
    MediaKind.album => t.libraries.groupings.albums,
    MediaKind.track => t.libraries.groupings.tracks,
    MediaKind.collection => t.libraries.tabs.collections,
    MediaKind.playlist => t.libraries.tabs.playlists,
    // Unreachable: excluded from _kindFilterOrder.
    MediaKind.clip || MediaKind.photo || MediaKind.folder || MediaKind.unknown => kind.id,
  };

  Widget _buildFilterChips() {
    // Chips trap RIGHT to keep focus inside the strip (see
    // FocusableChipStateMixin), so left/right neighbors are wired explicitly,
    // like every other tab-chip strip.
    final filters = _filterOptions;
    return SliverToBoxAdapter(
      child: Padding(
        // The search field's own bottom padding provides the gap above; the
        // results sliver below shrinks its top padding to match (16/16 visual
        // rhythm around the strip instead of the default 24/24).
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: TabChipStrip(
          children: [
            for (final (index, filter) in filters.indexed) ...[
              if (index > 0) const SizedBox(width: 8),
              FocusableTabChip(
                label: _filterLabel(filter),
                isSelected: _selectedFilter == filter,
                focusNode: _chipFocusNode(filter),
                onSelect: () => _selectFilter(filter),
                onNavigateLeft: index == 0
                    ? _navigateToSidebar
                    : () => _chipFocusNode(filters[index - 1]).requestFocus(),
                onNavigateRight: index < filters.length - 1
                    ? () => _chipFocusNode(filters[index + 1]).requestFocus()
                    : null,
                onNavigateUp: focusSearchInput,
                onNavigateDown: _focusFirstResult,
                onBack: _navigateToSidebar,
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// The library scope currently in effect, or null for All. A scope whose
  /// library is no longer loaded (or was hidden) reads as All. The Live TV
  /// scope is a sentinel, not a library — it always reads as itself.
  String? _effectiveScopeKey(List<MediaLibrary> visibleLibraries) =>
      _selectedLibraryKey == liveTvScopeKey
          ? liveTvScopeKey
          : (visibleLibraries.any((library) => library.globalKey == _selectedLibraryKey) ? _selectedLibraryKey : null);

  FocusNode _scopeChipFocusNode(String? libraryKey) => libraryKey == null
      ? _allLibrariesScopeFocusNode
      : _libraryScopeFocusNodes.putIfAbsent(
          libraryKey,
          () => FocusNode(debugLabel: 'SearchScopeChip_$libraryKey'),
        );

  void _selectLibraryScope(String? libraryKey) {
    if (_selectedLibraryKey == libraryKey) return;
    setState(() => _selectedLibraryKey = libraryKey);
    final query = searchController.text.trim();
    if (query.isNotEmpty) unawaited(runSearch(query));
  }

  /// The always-visible library scope strip (build #9 Task 1b): "All
  /// libraries" plus one chip per visible library, rendered under the
  /// search field whether or not a search has run — so the owner can scope a
  /// search to one library even when that library currently returns
  /// nothing. Same chip pattern as the kind filters (explicit left/right
  /// neighbours, up to the input, down to the first result).
  /// 1.6.56: the Live TV chip sits right after "All libraries" — the
  /// scope is a sentinel (see [liveTvScopeKey]), not a library.
  Widget _buildLibraryScopeStrip(List<MediaLibrary> visibleLibraries, String? effectiveScopeKey) {
    final options = <String?>[null, liveTvScopeKey, for (final library in visibleLibraries) library.globalKey];
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: TabChipStrip(
          children: [
            for (final (index, libraryKey) in options.indexed) ...[
              if (index > 0) const SizedBox(width: 8),
              FocusableTabChip(
                label: libraryKey == null
                    ? t.search.allLibraries
                    : libraryKey == liveTvScopeKey
                        ? t.liveTv.title
                        : visibleLibraries.firstWhere((library) => library.globalKey == libraryKey).title,
                isSelected: effectiveScopeKey == libraryKey,
                focusNode: _scopeChipFocusNode(libraryKey),
                onSelect: () => _selectLibraryScope(libraryKey),
                onNavigateLeft: index == 0
                    ? _navigateToSidebar
                    : () => _scopeChipFocusNode(options[index - 1]).requestFocus(),
                onNavigateRight: index < options.length - 1
                    ? () => _scopeChipFocusNode(options[index + 1]).requestFocus()
                    : null,
                onNavigateUp: focusSearchInput,
                onNavigateDown: _focusFirstResult,
                onBack: _navigateToSidebar,
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// The results slivers. The "All" view groups the ranked hits into
  /// sections by library — Movies, TV Shows, Live TV, then other libraries,
  /// People last — each with a header (build #8 Task 2: "add sections for
  /// search so I can easily skip through movies TV or live or other
  /// libraries"). A selected filter chip still shows that kind's full pool
  /// as a flat list — a kind ranked out of the "All" top-N stays reachable
  /// that way — and the chips are the jump control: tapping one takes you
  /// straight to that kind's results.
  List<Widget> _buildResultsList(BuildContext context) {
    final multiServer = context.watch<MultiServerProvider>();
    final libraries = context.watch<LibrariesProvider>();
    final showServerName = multiServer.totalServerCount > 1;
    final showChips = _showFilterChips;
    final visible = _visibleResults;
    // Half the default top padding when the chip strip sits directly above:
    // the strip already separates results from the search field.
    final topPadding = showChips ? const EdgeInsets.fromLTRB(16, 8, 16, 16) : const EdgeInsets.all(16);
    Widget flatList(List<SearchHit> hits, {required EdgeInsets padding}) => buildResultsSliver(
      childCount: hits.length,
      padding: padding,
      (context, index) => _buildResultRow(
        hits[index],
        isFirst: index == 0,
        showChips: showChips,
        showServerName: showServerName,
        libraries: libraries,
      ),
    );
    if (_filteredResults != null) return [flatList(visible, padding: topPadding)];
    final sections = groupSearchResults(
      visible,
      libraryLabel: (item) =>
          libraries.libraryLabelFor(item) ?? item.libraryTitle ?? item.serverName ?? _kindFilterLabel(item.kind),
      peopleLabel: t.search.people,
    );
    if (sections.length <= 1) return [flatList(visible, padding: topPadding)];
    final theme = Theme.of(context);
    final slivers = <Widget>[];
    for (final (sectionIndex, section) in sections.indexed) {
      slivers.add(
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.fromLTRB(16, sectionIndex == 0 ? (showChips ? 8 : 16) : 24, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    section.label,
                    key: Key('SearchSectionHeader:${section.label}'),
                    style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
                  ),
                ),
                Text(
                  '${section.hits.length}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      slivers.add(
        buildResultsSliver(
          childCount: section.hits.length,
          padding: EdgeInsets.fromLTRB(16, 0, 16, sectionIndex == sections.length - 1 ? 16 : 0),
          (context, index) => _buildResultRow(
            section.hits[index],
            isFirst: sectionIndex == 0 && index == 0,
            showChips: showChips,
            showServerName: showServerName,
            libraries: libraries,
          ),
        ),
      );
    }
    return slivers;
  }

  Widget _buildResultRow(
    SearchHit hit, {
    required bool isFirst,
    required bool showChips,
    required bool showServerName,
    required LibrariesProvider libraries,
  }) {
    final onNavigateUp = isFirst ? (showChips ? _focusFilterChips : focusSearchInput) : null;
    return switch (hit) {
      MediaSearchHit(:final item) => FocusableMediaCard(
        key: Key(item.globalKey),
        item: item,
        viewModeOverride: ViewMode.list,
        disableScale: true,
        focusNode: isFirst ? firstResultFocusNode : null,
        onRefresh: updateItem,
        onListRefresh: refresh,
        onNavigateLeft: _navigateToSidebar,
        onNavigateUp: onNavigateUp,
        showServerName: showServerName,
        libraryName: libraries.libraryLabelFor(item),
        // Build v1.0.11 (R2.0 — SEARCH RULE, STRICT): artwork is a panel
        // request, so rows from a typing (local-only) search render
        // placeholder tiles until a submit lets them load.
        deferArtwork: !_lastSearchSubmitted,
      ),
      PersonSearchHit(:final person) => PersonSearchRow(
        key: Key(person.globalKey),
        person: person,
        focusNode: isFirst ? firstResultFocusNode : null,
        showServerName: showServerName,
        onNavigateLeft: _navigateToSidebar,
        onNavigateUp: onNavigateUp,
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    // The scope strip watches the library list, so it appears as soon as
    // libraries load and stays visible in every search state — before a
    // search runs, while one loads, and when the scoped library is empty.
    final librariesProvider = context.watch<LibrariesProvider>();
    final hiddenKeys = context.watch<HiddenLibrariesProvider>().hiddenLibraryKeys;
    final visibleLibraries = [
      for (final library in librariesProvider.libraries)
        if (!hiddenKeys.contains(library.globalKey)) library,
    ];
    final effectiveScopeKey = _effectiveScopeKey(visibleLibraries);
    final scopeTitle = effectiveScopeKey == null
        ? null
        : effectiveScopeKey == liveTvScopeKey
            ? t.liveTv.title
            : visibleLibraries.firstWhere((library) => library.globalKey == effectiveScopeKey).title;
    // (build #17) When a scoped search returns [] but the hidden-category
    // filter removed matches, the empty state says so and links to the
    // categories screen — instead of a bare "No results" that looks like
    // the show does not exist. The diagnostics are set by searchItems
    // before the results arrive, so they are consistent here.
    int hiddenMatches = 0;
    // v1.1.0: the letter-group initials that hid those matches, so the
    // empty state can name the hiding group.
    List<String> hiddenGroups = const [];
    Connection? scopedIptvConnection;
    // 1.6.56: the Live TV scope is a sentinel, not a library — there
    // is no scoped library to look up hidden matches on.
    if (effectiveScopeKey != null && effectiveScopeKey != liveTvScopeKey) {
      final scopedLibrary = visibleLibraries.firstWhere((library) => library.globalKey == effectiveScopeKey);
      final serverId = serverIdOrNull(scopedLibrary.serverId);
      final client = serverId == null ? null : context.tryGetMediaClientForServer(serverId);
      if (client is IptvClient) {
        hiddenMatches = client.lastSearchHiddenMatchesForLibrary(scopedLibrary.id);
        hiddenGroups = client.lastSearchHiddenGroupsForLibrary(scopedLibrary.id);
        if (hiddenMatches > 0) scopedIptvConnection = client.connection;
      }
    }
    return Scaffold(
      body: SafeArea(
        child: CustomScrollView(
          primary: false,
          slivers: [
            DesktopSliverAppBar(title: Text(t.common.search), floating: true),
            SliverToBoxAdapter(
              child: SearchInputField(
                controller: searchController,
                focusNode: searchFocusNode,
                debugLabel: searchDebugLabel,
                hintText: t.search.hint,
                tvTextInputController: _tvTextInputController,
                onNavigateLeft: _navigateToSidebar,
                onNavigateDown: searchResults.isNotEmpty && !isSearching
                    ? (_showFilterChips ? _focusFilterChips : firstResultFocusNode.requestFocus)
                    : null,
                onEditingComplete: PlatformDetector.isTV() ? handleSearchSubmit : null,
                // Build v1.0.11 (R2.0 — SEARCH RULE): phone Enter submits
                // the search, which is the only action that may go online.
                // The screen's handleSearchSubmit keeps the TV focus
                // behaviour (it sets _focusResultsForQuery first).
                onSubmitted: (_) => handleSearchSubmit(),
                onBack: () {
                  if (searchController.text.isNotEmpty) {
                    searchController.clear();
                  } else {
                    _navigateToSidebar();
                  }
                },
              ),
            ),
            if (visibleLibraries.isNotEmpty) _buildLibraryScopeStrip(visibleLibraries, effectiveScopeKey),
            if (isSearching)
              LoadingIndicatorBox.sliver
            else if (!hasSearched) ...[
              const _CatalogHealthLine(),
              SliverFillRemaining(
                child: StateMessageWidget(
                  message: t.search.searchYourMedia,
                  subtitle: t.search.enterTitleActorOrKeyword,
                  icon: Symbols.search_rounded,
                  iconSize: 80,
                ),
              ),
            ]
            else if (lastSearchFailed)
              SliverFillRemaining(
                child: StateMessageWidget(message: t.explore.searchFailed, icon: Symbols.error_rounded, iconSize: 80),
              )
            else if (searchResults.isEmpty)
              _SearchEmptyState(
                hiddenMatches: hiddenMatches,
                hiddenGroups: hiddenGroups,
                scopeTitle: scopeTitle,
                scopedIptvConnection: scopedIptvConnection,
              )
            else ...[
              if (_showFilterChips) _buildFilterChips(),
              ..._buildResultsList(context),
            ],
          ],
        ),
      ),
    );
  }
}

final class _SearchUnavailableException implements Exception {
  const _SearchUnavailableException();
}

/// Catalog health line (build #23): under the search field before the
/// first keystroke — the synced catalog's row counts + last sync, or
/// "syncing" / "not synced yet". The search screen is kept alive in an
/// IndexedStack, so it does not rebuild on tab switch — this rebuilds
/// from the IPTV clients' index-state notifiers instead, and the state
/// is re-read whenever a search completes.
class _CatalogHealthLine extends StatelessWidget {
  const _CatalogHealthLine();

  @override
  Widget build(BuildContext context) {
    // The provider is optional: the search screen is also pumped in
    // widget tests that only provide the hidden/libraries providers.
    // The health line is informational — it must never crash the screen
    // when the provider is absent, it just stays hidden.
    MultiServerProvider? multiServer;
    try {
      multiServer = context.watch<MultiServerProvider>();
    } on ProviderNotFoundException {
      return const SliverToBoxAdapter(child: SizedBox.shrink());
    }
    final clients = [
      for (final id in multiServer.serverIds)
        multiServer.getClientForServer(ServerId(id)),
    ].whereType<IptvClient>().toList();
    if (clients.isEmpty) return const SliverToBoxAdapter(child: SizedBox.shrink());
    final client = clients.first;
    return ValueListenableBuilder<IptvSearchIndexState>(
      valueListenable: client.searchIndexStateNotifier,
      builder: (context, state, _) {
        final theme = Theme.of(context);
        return SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Text(
              _healthText(state),
              style: theme.textTheme.bodySmall,
              textAlign: TextAlign.center,
            ),
          ),
        );
      },
    );
  }

  String _healthText(IptvSearchIndexState state) {
    if (state.isBusy) return t.iptv.catalogSyncing;
    // Build v1.0.11 (R2.0 — SEARCH RULE): name the types that have no
    // local data yet and the Enter action that fetches them. A stale
    // index still answers, so only a cold type (0 rows) is listed.
    final cold = [
      for (final type in IptvSearchIndex.types)
        if ((state.rowCounts[type] ?? 0) == 0) type,
    ];
    if (cold.isNotEmpty) {
      return t.iptv.catalogColdHint(types: cold.map(_iptvTypeLabel).join(', '));
    }
    final synced = state.lastSync.values.whereType<DateTime>().toList();
    final lastSync = synced.isEmpty ? null : synced.reduce((a, b) => a.isAfter(b) ? a : b);
    final date = lastSync == null
        ? ''
        : DateFormat.MMMd(LocaleSettings.currentLocale.intlLocaleName).format(lastSync);
    return t.iptv.catalogUpdated(
      channels: state.rowCounts[IptvSearchIndex.typeLive] ?? 0,
      movies: state.rowCounts[IptvSearchIndex.typeMovie] ?? 0,
      series: state.rowCounts[IptvSearchIndex.typeSeries] ?? 0,
      date: date,
    );
  }
}

/// Display label for an IPTV catalog type, shared by the health line and
/// the empty state (same labels as the sync dialog's rows).
String _iptvTypeLabel(String type) => switch (type) {
  IptvSearchIndex.typeLive => t.iptv.catalogSyncLive,
  IptvSearchIndex.typeMovie => t.iptv.catalogSyncMovies,
  _ => t.iptv.catalogSyncSeries,
};

/// The no-results state (build v1.0.11, R2.0): it must distinguish "no
/// local matches" from "this section has no local data yet" — so the
/// subtitle reads the same IPTV index state as the health line (one
/// source of truth, not a second one). While a submit's sync is running
/// it says "Catalog syncing…"; once it lands, the screen re-runs the
/// search (R2.3) and this state is replaced by the results.
class _SearchEmptyState extends StatelessWidget {
  const _SearchEmptyState({
    required this.hiddenMatches,
    required this.hiddenGroups,
    required this.scopeTitle,
    required this.scopedIptvConnection,
  });

  final int hiddenMatches;
  final List<String> hiddenGroups;
  final String? scopeTitle;
  final Connection? scopedIptvConnection;

  @override
  Widget build(BuildContext context) {
    // Same optional-provider pattern as _CatalogHealthLine: the search
    // screen is also pumped in widget tests that only provide the
    // hidden/libraries providers.
    MultiServerProvider? multiServer;
    try {
      multiServer = context.watch<MultiServerProvider>();
    } on ProviderNotFoundException {
      return _buildSliver(context, null);
    }
    final clients = [
      for (final id in multiServer.serverIds)
        multiServer.getClientForServer(ServerId(id)),
    ].whereType<IptvClient>().toList();
    if (clients.isEmpty) return _buildSliver(context, null);
    return ValueListenableBuilder<IptvSearchIndexState>(
      valueListenable: clients.first.searchIndexStateNotifier,
      builder: (context, state, _) => _buildSliver(context, state),
    );
  }

  Widget _buildSliver(BuildContext context, IptvSearchIndexState? state) {
    // A local, so the null check promotes it (a public field never
    // promotes, and `.displayName` would not compile).
    final connection = scopedIptvConnection;
    return SliverFillRemaining(
      child: StateMessageWidget(
        message: scopeTitle == null
            ? t.messages.noResultsFound
            : t.search.noResultsInLibrary(library: scopeTitle!),
        subtitle: _subtitle(state),
        icon: Symbols.search_off_rounded,
        iconSize: 80,
        onAction: connection == null
            ? null
            : () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => IptvCategoriesScreen(connection: connection),
                  ),
                );
              },
        actionLabel: connection == null
            ? null
            : t.iptvCategories.title(name: connection.displayName),
      ),
    );
  }

  String _subtitle(IptvSearchIndexState? state) {
    if (hiddenMatches > 0) {
      // v1.1.0: name the hiding group when the diagnostics know it.
      if (hiddenGroups.length == 1) {
        return t.search.hiddenByCategoryFilterGroup(n: hiddenMatches, count: hiddenMatches, group: hiddenGroups.first);
      }
      if (hiddenGroups.length > 1) {
        return t.search.hiddenByCategoryFilterGroups(
          n: hiddenMatches,
          count: hiddenMatches,
          groups: hiddenGroups.join(', '),
        );
      }
      return t.search.hiddenByCategoryFilter(n: hiddenMatches, count: hiddenMatches);
    }
    if (state == null) return t.search.tryDifferentTerm;
    if (state.isBusy) return t.iptv.catalogSyncing;
    final cold = [
      for (final type in IptvSearchIndex.types)
        if ((state.rowCounts[type] ?? 0) == 0) type,
    ];
    if (cold.isNotEmpty) {
      return t.iptv.catalogColdHint(types: cold.map(_iptvTypeLabel).join(', '));
    }
    return t.search.tryDifferentTerm;
  }
}

/// One chip of the search results filter strip.
sealed class _SearchFilter {
  const _SearchFilter();
}

final class _AllResults extends _SearchFilter {
  const _AllResults();
}

final class _KindResults extends _SearchFilter {
  final MediaKind kind;

  const _KindResults(this.kind);

  @override
  bool operator ==(Object other) => other is _KindResults && other.kind == kind;

  @override
  int get hashCode => kind.hashCode;
}

final class _PeopleResults extends _SearchFilter {
  const _PeopleResults();
}
