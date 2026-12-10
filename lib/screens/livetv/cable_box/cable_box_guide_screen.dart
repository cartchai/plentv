// 1.6.37 (cable box guide beta): the TiviMate-style Live TV guide —
// the whole Live TV tab when Settings → Advanced → "Cable box guide
// (beta)" is on, on TV / tablet / Quest only. The phone keeps the usual
// guide either way, and with the beta off this screen is never built.
//
// Layout (TiviMate 5.x, measured): preview window top-left, info pane
// top-right following focus, groups column sliding in from the left,
// channel rows with programme blocks sized by duration, thin now-line.
// Colours: bg #131619, cells #1B1E21, accent #2196F3, header #90CAF9,
// focus = white pill. No old PlenTV guide surface is visible here —
// the §7 fate table is the checklist; every item marked "goes" is gone
// in this screen, and the OFF path (GuideTab) is untouched.
//
// Performance (binding, spec §8): the guide pipeline rules from 1.6.32 /
// 1.6.34 carry over — EPG is fetched lazily per visible row only, the
// idle sweep is bounded (2 s idle, 8/pass, max 5), group switching is a
// pure in-memory filter over the loaded rows (no re-fetch, no
// re-materialization), and focus moves never rebuild the guide data —
// only the visible rows repaint. The 1.6.35 Show more rule applies too:
// nothing in the beta paths loads a whole category eagerly.
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:provider/provider.dart';

import '../../../exceptions/media_server_exceptions.dart';
import '../../../focus/dpad_navigator.dart';
import '../../../focus/dpad_select_long_press_controller.dart';
import '../../../i18n/strings.g.dart';
import '../../../media/ids.dart';
import '../../../media/iptv_client.dart';
import '../../../media/iptv_live_tv.dart';
import '../../../media/media_server_client.dart';
import '../../../mixins/mounted_set_state_mixin.dart';
import '../../../models/livetv_channel.dart';
import '../../../models/livetv_program.dart';
import '../../../models/media_grab_operation.dart';
import '../../../mpv/player/player.dart';
import '../../../providers/multi_server_provider.dart';
import '../../../services/iptv/iptv_epg_sources.dart';
import '../../../services/iptv/iptv_playback_activity.dart';
import '../../../services/external_player_service.dart';
import '../../../services/lowend/epg_cadence_log.dart';
import '../../../services/lowend/slow_op_log.dart';
import '../../../services/main_thread_watchdog.dart';
import '../../../services/settings_service.dart';
import '../../../utils/app_logger.dart';
import '../../../utils/live_tv_matching.dart';
import '../../../utils/live_tv_player_navigation.dart';
import '../../../widgets/app_icon.dart';
import '../../../widgets/optimized_media_image.dart';
import '../../settings/iptv_categories_screen.dart';
import '../../settings/iptv_epg_assign_screen.dart';
import '../../settings/iptv_refusals_screen.dart';
import '../../settings/settings_screen.dart';
import '../epg_channel_detail_sheet.dart';
import '../live_tv_mini_player.dart';
import '../live_tv_server_iteration.dart';
import '../livetv_recording_actions.dart';
import '../tabs/recordings_tab.dart';
import 'cable_box_channel_programs_screen.dart';
import 'cable_box_guide_menus.dart';
import 'epg_completion_batcher.dart';

/// The beta guide screen. [channels] is the visible lineup (hidden
/// channels already removed) with NO source/category/favourites filter
/// applied — the beta does its own grouping and filtering in memory.
class CableBoxGuideScreen extends StatefulWidget {
  final List<LiveTvChannel> channels;

  /// Visible live categories per IPTV server id, in provider order.
  final Map<String, List<({String id, String name})>> categoriesByServer;
  final bool Function(LiveTvChannel channel)? isFavoriteChannel;
  final void Function(LiveTvChannel)? onToggleFavorite;

  /// The parent's favorites list, passed for identity only (1.6.44 F1):
  /// the Favorites group filters through [isFavoriteChannel], whose
  /// answer changes when this list is reassigned — but the list's
  /// identity is the only signal the memoized [_filteredChannels] can
  /// see, since the parent now hands the guide a stable `channels`
  /// object across rebuilds. A toggle reassigns the list, so the memo
  /// misses exactly when the group must re-filter. Never read for
  /// content here.
  final List<FavoriteChannel>? favoriteChannels;

  /// Hide a channel. IPTV channels only — the menu omits the item for
  /// Plex/Jellyfin/Emby, same as the usual guide.
  final void Function(LiveTvChannel)? onHideChannel;

  /// The channel's category for the context menu, resolved at menu-open
  /// time. Null when the channel has no IPTV category.
  final Future<({String id, String name, bool hidden})?> Function(LiveTvChannel channel)? channelCategory;

  /// Flip a whole category's hidden state.
  final void Function(LiveTvChannel channel, String categoryId, String categoryName)? onToggleCategory;

  /// Move focus out to the far-left rail (LEFT from the groups column).
  final VoidCallback? onNavigateUp;

  /// Manual guide refresh (stale-feed status strip).
  final VoidCallback? onManualRefresh;
  final bool isLoading;
  final String? error;
  final VoidCallback? onRetryLoad;

  /// True when every loaded channel is hidden — the beta shows the
  /// all-hidden empty state with a way into the categories screen.
  final bool allChannelsHidden;

  /// Seed for the initial group from Settings → Live TV → Default tab:
  /// 'favorites' opens the beta on the Favorites group.
  final bool initialFavorites;

  /// Test seams for the preview player: a fake player factory, a
  /// placeholder video surface, and a fullscreen stub. The real paths
  /// construct a native [Player], render the real video surface, and
  /// open the full player — no native surface is ever created in
  /// widget tests. The fullscreen stub receives the handoff record
  /// (1.6.42) — the detached player + session, or null on the cold
  /// path — exactly what the real navigation would carry.
  final Player Function()? debugPlayerFactory;
  final Widget Function(BuildContext context, Player player)? debugVideoBuilder;
  final Future<void> Function(LiveTvChannel channel, DetachedMiniPlayer? adopted)? debugFullscreenHandler;

  const CableBoxGuideScreen({
    super.key,
    required this.channels,
    this.categoriesByServer = const {},
    this.isFavoriteChannel,
    this.onToggleFavorite,
    this.favoriteChannels,
    this.onHideChannel,
    this.channelCategory,
    this.onToggleCategory,
    this.onNavigateUp,
    this.onManualRefresh,
    this.isLoading = false,
    this.error,
    this.onRetryLoad,
    this.allChannelsHidden = false,
    this.initialFavorites = false,
    this.debugPlayerFactory,
    this.debugVideoBuilder,
    this.debugFullscreenHandler,
  });

  @override
  State<CableBoxGuideScreen> createState() => CableBoxGuideScreenState();
}

/// One row of the groups column: a selectable group item, or a
/// collapsible server header above its categories.
sealed class _GroupRow {
  const _GroupRow();
}

final class _GroupItemRow extends _GroupRow {
  const _GroupItemRow(this.group, this.label, {this.icon});
  final CableBoxGroup group;
  final String label;
  final IconData? icon;
}

final class _GroupServerHeaderRow extends _GroupRow {
  const _GroupServerHeaderRow(this.serverId, this.serverName, this.expanded);
  final String serverId;
  final String serverName;
  final bool expanded;
}

enum _CableBoxZone { groups, grid, preview }

/// Memoization keys for the focus-move rebuild scope (1.6.40 item 13).
/// Records have value equality, and the programmes list itself is
/// compared by identity — a fetch completion hands the row a new list
/// object, which is exactly what must invalidate its cached build.
/// Focus enters only as it affects THIS row (`focusOnRow` /
/// `focusedCell`), so a move on another row leaves this row's key —
/// and its built widget — untouched.
typedef _CableBoxProgramRowKey = ({
  List<LiveTvProgram> programs,
  int programsLength,
  bool focusOnRow,
  int focusedCell,
  bool refused,
  bool failed,
  double rowHeight,
  int visibleStart,
  int visibleEnd,
  String pastFingerprint,
  String scopeKey,
  // 1.6.52 (c): the episode-line switch changes the second line.
  bool showEpisodeLine,
});

typedef _CableBoxChannelCellKey = (String scopeKey, bool isFocused, bool isFavorite, double rowHeight);

/// What overlay sits above the guide (at most one): the future-programme
/// dropdown, the programme detail view, the long-OK context menu, or the
/// search screen. BACK closes the topmost one first.
enum _CableBoxOverlay { none, dropdown, detail, contextMenu, guideOptions, search }

/// 1.6.44 F2: same channels, possibly a different list object. The parent
/// hands the guide a fresh list on every rebuild, so `identical` alone
/// cannot tell a real channel change from a re-render. Element-wise
/// pointer comparison is exact and O(n) — it catches the fresh-list /
/// same-objects case without paying the full-catalog re-index.
bool _sameChannelList(List<LiveTvChannel> a, List<LiveTvChannel> b) {
  if (identical(a, b)) return true;
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (!identical(a[i], b[i])) return false;
  }
  return true;
}

/// One EPG fetch outcome, queued for the completion batcher (1.6.45
/// F5). The decisions that depend on state the flush accumulates
/// (`keepOld` reads the scope map as earlier records in the batch
/// updated it) are evaluated in the flush, not here; the rest is
/// captured at arrival so a window move between arrival and flush
/// cannot change what the completion means.
class _EpgCompletionRecord {
  _EpgCompletionRecord.success({
    required this.scopeKey,
    required this.channelKey,
    required this.programs,
    required this.superseded,
    required this.support,
    required this.requestStart,
    required this.requestEnd,
    // 1.6.57 F10: whether the fetch consulted the XMLTV feed — the
    // provenance log tells "feed asked and empty" from "feed never
    // loaded yet" with this.
    this.feedConsulted = false,
  }) : error = null,
       refused = false,
       isCancellation = false;

  _EpgCompletionRecord.failure({
    required this.scopeKey,
    required this.channelKey,
    required this.error,
    required this.refused,
    required this.isCancellation,
  }) : programs = const [],
       superseded = false,
       support = null,
       requestStart = null,
       requestEnd = null,
       feedConsulted = false;

  final String scopeKey;
  final String channelKey;
  final List<LiveTvProgram> programs;
  final bool superseded;
  final IptvLiveTvSupport? support;
  final DateTime? requestStart;
  final DateTime? requestEnd;
  final Object? error;
  final bool refused;
  final bool isCancellation;
  final bool feedConsulted;

  bool get isFailure => error != null;
}

class CableBoxGuideScreenState extends State<CableBoxGuideScreen>
    with MountedSetStateMixin, WidgetsBindingObserver, TickerProviderStateMixin {
  // TiviMate 5.x measured palette / geometry (spec §2.2, §4.1): the
  // reference is 1920×1080; everything scales linearly from there.
  static const _background = Color(0xFF131619);
  static const _cell = Color(0xFF1B1E21);
  static const _cellPast = Color(0xFF17191B);
  static const _accent = Color(0xFF2196F3);
  static const _headerText = Color(0xFF90CAF9);
  static const _panel = Color(0xFF232629);
  static const _mutedText = Color(0xFF9AA0A6);

  /// Programme cells: 320 px per 30 min at 1920 wide.
  static const _slotWidthAt1920 = 320.0;

  /// Channel rows: 76 px pitch at 1080 high (1.6.49 F1: TiviMate's
  /// pitch is ~75 px; the 64 px pitch packed ~2 extra rows in).
  static const _rowHeightAt1080 = 76.0;

  /// Channel column: number + logo tile + name (1.6.49 F4: 500 px at
  /// 1920 wide — TiviMate's column is ~509 px; 360 px truncated
  /// names ~45% earlier).
  static const _channelColumnWidthAt1920 = 500.0;

  /// Groups column width at 1920 wide (1.6.49 F7: TiviMate's is
  /// ~346 px; 480 px ate ~134 px more of the screen).
  static const _groupsWidthAt1920 = 350.0;

  /// Preview window: 638×360 at 1920×1080 (~⅓ screen wide).
  static const _previewWidthAt1920 = 638.0;
  static const _previewHeightAt1080 = 360.0;

  static const _minutesPerSlot = 30;
  static const _gridHours = 6;

  /// The guide window is only auto re-anchored when it was live-anchored
  /// and has drifted fully into the past.
  static const _realignAfterAway = Duration(minutes: 30);

  late final LiveTvMiniPlayerController _miniPlayer;
  bool _miniPlayerVisible = false;

  // 1.6.52 (d): first-open timing (F8) — when the guide opened, when
  // its first frame painted, and whether the first programme row has
  // landed yet. The first-paint → first-row time is the number the
  // Streamer test has to report.
  DateTime? _guideOpenStartedAt;
  DateTime? _guideFirstPaintAt;
  bool _guideFirstRowNoted = false;

  // 1.6.46 S4: the size factor at mount, so the settings listener below
  // only rebuilds on a real size change.
  double _lastGuideSizeFactor = 1.0;
  late final ValueListenable<String> _guideSizeListenable;

  // 1.6.52 (c): the episode-line switch at mount, so the settings
  // listener below only rebuilds on a real toggle.
  bool _lastShowEpisodeLine = false;
  late final ValueListenable<bool> _episodeLineListenable;

  /// 1.6.52 (c): whether programme cells show the episode name/number
  /// as their second line (default OFF).
  bool get _showEpisodeLine => SettingsService.instance.read(SettingsService.liveTvGuideShowEpisodeLine);

  void _onSettingsChanged() {
    final factor = cableBoxGuideSizeFactor();
    if (factor == _lastGuideSizeFactor) return;
    _lastGuideSizeFactor = factor;
    setStateIfMounted(() {});
  }

  void _onEpisodeLineSettingChanged() {
    final show = _showEpisodeLine;
    if (show == _lastShowEpisodeLine) return;
    _lastShowEpisodeLine = show;
    setStateIfMounted(() {});
  }

  /// 1.6.46 L4 (repair): playback stopped — re-arm the sweep if it
  /// still has passes left. The cache-only pass that ran while playing
  /// re-arms only when it started rows, so a pass that found nothing
  /// servable leaves the sweep silent until this listener fires. The
  /// version-bump listener is not the trigger (marking idle does not
  /// bump the EPG version).
  void _onPlaybackActivityChanged() {
    if (!mounted) return;
    if (IptvPlaybackActivity.instance.isPlaying) return;
    if (_epgSweepVisible && _epgSweepPassesDone < _epgSweepMaxPasses) {
      _scheduleEpgSweep();
    }
  }

  void _onMiniPlayerChanged() {
    final visible = _miniPlayer.status != LiveTvMiniPlayerStatus.idle;
    if (visible == _miniPlayerVisible) return;
    _miniPlayerVisible = visible;
    setStateIfMounted(() {});
  }

  // Guide data: the server-wide load (non-IPTV servers only — IPTV rows
  // come from the per-channel lazy fetch below) plus the per-channel
  // IPTV EPG state, copied from GuideTab's proven shape.
  List<LiveTvProgram> _programs = [];
  Map<String, List<LiveTvProgram>> _programsByChannelScope = const {};
  Set<String> _scheduledRecordingKeys = const {};
  Map<String, bool> _recordingOverrides = const {};
  bool _isLoading = true;
  bool _hasLoadedOnce = false;
  int _programLoadGeneration = 0;

  /// Generation of the latest didUpdateWidget re-index (1.6.57 F8):
  /// a re-index that lands after a newer one started is stale and
  /// must not overwrite the newer scope map.
  int _reindexGeneration = 0;

  /// Serializes the EPG completion flushes (1.6.57 F8): the batcher
  /// fires onFlush without awaiting, so a second flush could
  /// otherwise apply before the first — records must apply in
  /// arrival order. Each flush awaits the previous flush's future.
  Future<void> _epgFlushChain = Future.value();

  final Set<String> _iptvEpgInFlight = {};
  final Set<String> _iptvEpgLoaded = {};
  final Set<String> _iptvEpgFailed = {};
  final Set<String> _iptvEpgRefused = {};
  final Set<String> _iptvEpgLoadedEmpty = {};
  final Set<String> _iptvEpgLoadedEmptyRetried = {};

  /// 1.6.45 F5: the completion batcher — fetch outcomes queue here
  /// and flush together on the next frame in one setState + one
  /// `_programs` scan + one data bump, instead of one cycle per
  /// completion. Created in `initState` (it needs the binding) and
  /// disposed with the screen.
  late final EpgCompletionBatcher<_EpgCompletionRecord> _epgCompletionBatcher;

  /// 1.6.44 F3: whether the guide is actually on screen. False while
  /// the Live TV tab is hidden (MainScreen's TickerMode, or the parent's
  /// TabVisibilityAware hook) and while an opaque route — the fullscreen
  /// player — covers it (the overlay below an opaque entry gets
  /// `tickerEnabled: false`). The EPG sweep and the whole-guide
  /// version-clear consult this; a hidden guide fetches nothing and
  /// drops nothing until it is visible again.
  bool _epgSweepVisible = true;

  /// 1.6.44 F4: rows whose last re-fetch landed empty while they still
  /// showed programmes — the old programmes are kept on screen and the
  /// row is marked loaded-empty (without consuming its one sweep retry),
  /// so the sweep re-asks it. A row is kept stale at most once per
  /// window: the next empty landing is accepted as a genuine empty.
  /// Cleared only by a non-empty landing, a window change
  /// ([_resetIptvEpgStateForWindow]) or a channel-scoped heal — deliberately NOT
  /// by the whole-guide version bump, so a genuinely-emptied channel
  /// cannot be kept stale forever across bumps.
  final Set<String> _iptvEpgStaleKept = {};

  /// Synthesized "No information" hour blocks per settled-empty row,
  /// keyed by scopeKey + window start. Cached so the list identity is
  /// stable across builds — `_moveRow`'s `indexOf` breaks on a fresh
  /// list per call. Cleared with the rest of the EPG state on a window
  /// change (see `_resetIptvEpgStateForWindow`).
  final Map<String, List<LiveTvProgram>> _noInfoPlaceholderCache = {};

  /// Channels whose EPG provenance has been logged for the current
  /// window, so the diagnostic fires once per channel per window.
  final Set<String> _epgProvenanceLogged = {};
  Object? _iptvEpgLastError;

  /// 1.6.45 I9: fetch-completion burst probe — the completion times of
  /// the last second, so a burst of completions landing together (the
  /// #18 pile-up hypothesis: one setState + full-list scan per
  /// completion) logs one line instead of staying invisible. Counts
  /// only; the list is pruned on every completion.
  final List<DateTime> _epgCompletionTimes = [];
  bool _epgCompletionBurstLogged = false;
  DateTime? _staleGuideUpdatedAt;
  DateTime? _staleGuideStampCheckedAt;
  final Map<String, int> _iptvEpgVersionByServer = {};
  final Map<IptvLiveTvSupport, VoidCallback> _iptvEpgVersionListeners = {};

  late DateTime _gridStart;
  late DateTime _gridEnd;

  final ScrollController _headerHorizontalController = ScrollController();
  final ScrollController _gridHorizontalController = ScrollController();
  final ScrollController _channelVerticalController = ScrollController();
  final ScrollController _gridVerticalController = ScrollController();
  // 1.6.42: the groups list had no controller and no ensureVisible, so
  // the white pill walked off-screen past the visible window and never
  // came back.
  final ScrollController _groupsScrollController = ScrollController();
  bool _syncingScroll = false;
  bool _channelColumnSyncScheduled = false;
  double _pendingChannelColumnOffset = 0;

  final FocusNode _guideFocusNode = FocusNode(debugLabel: 'cable_box_guide');
  final _selectLongPressController = DpadSelectLongPressController();

  /// Per-minute ticker: advances the clock, the now-line, and the
  /// live-window drift check. The now-line and clock listen to this
  /// notifier directly — the tick never rebuilds the whole guide.
  final ValueNotifier<int> _nowTickNotifier = ValueNotifier<int>(0);

  /// Bumped on pure focus moves (row/cell/zone changes that touch no
  /// data) instead of a `setState` — the rows and the info pane listen
  /// to this, so a focus move repaints only the affected rows, not the
  /// whole grid. The focused fields are mutated directly before the
  /// bump; the listeners read them when the bump lands.
  final ValueNotifier<int> _focusVersionNotifier = ValueNotifier<int>(0);

  /// Bumped when row DATA changes (EPG fetch completion, server-wide
  /// programme load, hide/un-hide, window shift, record-dot changes,
  /// parent-driven updates). Rows listen to this alongside the focus
  /// notifier, so data changes still refresh them without a full
  /// `setState` rebuild of every subtree.
  final ValueNotifier<int> _dataVersionNotifier = ValueNotifier<int>(0);

  /// The one listenable the rows and the info pane subscribe to: focus
  /// moves, data changes, and the 30 s tick (past-dimming and the
  /// info pane's remaining-minutes still need the tick).
  late final Listenable _rowRebuildListenable = Listenable.merge([
    _focusVersionNotifier,
    _dataVersionNotifier,
    _nowTickNotifier,
  ]);

  /// Per-row memoized builds, keyed by row index. The key captures
  /// everything the row's subtree depends on; when it matches, the
  /// identical widget instance is returned and the framework leaves
  /// the subtree untouched.
  final Map<int, (_CableBoxProgramRowKey, Widget)> _programRowMemo = {};
  final Map<int, (_CableBoxChannelCellKey, Widget)> _channelCellMemo = {};
  Timer? _nowTickTimer;
  DateTime? _hiddenSince;
  bool _nowWasInWindow = true;

  // Focus state. [_focusedCell] -1 is the channel cell; otherwise the
  // index into the row's programme list. [_focusedProgram] is resolved
  // from the row + cell so the info pane and activation see the same
  // programme the grid renders.
  _CableBoxZone _focusZone = _CableBoxZone.grid;
  int _focusedRow = 0;
  int _focusedCell = -1;
  LiveTvProgram? _focusedProgram;
  bool _hasFocus = false;

  /// 1.6.46 M5: which preview-pane action has D-pad focus (index into
  /// [_previewActions]) while [_focusZone] is `preview`. Entered by Up
  /// from grid row 0; Down or BACK returns to the grid.
  int _focusedPreviewAction = 0;

  /// 1.6.46 M5: the preview pane's D-pad-reachable actions, in the
  /// order they are shown — the failed card's buttons, or the stopped
  /// card's single resume. Empty while the preview is tuning, playing,
  /// or idle: there is nothing to focus, so Up from row 0 keeps
  /// wrapping to the bottom as before. The card builders render from
  /// this same list, so the keys and the buttons can never disagree.
  List<({String label, VoidCallback onPressed})> get _previewActions {
    final status = _miniPlayer.status;
    if (status == LiveTvMiniPlayerStatus.failed) {
      final isMissingRecording =
          _miniPlayer.failureKind == LiveTvMiniPlayerFailureKind.missingRecording;
      return [
        if (isMissingRecording)
          (label: t.iptv.miniPlayerWatchLive, onPressed: _watchPreviewLive),
        (label: t.common.retry, onPressed: _resumePreview),
        (
          label: t.liveTv.cableBox.watchFullscreen,
          onPressed: () => unawaited(_openFullscreen()),
        ),
      ];
    }
    if (status == LiveTvMiniPlayerStatus.stopped) {
      return [
        (label: t.common.play, onPressed: () => unawaited(_resumePreview())),
      ];
    }
    return const [];
  }

  // Groups column.
  bool _groupsOpen = false;

  /// Slide-in for the groups column: 225 ms ease-out, measured from
  /// TiviMate video (~200–250 ms). The same animation shifts the whole
  /// guide right as the column slides in. Closing is instant — the
  /// column leaves the tree in the same frame and the controller jumps
  /// back to 0, so there is no slide-out.
  late final AnimationController _groupsSlideController;
  // 1.6.49 (g)-A: the tab open/close slide — the whole guide as one
  // unit. Enter: from the right (~125 ms); exit: to the left
  // (~250 ms). The tween is swapped per direction; the controller
  // starts at the enter tween's begin (off-screen right).
  late final AnimationController _slideController;
  Tween<Offset> _slideTween = Tween(begin: const Offset(1, 0), end: Offset.zero);
  late final Animation<double> _groupsSlide;
  CableBoxGroup _selectedGroup = const CableBoxAllChannelsGroup();
  String? _expandedServerId;
  int _groupsFocusIndex = 0;
  // 1.6.42: the "Search channels" button above the Groups heading
  // holds focus instead of a list row — Up from row 0 lands on it.
  bool _groupsSearchFocused = false;

  // Overlays.
  _CableBoxOverlay _overlay = _CableBoxOverlay.none;
  CableBoxMenuTarget? _dropdownTarget;
  CableBoxMenuTarget? _detailTarget;
  CableBoxMenuTarget? _menuTarget;
  bool _menuChannelOptionsPage = false;

  /// Long-Left (hold Left > 500 ms) jumps to now. The timer fires once
  /// per hold; the following KeyUp is swallowed so it cannot also move
  /// the cursor left.
  Timer? _longLeftTimer;
  bool _longLeftFired = false;
  bool _longLeftArmed = false;

  /// 1.6.59 F5: hold-Back (hold Back > 500 ms) opens fullscreen for
  /// the tuned channel. Same shape as long-Left above, plus the
  /// BackKeyUpSuppressor so the KeyUp that ends the hold cannot also
  /// run the short-press Back chain. The timer fires once per hold.
  Timer? _longBackTimer;
  bool _longBackFired = false;
  bool _longBackArmed = false;

  /// Memoized filtered channel list (1.2.17 lesson): filtering 55k rows
  /// on every focus-move rebuild would pay a full scan per frame. The
  /// filter only changes when the channel list identity or the selected
  /// group changes.
  List<LiveTvChannel>? _filteredCache;
  List<LiveTvChannel>? _filteredCacheSource;
  CableBoxGroup? _filteredCacheGroup;
  List<FavoriteChannel>? _filteredCacheFavorites;

  List<LiveTvChannel> get _filteredChannels {
    if (identical(_filteredCacheSource, widget.channels) &&
        _filteredCacheGroup == _selectedGroup &&
        identical(_filteredCacheFavorites, widget.favoriteChannels) &&
        _filteredCache != null) {
      return _filteredCache!;
    }
    final all = widget.channels;
    final filtered = switch (_selectedGroup) {
      CableBoxAllChannelsGroup() => all,
      CableBoxFavoritesGroup() =>
        all.where((c) => widget.isFavoriteChannel?.call(c) ?? false).toList(growable: false),
      CableBoxServerGroup(:final serverId) =>
        all.where((c) => c.serverId == serverId).toList(growable: false),
      CableBoxCategoryGroup(:final serverId, :final categoryId) =>
        all.where((c) => c.serverId == serverId && c.categoryId == categoryId).toList(growable: false),
    };
    _filteredCache = filtered;
    _filteredCacheSource = widget.channels;
    _filteredCacheGroup = _selectedGroup;
    _filteredCacheFavorites = widget.favoriteChannels;
    return filtered;
  }

  /// Geometry, scaled linearly from the 1920×1080 reference.
  double get _wScale => MediaQuery.sizeOf(context).width / 1920;
  double get _hScale => MediaQuery.sizeOf(context).height / 1080;
  // 1.6.46 S2: the guide-size factor (Compact 0.875× / Standard 1.0× /
  // Large 1.125×, DIAGNOSIS_1.6.46 §5.3), applied to the @1080 reference
  // constants before `_wScale` / `_hScale` — a density choice, not a
  // second screen scaling. Standard reproduces the 1.6.45 values exactly.
  double get _guideSizeFactor => cableBoxGuideSizeFactor();
  double get _slotWidth => _slotWidthAt1920 * _wScale;
  double get _rowHeight => _rowHeightAt1080 * _guideSizeFactor * _hScale;
  // 1.6.49 F8: the size factor reaches the channel column too — on
  // 1.6.48 it applied only to rows/logo/info-title/programme-text/
  // groups-rows/menu-rows, so no size option could widen the column.
  double get _channelColumnWidth => _channelColumnWidthAt1920 * _guideSizeFactor * _wScale;
  double get _groupsWidth => _groupsWidthAt1920 * _wScale;
  double get _previewWidth => _previewWidthAt1920 * _wScale;
  double get _previewHeight => _previewHeightAt1080 * _hScale;
  double get _headerHeight => 48 * _hScale;
  double get _topBandHeight => _previewHeight + 48 * _hScale;

  /// Pixels per second of guide time at the current width.
  double get _pxPerSecond => _slotWidth / (_minutesPerSlot * 60);

  /// Full width of the programme area (the 6 h window in pixels).
  double get _gridContentWidth => _gridHours * 3600 * _pxPerSecond;

  int get _gridStartEpoch => _gridStart.millisecondsSinceEpoch ~/ 1000;
  int get _gridEndEpoch => _gridEnd.millisecondsSinceEpoch ~/ 1000;

  @override
  void initState() {
    super.initState();
    // 1.6.45 I4: the guide mounted — the step #18's freeze happened
    // in, with no note before it.
    MainThreadWatchdog.instance.note('guide-open');
    _groupsSlideController = AnimationController(vsync: this, duration: const Duration(milliseconds: 225));
    _groupsSlide = CurvedAnimation(parent: _groupsSlideController, curve: Curves.easeOut);
    _epgCompletionBatcher = EpgCompletionBatcher<_EpgCompletionRecord>(onFlush: _flushEpgCompletions);
    _miniPlayer = LiveTvMiniPlayerController(playerFactory: widget.debugPlayerFactory);
    _miniPlayer.addListener(_onMiniPlayerChanged);
    // 1.6.46 S4: immediate apply — the guide re-layouts the moment the
    // size pref changes (no restart, no re-tune, the preview keeps
    // playing, the focus row stays). The listener only rebuilds when
    // the factor itself changed; every other settings write is a no-op.
    _lastGuideSizeFactor = cableBoxGuideSizeFactor();
    _guideSizeListenable = SettingsService.instance.listenable(SettingsService.liveTvGuideSize);
    _guideSizeListenable.addListener(_onSettingsChanged);
    _lastShowEpisodeLine = _showEpisodeLine;
    _episodeLineListenable = SettingsService.instance.listenable(SettingsService.liveTvGuideShowEpisodeLine);
    _episodeLineListenable.addListener(_onEpisodeLineSettingChanged);
    // 1.6.46 L4 (repair): the playback-stop re-arm. The version-bump
    // listener cannot do this job — marking idle does not bump the EPG
    // version — so listen to the activity notifier directly: when
    // playback stops while the sweep still has passes left, re-arm it
    // so a cache-only pass that found nothing servable resumes as a
    // full pass now that network work is allowed again.
    IptvPlaybackActivity.instance.isPlayingNotifier.addListener(_onPlaybackActivityChanged);
    _selectedGroup = widget.initialFavorites ? const CableBoxFavoritesGroup() : const CableBoxAllChannelsGroup();
    _initTimeRange();
    // 1.6.52 (e): resume where he left off, when the setting says so.
    _restoreGuidePosition();
    // 1.6.52 (d): first Live TV open must feel instant — the programme
    // load, the cache warm-up and the sweep all used to start in
    // initState, ahead of the first paint. They now start after the
    // first frame lands, so the guide paints first and the rows fill
    // in after it. The first-paint → first-row time is noted for the
    // submitted log (F8).
    _guideOpenStartedAt = DateTime.now();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _guideFirstPaintAt = DateTime.now();
      MainThreadWatchdog.instance.note('guide-first-paint');
      _loadPrograms();
      unawaited(_warmEpgFromCache());
      _scheduleEpgSweep();
    });
    // 1.6.49 (g)-A: the guide slides in from the right when it
    // becomes active (first mount here; tab return and fullscreen
    // return replay it). The controller starts at the enter tween's
    // begin (off-screen right) so the first frame already sits at
    // the slide's start.
    _slideController = AnimationController(vsync: this, duration: const Duration(milliseconds: 125));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) playEnterSlide();
    });
    // 1.6.46 L2: bulk-warm the first ~40 rows from the persisted cache
    // (async, off the row builder) — servable rows appear on first
    // paint instead of trickling in one by one. 1.6.52 (d): deferred
    // to the post-first-frame callback above, with the programme load
    // and the sweep, so none of them holds the first paint.
    _gridHorizontalController.addListener(_syncGridToHeader);
    _headerHorizontalController.addListener(_syncHeaderToGrid);
    _gridVerticalController.addListener(_onGuideVerticalScroll);
    _nowTickTimer = Timer.periodic(const Duration(seconds: 30), (_) => _onNowTick());
    WidgetsBinding.instance.addObserver(this);
    // First-run hint toast, once ever: "Long OK: open menu / Left: show
    // groups / Long Left: jump to now".
    final service = SettingsService.instance;
    if (!service.read(SettingsService.cableBoxGuideHintShown)) {
      unawaited(service.write(SettingsService.cableBoxGuideHintShown, true));
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(t.liveTv.cableBox.firstRunHint)),
        );
      });
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // 1.6.44 F3: subscribe to TickerMode, so this fires whenever the
    // guide is shown or hidden — the MainScreen tab switch (the Live TV
    // subtree's TickerMode flips) and the fullscreen player (an opaque
    // route disables the tickers of everything below it). While hidden
    // the sweep fetches nothing (see [_runEpgSweepPass]) and the
    // whole-guide version-clear waits (see [_ensureIptvEpg]). On show,
    // the return hook runs: drift catch-up, then the sweep re-arms.
    final enabled = TickerMode.valuesOf(context).enabled;
    if (enabled == _epgSweepVisible) return;
    _epgSweepVisible = enabled;
    if (enabled) {
      _onEpgSweepShown();
    } else {
      // Stamp the absence like the old guide's onRefreshPaused, so the
      // return hook's catch-up can measure how long the guide was away.
      _hiddenSince ??= DateTime.now();
    }
  }

  /// 1.6.44 F3/F6: the guide is visible again after being hidden —
  /// tab return or BACK from fullscreen. Same return hook the parent's
  /// [resumeEpgSweep] drives: catch up the window if it drifted while
  /// away, then re-arm the sweep with a fresh budget.
  void _onEpgSweepShown() {
    // 1.6.56: the sweep budget is NO LONGER reset here. Every tab
    // return used to re-arm a full 10-pass sweep, so a BACK press
    // re-drove the heavy guide/sweep work per press (the #44 tab-back
    // WATCHDOG gaps). The budget is per window/mount: it resets on a
    // channel change, on app resume, and on a window drift (see
    // [_resetIptvEpgStateForWindow]) — a tab return resumes the passes
    // that are left.
    // 1.6.46 L5: the loaded-empty retry set is NOT cleared here — every
    // return used to re-force every empty row with a network call. An
    // empty row retries at most once per window drift (the set is
    // cleared by the window-drift reset, [_resetIptvEpgStateForWindow]), not
    // once per tab return.
    _scheduleEpgSweep();
    // Post-frame: the show can fire during a tab transition, and the
    // catch-up may setState (window reload or scroll).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _catchUpIfStale();
    });
  }

  /// 1.6.44 F3: the parent's TabVisibilityAware hook pauses the sweep
  /// when the Live TV tab is hidden (MainScreen calls it on every tab
  /// change). Belt and suspenders with the TickerMode subscription
  /// above — both drive the same flag.
  void pauseEpgSweep() {
    _epgSweepVisible = false;
    _hiddenSince ??= DateTime.now();
    // 1.6.52 (e): leaving the guide is leaving the position — save it
    // for the 'resume' open.
    _saveGuidePosition();
  }

  /// 1.6.44 F3/F6: the parent's TabVisibilityAware hook resumes the
  /// sweep when the Live TV tab is shown again.
  void resumeEpgSweep() {
    if (_epgSweepVisible) return;
    _epgSweepVisible = true;
    _onEpgSweepShown();
  }

  /// 1.6.52 (e): explicit focus into the guide, for tab selection in
  /// the beta scaffold — the guide's own `autofocus` fires on mount
  /// only, and MainScreen keeps tabs mounted, so re-selection never
  /// re-fires it and focus stays in the rail. The parent calls this on
  /// tab select instead of the old-guide no-op through `_guideTabKey`.
  void focusGuide() {
    if (!mounted) return;
    _guideFocusNode.requestFocus();
    // 1.6.52 (e): focus probe — the log names where focus actually
    // landed on tab select, instead of assuming autofocus did it.
    appLogger.i(
      'CableBoxGuide: focusGuide primaryFocus=${FocusManager.instance.primaryFocus?.debugLabel ?? 'none'}',
    );
  }

  /// 1.6.52 (e): persist the last guide position for the 'resume' open
  /// — the focused channel's key + the window start. Best-effort and
  /// silent: a position write must never take the guide down.
  void _saveGuidePosition() {
    try {
      final service = SettingsService.instance;
      final channels = _filteredChannels;
      final key = _focusedRow >= 0 && _focusedRow < channels.length
          ? liveTvChannelScopeKey(channels[_focusedRow])
          : '';
      unawaited(service.write(SettingsService.liveTvGuideLastChannelKey, key));
      unawaited(
        service.write(
          SettingsService.liveTvGuideLastGridStartEpoch,
          _gridStart.millisecondsSinceEpoch ~/ 1000,
        ),
      );
    } catch (_) {
      // Position persistence is best-effort.
    }
  }

  /// 1.6.52 (e): restore the saved position when the open setting says
  /// 'resume'. The channel must still exist (else channel 1); the
  /// window must still cover now (else the fresh window). Runs once,
  /// in initState, after the time range is set.
  void _restoreGuidePosition() {
    final service = SettingsService.instance;
    if (service.read(SettingsService.liveTvGuideOpenPosition) != 'resume') return;
    final savedKey = service.read(SettingsService.liveTvGuideLastChannelKey);
    final savedStartEpoch = service.read(SettingsService.liveTvGuideLastGridStartEpoch);
    if (savedStartEpoch > 0) {
      final savedStart = DateTime.fromMillisecondsSinceEpoch(savedStartEpoch * 1000);
      final now = DateTime.now();
      if (!savedStart.isAfter(now) && now.difference(savedStart) < const Duration(hours: 6)) {
        _gridStart = savedStart;
        _gridEnd = _gridStart.add(const Duration(hours: _gridHours));
      }
    }
    if (savedKey.isNotEmpty) {
      final channels = _filteredChannels;
      final index = channels.indexWhere((c) => liveTvChannelScopeKey(c) == savedKey);
      if (index >= 0) _focusedRow = index;
    }
  }

  /// 1.6.49 (g)-A: slide the whole guide in from the right (~125 ms,
  /// TiviMate's open) when the tab becomes active. Called on first
  /// mount, on tab return (via the screen's onTabShown), and on
  /// return from fullscreen. The guide always travels leftward on
  /// exit — see [playExitSlide].
  void playEnterSlide() {
    if (!mounted) return;
    _slideTween = Tween(begin: const Offset(1, 0), end: Offset.zero);
    _slideController.duration = const Duration(milliseconds: 125);
    _slideController.forward(from: 0);
  }

  /// 1.6.49 (g)-A: slide the whole guide out to the left (~250 ms,
  /// TiviMate's close) as fullscreen opens. Runs concurrently with
  /// the route push — the guide slides out under the entering
  /// fullscreen page; the adopted player is not re-tuned (1.6.42
  /// handoff). There is no exit slide on tab hide: the IndexedStack
  /// hides the subtree the moment the tab goes inactive, so a slide
  /// there would never be seen without delaying the tab switch.
  void playExitSlide() {
    if (!mounted) return;
    _slideTween = Tween(begin: Offset.zero, end: const Offset(-1, 0));
    _slideController.duration = const Duration(milliseconds: 250);
    _slideController.forward(from: 0);
  }

  @override
  void didUpdateWidget(CableBoxGuideScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    // 1.6.44 F2: gate the re-index on a real change, not list identity.
    // The parent hands the guide a fresh list object on every rebuild
    // (its getters build a new `.toList()`), so identity alone cannot
    // tell a real channel change from a re-render — and after F1 the
    // parent memoizes, so identity is usually stable anyway. Either
    // way, only a content change pays the full-catalog re-index.
    // 1.6.46 L7: the version bump is the memo-key recompute for every
    // visible row (freeze paper Limit 1) — it belongs to a real data
    // change, not to every parent rebuild. The parent hands a fresh
    // list object on every rebuild, so the bump fires only when the
    // channel list actually changed OR the favourites list is a new
    // object (a favourite toggle changes the row's star, which the
    // rows read at build time — an identical-list rebuild with the
    // same favourites object is the no-op case). The re-index below
    // still runs on channel changes only.
    final channelsChanged = !_sameChannelList(oldWidget.channels, widget.channels);
    final favoritesChanged = !identical(oldWidget.favoriteChannels, widget.favoriteChannels);
    if (channelsChanged) {
      // 1.6.45 I4/I10: the re-index is the S4 amplifier — name it, and
      // time it (threshold 500 ms). The note fires before the work, so
      // a freeze inside the index names this step, not the last
      // unrelated breadcrumb.
      MainThreadWatchdog.instance.note('guide-reindex');
      final reindexWatch = Stopwatch()..start();
      // 1.6.57 F8: the re-index is chunked async now — it applies when
      // it lands, only if no newer re-index started since (a second
      // channel change while the first still indexes must win).
      final reindexGeneration = ++_reindexGeneration;
      unawaited(
        _indexProgramsByChannel(_programs, widget.channels).then((indexed) {
          if (!mounted || reindexGeneration != _reindexGeneration) return;
          _programsByChannelScope = indexed;
          SlowOpLog.instance.record('guide-reindex', reindexWatch.elapsedMilliseconds);
          _dataVersionNotifier.value++;
        }),
      );
      _epgSweepPassesDone = 0;
      _scheduleEpgSweep();
      // 1.6.44 F8: name the trigger in the debug log — a re-index here
      // is the T1 cost, so the next report can say what fired it.
      appLogger.i('CableBox guide: channels changed (${widget.channels.length}), re-indexing programmes');
    }
    if (channelsChanged || favoritesChanged) _dataVersionNotifier.value++;
    final filtered = _filteredChannels;
    if (filtered.isNotEmpty && _focusedRow >= filtered.length) {
      _focusedRow = filtered.length - 1;
      _resolveFocusedProgram();
    }
    // The parent rebuilt (new channels, new favourite state, ...):
    // the rows listen to the notifiers, not to the parent's build, so
    // hand them the change. The memo keys decide what really rebuilds.
  }

  /// Test-only read of the row-memo version (1.6.46 L7): an
  /// identical-list parent rebuild must not move it.
  @visibleForTesting
  int get debugDataVersion => _dataVersionNotifier.value;

  /// Test-only read of the sweep budget (1.6.56): a tab return must
  /// not reset the passes already done.
  @visibleForTesting
  int get debugEpgSweepPassesDone => _epgSweepPassesDone;

  /// Test-only window-drift simulation (1.6.57 F12): move the grid
  /// window 7 h into the past, so the next tab return
  /// ([resumeEpgSweep]) sees now outside the window and takes the
  /// drift path ([_jumpToNow] → [_loadPrograms]). Real time cannot
  /// pass 7 h inside a test; the shift is the drift.
  @visibleForTesting
  void debugShiftWindowIntoPastForTesting() {
    _gridStart = _gridStart.subtract(const Duration(hours: 7));
    _gridEnd = _gridEnd.subtract(const Duration(hours: 7));
  }

  @override
  void dispose() {
    // 1.6.52 (e): the guide going away saves the position for the
    // 'resume' open.
    _saveGuidePosition();
    _programLoadGeneration++;
    _epgCompletionBatcher.dispose();
    _epgSweepIdleTimer?.cancel();
    _nowTickTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    _miniPlayer.removeListener(_onMiniPlayerChanged);
    _guideSizeListenable.removeListener(_onSettingsChanged);
    _episodeLineListenable.removeListener(_onEpisodeLineSettingChanged);
    IptvPlaybackActivity.instance.isPlayingNotifier.removeListener(_onPlaybackActivityChanged);
    // 1.6.46 S4: remove the EPG version listeners BEFORE disposing
    // the mini-player — its dispose marks playback idle, and the
    // support bumps the EPG version on stop when deferred channels
    // exist. A bump landing after this point would call setState on a
    // defunct element (mounted is still true during dispose).
    for (final entry in _iptvEpgVersionListeners.entries) {
      entry.key.epgVersionNotifier.removeListener(entry.value);
    }
    _iptvEpgVersionListeners.clear();
    unawaited(_miniPlayer.dispose());
    _selectLongPressController.dispose();
    _longLeftTimer?.cancel();
    _longBackTimer?.cancel();
    _groupsSlideController.dispose();
    _slideController.dispose();
    _guideFocusNode.dispose();
    _gridVerticalController.dispose();
    _gridHorizontalController.removeListener(_syncGridToHeader);
    _headerHorizontalController.removeListener(_syncHeaderToGrid);
    _channelVerticalController.dispose();
    _gridHorizontalController.dispose();
    _headerHorizontalController.dispose();
    _groupsScrollController.dispose();
    _nowTickNotifier.dispose();
    _focusVersionNotifier.dispose();
    _dataVersionNotifier.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // 1.6.44 F3: the app is foregrounded again — the sweep may run
      // only if the guide is actually on screen (the tab may still be
      // hidden, in which case TickerMode is off and the sweep stays off).
      _epgSweepVisible = TickerMode.valuesOf(context).enabled;
      _hiddenSince = null;
      _epgSweepPassesDone = 0;
      // 1.6.46 L5: no empty-retry clear on resume either (see
      // [_onEpgSweepShown]) — the retry budget is per window drift.
      _scheduleEpgSweep();
      setStateIfMounted(() {});
      _catchUpIfStale();
    } else if (state == AppLifecycleState.paused || state == AppLifecycleState.hidden) {
      // 1.6.44 F3: backgrounded — the sweep fetches nothing until resume.
      _epgSweepVisible = false;
      _hiddenSince ??= DateTime.now();
    }
  }

  // --- Time window + programme loading ---------------------------------

  void _initTimeRange() {
    final now = DateTime.now();
    _gridStart = DateTime(now.year, now.month, now.day, now.hour);
    if (now.minute >= 30) {
      _gridStart = _gridStart.add(const Duration(minutes: 30));
    }
    _gridStart = _gridStart.subtract(const Duration(hours: 1));
    _gridEnd = _gridStart.add(const Duration(hours: _gridHours));
    _nowWasInWindow = true;
  }

  void _shiftTimeRange(int hours) {
    setState(() {
      _gridStart = _gridStart.add(Duration(hours: hours));
      _gridEnd = _gridStart.add(const Duration(hours: _gridHours));
      _nowWasInWindow = _nowInWindow(DateTime.now());
    });
    // The window moved: every block's position changed.
    _dataVersionNotifier.value++;
    _loadPrograms();
  }

  void _jumpToNow() {
    _initTimeRange();
    _loadPrograms();
    if (_focusedCell >= 0) {
      _focusedCell = -1;
      _focusedProgram = null;
    }
    // Window AND focus changed (the focus reset above has no setState).
    _dataVersionNotifier.value++;
    _focusVersionNotifier.value++;
    _scrollToNow();
  }

  bool _nowInWindow(DateTime now) => !now.isBefore(_gridStart) && now.isBefore(_gridEnd);

  /// 1.6.49 (d): the guide is "off now" when the now-line is not
  /// visible in the programme area — either now fell outside the 6 h
  /// window entirely (the line is unmounted, [_nowLineX] null) or the
  /// grid scrolled it out of the viewport. A controller with no
  /// clients yet has no viewport to be off — that reads as "at now",
  /// so BACK is never swallowed before first layout.
  bool get _isOffNow {
    final nowX = _nowLineX;
    if (nowX == null) return true;
    if (!_gridHorizontalController.hasClients) return false;
    final offset = _gridHorizontalController.offset;
    final viewport = _gridHorizontalController.position.viewportDimension;
    return nowX < offset || nowX > offset + viewport;
  }

  void _onNowTick() {
    if (!mounted) return;
    if (_nowWasInWindow && !_nowInWindow(DateTime.now())) _jumpToNow();
    _nowTickNotifier.value++;
  }

  void _catchUpIfStale() {
    if (_isLoading) return;
    final hiddenSince = _hiddenSince;
    _hiddenSince = null;
    final now = DateTime.now();
    if (_nowWasInWindow && !_nowInWindow(now)) {
      _jumpToNow();
    } else if (_nowInWindow(now) && hiddenSince != null && now.difference(hiddenSince) >= _realignAfterAway) {
      _scrollToNow();
    }
  }

  bool _isCurrentProgramLoad(int generation) => mounted && generation == _programLoadGeneration;

  /// Server-wide programme load. IPTV servers are SKIPPED here on
  /// purpose: their rows come from the per-channel lazy fetch
  /// ([_ensureIptvEpg]), which is what actually serves them — a
  /// server-wide IPTV fetch would be the eager whole-catalog load the
  /// 1.6.32/1.6.34 rules forbid. Plex/Jellyfin/Emby have no per-channel
  /// fetch, so they load here, plus the scheduled-recording keys for
  /// the record dot.
  Future<void> _loadPrograms() async {
    if (!mounted) return;
    // 1.6.46 L6: snapshot the loaded IPTV rows' programmes before the
    // window reset — they stay on screen while the new window's rows
    // re-fetch (served from the persisted cache when it covers the new
    // window), instead of the guide re-populating from empty.
    final keptScope = <String, List<LiveTvProgram>>{};
    for (final scopeKey in _iptvEpgLoaded) {
      final programs = _programsByChannelScope[scopeKey];
      if (programs != null && programs.isNotEmpty) keptScope[scopeKey] = programs;
    }
    _resetIptvEpgStateForWindow();
    final loadGeneration = ++_programLoadGeneration;
    final requestGridStart = _gridStart;
    final requestGridEnd = _gridEnd;
    final startEpoch = requestGridStart.millisecondsSinceEpoch ~/ 1000;
    final endEpoch = requestGridEnd.millisecondsSinceEpoch ~/ 1000;
    final from = DateTime.fromMillisecondsSinceEpoch(startEpoch * 1000, isUtc: true);
    final to = DateTime.fromMillisecondsSinceEpoch(endEpoch * 1000, isUtc: true);
    setState(() => _isLoading = true);

    try {
      final allPrograms = <LiveTvProgram>[];
      final scheduledRecordingKeys = <String>{};
      final multiServer = context.read<MultiServerProvider>();

      await forEachLiveTvServer(
        multiServer,
        resolveClient: multiServer.getClientForServer,
        isCurrent: () => _isCurrentProgramLoad(loadGeneration),
        body: (client, serverInfo) async {
          if (client.liveTv is IptvLiveTvSupport) return;
          // 1.6.45 I11: a schedule fetch with no timeout can hang the
          // whole guide load — 30 s, then the per-server onError below
          // logs it and the other servers still load. A timeout guard
          // cannot interrupt a synchronous block; this only bounds an
          // async fetch that never answers.
          final programs = await client.liveTv
              .fetchSchedule(from: from, to: to)
              .timeout(const Duration(seconds: 30));
          if (!_isCurrentProgramLoad(loadGeneration)) return;
          allPrograms.addAll(programs);
          await _addScheduledRecordingKeysForServer(
            client: client,
            serverId: ServerId(serverInfo.serverId),
            keys: scheduledRecordingKeys,
            isCurrent: () => _isCurrentProgramLoad(loadGeneration),
          );
        },
        onError: (client, serverInfo, error, stackTrace) {
          if (!_isCurrentProgramLoad(loadGeneration)) return;
          appLogger.e('Failed to load programs from server ${serverInfo.serverId}', error: error);
        },
      );

      if (!_isCurrentProgramLoad(loadGeneration)) return;
      // 1.6.57 F8: the re-index is chunked async now — and timed here
      // too (didUpdateWidget times its own call; this is the load path).
      final reindexWatch = Stopwatch()..start();
      final programsByChannelScope = await _indexProgramsByChannel(allPrograms, widget.channels);
      SlowOpLog.instance.record('guide-reindex', reindexWatch.elapsedMilliseconds);

      setState(() {
        _programs = allPrograms;
        // 1.6.46 L6: the kept IPTV rows keep showing their programmes
        // until their new-window re-fetch lands (the completion flush
        // overwrites each entry as it arrives).
        _programsByChannelScope = {...programsByChannelScope, ...keptScope};
        _scheduledRecordingKeys = scheduledRecordingKeys;
        _recordingOverrides = const {};
        _isLoading = false;
        _hasLoadedOnce = true;
        if (_focusZone == _CableBoxZone.grid && _focusedCell >= 0 && _focusedProgram != null) {
          final focused = _focusedProgram;
          if (!_programs.any((p) => identical(p, focused))) {
            _resolveFocusedProgram();
          }
        }
      });
      // Server-wide programmes landed: the rows listen to the data
      // notifier, not to this setState.
      _dataVersionNotifier.value++;
      _scrollToNow(loadGeneration: loadGeneration);
    } catch (e, stackTrace) {
      if (!_isCurrentProgramLoad(loadGeneration)) return;
      appLogger.e('Failed to load guide programs', error: e, stackTrace: stackTrace);
      if (mounted) setState(() => _isLoading = false);
    }
  }

  /// Chunked re-index (1.6.57 F8): the sync version blocked the main
  /// isolate for the whole flat programme list plus every channel's
  /// match + sort. Yields every 2000 programmes / channels so frames
  /// and timers stay live while a Trex-scale list re-indexes.
  Future<Map<String, List<LiveTvProgram>>> _indexProgramsByChannel(
    List<LiveTvProgram> programs,
    List<LiveTvChannel> channels,
  ) async {
    final programsByIdentifier = <String, List<LiveTvProgram>>{};
    var scanned = 0;
    for (final program in programs) {
      if (++scanned % 2000 == 0) await Future.delayed(Duration.zero);
      final identifier = program.channelIdentifier?.trim();
      if (identifier == null || identifier.isEmpty) continue;
      (programsByIdentifier[identifier] ??= []).add(program);
    }

    final indexed = <String, List<LiveTvProgram>>{};
    for (var i = 0; i < channels.length; i++) {
      final channel = channels[i];
      final candidates = <LiveTvProgram>{};
      candidates.addAll(programsByIdentifier[channel.key] ?? const []);
      final identifier = channel.identifier;
      if (identifier != null && identifier != channel.key) {
        candidates.addAll(programsByIdentifier[identifier] ?? const []);
      }
      final matching = candidates.where((program) => liveTvProgramMatchesChannel(program, channel)).toList()
        ..sort((a, b) => (a.beginsAt ?? 0).compareTo(b.beginsAt ?? 0));
      indexed[liveTvChannelScopeKey(channel)] = matching;
      if ((i + 1) % 2000 == 0) await Future.delayed(Duration.zero);
    }
    return indexed;
  }

  /// The programmes for a channel in the current window. REAL programmes
  /// when there are any; otherwise titled one-hour "No information"
  /// blocks (TiviMate shows the same) instead of a blank row — a row
  /// whose fetch has not landed yet shows the blocks from the first
  /// frame and fills in when it lands (1.6.49 (g)-B). Failed/refused
  /// rows keep their notice and get no placeholders. A row that
  /// already shows programmes keeps them: the transient-empty guard
  /// lives in the completion flush (keepOld), not here.
  List<LiveTvProgram> _getProgramsForChannel(LiveTvChannel channel) {
    final programs = _programsByChannelScope[liveTvChannelScopeKey(channel)] ?? const <LiveTvProgram>[];
    if (programs.isNotEmpty) return programs;
    final scopeKey = liveTvChannelScopeKey(channel);
    if (_iptvEpgFailed.contains(scopeKey) || _iptvEpgRefused.contains(scopeKey)) {
      return programs;
    }
    return _noInfoPlaceholders(channel, scopeKey);
  }

  /// One-hour "No information" blocks across the whole window, aligned
  /// to clock hours like the old guide's hour placeholders. The blocks
  /// are real programme entries (same tap target, same detail sheet)
  /// with no invented title beyond the slot; the first/last partial
  /// hours are clipped to the window edge.
  List<LiveTvProgram> _noInfoPlaceholders(LiveTvChannel channel, String scopeKey) {
    final cacheKey = '$scopeKey@$_gridStartEpoch';
    final cached = _noInfoPlaceholderCache[cacheKey];
    if (cached != null) return cached;
    final blocks = <LiveTvProgram>[];
    var hourStart = DateTime(_gridStart.year, _gridStart.month, _gridStart.day, _gridStart.hour);
    var cursor = _gridStartEpoch;
    while (cursor < _gridEndEpoch) {
      final nextHour = hourStart.add(const Duration(hours: 1)).millisecondsSinceEpoch ~/ 1000;
      final blockEnd = nextHour < _gridEndEpoch ? nextHour : _gridEndEpoch;
      blocks.add(
        LiveTvProgram(
          key: 'no-info:${channel.key}:$cursor',
          title: t.liveTv.cableBox.noInformation,
          beginsAt: cursor,
          endsAt: blockEnd,
          channelIdentifier: channel.key,
          serverId: channel.serverId,
          serverName: channel.serverName,
          isPlaceholder: true,
        ),
      );
      cursor = blockEnd;
      hourStart = hourStart.add(const Duration(hours: 1));
    }
    _noInfoPlaceholderCache[cacheKey] = blocks;
    return blocks;
  }

  /// The IPTV live-TV support for [channel]'s server, or null when the
  /// channel is not served by an IPTV connection.
  IptvLiveTvSupport? _iptvSupportFor(LiveTvChannel channel) {
    final serverId = channel.serverId;
    if (serverId == null) return null;
    final client = context.read<MultiServerProvider>().getClientForServer(ServerId(serverId));
    final liveTv = client?.liveTv;
    return liveTv is IptvLiveTvSupport ? liveTv : null;
  }

  MediaServerClient? _clientForChannel(LiveTvChannel channel) {
    final serverId = channel.serverId;
    if (serverId == null) return null;
    return context.read<MultiServerProvider>().getClientForServer(ServerId(serverId));
  }

  void _subscribeIptvEpgVersion(IptvLiveTvSupport support) {
    if (_iptvEpgVersionListeners.containsKey(support)) return;
    void listener() {
      if (!mounted) return;
      final channelKey = support.lastEpgBumpChannelKey;
      if (channelKey == null) {
        setState(() {});
        // A global EPG bump (e.g. after Assign EPG): rows re-read
        // their data through the notifier.
        _dataVersionNotifier.value++;
        // 1.6.46 L4: a global bump is the sweep's re-arm while it is
        // not spinning (e.g. after Assign EPG). The playback-stop
        // re-arm is NOT here — marking idle does not bump the version —
        // it lives in [_onPlaybackActivityChanged].
        if (_epgSweepVisible && _epgSweepPassesDone < _epgSweepMaxPasses) {
          _scheduleEpgSweep();
        }
        return;
      }
      _healIptvEpgRow(support, channelKey);
    }

    _iptvEpgVersionListeners[support] = listener;
    support.epgVersionNotifier.addListener(listener);
  }

  void _healIptvEpgRow(IptvLiveTvSupport support, String channelKey) {
    LiveTvChannel? channel;
    for (final candidate in widget.channels) {
      if (candidate.key != channelKey) continue;
      if (!identical(_iptvSupportFor(candidate), support)) continue;
      channel = candidate;
      break;
    }
    if (channel == null) return;
    final scopeKey = liveTvChannelScopeKey(channel);
    _iptvEpgLoaded.remove(scopeKey);
    _iptvEpgLoadedEmpty.remove(scopeKey);
    // 1.6.44 F4: a heal is a fresh cycle for this row — its one keep is
    // available again.
    _iptvEpgStaleKept.remove(scopeKey);
    _ensureIptvEpg(channel);
  }

  /// Start the lazy per-channel EPG fetch for [channel] when it is an
  /// IPTV channel whose guide has not been loaded (or failed) for this
  /// window. Called from the row builder, so only rows the grid actually
  /// builds — the visible ones plus cache extent — ever fetch. A fetch
  /// in flight is never duplicated.
  /// 1.6.45 I9: count fetch completions in a rolling 1 s window; log
  /// one line when more than 8 land together (the #18 pile-up
  /// hypothesis: one setState + full-list scan per completion).
  /// Counters only — no per-completion logging.
  void _noteEpgCompletionBurst() {
    final now = DateTime.now();
    _epgCompletionTimes.removeWhere((t) => now.difference(t).inSeconds >= 1);
    _epgCompletionTimes.add(now);
    if (_epgCompletionTimes.length > 8) {
      if (!_epgCompletionBurstLogged) {
        _epgCompletionBurstLogged = true;
        final windowMs = now.difference(_epgCompletionTimes.first).inMilliseconds;
        appLogger.w('EPG-CADENCE completion-burst n=${_epgCompletionTimes.length} windowMs=$windowMs');
      }
    } else {
      _epgCompletionBurstLogged = false;
    }
  }

  /// Start the EPG fetch for [channel] (unless it is already loaded,
  /// in flight, failed, or the shared in-flight budget is full).
  /// Returns true only when a fetch actually started (1.6.57 F3): the
  /// sweep counts real starts, so a budget-refused start is not
  /// counted as started.
  bool _ensureIptvEpg(LiveTvChannel channel, {bool force = false}) {
    final support = _iptvSupportFor(channel);
    if (support == null) return false;
    _subscribeIptvEpgVersion(support);
    final scopeKey = liveTvChannelScopeKey(channel);
    final serverId = channel.serverId;
    // 1.6.44 F5: a whole-guide version bump (playback stop with deferred
    // channels, feed generation move, relief-valve drop, Update now /
    // Clear guide) clears this server's per-channel state — but NOT while
    // the guide is hidden. The version map is left untouched, so the
    // bump stays pending: the next fetch once the guide is visible again
    // sees the mismatch and clears then, re-fetching from the persisted
    // cache instead of the network. Without the guard, a bump landing
    // while fullscreen is open (T3) cleared the sets behind the player
    // and BACK re-populated the rows from empty.
    if (serverId != null && _iptvEpgVersionByServer[serverId] != support.epgVersion && _epgSweepVisible) {
      _iptvEpgVersionByServer[serverId] = support.epgVersion;
      _iptvEpgLoaded.clear();
      _iptvEpgFailed.clear();
      _iptvEpgRefused.clear();
      _iptvEpgLoadedEmpty.clear();
      _iptvEpgLoadedEmptyRetried.clear();
      // 1.6.44 F8: a whole-guide bump is the T2 trigger — name it.
      appLogger.i('CableBox guide: EPG version bump (server $serverId), clearing per-channel state');
    }
    if (_iptvEpgLoaded.contains(scopeKey) || _iptvEpgInFlight.contains(scopeKey)) return false;
    if (_iptvEpgFailed.contains(scopeKey)) return false;
    // 1.6.45 F5: the shared in-flight budget (see `_epgMaxInFlight`).
    // A start refused by the budget is silent — the sweep's next
    // pass (or the next visible-row build) retries once a slot frees.
    if (_iptvEpgInFlight.length >= _epgMaxInFlight) return false;

    _iptvEpgInFlight.add(scopeKey);
    final requestStart = _gridStart;
    final requestEnd = _gridEnd;
    unawaited(
      support
          .fetchEpgForChannel(channel.key, from: requestStart, to: requestEnd, force: force)
          // 1.6.45 I11: a per-row fetch with no timeout can hang the row
          // forever — 10 s, then the catchError below marks it failed
          // and says so. A timeout guard cannot interrupt a synchronous
          // block; this only bounds an async fetch that never answers.
          .timeout(const Duration(seconds: 10))
          .then((programs) {
            if (!mounted) return;
            // 1.6.45 I4: a fetch completed — the #18 burst's unit, with
            // no note before this build.
            MainThreadWatchdog.instance.note('epg-fetch-done');
            _noteEpgCompletionBurst();
            // 1.6.45 F5: queue the outcome for the post-frame flush
            // instead of applying it here — a burst of completions
            // lands in one setState + one scan + one bump (see
            // `_flushEpgCompletions`). The window comparison is taken
            // now (arrival), so a window move before the flush cannot
            // change what this completion means.
            _epgCompletionBatcher.add(
              _EpgCompletionRecord.success(
                scopeKey: scopeKey,
                channelKey: channel.key,
                programs: programs,
                superseded: _gridStart != requestStart || _gridEnd != requestEnd,
                support: support,
                requestStart: requestStart,
                requestEnd: requestEnd,
                // 1.6.57 F10: read now (arrival) — the feed may land
                // between the fetch and the flush.
                feedConsulted: support.feedConsultedForChannel(channel.key),
              ),
            );
          })
          .catchError((Object e) async {
            if (!mounted) return;
            // 1.6.57 F5: a 10 s timeout while the feed is still loading
            // is NOT a failure — the row was waiting on the parse, not
            // on a dead panel. Leave it loading: drop it from the
            // in-flight set (so the sweep retries it) without filing a
            // failure record. The feed landing bumps the EPG version,
            // which re-arms the sweep; the sweep is the backstop.
            if (e is TimeoutException && support.hasInFlightFeedLoad) {
              appLogger.i('CableBox guide: EPG fetch for $scopeKey timed out while the feed is still loading — row stays loading');
              _iptvEpgInFlight.remove(scopeKey);
              return;
            }
            // 1.6.45 I11: a fetch that hit the 10 s timeout lands here
            // as a TimeoutException — say so, then let the existing
            // failed-marking below run (the row fails, it never hangs).
            if (e is TimeoutException) {
              appLogger.w('CableBox guide: EPG fetch timed out after 10s');
            }
            final refused =
                MediaServerHttpException.from(e).statusCode == 403 || await _isAnyIptvSupportIn403Cooldown();
            if (!mounted) return;
            // 1.6.45 F5: failures ride the same batcher as successes,
            // so a burst of mixed outcomes still applies in one
            // setState + one bump. The refused/cancellation answers
            // are computed here first (they need an async read).
            _epgCompletionBatcher.add(
              _EpgCompletionRecord.failure(
                scopeKey: scopeKey,
                channelKey: channel.key,
                error: e,
                refused: refused,
                isCancellation: MediaServerHttpException.from(e).isCancellation,
              ),
            );
          }),
    );
    return true;
  }

  /// 1.6.45 F5: apply a burst of fetch outcomes in one setState + one
  /// `_programs` scan + one data bump. Records are processed in
  /// arrival order, so the last outcome for a channel wins — exactly
  /// as the old per-completion handlers did in sequence. The
  /// `keepOld` decision (1.6.44 F4) is evaluated against the scope
  /// map and stale-kept set as earlier records in the batch updated
  /// them, so a repeated channel in one burst behaves as if its
  /// completions had landed one after another.
  ///
  /// 1.6.57 F8: the flush is async and serialized ([_epgFlushChain]):
  /// the `_programs` rebuild is chunked with yields (a 260k-list
  /// rebuild used to block the main isolate whole), and a second
  /// flush awaits the first so records still apply in arrival order.
  Future<void> _flushEpgCompletions(List<_EpgCompletionRecord> records) async {
    if (!mounted || records.isEmpty) return;
    final previous = _epgFlushChain;
    final completer = Completer<void>();
    _epgFlushChain = completer.future;
    await previous;
    try {
      if (!mounted) return;
      await _flushEpgCompletionsLocked(records);
    } finally {
      completer.complete();
    }
  }

  /// The flush body, run with the chain held (see
  /// [_flushEpgCompletions]): records apply in arrival order and no
  /// second flush interleaves.
  Future<void> _flushEpgCompletionsLocked(List<_EpgCompletionRecord> records) async {
    // 1.6.57 F11: name the flush in the watchdog line — a stall inside
    // it names this step, not the last unrelated breadcrumb.
    MainThreadWatchdog.instance.note('epg-completion-flush');
    // Accumulate the batch's scope-map and programme updates; both
    // are applied once, inside the single setState below.
    final newScope = Map<String, List<LiveTvProgram>>.of(_programsByChannelScope);
    final staleKept = Set<String>.of(_iptvEpgStaleKept);
    final changedPrograms = <String, List<LiveTvProgram>>{};
    // Per-record decisions, in arrival order (parallel to [records]).
    final decisions = <({bool keepOld, bool deferredEmpty})>[];
    for (final record in records) {
      if (record.isFailure || record.superseded) {
        decisions.add((keepOld: false, deferredEmpty: false));
        continue;
      }
      final support = record.support;
      final deferredEmpty = record.programs.isEmpty && (support?.isEpgFetchDeferredFor(record.channelKey) ?? false);
      // 1.6.44 F4: this re-fetch landed empty but the row already
      // shows programmes. A transient empty — playback-gate
      // deferral, feed mid-reload, short-EPG timeout — must not
      // flash the row to "No information": keep the old programmes
      // until the next landing proves the empty genuine. A row is
      // kept stale at most once per window (see _iptvEpgStaleKept);
      // a deferred fetch never consumes that one keep, because the
      // playback-stop bump re-fetches it. An explicit Clear guide
      // is never kept stale.
      final keepOld =
          record.programs.isEmpty &&
          (newScope[record.scopeKey]?.isNotEmpty ?? false) &&
          !(support?.isEpgCleared ?? false) &&
          (deferredEmpty || !staleKept.contains(record.scopeKey));
      decisions.add((keepOld: keepOld, deferredEmpty: deferredEmpty));
      if (keepOld) {
        // Keep the old programmes on screen: do not overwrite the
        // scope entry or the flat list. No sweep re-arm: the sweep
        // cannot do this row's work.
        if (!deferredEmpty) staleKept.add(record.scopeKey);
        continue;
      }
      // This empty is accepted as genuine — the one keep (if any)
      // is spent — or programmes landed: either way the stale-keep
      // is spent and the scope entry is replaced.
      staleKept.remove(record.scopeKey);
      newScope[record.scopeKey] = record.programs;
      changedPrograms[record.channelKey] = record.programs;
    }
    // 1.6.45 I10: the `_programs` rebuild scans the whole flat list
    // (~260k programmes at Trex scale) — once per FLUSH now, not
    // once per completion, and hoisted out of setState so the timing
    // is clean. A single `.where` pass drops the old `epg:`
    // programmes for every changed channel, then all their new
    // programmes are appended.
    // 1.6.57 F8: the rebuild is chunked with yields — the old single
    // pass blocked the main isolate for the whole 260k list.
    List<LiveTvProgram>? rebuiltPrograms;
    if (changedPrograms.isNotEmpty) {
      final scanWatch = Stopwatch()..start();
      rebuiltPrograms = <LiveTvProgram>[];
      var scanned = 0;
      for (final p in _programs) {
        if (!(changedPrograms.containsKey(p.channelIdentifier) && (p.key?.startsWith('epg:') ?? false))) {
          rebuiltPrograms.add(p);
        }
        if (++scanned % 50000 == 0) await Future.delayed(Duration.zero);
      }
      for (final programs in changedPrograms.values) {
        rebuiltPrograms.addAll(programs);
      }
      SlowOpLog.instance.record('epg-completion-scan', scanWatch.elapsedMilliseconds);
    }
    var rearmSweep = false;
    setState(() {
      for (var i = 0; i < records.length; i++) {
        final record = records[i];
        final decision = decisions[i];
        _iptvEpgInFlight.remove(record.scopeKey);
        if (record.isFailure) {
          if (record.isCancellation) continue;
          _iptvEpgFailed.add(record.scopeKey);
          if (record.refused) _iptvEpgRefused.add(record.scopeKey);
          _iptvEpgLoadedEmpty.remove(record.scopeKey);
          _iptvEpgLastError = record.error;
          continue;
        }
        if (record.superseded) continue;
        _iptvEpgLoaded.add(record.scopeKey);
        if (record.programs.isEmpty) {
          _iptvEpgLoadedEmpty.add(record.scopeKey);
          if (decision.keepOld) {
            if (!decision.deferredEmpty) _iptvEpgStaleKept.add(record.scopeKey);
            _iptvEpgLastError = null;
            continue;
          }
          _iptvEpgStaleKept.remove(record.scopeKey);
          rearmSweep |= !_iptvEpgLoadedEmptyRetried.contains(record.scopeKey) && _epgSweepPassesDone < _epgSweepMaxPasses;
        } else {
          _iptvEpgLoadedEmpty.remove(record.scopeKey);
          _iptvEpgStaleKept.remove(record.scopeKey);
        }
        _iptvEpgLastError = null;
      }
      _programsByChannelScope = newScope;
      if (rebuiltPrograms != null) _programs = rebuiltPrograms;
    });
    if (rearmSweep) _scheduleEpgSweep();
    // A row's programmes landed (or its settled-empty state): the
    // rows listen to the data notifier, not to this setState.
    _dataVersionNotifier.value++;
    // Provenance diagnostic (1.6.40): name what the fetch actually
    // returned for this channel, so a "No information" row can be
    // traced to its source in the submitted debug log. Once per
    // channel per window, at the same info level as the feed-blocked
    // lines. The programme keys name the source (epg: = short-EPG,
    // feed keys carry their prefix).
    for (final record in records) {
      if (record.isFailure || record.superseded) continue;
      final requestStart = record.requestStart;
      final requestEnd = record.requestEnd;
      if (requestStart == null || requestEnd == null) continue;
      final provenanceKey = '${record.scopeKey}@${requestStart.millisecondsSinceEpoch}';
      if (!_epgProvenanceLogged.add(provenanceKey)) continue;
      if (record.programs.isEmpty) {
        // 1.6.57 F10: say honestly whether the feed was even asked —
        // short-EPG answering outside the window while the feed was
        // never loaded is not "both empty".
        appLogger.i(
          'CableBox EPG ${record.channelKey}: no programmes in window '
          '${requestStart.toIso8601String()}–${requestEnd.toIso8601String()} '
          '${record.feedConsulted ? '(short-EPG and feed both empty)' : '(short-EPG empty; feed not yet loaded)'}',
        );
      } else {
        final keys = record.programs.map((p) => p.key ?? '?').join(', ');
        final titles = record.programs.map((p) => p.displayTitle).join(' | ');
        appLogger.i('CableBox EPG ${record.channelKey}: ${record.programs.length} programmes keys=[$keys] titles=[$titles]');
      }
    }
    unawaited(_refreshStaleGuideStamp());
  }

  /// Retry a failed channel's EPG fetch. While the 403 breaker is open a
  /// retry cannot succeed — the row is marked refused instead of firing.
  Future<void> _retryIptvEpg(LiveTvChannel channel) async {
    final scopeKey = liveTvChannelScopeKey(channel);
    if (await _isAnyIptvSupportIn403Cooldown()) {
      if (mounted) setState(() => _iptvEpgRefused.add(scopeKey));
      _dataVersionNotifier.value++;
      return;
    }
    _iptvEpgRefused.remove(scopeKey);
    _iptvEpgFailed.remove(scopeKey);
    _iptvEpgLoaded.remove(scopeKey);
    _iptvEpgLoadedEmpty.remove(scopeKey);
    _ensureIptvEpg(channel, force: true);
    if (mounted) setState(() {});
    // The notice is gone and a fresh fetch is in flight.
    _dataVersionNotifier.value++;
  }

  void _resetIptvEpgStateForWindow() {
    // 1.6.46 L6: a window slide (jump-to-now, time shift, return after
    // a long absence) no longer throws away per-channel state whose
    // persisted entries may still cover the new window. Failed/refused
    // rows and loaded-empty rows keep their memory (no re-fetch storm,
    // no re-retry); only the loaded set is dropped, so rows re-fetch
    // and the fetch's own coverage check serves from the persisted
    // cache when it covers the new window. The empty-retry budget IS
    // refreshed — one retry per window (L5). Placeholders are
    // window-shaped, so their cache goes too. The stale-kept set is
    // window-scoped by its own rule ("at most once per window"), so
    // it clears here as well.
    _iptvEpgLoaded.clear();
    _iptvEpgLoadedEmptyRetried.clear();
    _iptvEpgStaleKept.clear();
    _noInfoPlaceholderCache.clear();
    _epgProvenanceLogged.clear();
    _iptvEpgLastError = null;
    _staleGuideUpdatedAt = null;
    _staleGuideStampCheckedAt = null;
    _programsByChannelScope = const {};
    // 1.6.56: the window changed, so the rows need re-prefetching —
    // the sweep budget refreshes here (not on every tab return; see
    // [_onEpgSweepShown]).
    _epgSweepPassesDone = 0;
  }

  // --- Idle EPG sweep (bounded: 2 s idle, 16/pass, max 10) -----------

  static const _epgSweepIdleDelay = Duration(seconds: 2);
  // 1.6.46 L3: 16/pass × 10 passes (was 8 × 5 = 40 rows) — the user
  // scrolls past the prefetched zone in seconds at Trex scale.
  static const _epgSweepChannelsPerPass = 16;
  static const _epgSweepMaxPasses = 10;

  /// 1.6.45 F5: the shared in-flight budget — at most this many EPG
  /// fetches may be in flight at once. The #18 burst was 26 fetches
  /// completing together; the budget caps the burst at its own size
  /// (the sweep starts 16 per pass, so the budget is ~2 passes) and
  /// the batcher above coalesces whatever completes together. A fetch
  /// refused by the budget is not an error — the next sweep pass (or
  /// a visible-row build) picks the channel up once a slot frees.
  static const _epgMaxInFlight = 26;
  Timer? _epgSweepIdleTimer;
  int _epgSweepPassesDone = 0;

  void _scheduleEpgSweep() {
    _epgSweepIdleTimer?.cancel();
    _epgSweepIdleTimer = Timer(_epgSweepIdleDelay, _runEpgSweepPass);
  }

  /// 1.6.46 L4: the cooldown's own retry — a single long-delay re-arm
  /// for the 403 branch, not the 2 s spin. The playing/hidden branches
  /// never re-arm (the playback-stop listener and the show hook do).
  void _scheduleEpgSweepDelayed(Duration delay) {
    _epgSweepIdleTimer?.cancel();
    _epgSweepIdleTimer = Timer(delay, _runEpgSweepPass);
  }

  /// 1.6.46 L3: the sweep starts at the viewport, not at index 0 —
  /// the first visible row from the vertical scroll offset, falling
  /// back to the focused row before the grid has scrolled.
  int _sweepStartIndex(int length) {
    if (length == 0) return 0;
    var start = _focusedRow;
    if (_gridVerticalController.hasClients) {
      final offset = _gridVerticalController.offset;
      if (offset > 0) start = (offset / _rowHeight).floor();
    }
    return start.clamp(0, length - 1);
  }

  /// 1.6.46 L2: bulk-warm the first ~40 rows from the persisted cache
  /// on open — one pass over their persisted entries (async, off the
  /// row builder) instead of one fetch per row build. Rows with
  /// servable entries appear on first paint instead of trickling in;
  /// rows without one are left for the sweep / row builder (no network
  /// is spent here).
  Future<void> _warmEpgFromCache({int count = 40}) async {
    final channels = _filteredChannels;
    final limit = count.clamp(0, channels.length);
    for (var i = 0; i < limit; i++) {
      if (!mounted) return;
      final channel = channels[i];
      final support = _iptvSupportFor(channel);
      if (support == null) continue;
      final scopeKey = liveTvChannelScopeKey(channel);
      if (_iptvEpgLoaded.contains(scopeKey) || _iptvEpgInFlight.contains(scopeKey)) continue;
      final servable = await support.servableCachedEpgProgramCount(
        channel.key,
        from: _gridStart,
        to: _gridEnd,
      );
      if (!mounted) return;
      if (servable == null) continue;
      _ensureIptvEpg(channel);
    }
  }

  /// Chunked unfetched scan (1.6.57 F8): the sync version walked all
  /// filtered channels (17k at Trex scale) on the main isolate. Yields
  /// every 2000 channels; early-returns on the first unfetched row,
  /// as before.
  Future<bool> _hasUnfetchedEpgChannels() async {
    // 1.6.57 F11: the full scan is a named slow op (threshold 100 ms)
    // — an early-true return is fast by construction, so only the
    // full walk (everything already fetched) records.
    final scanWatch = Stopwatch()..start();
    final channels = _filteredChannels;
    for (var i = 0; i < channels.length; i++) {
      final channel = channels[i];
      if ((i + 1) % 2000 == 0) await Future.delayed(Duration.zero);
      if (_iptvSupportFor(channel) == null) continue;
      final scopeKey = liveTvChannelScopeKey(channel);
      if (_iptvEpgInFlight.contains(scopeKey) || _iptvEpgFailed.contains(scopeKey)) continue;
      if (_iptvEpgLoaded.contains(scopeKey)) {
        if (_iptvEpgLoadedEmpty.contains(scopeKey) && !_iptvEpgLoadedEmptyRetried.contains(scopeKey)) {
          // 1.6.44 F4: a row kept stale once, or one whose feed is
          // deferred by the playback gate, is not sweep work — its next
          // fetch comes from a version bump.
          if (_iptvEpgStaleKept.contains(scopeKey)) continue;
          final support = _iptvSupportFor(channel);
          if (support != null && support.isEpgFetchDeferredFor(channel.key)) continue;
          return true;
        }
        continue;
      }
      return true;
    }
    SlowOpLog.instance.record('epg-unfetched-scan', scanWatch.elapsedMilliseconds);
    return false;
  }

  Set<IptvLiveTvSupport> _visibleIptvSupports() {
    final seen = <IptvLiveTvSupport>{};
    for (final channel in widget.channels) {
      final support = _iptvSupportFor(channel);
      if (support != null) seen.add(support);
    }
    return seen;
  }

  Future<bool> _isAnyIptvSupportIn403Cooldown() async {
    for (final support in _visibleIptvSupports()) {
      if (await support.isIn403Cooldown) return true;
    }
    return false;
  }

  /// 1.6.56: true when any visible IPTV support's feed failed recently
  /// (inside the negative-cache TTL) with no cached guide to serve —
  /// the sweep's fail-fast gate (mirrors the support's
  /// [IptvLiveTvSupport.isFeedFailedRecentlyWithoutCachedGuide]).
  bool _isAnyFeedFailedRecently() {
    for (final support in _visibleIptvSupports()) {
      if (support.isFeedFailedRecentlyWithoutCachedGuide) return true;
    }
    return false;
  }

  /// 1.6.57 F4: true when any visible IPTV support has a feed load
  /// still in flight (download or parse) — the sweep's parse-in-flight
  /// gate (mirrors the support's
  /// [IptvLiveTvSupport.hasInFlightFeedLoad]).
  bool _isAnyFeedLoadInFlight() {
    for (final support in _visibleIptvSupports()) {
      if (support.hasInFlightFeedLoad) return true;
    }
    return false;
  }

  Future<void> _refreshStaleGuideStamp() async {
    if (_staleGuideUpdatedAt != null) return;
    final now = DateTime.now();
    if (_staleGuideStampCheckedAt != null &&
        now.difference(_staleGuideStampCheckedAt!) < const Duration(seconds: 1)) {
      return;
    }
    _staleGuideStampCheckedAt = now;
    DateTime? stalest;
    for (final support in _visibleIptvSupports()) {
      final statuses = await support.epgSourceStatuses();
      for (final status in statuses.values) {
        final lastSuccess = status.lastSuccess;
        final lastFailure = status.lastFailure;
        if (lastSuccess == null || lastFailure == null) continue;
        if (!lastFailure.isAfter(lastSuccess)) continue;
        if (stalest == null || lastSuccess.isBefore(stalest)) stalest = lastSuccess;
      }
    }
    if (!mounted) return;
    if (stalest != null) setState(() => _staleGuideUpdatedAt = stalest);
  }

  Future<void> _runEpgSweepPass() async {
    _epgSweepIdleTimer = null;
    if (!mounted) return;
    if (_epgSweepPassesDone >= _epgSweepMaxPasses) return;
    // 1.6.45 I4: the sweep pass started — #18 froze seconds after
    // sweep pass 1 with no note for it.
    MainThreadWatchdog.instance.note('epg-sweep-pass');
    // 1.6.44 F3: the guide is hidden (tab switched away, fullscreen
    // covering it, app backgrounded) — fetch nothing. No pass is spent.
    // 1.6.46 L4: do NOT re-arm the timer while hidden — the show hook
    // ([_onEpgSweepShown]) re-arms on return. The pass is logged so
    // "blocked by hidden" is distinguishable from "never ran".
    if (!_epgSweepVisible) {
      EpgCadenceLog.recordSweepPass(
        pass: _epgSweepPassesDone + 1,
        started: 0,
        skippedLoaded: 0,
        skippedFailed: 0,
        skippedInFlight: 0,
        blockedByPlayback: false,
        blockedByHidden: true,
      );
      return;
    }
    // 1.6.46 L1: the preview playing no longer blocks the sweep
    // outright. The pass runs in cache-only mode while playing: rows
    // whose EPG is servable from the persisted cache start (their
    // fetch serves from cache, no network), everything else is
    // skipped, not started. Only the network half of the sweep is
    // gated on playback — the free serves were being thrown away, and
    // the sweep is the only prefetch in the app.
    final cacheOnly = IptvPlaybackActivity.instance.isPlaying;
    if (!cacheOnly && await _isAnyIptvSupportIn403Cooldown()) {
      if (!mounted) return;
      EpgCadenceLog.recordSweepPass(
        pass: _epgSweepPassesDone + 1,
        started: 0,
        skippedLoaded: 0,
        skippedFailed: 0,
        skippedInFlight: 0,
        blockedByPlayback: false,
        blockedByRefusal: true,
      );
      _scheduleEpgSweepDelayed(const Duration(seconds: 60));
      unawaited(_refreshStaleGuideStamp());
      return;
    }
    // 1.6.56: the 403 check awaited above, and the widget can be
    // disposed while it runs (a delayed re-arm firing after the guide
    // is gone). Its mounted guard only covers the refusal branch —
    // re-check before the gate below touches context again, or the
    // disposed State throws on `context`.
    if (!mounted) return;
    // 1.6.56: the feed already failed recently — every channel's fetch
    // would burn a short-EPG call and log the same "failed recently"
    // failure (the #44 50x burst). Skip the pass and re-arm after the
    // negative-cache window instead of grinding channel by channel.
    // Visible rows still fetch on scroll (their row builder asks
    // short-EPG first, which can still answer); only the prefetch
    // sweep backs off.
    if (!cacheOnly && _isAnyFeedFailedRecently()) {
      if (!mounted) return;
      EpgCadenceLog.recordSweepPass(
        pass: _epgSweepPassesDone + 1,
        started: 0,
        skippedLoaded: 0,
        skippedFailed: 0,
        skippedInFlight: 0,
        blockedByPlayback: false,
        blockedByRefusal: false,
        blockedByFeedFailure: true,
      );
      _scheduleEpgSweepDelayed(const Duration(seconds: 60));
      return;
    }
    // 1.6.57 F4: a feed is still loading (download or parse) — rows
    // joining it would hit the 10 s timeout and fail (F5 covers the
    // timeout itself, but the sweep must not burn a pass starting rows
    // that cannot answer yet). Skip the pass, re-arm in 30 s, and log
    // the block so the cadence log names it. No pass is consumed.
    // While playing, cache-only rows serve from the persisted cache
    // and are not blocked by a feed in flight.
    if (!cacheOnly && _isAnyFeedLoadInFlight()) {
      if (!mounted) return;
      EpgCadenceLog.recordSweepPass(
        pass: _epgSweepPassesDone + 1,
        started: 0,
        skippedLoaded: 0,
        skippedFailed: 0,
        skippedInFlight: 0,
        blockedByPlayback: false,
        blockedByFeedLoading: true,
      );
      _scheduleEpgSweepDelayed(const Duration(seconds: 30));
      return;
    }
    if (!mounted) return;
    // 1.6.45 I10: time the pass's synchronous section (the scan over
    // the filtered channels + the per-row fetch starts). Threshold
    // 100 ms — a pass that approaches the ANR line must name itself.
    final sweepWatch = Stopwatch()..start();
    var started = 0;
    final startedKeys = <String>[];
    var skippedLoaded = 0;
    var skippedFailed = 0;
    var skippedInFlight = 0;
    // 1.6.46 L3: rotated order — prefetch ahead of the viewport (rows
    // around the current scroll offset), wrapping to the top only
    // after the tail, instead of from index 0 every pass.
    // 1.6.56: no rotated/partitioned copies — at Trex scale the sweep
    // built three 17k lists per pass (rotated + favourites + rest).
    // Iterate by index instead: favourites first, then the rest, in
    // rotated order, two passes over the same list.
    final channels = _filteredChannels;
    final startIndex = _sweepStartIndex(channels.length);
    // 1.6.49: favourites first — the rotated order above is partitioned
    // so favourite rows start before any non-favourite, keeping the
    // existing order inside each half. With no favourites callback the
    // order is unchanged (all fall in the second half).
    for (var favouritesFirst = 0; favouritesFirst < 2; favouritesFirst++) {
      for (var i = 0; i < channels.length; i++) {
        if (started >= _epgSweepChannelsPerPass) break;
        final channel = channels[(startIndex + i) % channels.length];
        final isFavourite = widget.isFavoriteChannel?.call(channel) ?? false;
        if ((favouritesFirst == 0) != isFavourite) continue;
        final scopeKey = liveTvChannelScopeKey(channel);
        if (_iptvEpgLoaded.contains(scopeKey)) {
          if (_iptvEpgLoadedEmpty.contains(scopeKey) && !_iptvEpgLoadedEmptyRetried.contains(scopeKey)) {
            // 1.6.44 F4: do not burn the one retry on a row kept stale
            // once (its next fetch comes from a version bump, which
            // accepts the empty), or on a row whose feed is deferred by
            // the playback gate (the retry would defer again — the
            // playback-stop bump re-fetches it).
            if (_iptvEpgStaleKept.contains(scopeKey)) {
              skippedLoaded++;
              continue;
            }
            final retrySupport = _iptvSupportFor(channel);
            if (retrySupport != null && retrySupport.isEpgFetchDeferredFor(channel.key)) {
              skippedLoaded++;
              continue;
            }
            if (cacheOnly) {
              // 1.6.46 L1: a loaded-empty retry while playing must not
              // pay a network fetch — only retry when the persisted
              // entry is now servable WITH programmes, and re-serve it
              // (force: false) instead of re-asking.
              final count = retrySupport == null
                  ? null
                  : await retrySupport.servableCachedEpgProgramCount(
                      channel.key,
                      from: _gridStart,
                      to: _gridEnd,
                    );
              if (!mounted) return;
              if (count == null || count == 0) {
                skippedLoaded++;
                continue;
              }
              _iptvEpgLoadedEmptyRetried.add(scopeKey);
              _iptvEpgLoaded.remove(scopeKey);
              _iptvEpgLoadedEmpty.remove(scopeKey);
              // 1.6.57 F3: count only a real start — a budget refusal
              // leaves the row unfetched for the next pass.
              if (_ensureIptvEpg(channel)) {
                started++;
                startedKeys.add(scopeKey);
              }
              continue;
            }
            _iptvEpgLoadedEmptyRetried.add(scopeKey);
            _iptvEpgLoaded.remove(scopeKey);
            _iptvEpgLoadedEmpty.remove(scopeKey);
            // 1.6.57 F3: count only a real start — a budget refusal
            // leaves the row unfetched for the next pass.
            if (_ensureIptvEpg(channel, force: true)) {
              started++;
              startedKeys.add(scopeKey);
            }
            continue;
          }
          skippedLoaded++;
          continue;
        }
        if (_iptvEpgInFlight.contains(scopeKey)) {
          skippedInFlight++;
          continue;
        }
        if (_iptvEpgFailed.contains(scopeKey)) {
          skippedFailed++;
          continue;
        }
        final support = _iptvSupportFor(channel);
        if (support == null) continue;
        if (cacheOnly) {
          // 1.6.46 L1: start only rows the cache can serve — a
          // non-servable row would open a network fetch while the
          // preview plays. Counted as skipped-loaded: the pass ran,
          // the row simply had nothing free to serve.
          final servable = await support.servableCachedEpgProgramCount(
            channel.key,
            from: _gridStart,
            to: _gridEnd,
          );
          if (!mounted) return;
          if (servable == null) {
            skippedLoaded++;
            continue;
          }
        }
        // 1.6.57 F3: count only a real start — a budget refusal leaves
        // the row unfetched for the next pass.
        if (_ensureIptvEpg(channel)) {
          started++;
          startedKeys.add(scopeKey);
        }
      }
      if (started >= _epgSweepChannelsPerPass) break;
    }
    sweepWatch.stop();
    SlowOpLog.instance.record('epg-sweep-pass', sweepWatch.elapsedMilliseconds, detail: 'started=$started');
    _epgSweepPassesDone++;
    EpgCadenceLog.recordSweepPass(
      pass: _epgSweepPassesDone,
      started: started,
      skippedLoaded: skippedLoaded,
      skippedFailed: skippedFailed,
      skippedInFlight: skippedInFlight,
      blockedByPlayback: false,
      cacheOnly: cacheOnly,
      startedKeys: startedKeys,
    );
    if (_epgSweepPassesDone < _epgSweepMaxPasses && await _hasUnfetchedEpgChannels()) {
      // 1.6.46 L4: while playing, a cache-only pass that started
      // nothing found nothing servable — do not spin the 2 s timer
      // on it. The playback-stop listener re-arms (see
      // [_onPlaybackActivityChanged]); a scroll re-arms too, with a
      // fresh viewport to prefetch ahead of.
      if (!cacheOnly || started > 0) _scheduleEpgSweep();
    }
    unawaited(_refreshStaleGuideStamp());
  }

  // --- Recording keys (record dot) ---------------------------------------

  Future<void> _addScheduledRecordingKeysForServer({
    required MediaServerClient client,
    required ServerId serverId,
    required Set<String> keys,
    bool Function()? isCurrent,
  }) async {
    final dvr = client.liveTvDvr;
    if (dvr == null) return;
    try {
      final grabs = await dvr.fetchScheduledRecordings();
      if (isCurrent?.call() == false) return;
      for (final grab in grabs) {
        _addRecordingKeysForGrab(grab, serverId: serverId, keys: keys);
      }
    } catch (e) {
      if (isCurrent?.call() == false) return;
      appLogger.d('Failed to load scheduled recordings for $serverId', error: e);
    }

    try {
      final rules = await dvr.fetchRecordingRules(includeGrabs: true, includeStorage: false);
      if (isCurrent?.call() == false) return;
      for (final rule in rules) {
        for (final grab in rule.grabOperations) {
          _addRecordingKeysForGrab(grab, serverId: serverId, keys: keys);
        }
      }
    } catch (e) {
      if (isCurrent?.call() == false) return;
      appLogger.d('Failed to load active recording grabs for $serverId', error: e);
    }
  }

  void _addRecordingKeysForGrab(
    MediaGrabOperation grab, {
    required ServerId serverId,
    required Set<String> keys,
  }) {
    if (!_isActiveScheduledGrab(grab)) return;
    final program = grab.program;
    if (program == null) return;
    keys.addAll(_recordingKeysForProgram(program, fallbackServerId: serverId));
  }

  bool _isActiveScheduledGrab(MediaGrabOperation grab) {
    final status = grab.status?.trim().toLowerCase();
    return status == null || status.isEmpty || status == 'scheduled' || status == 'grabbing' || status == 'recording';
  }

  bool _isRecordingScheduled(LiveTvProgram program) {
    final keys = _recordingKeysForProgram(program);
    for (final key in keys) {
      final override = _recordingOverrides[key];
      if (override != null) return override;
    }
    if (program.recordingRuleKey != null) return true;
    return keys.any(_scheduledRecordingKeys.contains);
  }

  void _handleRecordingStateChanged(LiveTvProgram program, bool isScheduled) {
    final keys = _recordingKeysForProgram(program);
    if (keys.isNotEmpty) {
      setState(() {
        _recordingOverrides = {..._recordingOverrides, for (final key in keys) key: isScheduled};
      });
      // The record dot on the affected blocks changed.
      _dataVersionNotifier.value++;
    }
    unawaited(_refreshScheduledRecordingKeys());
  }

  Future<void> _refreshScheduledRecordingKeys() async {
    final loadGeneration = _programLoadGeneration;
    final keys = <String>{};
    final multiServer = context.read<MultiServerProvider>();
    await forEachLiveTvServer(
      multiServer,
      resolveClient: multiServer.getClientForServer,
      isCurrent: () => _isCurrentProgramLoad(loadGeneration),
      body: (client, serverInfo) => _addScheduledRecordingKeysForServer(
        client: client,
        serverId: ServerId(serverInfo.serverId),
        keys: keys,
        isCurrent: () => _isCurrentProgramLoad(loadGeneration),
      ),
      onError: (client, serverInfo, error, stackTrace) {},
    );
    if (!_isCurrentProgramLoad(loadGeneration)) return;
    setState(() => _scheduledRecordingKeys = keys);
    // The record dots re-read these keys.
    _dataVersionNotifier.value++;
  }

  Set<String> _recordingKeysForProgram(LiveTvProgram program, {String? fallbackServerId}) {
    final serverId = liveTvNonEmpty(program.serverId) ?? liveTvNonEmpty(fallbackServerId);
    if (serverId == null) return const <String>{};

    final keys = <String>{};
    void addMediaId(String? value) {
      final normalized = liveTvNonEmpty(value);
      if (normalized != null) keys.add(_recordingKey(ServerId(serverId), 'media', normalized));
    }

    addMediaId(program.ratingKey);
    addMediaId(program.guid);
    addMediaId(program.key);

    final channelIdentifier = liveTvNonEmpty(program.channelIdentifier);
    final beginsAt = program.beginsAt;
    if (channelIdentifier != null && beginsAt != null) {
      keys.add(_recordingKey(ServerId(serverId), 'slot', '$channelIdentifier|$beginsAt|${program.endsAt ?? ''}'));
    }

    return keys;
  }

  String _recordingKey(ServerId serverId, String type, String value) => '$serverId\u0000$type\u0000$value';

  // --- Scroll sync --------------------------------------------------------

  void _syncChannelColumnToGrid(double pixels) {
    _pendingChannelColumnOffset = pixels;
    if (_channelColumnSyncScheduled) return;
    _channelColumnSyncScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _channelColumnSyncScheduled = false;
      if (_channelVerticalController.hasClients) {
        _channelVerticalController.jumpTo(_pendingChannelColumnOffset);
      }
    });
  }

  void _syncGridToHeader() {
    if (_syncingScroll) return;
    _syncingScroll = true;
    if (_headerHorizontalController.hasClients) {
      _headerHorizontalController.jumpTo(_gridHorizontalController.offset);
    }
    _syncingScroll = false;
  }

  void _syncHeaderToGrid() {
    if (_syncingScroll) return;
    _syncingScroll = true;
    if (_gridHorizontalController.hasClients) {
      _gridHorizontalController.jumpTo(_headerHorizontalController.offset);
    }
    _syncingScroll = false;
  }

  void _onGuideVerticalScroll() {
    _scheduleEpgSweep();
    if (_gridVerticalController.hasClients) {
      _syncChannelColumnToGrid(_gridVerticalController.offset);
    }
  }

  void _scrollToNow({int? loadGeneration}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || (loadGeneration != null && !_isCurrentProgramLoad(loadGeneration))) return;
      final now = DateTime.now();
      final minutesSinceStart = now.difference(_gridStart).inMinutes;
      final offset = (minutesSinceStart / _minutesPerSlot) * _slotWidth;
      if (_gridHorizontalController.hasClients) {
        _gridHorizontalController.jumpTo(
          (offset - MediaQuery.sizeOf(context).width / 3).clamp(0, _gridHorizontalController.position.maxScrollExtent),
        );
      }
    });
  }

  // --- Groups column -----------------------------------------------------

  /// Flat rows for the groups column: Favorites, All channels, then one
  /// collapsible server header per server, each with its own All-channels
  /// row + provider categories in provider order when expanded.
  /// Hidden categories never appear (they are not in the visible list).
  List<_GroupRow> get _groupRows {
    final rows = <_GroupRow>[
      _GroupItemRow(const CableBoxFavoritesGroup(), t.liveTv.cableBox.favorites, icon: Symbols.star_rounded),
      _GroupItemRow(const CableBoxAllChannelsGroup(), t.liveTv.cableBox.allChannels, icon: Symbols.list_rounded),
    ];
    final multiServer = context.read<MultiServerProvider>();
    final serverIds = <String>[];
    for (final channel in widget.channels) {
      final id = channel.serverId;
      if (id != null && !serverIds.contains(id)) serverIds.add(id);
    }
    for (final id in widget.categoriesByServer.keys) {
      if (!serverIds.contains(id)) serverIds.add(id);
    }
    // Default: the first server expanded ('' collapses all explicitly).
    final expandedId = _expandedServerId ?? (serverIds.isEmpty ? null : serverIds.first);
    for (final serverId in serverIds) {
      final name = multiServer.liveTvServerName(serverId);
      final expanded = expandedId == serverId;
      rows.add(_GroupServerHeaderRow(serverId, name, expanded));
      if (expanded) {
        rows.add(_GroupItemRow(CableBoxServerGroup(serverId), t.liveTv.cableBox.allChannels));
        for (final category in widget.categoriesByServer[serverId] ?? const <({String id, String name})>[]) {
          rows.add(_GroupItemRow(CableBoxCategoryGroup(serverId, category.id), category.name));
        }
      }
    }
    return rows;
  }

  int _groupRowIndexForGroup(CableBoxGroup group) {
    final rows = _groupRows;
    for (var i = 0; i < rows.length; i++) {
      final row = rows[i];
      if (row is _GroupItemRow && row.group == group) return i;
    }
    return 0;
  }

  /// The one way to open or close the groups column. Opening slides
  /// the column in over 225 ms ease-out while the guide shifts right;
  /// closing drops the column in the same frame (the controller jumps
  /// to 0, no reverse animation).
  void _setGroupsOpen(bool open) {
    if (open == _groupsOpen) return;
    _groupsOpen = open;
    if (open) {
      _groupsSlideController.forward();
      // 1.6.42: the list lays out on the next frame — scroll the
      // focused row into view then.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _ensureGroupRowVisible(_groupsFocusIndex);
      });
    } else {
      _groupsSlideController.value = 0;
      _groupsSearchFocused = false;
    }
    setState(() {});
  }

  /// Selecting a group filters the guide in memory — no re-fetch, no
  /// re-materialization — and lands focus on the first row.
  void _selectGroup(CableBoxGroup group) {
    setState(() {
      _selectedGroup = group;
      _focusZone = _CableBoxZone.grid;
      _focusedRow = 0;
      _focusedCell = -1;
      _focusedProgram = null;
      _epgSweepPassesDone = 0;
    });
    // New channels AND a focus reset: both row inputs changed.
    _dataVersionNotifier.value++;
    _focusVersionNotifier.value++;
    _setGroupsOpen(false);
    _scheduleEpgSweep();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _ensureRowVisible(0);
      _scrollToNow();
    });
  }

  // --- Focus -------------------------------------------------------------

  void _handleGuideFocusChange(bool hasFocus) {
    if (_hasFocus == hasFocus) return;
    if (!hasFocus) _resetSelectLongPressState();
    _hasFocus = hasFocus;
    // The row highlight reads _hasFocus: a focus gain/loss must reach
    // the rows even though no data changed.
    _focusVersionNotifier.value++;
    setStateIfMounted(() {});
  }

  void _resetSelectLongPressState() => _selectLongPressController.reset();

  CableBoxMenuTarget? _focusedTarget() {
    final filtered = _filteredChannels;
    if (_focusZone != _CableBoxZone.grid) return null;
    if (_focusedRow < 0 || _focusedRow >= filtered.length) return null;
    final channel = filtered[_focusedRow];
    if (_focusedCell < 0) return (channel: channel, program: null);
    final programs = _getProgramsForChannel(channel);
    if (_focusedCell >= programs.length) return (channel: channel, program: null);
    return (channel: channel, program: programs[_focusedCell]);
  }

  /// Stable identity of the focused target for the long-press
  /// controller: a hold must not fire after focus moved elsewhere.
  ({String channelScopeKey, String? programKey, int? beginsAt, int? endsAt}) _focusedIdentity() {
    final target = _focusedTarget();
    if (target == null) return (channelScopeKey: '', programKey: null, beginsAt: null, endsAt: null);
    final program = target.program;
    return (
      channelScopeKey: liveTvChannelScopeKey(target.channel),
      programKey: program?.ratingKey ?? program?.guid ?? program?.key,
      beginsAt: program?.beginsAt,
      endsAt: program?.endsAt,
    );
  }

  void _resolveFocusedProgram() {
    final filtered = _filteredChannels;
    if (_focusedRow < 0 || _focusedRow >= filtered.length) {
      _focusedProgram = null;
      return;
    }
    if (_focusedCell < 0) {
      _focusedProgram = null;
      return;
    }
    final programs = _getProgramsForChannel(filtered[_focusedRow]);
    _focusedProgram = _focusedCell < programs.length ? programs[_focusedCell] : null;
  }

  LiveTvProgram? _findCurrentProgram(int rowIndex) {
    final filtered = _filteredChannels;
    if (rowIndex < 0 || rowIndex >= filtered.length) return null;
    final programs = _getProgramsForChannel(filtered[rowIndex]);
    final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    for (final program in programs) {
      if (program.isCurrentlyAiring) return program;
    }
    for (final program in programs) {
      if ((program.beginsAt ?? 0) > now) return program;
    }
    return programs.isEmpty ? null : programs.last;
  }

  LiveTvProgram? _programNearTime(int rowIndex, int epoch) {
    final filtered = _filteredChannels;
    if (rowIndex < 0 || rowIndex >= filtered.length) return null;
    final programs = _getProgramsForChannel(filtered[rowIndex]);
    for (final program in programs) {
      final begin = program.beginsAt ?? 0;
      final end = program.endsAt ?? begin;
      if (epoch >= begin && epoch < end) return program;
    }
    for (final program in programs) {
      if ((program.beginsAt ?? 0) > epoch) return program;
    }
    return null;
  }

  int _programAnchorEpoch(LiveTvProgram program) => program.beginsAt ?? _gridStartEpoch;

  // --- Key handling ------------------------------------------------------

  KeyEventResult _handleKeyEvent(FocusNode _, KeyEvent event) {
    final key = event.logicalKey;

    if (SelectKeyUpSuppressor.consumeIfSuppressed(event)) {
      if (event is KeyUpEvent && key.isSelectKey) _resetSelectLongPressState();
      return KeyEventResult.handled;
    }

    if (key.isBackKey) {
      // 1.6.39: breadcrumb — BACK in the beta guide is the step the
      // ~19:12:53 ANR followed, so the next freeze names it.
      MainThreadWatchdog.instance.note('guide-back');
      if (BackKeyUpSuppressor.consumeIfSuppressed(event)) return KeyEventResult.handled;
      // 1.6.59 F5: hold-Back opens fullscreen for the tuned channel.
      // KeyDown arms a 500 ms timer
      // (DpadSelectLongPressController.defaultDuration — the same
      // threshold as long-OK); the timer fires only with no overlay
      // open (the overlay owns Back then). Repeats during the hold
      // are swallowed; the KeyUp that ends a fired hold is swallowed
      // too (plus the suppressor below), so a hold never also runs
      // the short-press chain. A KeyUp before the timer fires is a
      // short press — the chain below runs exactly as before.
      if (event is KeyDownEvent) {
        _longBackTimer?.cancel();
        _longBackFired = false;
        _longBackArmed = false;
        if (_overlay == _CableBoxOverlay.none) {
          _longBackArmed = true;
          _longBackTimer = Timer(DpadSelectLongPressController.defaultDuration, () {
            if (!mounted) return;
            if (!_longBackArmed || _overlay != _CableBoxOverlay.none) return;
            _longBackFired = true;
            BackKeyUpSuppressor.suppressBackUntilKeyUp();
            _fireLongPressBack();
          });
        }
      } else if (event is KeyRepeatEvent) {
        if (_longBackArmed) return KeyEventResult.handled;
      } else if (event is KeyUpEvent) {
        _longBackTimer?.cancel();
        _longBackArmed = false;
        if (_longBackFired) {
          _longBackFired = false;
          return KeyEventResult.handled;
        }
      }
      // BACK, first press: open the groups column from the grid (the
      // same column LEFT at the leftmost cell opens). Second press,
      // with the column open: move focus to the side rail — the column
      // stays open, so picking a group or pressing RIGHT gets back to
      // the grid. (1.6.38)
      if (event is KeyUpEvent) {
        // 1.6.46 B4: an open overlay closes first — one level at a
        // time: overlay → groups → rail. Before this, BACK reaching
        // the guide handler while an overlay was open opened the
        // groups column UNDER the overlay (the F4 gate below runs
        // after this branch, so it never got the chance) — invisible
        // behind the solid search background, and a second BACK then
        // navigated to the rail.
        if (_overlay != _CableBoxOverlay.none) {
          _closeOverlay();
          return KeyEventResult.handled;
        }
        // 1.6.46 M5: BACK in the preview focus zone returns to the
        // grid (row 0, where the user came from) — it does not open
        // the groups column or leave the guide.
        if (_focusZone == _CableBoxZone.preview) {
          setState(() => _focusZone = _CableBoxZone.grid);
          _focusVersionNotifier.value++;
          return KeyEventResult.handled;
        }
        // 1.6.49 (d): BACK first returns to the current time when the
        // guide is scrolled away from now — it does not back out yet.
        // The jump reuses [_jumpToNow] (the same go-to-now the
        // now-tick and long-LEFT use); a second BACK, already at now,
        // continues the chain below (groups, then rail).
        if (_isOffNow) {
          _jumpToNow();
          return KeyEventResult.handled;
        }
        if (!_groupsOpen) {
          setState(() {
            _focusZone = _CableBoxZone.groups;
            _groupsFocusIndex = _groupRowIndexForGroup(_selectedGroup);
          });
          _focusVersionNotifier.value++;
          _setGroupsOpen(true);
        } else {
          widget.onNavigateUp?.call();
        }
      }
      return KeyEventResult.handled;
    }

    // 1.6.45 F4 (S5, issue #21): overlay gate — when any overlay is
    // open, the grid must not act on a key. The overlay's own Focus
    // normally swallows the key first (`cableBoxOverlayKeyEvent`
    // returns handled even when the overlay's handler ignores it),
    // but the guide re-requests focus on overlay changes and a key
    // that reaches this handler during that race would otherwise
    // move the grid underneath the overlay — Left/Right in search
    // walking the rows, a Select activating the focused cell. BACK
    // is exempt (handled above: the overlay closes on it, or the
    // grid's BACK branch runs). Swallow, do not ignore: the key was
    // for the overlay, and ignoring it would let it fall through to
    // whatever sits below the guide.
    if (_overlay != _CableBoxOverlay.none) return KeyEventResult.handled;

    // Select (short = activate, long = context menu) on the focused target.
    final selectResult = _handleFocusedSelectKey(event);
    if (selectResult != KeyEventResult.ignored) return selectResult;

    // Context-menu key opens Guide options (TiviMate's guide menu),
    // not the channel context menu — that stays on long-OK.
    if (key.isContextMenuKey && event.isActionable) {
      _openGuideOptions();
      return KeyEventResult.handled;
    }

    // Holding Left repeats left like Right repeats right; a long hold
    // at the leftmost cell — and only there — jumps to now after
    // 500 ms. Tracked before the actionable gate: the KeyUp that ends
    // the hold must cancel the timer, and a fired hold swallows the
    // KeyUp so it cannot also move the cursor left. Repeats during a
    // jump-to-now hold are swallowed; repeats anywhere else fall
    // through and move left cell by cell. Repeats with the groups
    // column open are swallowed too, so a hold cannot fire the
    // rail navigation over and over.
    if (key.isLeftKey) {
      if (event is KeyDownEvent) {
        _longLeftTimer?.cancel();
        _longLeftFired = false;
        _longLeftArmed = false;
        if (_focusZone == _CableBoxZone.grid && _focusedCell < 0) {
          _longLeftArmed = true;
          _longLeftTimer = Timer(const Duration(milliseconds: 500), () {
            if (!mounted) return;
            _longLeftFired = true;
            _jumpToNow();
          });
        }
      } else if (event is KeyRepeatEvent) {
        if (_longLeftArmed || _focusZone == _CableBoxZone.groups) {
          return KeyEventResult.handled;
        }
      } else if (event is KeyUpEvent) {
        _longLeftTimer?.cancel();
        _longLeftArmed = false;
        if (_longLeftFired) {
          _longLeftFired = false;
          return KeyEventResult.handled;
        }
      }
    }

    if (!event.isActionable) return KeyEventResult.ignored;

    if (_focusZone == _CableBoxZone.groups) return _handleGroupsKey(key);
    if (_focusZone == _CableBoxZone.preview) return _handlePreviewKey(key);
    return _handleGridKey(key);
  }

  KeyEventResult _handleFocusedSelectKey(KeyEvent event) {
    if (!event.logicalKey.isSelectKey) return KeyEventResult.ignored;
    if (_focusZone != _CableBoxZone.grid) return KeyEventResult.ignored;
    final target = _focusedTarget();
    if (target == null) return KeyEventResult.ignored;
    final identity = _focusedIdentity();
    return _selectLongPressController.handleKeyEvent(
      event,
      isOwnerActive: () => _focusedIdentity() == identity,
      onShortPress: _activateFocused,
      onLongPress: () {
        _selectLongPressController.reset();
        _openContextMenuForFocused();
      },
    );
  }

  KeyEventResult _handleGroupsKey(LogicalKeyboardKey key) {
    final rows = _groupRows;
    if (rows.isEmpty) return KeyEventResult.ignored;
    if (key.isUpKey || key.isDownKey) {
      if (_groupsSearchFocused) {
        // 1.6.42: Up from the search button wraps to the last row;
        // Down from it returns to row 0.
        if (key.isUpKey) {
          setState(() {
            _groupsSearchFocused = false;
            _groupsFocusIndex = rows.length - 1;
          });
          _ensureGroupRowVisible(rows.length - 1);
        } else {
          setState(() {
            _groupsSearchFocused = false;
            _groupsFocusIndex = 0;
          });
          _ensureGroupRowVisible(0);
        }
        return KeyEventResult.handled;
      }
      var index = _groupsFocusIndex + (key.isUpKey ? -1 : 1);
      if (index < 0) {
        // 1.6.42: Up from row 0 focuses the search button above the
        // Groups heading instead of wrapping.
        setState(() => _groupsSearchFocused = true);
        return KeyEventResult.handled;
      }
      if (index >= rows.length) index = 0;
      setState(() => _groupsFocusIndex = index);
      // 1.6.42: every move, wraps included — the pill never leaves
      // the visible window.
      _ensureGroupRowVisible(index);
      return KeyEventResult.handled;
    }
    if (key.isRightKey) {
      // RIGHT returns to the grid, keeping the current selection.
      setState(() {
        _focusZone = _CableBoxZone.grid;
      });
      _focusVersionNotifier.value++;
      _setGroupsOpen(false);
      _guideFocusNode.requestFocus();
      return KeyEventResult.handled;
    }
    if (key.isLeftKey) {
      // LEFT again moves focus to the far-left rail.
      widget.onNavigateUp?.call();
      return KeyEventResult.handled;
    }
    if (key.isSelectKey) {
      // 1.6.42: OK on the search button opens the guide search.
      if (_groupsSearchFocused) {
        _openSearch();
        return KeyEventResult.handled;
      }
      final row = rows[_groupsFocusIndex];
      if (row is _GroupServerHeaderRow) {
        _toggleServerExpanded(row);
      } else if (row is _GroupItemRow) {
        _selectGroup(row.group);
      }
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  /// 1.6.46 M5: keys while the preview pane has D-pad focus. Left/Right
  /// cycle the card's actions, Down returns to grid row 0, Up stays
  /// put (nothing above the preview), Select activates the focused
  /// action. BACK is handled earlier (preview → grid).
  KeyEventResult _handlePreviewKey(LogicalKeyboardKey key) {
    final actions = _previewActions;
    if (actions.isEmpty) {
      // The card went away (status changed under focus) — fall back
      // to the grid instead of stranding focus in an empty zone.
      setState(() => _focusZone = _CableBoxZone.grid);
      _focusVersionNotifier.value++;
      return KeyEventResult.handled;
    }
    if (key.isLeftKey || key.isRightKey) {
      setState(() {
        _focusedPreviewAction =
            (_focusedPreviewAction + (key.isRightKey ? 1 : -1)) % actions.length;
      });
      _focusVersionNotifier.value++;
      return KeyEventResult.handled;
    }
    if (key.isDownKey) {
      setState(() => _focusZone = _CableBoxZone.grid);
      _focusVersionNotifier.value++;
      return KeyEventResult.handled;
    }
    if (key.isUpKey) {
      return KeyEventResult.handled;
    }
    if (key.isSelectKey) {
      actions[_focusedPreviewAction].onPressed();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  KeyEventResult _handleGridKey(LogicalKeyboardKey key) {
    final filtered = _filteredChannels;
    if (filtered.isEmpty) return KeyEventResult.ignored;

    if (key.isUpKey || key.isDownKey) {
      if (key.isUpKey && _focusedRow == 0 && _previewActions.isNotEmpty) {
        // 1.6.46 M5: Up from grid row 0 enters the preview focus zone
        // (the failed card's Retry / Watch fullscreen, or the stopped
        // card's resume) instead of wrapping to the bottom row. The
        // failed card's buttons were plain OutlinedButtons with no
        // focus path at all — unreachable by D-pad, so a failed tune
        // could only be retried by clicking the channel again.
        setState(() {
          _focusZone = _CableBoxZone.preview;
          _focusedPreviewAction = 0;
        });
        _focusVersionNotifier.value++;
        return KeyEventResult.handled;
      }
      _moveRow(key.isUpKey ? -1 : 1);
      return KeyEventResult.handled;
    }
    if (key.isRightKey) {
      if (_focusedCell < 0) {
        final program = _findCurrentProgram(_focusedRow);
        if (program != null) {
          final programs = _getProgramsForChannel(filtered[_focusedRow]);
          _focusedCell = programs.indexOf(program);
          _focusedProgram = program;
          _ensureProgramVisible();
          _focusVersionNotifier.value++;
        }
      } else {
        _moveToAdjacentProgram(forward: true);
      }
      return KeyEventResult.handled;
    }
    if (key.isLeftKey) {
      if (_focusedCell >= 0) {
        if (!_moveToAdjacentProgram(forward: false)) {
          _focusedCell = -1;
          _focusedProgram = null;
          _focusVersionNotifier.value++;
        }
      } else {
        // LEFT at the leftmost cell opens the groups column.
        setState(() {
          _focusZone = _CableBoxZone.groups;
          _groupsFocusIndex = _groupRowIndexForGroup(_selectedGroup);
          _groupsSearchFocused = false;
        });
        _focusVersionNotifier.value++;
        _setGroupsOpen(true);
      }
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.channelUp ||
        key == LogicalKeyboardKey.channelDown ||
        key == LogicalKeyboardKey.pageUp ||
        key == LogicalKeyboardKey.pageDown ||
        key == LogicalKeyboardKey.mediaRewind ||
        key == LogicalKeyboardKey.mediaFastForward) {
      // CH+/CH− and RW/FF page vertically without changing channel.
      final viewportRows = math.max(1, (_gridViewportHeight / _rowHeight).floor());
      final down =
          key == LogicalKeyboardKey.channelDown ||
          key == LogicalKeyboardKey.pageDown ||
          key == LogicalKeyboardKey.mediaFastForward;
      _moveRow(down ? viewportRows : -viewportRows);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.mediaPlayPause) {
      // Play/Pause tunes the selected channel if it is airing, else no-op.
      final target = _focusedTarget();
      if (target != null) {
        final program = target.program ?? _findCurrentProgram(_focusedRow);
        if (program != null && program.isCurrentlyAiring) {
          _tuneOrFullscreen(target.channel);
        }
      }
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.keyF && _focusedCell < 0) {
      if (_focusedRow >= 0 && _focusedRow < filtered.length) {
        widget.onToggleFavorite?.call(filtered[_focusedRow]);
      }
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  double get _gridViewportHeight {
    if (_gridVerticalController.hasClients) {
      return _gridVerticalController.position.viewportDimension;
    }
    return MediaQuery.sizeOf(context).height - _topBandHeight - _headerHeight;
  }

  /// Move the focused row by [delta] rows, wrapping at both ends.
  /// A focused programme keeps its time anchor on the new row; a row
  /// with nothing at that time lands on its channel cell. A pure focus
  /// move: the fields are mutated directly and the focus notifier is
  /// bumped (after the scroll jumps, so the rows read the fresh
  /// offset) instead of a `setState` — only the two affected rows
  /// rebuild (1.6.40 item 13).
  void _moveRow(int delta) {
    final filtered = _filteredChannels;
    if (filtered.isEmpty) return;
    var row = (_focusedRow + delta) % filtered.length;
    if (row < 0) row += filtered.length;
    final anchor = _focusedProgram;
    _focusedRow = row;
    if (_focusedCell >= 0) {
      final next = anchor == null ? _findCurrentProgram(row) : _programNearTime(row, _programAnchorEpoch(anchor));
      if (next != null) {
        final programs = _getProgramsForChannel(filtered[row]);
        _focusedCell = programs.indexOf(next);
        _focusedProgram = next;
      } else {
        _focusedCell = -1;
        _focusedProgram = null;
      }
    }
    _ensureRowVisible(row);
    if (_focusedCell >= 0) _ensureProgramVisible();
    _focusVersionNotifier.value++;
  }

  /// Move one programme left/right in the focused row. Returns false
  /// when there is no programme in that direction: left then lands on
  /// the channel cell; right past the last programme shifts the window
  /// +2 h and lands on the first programme of the new window.
  bool _moveToAdjacentProgram({required bool forward}) {
    final filtered = _filteredChannels;
    if (_focusedRow < 0 || _focusedRow >= filtered.length) return false;
    final programs = _getProgramsForChannel(filtered[_focusedRow]);
    final next = _focusedCell + (forward ? 1 : -1);
    if (next < 0 || next >= programs.length) {
      if (forward) {
        _shiftTimeRange(2);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          if (_focusedRow >= _filteredChannels.length) return;
          final after = _getProgramsForChannel(_filteredChannels[_focusedRow]);
          if (after.isNotEmpty) {
            _focusedCell = 0;
            _focusedProgram = after.first;
            _ensureProgramVisible();
            _focusVersionNotifier.value++;
          }
        });
        return true;
      }
      return false;
    }
    _focusedCell = next;
    _focusedProgram = programs[next];
    _ensureProgramVisible();
    _focusVersionNotifier.value++;
    return true;
  }

  void _ensureRowVisible(int row) {
    if (!_gridVerticalController.hasClients) return;
    final offset = row * _rowHeight;
    final viewport = _gridVerticalController.position.viewportDimension;
    final current = _gridVerticalController.offset;
    if (offset < current) {
      _gridVerticalController.jumpTo(offset);
    } else if (offset + _rowHeight > current + viewport) {
      _gridVerticalController.jumpTo(offset + _rowHeight - viewport);
    }
  }

  /// 1.6.42: the groups list follows focus, like the grid does — the
  /// white pill never walks off-screen. Instant jumpTo, no
  /// smooth-scroll (the pill must be visible on the same frame the
  /// focus moves, not chasing it).
  void _ensureGroupRowVisible(int index) {
    if (!_groupsScrollController.hasClients) return;
    final rowHeight = 56 * _guideSizeFactor * _hScale;
    final offset = index * rowHeight;
    final viewport = _groupsScrollController.position.viewportDimension;
    final current = _groupsScrollController.offset;
    if (offset < current) {
      _groupsScrollController.jumpTo(offset);
    } else if (offset + rowHeight > current + viewport) {
      _groupsScrollController.jumpTo(offset + rowHeight - viewport);
    }
  }

  /// Toggle a server's expanded state, then keep the focused row in
  /// view (1.6.42: collapsing shrinks the list — clamp the focus index
  /// into the new rows first, then scroll it into view post-frame,
  /// once the list has laid out at its new length).
  void _toggleServerExpanded(_GroupServerHeaderRow row) {
    setState(() {
      _expandedServerId = row.expanded ? '' : row.serverId;
    });
    final newRows = _groupRows;
    if (_groupsFocusIndex >= newRows.length) {
      setState(() => _groupsFocusIndex = newRows.length - 1);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _ensureGroupRowVisible(_groupsFocusIndex);
    });
  }

  void _ensureProgramVisible() {
    final target = _focusedTarget();
    if (target == null || target.program == null) return;
    final program = target.program!;
    final cellLeft = ((program.beginsAt ?? _gridStartEpoch) - _gridStartEpoch) * _pxPerSecond;
    final cellRight = ((program.endsAt ?? _gridEndEpoch) - _gridStartEpoch) * _pxPerSecond;
    if (!_gridHorizontalController.hasClients) return;
    final viewportWidth = MediaQuery.sizeOf(context).width - _channelColumnWidth;
    final current = _gridHorizontalController.offset;
    if (cellLeft < current) {
      _gridHorizontalController.jumpTo(math.max(0, cellLeft));
    } else if (cellRight > current + viewportWidth) {
      _gridHorizontalController.jumpTo(cellRight - viewportWidth);
    }
  }

  // --- Activation + preview ----------------------------------------------

  /// OK on the focused target: channel cell and airing programmes tune
  /// in the preview (first OK) or go fullscreen (second OK, or when the
  /// channel is already playing in the preview); future programmes open
  /// the dropdown; past programmes play catch-up where offered, else
  /// open the detail view.
  void _activateFocused() {
    final target = _focusedTarget();
    if (target == null) return;
    final channel = target.channel;
    final program = target.program;
    if (program == null) {
      _tuneOrFullscreen(channel);
      return;
    }
    final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    if (program.isCurrentlyAiring) {
      _tuneOrFullscreen(channel);
    } else if ((program.beginsAt ?? 0) > now) {
      _openDropdown(channel, program);
    } else if (program.beginsAt != null && channel.offersCatchUpForProgramStart(program.beginsAt!)) {
      unawaited(
        _tunePreview(channel, catchUpStartEpoch: program.beginsAt, catchUpProgrammeTitle: program.displayTitle),
      );
    } else {
      _openDetail(channel, program);
    }
  }

  /// First OK retunes the preview; second OK (same channel already
  /// playing) goes fullscreen; OK on an already-playing channel goes
  /// fullscreen directly.
  void _tuneOrFullscreen(LiveTvChannel channel) {
    final playing = _miniPlayer.channel;
    if (playing != null && liveTvChannelScopeKey(playing) == liveTvChannelScopeKey(channel)) {
      if (_miniPlayer.status == LiveTvMiniPlayerStatus.active) {
        unawaited(_openFullscreen());
        return;
      }
      if (_miniPlayer.status == LiveTvMiniPlayerStatus.failed) {
        // A failed preview must not trap the user: OK on it goes
        // fullscreen anyway — the full player attempts the tune with
        // its own path instead of retrying the dead preview stream.
        unawaited(_openFullscreen());
        return;
      }
    }
    unawaited(_tunePreview(channel));
  }

  Future<void> _tunePreview(
    LiveTvChannel channel, {
    int? catchUpStartEpoch,
    String? catchUpProgrammeTitle,
  }) async {
    if (!mounted) return;
    await _miniPlayer.tune(
      channel: channel,
      multiServer: context.read<MultiServerProvider>(),
      catchUpStartEpoch: catchUpStartEpoch,
      catchUpProgrammeTitle: catchUpProgrammeTitle,
    );
  }

  /// 1.6.59 F5: the hold-Back target, in priority order: (1) the
  /// mini-player's currently tuned channel; (2) only if nothing is
  /// tuned, the currently focused guide channel; (3) if neither
  /// exists, nothing opens — never a random channel. Fires through
  /// [_openFullscreen] exactly — detach-if-`canHandOff`, else the cold
  /// path — the same as OK today. When the preview has a trusted frame
  /// it attaches instantly with no retune; when the preview is black,
  /// `canHandOff` is false and it takes the cold path (a fresh open of
  /// the tuned channel — still "no guide hunting", but a new open, not
  /// an attach). `canHandOff` is NOT weakened for the shortcut. Fire
  /// Stick verification is still owed on device.
  void _fireLongPressBack() {
    final tuned = _miniPlayer.channel;
    if (tuned != null) {
      appLogger.i(
        'LiveTvMiniPlayer: long-press BACK — opening fullscreen for ${tuned.displayName} (tuned channel)',
      );
      unawaited(_openFullscreen());
      return;
    }
    final focused = _focusedTarget()?.channel;
    if (focused != null) {
      appLogger.i(
        'LiveTvMiniPlayer: long-press BACK — opening fullscreen for ${focused.displayName} (focused channel)',
      );
      unawaited(_openFullscreen(channel: focused));
      return;
    }
    appLogger.i('LiveTvMiniPlayer: long-press BACK — nothing tuned and nothing focused, doing nothing');
  }

  Future<void> _openFullscreen({LiveTvChannel? channel}) async {
    // 1.6.59 F5: an explicit channel only applies when nothing is
    // tuned (hold-Back priority 2) — the tuned channel always wins,
    // so a stale override can never detach the tuned player for
    // another channel.
    final targetChannel = _miniPlayer.channel ?? channel;
    if (targetChannel == null) return;
    // 1.6.42 handoff: a rendering preview goes to fullscreen alive —
    // same player, same session, no cold re-tune. A preview that never
    // rendered (idle / tuning / failed / audio-only) falls back to
    // today's cold path: stop, then open fresh.
    final adopted = _miniPlayer.detachForFullscreen();
    if (!mounted) {
      // Detached under a race with disposal: nobody will take the
      // player back — drop it rather than leaking it.
      if (adopted != null) unawaited(adopted.player.dispose());
      return;
    }
    if (adopted == null) {
      // Cold path: release the preview before anything else opens —
      // the test handler sees the same released state the fullscreen
      // screen would (the stop used to sit after the handler branch,
      // so the seam never ran it).
      await _miniPlayer.stopForFullscreen();
      if (!mounted) return;
    } else {
      // 1.6.60 F2/F3: the adopted player may be rendering into a
      // Texture / TextureView surface — put it back on the SurfaceView
      // before fullscreen mounts, or fullscreen's Video + rect would
      // see nothing. Same player, same stream, no re-tune.
      await _miniPlayer.prepareForFullscreen(adopted.player);
      if (!mounted) {
        unawaited(adopted.player.dispose());
        return;
      }
    }
    // 1.6.49 (g)-A: the guide slides out to the left as fullscreen
    // opens (concurrently with the push); the enter slide replays
    // when the fullscreen route pops below.
    playExitSlide();
    final handler = widget.debugFullscreenHandler;
    if (handler != null) {
      // Test seam: the handler stands in for the fullscreen screen —
      // it receives exactly what the real navigation would, then the
      // player comes straight back, as if the screen had popped.
      await handler(targetChannel, adopted);
      if (adopted != null) {
        _miniPlayer.readoptPlayer(adopted.player, adopted.session);
        // 1.6.60 F2/F3: the preview goes back on its picked surface.
        await _miniPlayer.restorePreviewSurface();
      }
      playEnterSlide();
      return;
    }
    await navigateToLiveTv(
      context,
      multiServer: context.read<MultiServerProvider>(),
      channel: targetChannel,
      channels: _filteredChannels,
      adoptedPlayer: adopted?.player,
      adoptedSession: adopted?.session,
      adoptedCatchUpStartEpoch: adopted == null ? null : _miniPlayer.catchUpStartEpoch,
      onAdoptedPlayerReturned: adopted == null
          ? null
          : (player, session) {
              if (session != null) {
                _miniPlayer.readoptPlayer(player, session);
                // 1.6.60 F2/F3: the preview goes back on its picked
                // surface (Texture re-created, TextureView re-attaches
                // when its AndroidView remounts).
                unawaited(_miniPlayer.restorePreviewSurface());
              } else {
                // No session came back (the screen never adopted it):
                // drop the player rather than leaking it.
                unawaited(player.dispose());
              }
            },
    );
    playEnterSlide();
  }

  Future<void> _resumePreview() async {
    if (!mounted) return;
    await _miniPlayer.retry(multiServer: context.read<MultiServerProvider>());
  }

  Future<void> _watchPreviewLive() async {
    if (!mounted) return;
    await _miniPlayer.watchLive(multiServer: context.read<MultiServerProvider>());
  }

  /// 1.6.59 F4 (user order, 2026-12-09): leaving the Live TV tab
  /// closes the live stream. Called from [LiveTvScreen.onTabHidden]
  /// on a tab switch — the full [LiveTvMiniPlayerController.stop]:
  /// the player is released (native dispose, core freed) and the slot
  /// hides, so no stream keeps playing in the background and no live
  /// core is left holding the native channel when the user opens
  /// Plex afterwards (#53: the stuck mini-player core is what blocked
  /// the Plex init at 11:39:33 / 11:39:36). NOT `stopForFullscreen`
  /// (that keeps a stopped card + channel for a return) — the user
  /// asked for close. A no-op when the slot is already idle.
  /// Does NOT touch the fullscreen path (leaving FOR fullscreen is a
  /// different path — fullscreen keeps the stream by design), the
  /// background grace (backgrounding the app is not leaving the tab),
  /// or return-to-tab behaviour (re-tunes normally, tap-to-tune).
  Future<void> stopMiniPlayer() async {
    if (_miniPlayer.status == LiveTvMiniPlayerStatus.idle) return;
    final channelName = _miniPlayer.channel?.displayName ?? '?';
    await _miniPlayer.stop();
    appLogger.i('LiveTvMiniPlayer: stopped on tab leave ($channelName)');
  }

  // --- Overlays ----------------------------------------------------------

  void _openDropdown(LiveTvChannel channel, LiveTvProgram program) {
    setState(() {
      _dropdownTarget = (channel: channel, program: program);
      _overlay = _CableBoxOverlay.dropdown;
    });
  }

  void _openDetail(LiveTvChannel channel, LiveTvProgram program) {
    setState(() {
      _detailTarget = (channel: channel, program: program);
      _overlay = _CableBoxOverlay.detail;
    });
  }

  void _openContextMenuForFocused() {
    final target = _focusedTarget();
    if (target == null) return;
    // 1.6.45: the long-OK channel menu opened — the first step of the
    // Assign EPG path (#23 froze after opening Assign from this menu).
    MainThreadWatchdog.instance.note('channel-menu-open');
    setState(() {
      _menuTarget = target;
      _menuChannelOptionsPage = false;
      _overlay = _CableBoxOverlay.contextMenu;
    });
  }

  void _openGuideOptions() {
    setState(() => _overlay = _CableBoxOverlay.guideOptions);
  }

  void _openSearch() {
    // 1.6.45 I4: the search overlay opened — the #21 freeze happened
    // minutes after search use, with no note for it.
    MainThreadWatchdog.instance.note('search-open');
    setState(() => _overlay = _CableBoxOverlay.search);
  }

  void _closeOverlay() {
    setState(() {
      _overlay = _CableBoxOverlay.none;
      _dropdownTarget = null;
      _detailTarget = null;
      _menuTarget = null;
      _menuChannelOptionsPage = false;
    });
    _guideFocusNode.requestFocus();
  }

  /// Dismisses whatever overlay is open (dropdown, detail, context
  /// menu, guide options, or search). Called when the Live TV tab is
  /// hidden: the MainScreen IndexedStack keeps this subtree mounted,
  /// so without this an open overlay would survive the tab switch
  /// and sit over the guide on return. No-op when nothing is open.
  void dismissOverlay() {
    if (_overlay != _CableBoxOverlay.none) _closeOverlay();
  }

  // --- Touch -------------------------------------------------------------

  void _onChannelCellTap(LiveTvChannel channel, int row) {
    setState(() {
      _focusedRow = row;
      _focusedCell = -1;
      _focusedProgram = null;
      _focusZone = _CableBoxZone.grid;
    });
    _focusVersionNotifier.value++;
    _guideFocusNode.requestFocus();
    _tuneOrFullscreen(channel);
  }

  void _onChannelCellLongPress(LiveTvChannel channel, int row) {
    setState(() {
      _focusedRow = row;
      _focusedCell = -1;
      _focusedProgram = null;
      _focusZone = _CableBoxZone.grid;
    });
    _focusVersionNotifier.value++;
    _openContextMenuForFocused();
  }

  void _onProgramCellTap(LiveTvChannel channel, LiveTvProgram program, int row, int cell) {
    setState(() {
      _focusedRow = row;
      _focusedCell = cell;
      _focusedProgram = program;
      _focusZone = _CableBoxZone.grid;
    });
    _focusVersionNotifier.value++;
    _guideFocusNode.requestFocus();
    _activateFocused();
  }

  void _onProgramCellLongPress(LiveTvChannel channel, LiveTvProgram program, int row, int cell) {
    setState(() {
      _focusedRow = row;
      _focusedCell = cell;
      _focusedProgram = program;
      _focusZone = _CableBoxZone.grid;
    });
    _focusVersionNotifier.value++;
    _openContextMenuForFocused();
  }

  // --- Build ---------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredChannels;
    return Focus(
      autofocus: true,
      focusNode: _guideFocusNode,
      onFocusChange: _handleGuideFocusChange,
      onKeyEvent: _handleKeyEvent,
      // No opaque background on this root: the preview's native video
      // plane shows through transparent Flutter pixels only (same rule
      // as the phone mini-player — a black root would cover the video).
      // Every section below paints its own #131619, so only the
      // preview rect itself is transparent while a channel plays.
      // 1.6.49 (g)-A: the whole guide slides as one unit (enter from
      // the right, exit to the left) around the groups column's own
      // 225 ms slide — Transform only, no layout.
      child: AnimatedBuilder(
        animation: _slideController,
        builder: (context, child) {
          final dx = _slideTween.evaluate(_slideController).dx * MediaQuery.sizeOf(context).width;
          return Transform.translate(offset: Offset(dx, 0), child: child);
        },
        child: Stack(
        children: [
          // The whole guide shifts right as the groups column slides
          // in (TiviMate behaviour — the column never covers a static
          // grid). Transform only, no layout.
          AnimatedBuilder(
            animation: _groupsSlide,
            builder: (context, child) {
              return Transform.translate(offset: Offset(_groupsWidth * _groupsSlide.value, 0), child: child);
            },
            child: Column(
              children: [
                _buildTopBand(),
                _buildHeaderRow(),
                _buildStatusStrip(),
                Expanded(child: _buildGridArea(filtered)),
              ],
            ),
          ),
          if (_groupsOpen) _buildGroupsColumn(),
          // Tap-outside barrier for the dropdown / detail / context
          // menu: a tap anywhere off the panel closes the overlay.
          // (The search overlay covers the screen itself, so it needs
          // none.) The barrier sits behind the panel in the Stack.
          if (_overlay == _CableBoxOverlay.dropdown && _dropdownTarget != null)
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onTap: _closeOverlay,
                child: const SizedBox.expand(),
              ),
            ),
          if (_overlay == _CableBoxOverlay.dropdown && _dropdownTarget != null)
            Positioned(
              left: _dropdownLeft,
              top: _dropdownTop,
              child: CableBoxProgramDropdown(
                target: _dropdownTarget!,
                dvrApplies: _dropdownTarget!.program == null
                    ? false
                    : _dvrApplies(_dropdownTarget!.channel, _dropdownTarget!.program!),
                onWatchFromStart: _dropdownTarget!.program != null &&
                        _canWatchFromStart(_dropdownTarget!.channel, _dropdownTarget!.program!)
                    ? _onDropdownWatchFromStart
                    : null,
                onRecord: _onDropdownRecord,
                onDescription: () {
                  final target = _dropdownTarget!;
                  _closeOverlay();
                  _openDetail(target.channel, target.program!);
                },
                onClose: _closeOverlay,
              ),
            ),
          if (_overlay == _CableBoxOverlay.detail && _detailTarget != null)
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onTap: _closeOverlay,
                child: const SizedBox.expand(),
              ),
            ),
          if (_overlay == _CableBoxOverlay.detail && _detailTarget != null)
            Center(
              child: CableBoxProgramDetail(
                target: _detailTarget!,
                groupLabel: _selectedGroupLabel,
                dvrApplies: _detailTarget!.program == null
                    ? false
                    : _dvrApplies(_detailTarget!.channel, _detailTarget!.program!),
                isRecordingScheduled: _isRecordingScheduled(_detailTarget!.program!),
                onWatch: _onDetailWatch,
                onWatchFromStart: _onDetailWatchFromStart,
                onRecord: _onDetailRecord,
                onClose: _closeOverlay,
              ),
            ),
          if (_overlay == _CableBoxOverlay.contextMenu && _menuTarget != null)
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onTap: _closeOverlay,
                child: const SizedBox.expand(),
              ),
            ),
          if (_overlay == _CableBoxOverlay.contextMenu && _menuTarget != null)
            Positioned(
              right: 16,
              top: 16,
              bottom: 16,
              child: SizedBox(
                width: 512 * _wScale,
                child: CableBoxContextMenu(
                  target: _menuTarget!,
                  selectedGroup: _selectedGroup,
                  isFavorite: widget.isFavoriteChannel?.call(_menuTarget!.channel) ?? false,
                  channelCategory: widget.channelCategory,
                  onToggleFavorite: widget.onToggleFavorite,
                  onHideChannel: widget.onHideChannel,
                  onToggleCategory: widget.onToggleCategory,
                  dvrApplies: _menuTarget!.program == null
                      ? false
                      : _dvrApplies(_menuTarget!.channel, _menuTarget!.program!),
                  canHide:
                      widget.onHideChannel != null && _iptvSupportFor(_menuTarget!.channel) != null,
                  canAssignEpg: _iptvSupportFor(_menuTarget!.channel) != null,
                  onRecord: _onMenuRecord,
                  onWatchFromStart: _menuTarget!.program != null &&
                          _canWatchFromStart(_menuTarget!.channel, _menuTarget!.program!)
                      ? _onMenuWatchFromStart
                      : null,
                  onDescription: _onMenuDescription,
                  channelOptionsPage: _menuChannelOptionsPage,
                  onChannelOptionsPage: (page) => setState(() => _menuChannelOptionsPage = page),
                  onSearch: () {
                    _closeOverlay();
                    _openSearch();
                  },
                  onShowEpgDetails: (channel) {
                    _closeOverlay();
                    _showEpgDetailsForMenu(channel);
                  },
                  onAssignEpg: (channel) {
                    _closeOverlay();
                    _assignEpgForMenu(channel);
                  },
                  onManageVisibility: () {
                    _closeOverlay();
                    _manageVisibilityForMenu();
                  },
                  onOpenRecordings: () {
                    _closeOverlay();
                    _openRecordingsFullScreen();
                  },
                  onOpenExternalPlayer: (channel) {
                    _closeOverlay();
                    _openExternalPlayerForMenu(channel);
                  },
                  canOpenExternalPlayer: _iptvSupportFor(_menuTarget!.channel) != null,
                  onOpenChannelPrograms: () {
                    final target = _menuTarget!;
                    _closeOverlay();
                    _openChannelPrograms(target.channel, target.program);
                  },
                  onOpenSettings: () {
                    _closeOverlay();
                    _openSettingsForMenu();
                  },
                  onClose: _closeOverlay,
                ),
              ),
            ),
          if (_overlay == _CableBoxOverlay.guideOptions)
            Positioned(
              right: 16,
              top: 16,
              bottom: 16,
              child: SizedBox(
                width: 512 * _wScale,
                child: CableBoxGuideOptions(
                  onManageGroups: () {
                    _closeOverlay();
                    _manageVisibilityForMenu();
                  },
                  onClose: _closeOverlay,
                ),
              ),
            ),
          if (_overlay == _CableBoxOverlay.search)
            CableBoxSearchOverlay(
              channels: widget.channels,
              programsByChannelScope: _programsByChannelScope,
              isFavoriteChannel: widget.isFavoriteChannel,
              onChannelSelected: _jumpToChannelFromSearch,
              onProgramSelected: _jumpToProgramFromSearch,
              onClose: _closeOverlay,
            ),
        ],
      ),
      ),
    );
  }

  String get _selectedGroupLabel {
    for (final row in _groupRows) {
      if (row is _GroupItemRow && row.group == _selectedGroup) return row.label;
    }
    return t.liveTv.cableBox.allChannels;
  }

  // --- Top band: preview + info pane -------------------------------------

  Widget _buildTopBand() {
    return SizedBox(
      height: _topBandHeight,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 32 * _wScale, vertical: 24 * _hScale),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(width: _previewWidth, child: _buildPreviewPane()),
            SizedBox(width: 16 * _wScale),
            Expanded(child: _buildInfoPane()),
          ],
        ),
      ),
    );
  }

  Widget _buildPreviewPane() {
    return ListenableBuilder(
      listenable: _miniPlayer,
      builder: (context, _) {
        final status = _miniPlayer.status;
        final player = _miniPlayer.player;
        // 1.6.42 (sizing gap 1): mount the video surface whenever a
        // player exists — the rect is sent during tuning, so the 500 ms
        // rect wait in tune() can succeed instead of timing out on a
        // surface that only mounts after the tune. The container stays
        // black until the first frame actually lands (never transparent
        // on a frameless tune — that void is the gap), and carries the
        // 1 px edge only while not yet playing. The inner builder
        // listens to hasFirstFrame directly: the reveal does not notify
        // the controller, so the outer builder alone would never
        // repaint the cover away.
        return ListenableBuilder(
          listenable: _miniPlayer.hasFirstFrame,
          builder: (context, _) {
            final hasFrame = _miniPlayer.hasFirstFrame.value;
            return Container(
              decoration: BoxDecoration(
                color: hasFrame ? Colors.transparent : Colors.black,
                border: hasFrame ? null : Border.all(color: const Color(0xFF2A2E33)),
              ),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (player != null)
                    widget.debugVideoBuilder != null
                        ? widget.debugVideoBuilder!(context, player)
                        // 1.6.46 M4: the guide's preview Video never
                        // passed onVideoRectSent, so the controller's
                        // 500 ms rect wait always timed out and the
                        // open attached to a surface that resized
                        // underneath it. The sibling LiveTvMiniPlayer
                        // widget passes this; the guide must too.
                        // 1.6.60 F1: the video widget is engine-aware
                        // (Texture / TextureView / fvp / SurfaceView)
                        // — the controller picks the widget for the
                        // picked engine.
                        : _miniPlayer.buildPreviewVideo(context, player),
                  if (status == LiveTvMiniPlayerStatus.tuning)
                    const Center(child: CircularProgressIndicator(color: _accent)),
                  if (status == LiveTvMiniPlayerStatus.failed) _buildPreviewFailedCard(),
                  if (status == LiveTvMiniPlayerStatus.stopped) _buildPreviewStoppedCard(),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildPreviewFailedCard() {
    final channel = _miniPlayer.channel;
    final isMissingRecording = _miniPlayer.failureKind == LiveTvMiniPlayerFailureKind.missingRecording;
    final isLineBusy = _miniPlayer.failureKind == LiveTvMiniPlayerFailureKind.lineBusy;
    final httpStatus = _miniPlayer.lastHttpStatus;
    final message = isMissingRecording
        ? (channel == null
              ? t.liveTv.failedToStartChannel
              : _miniPlayer.catchUpProgrammeTitle != null
                  ? t.iptv.miniPlayerMissingRecording(
                      programme: _miniPlayer.catchUpProgrammeTitle!,
                      channel: channel.displayName,
                    )
                  : t.iptv.miniPlayerMissingRecordingNoProgramme(channel: channel.displayName))
        : isLineBusy
            ? t.iptv.miniPlayerLineBusy
            : t.liveTv.failedToStartChannel;
    // 1.6.46 M5: the buttons render from _previewActions (the same list
    // the preview-zone keys act on) and repaint on focus moves — the
    // outer builders listen to the mini-player, not the focus version.
    final actions = _previewActions;
    return ListenableBuilder(
      listenable: _focusVersionNotifier,
      builder: (context, _) {
        return Container(
          color: Colors.black,
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(message, style: const TextStyle(color: Colors.white, fontSize: 15)),
              if (httpStatus != null) ...[
                const SizedBox(height: 4),
                Text(
                  t.liveTv.cableBox.failedHttpStatus(status: httpStatus),
                  style: const TextStyle(color: Color(0xFF9AA0A6), fontSize: 14),
                ),
              ],
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (var i = 0; i < actions.length; i++)
                    _PreviewPaneButton(
                      label: actions[i].label,
                      onPressed: actions[i].onPressed,
                      focused:
                          _focusZone == _CableBoxZone.preview && _focusedPreviewAction == i,
                    ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildPreviewStoppedCard() {
    return Container(
      color: Colors.black,
      child: Center(
        // 1.6.46 M5: the stopped card's resume is the preview zone's
        // single action — it gets the same accent ring as the failed
        // card's buttons when focused.
        child: ListenableBuilder(
          listenable: _focusVersionNotifier,
          builder: (context, _) {
            final focused =
                _focusZone == _CableBoxZone.preview && _focusedPreviewAction == 0;
            return Container(
              decoration: focused
                  ? BoxDecoration(
                      border: Border.all(color: _accent, width: 2),
                      borderRadius: BorderRadius.circular(8),
                    )
                  : null,
              child: IconButton(
                key: const Key('cable-box-preview-resume'),
                tooltip: t.common.play,
                iconSize: 48,
                color: Colors.white,
                icon: const Icon(Symbols.play_arrow_rounded),
                onPressed: () => unawaited(_resumePreview()),
              ),
            );
          },
        ),
      ),
    );
  }

  /// The info pane follows focus through the notifiers (1.6.40 item
  /// 13): it reads `_focusedProgram`, which the focus moves mutate
  /// directly before bumping the focus notifier.
  Widget _buildInfoPane() {
    return ListenableBuilder(
      listenable: _rowRebuildListenable,
      builder: (context, _) => _buildInfoPaneContent(),
    );
  }

  Widget _buildInfoPaneContent() {
    final target = _focusedTarget();
    final channel = target?.channel;
    final program = target?.program ?? (channel != null ? _findCurrentProgram(_focusedRow) : null);
    final isFavorite = channel != null && (widget.isFavoriteChannel?.call(channel) ?? false);
    return Container(
      color: _background,
      padding: EdgeInsets.symmetric(horizontal: 16 * _wScale, vertical: 8 * _hScale),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (program != null) ...[
                  Text(
                    program.displayTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: Colors.white, fontSize: 34 * _guideSizeFactor * _hScale, fontWeight: FontWeight.w600),
                  ),
                  SizedBox(height: 4 * _hScale),
                  Row(
                    children: [
                      Text(
                        _formatTimeRange(program),
                        style: TextStyle(color: _headerText, fontSize: 15 * _hScale),
                      ),
                      if (program.isCurrentlyAiring) ...[
                        SizedBox(width: 8 * _wScale),
                        _dashProgressPill(program),
                        SizedBox(width: 8 * _wScale),
                        Text(
                          t.liveTv.cableBox.minutesRemaining(minutes: _minutesRemaining(program)),
                          style: TextStyle(color: Colors.white, fontSize: 15 * _hScale),
                        ),
                      ],
                    ],
                  ),
                  SizedBox(height: 6 * _hScale),
                  Text(
                    program.summary ?? '',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    // 1.6.52 (b): 28 px, the same size as the guide text
                    // (the info title is 34) — the old 15 px description
                    // was unreadable from the couch.
                    style: TextStyle(
                      color: const Color(0xFFD7DADD),
                      fontSize: 28 * _guideSizeFactor * _hScale,
                    ),
                  ),
                ] else if (channel != null) ...[
                  Text(
                    channel.displayName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: Colors.white, fontSize: 34 * _guideSizeFactor * _hScale, fontWeight: FontWeight.w600),
                  ),
                  SizedBox(height: 6 * _hScale),
                  Text(
                    t.liveTv.noInformationAvailable,
                    style: TextStyle(color: _mutedText, fontSize: 15 * _hScale),
                  ),
                ] else ...[
                  Text(
                    t.liveTv.noChannels,
                    style: TextStyle(color: _mutedText, fontSize: 15 * _hScale),
                  ),
                ],
              ],
            ),
          ),
          SizedBox(width: 12 * _wScale),
          // Star top-right, with the group label directly below it.
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              InkWell(
                onTap: channel == null ? null : () => widget.onToggleFavorite?.call(channel),
                borderRadius: BorderRadius.circular(20),
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: AppIcon(
                    isFavorite ? Symbols.star_rounded : Symbols.star_outline_rounded,
                    size: 22,
                    color: isFavorite ? _accent : Colors.white,
                  ),
                ),
              ),
              SizedBox(height: 2 * _hScale),
              SizedBox(
                width: 200 * _wScale,
                child: Text(
                  _selectedGroupLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.right,
                  style: TextStyle(color: _mutedText, fontSize: 14 * _hScale),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// "02:30 — 03:45 PM" — 12-hour clock, start without meridiem.
  String _formatTimeRange(LiveTvProgram program) {
    final start = program.startTime;
    final end = program.endTime;
    if (start == null || end == null) return '';
    return '${DateFormat('hh:mm').format(start)} — ${DateFormat('hh:mm a').format(end)}';
  }

  int _minutesRemaining(LiveTvProgram program) {
    final endsAt = program.endsAt;
    if (endsAt == null) return 0;
    final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    return math.max(0, ((endsAt - now) / 60).ceil());
  }

  /// TiviMate-style progress dash: a short track whose blue fill is the
  /// elapsed fraction of the airing programme. The remaining minutes
  /// sit next to it in the time row.
  Widget _dashProgressPill(LiveTvProgram program) {
    final start = program.startTime;
    final end = program.endTime;
    var fraction = 0.0;
    if (start != null && end != null) {
      final total = end.difference(start).inMilliseconds;
      final elapsed = DateTime.now().difference(start).inMilliseconds;
      fraction = total > 0 ? (elapsed / total).clamp(0.0, 1.0) : 0.0;
    }
    return Container(
      key: const Key('cable-box-dash-pill'),
      width: 56 * _wScale,
      height: 6 * _hScale,
      decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.25), borderRadius: BorderRadius.circular(3)),
      child: Align(
        alignment: Alignment.centerLeft,
        child: FractionallySizedBox(
          widthFactor: fraction,
          child: Container(
            decoration: BoxDecoration(color: _accent, borderRadius: BorderRadius.circular(3)),
          ),
        ),
      ),
    );
  }

  // --- Header row: date + clock + timeline --------------------------------

  Widget _buildHeaderRow() {
    return Container(
      color: _background,
      height: _headerHeight,
      child: Row(
        children: [
          SizedBox(
            width: _channelColumnWidth,
            child: ValueListenableBuilder<int>(
              valueListenable: _nowTickNotifier,
              builder: (context, _, _) {
                final now = DateTime.now();
                return Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16 * _wScale),
                  child: Text(
                    '${DateFormat('EEEE, MMMM d').format(now)}  •  ${DateFormat('h:mm a').format(now)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: _headerText, fontSize: 28 * _guideSizeFactor * _hScale, fontWeight: FontWeight.w600),
                  ),
                );
              },
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              controller: _headerHorizontalController,
              scrollDirection: Axis.horizontal,
              physics: const NeverScrollableScrollPhysics(),
              child: SizedBox(
                width: _gridContentWidth,
                child: Stack(
                  children: [
                    Row(
                      children: [
                        for (var i = 0; i < _gridHours * 2; i++)
                          SizedBox(
                            width: _slotWidth,
                            child: Padding(
                              padding: EdgeInsets.only(left: 4 * _wScale, top: 12 * _hScale),
                              child: Text(
                                DateFormat('h:mm a').format(_gridStart.add(Duration(minutes: _minutesPerSlot * i))),
                                style: TextStyle(color: _headerText, fontSize: 28 * _guideSizeFactor * _hScale),
                              ),
                            ),
                          ),
                      ],
                    ),
                    ValueListenableBuilder<int>(
                      valueListenable: _nowTickNotifier,
                      builder: (context, _, _) {
                        final x = _nowLineX;
                        if (x == null) return const SizedBox.shrink();
                        return Positioned(
                          left: x - 4,
                          top: 0,
                          child: Container(
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(color: _headerText, shape: BoxShape.circle),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// The now-line's x inside the programme area, or null when now is
  /// outside the current window.
  double? get _nowLineX {
    final now = DateTime.now();
    if (!_nowInWindow(now)) return null;
    return now.difference(_gridStart).inSeconds * _pxPerSecond;
  }

  // --- Status strip (refusal / stale only) ---------------------------------

  Widget _buildStatusStrip() {
    final refused =
        _iptvEpgRefused.isNotEmpty ||
        (_iptvEpgLastError != null && classifyEpgFeedError(_iptvEpgLastError!) == IptvEpgFeedOutcomeKind.denied);
    if (refused) {
      return _statusStripRow(
        icon: Symbols.block_rounded,
        text: t.iptv.epgGuideDenied,
        onTap: () => Navigator.of(
          context,
        ).push(MaterialPageRoute(builder: (_) => const IptvRefusalsScreen())),
      );
    }
    if (_staleGuideUpdatedAt != null) {
      return _statusStripRow(
        icon: Symbols.schedule_rounded,
        text: t.liveTv.staleFeedBanner,
        onTap: () => widget.onManualRefresh?.call(),
      );
    }
    return const SizedBox.shrink();
  }

  Widget _statusStripRow({required IconData icon, required String text, required VoidCallback onTap}) {
    return Material(
      color: _panel,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 16 * _wScale, vertical: 8 * _hScale),
          child: Row(
            children: [
              AppIcon(icon, size: 18, color: _accent),
              SizedBox(width: 8 * _wScale),
              Expanded(
                child: Text(
                  text,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: Colors.white, fontSize: 14 * _hScale, fontWeight: FontWeight.w500),
                ),
              ),
              AppIcon(Symbols.chevron_right_rounded, size: 18, color: Colors.white),
            ],
          ),
        ),
      ),
    );
  }

  // --- Dropdown / detail actions -------------------------------------------

  bool _dvrApplies(LiveTvChannel channel, LiveTvProgram program) {
    final client = _clientForChannel(channel);
    final guid = program.guid;
    return client?.liveTvDvr != null && guid != null && guid.isNotEmpty;
  }

  Future<void> _onDropdownRecord() async {
    final target = _dropdownTarget;
    if (target == null || target.program == null) return;
    final client = _clientForChannel(target.channel);
    if (client == null) return;
    final program = target.program!;
    _closeOverlay();
    final outcome = await recordProgram(context, client, program);
    if (outcome == RecordOutcome.scheduled) {
      _handleRecordingStateChanged(program, true);
    }
  }

  void _onDetailWatch() {
    final target = _detailTarget;
    if (target == null) return;
    _closeOverlay();
    _tuneOrFullscreen(target.channel);
  }

  void _onDetailWatchFromStart() {
    final target = _detailTarget;
    if (target == null || target.program?.beginsAt == null) return;
    final channel = target.channel;
    final program = target.program!;
    _closeOverlay();
    unawaited(
      _tunePreview(channel, catchUpStartEpoch: program.beginsAt, catchUpProgrammeTitle: program.displayTitle),
    );
  }

  /// Watch from start applies when the programme has started and the
  /// channel offers catch-up from its start — the same rule as the
  /// detail popup. A future programme has nothing to catch up on yet.
  bool _canWatchFromStart(LiveTvChannel channel, LiveTvProgram program) {
    final beginsAt = program.beginsAt;
    if (beginsAt == null) return false;
    final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    if (beginsAt > now) return false;
    return channel.offersCatchUpForProgramStart(beginsAt);
  }

  void _onDropdownWatchFromStart() {
    final target = _dropdownTarget;
    if (target == null || target.program?.beginsAt == null) return;
    final channel = target.channel;
    final program = target.program!;
    _closeOverlay();
    unawaited(
      _tunePreview(channel, catchUpStartEpoch: program.beginsAt, catchUpProgrammeTitle: program.displayTitle),
    );
  }

  void _onMenuWatchFromStart() {
    final target = _menuTarget;
    if (target == null || target.program?.beginsAt == null) return;
    final channel = target.channel;
    final program = target.program!;
    _closeOverlay();
    unawaited(
      _tunePreview(channel, catchUpStartEpoch: program.beginsAt, catchUpProgrammeTitle: program.displayTitle),
    );
  }

  Future<void> _onDetailRecord() async {
    final target = _detailTarget;
    if (target == null || target.program == null) return;
    final client = _clientForChannel(target.channel);
    if (client == null) return;
    final program = target.program!;
    final outcome = await recordProgram(context, client, program);
    if (outcome == RecordOutcome.scheduled) {
      _handleRecordingStateChanged(program, true);
      if (mounted) _closeOverlay();
    }
  }

  /// Context-menu Record / Program description, mirroring the dropdown
  /// versions but for the menu target.
  Future<void> _onMenuRecord() async {
    final target = _menuTarget;
    if (target == null || target.program == null) return;
    final client = _clientForChannel(target.channel);
    if (client == null) return;
    final program = target.program!;
    _closeOverlay();
    final outcome = await recordProgram(context, client, program);
    if (outcome == RecordOutcome.scheduled) {
      _handleRecordingStateChanged(program, true);
    }
  }

  void _onMenuDescription() {
    final target = _menuTarget;
    if (target == null || target.program == null) return;
    _closeOverlay();
    _openDetail(target.channel, target.program!);
  }

  /// The status strip's height when visible, else 0: 8 px vertical
  /// padding on each side + the 18 px icon. The dropdown anchor sits
  /// below it, so it has to be accounted for here.
  double get _statusStripHeight {
    final refused =
        _iptvEpgRefused.isNotEmpty ||
        (_iptvEpgLastError != null && classifyEpgFeedError(_iptvEpgLastError!) == IptvEpgFeedOutcomeKind.denied);
    if (!refused && _staleGuideUpdatedAt == null) return 0;
    return 16 * _hScale + 18;
  }

  /// The dropdown's left edge: the focused programme cell's left edge
  /// inside the programme area, clamped inside the viewport.
  double get _dropdownLeft {
    final target = _dropdownTarget;
    final beginsAt = target?.program?.beginsAt;
    if (beginsAt == null) return 16 * _wScale;
    final cellLeft = (beginsAt - _gridStartEpoch) * _pxPerSecond;
    final hOffset = _gridHorizontalController.hasClients ? _gridHorizontalController.offset : 0;
    final left = _channelColumnWidth + cellLeft - hOffset;
    final width = CableBoxProgramDropdown.widthAt1920 * _wScale;
    final viewportWidth = MediaQuery.sizeOf(context).width;
    final maxLeft = math.max(16 * _wScale, viewportWidth - width - 16 * _wScale);
    return left.clamp(16 * _wScale, maxLeft);
  }

  /// The dropdown's top edge: just under the focused row, pulled up
  /// when it would overflow the bottom of the screen.
  double get _dropdownTop {
    final target = _dropdownTarget;
    final showRecord =
        target?.program != null && _dvrApplies(target!.channel, target.program!);
    final showWatchFromStart =
        target?.program != null && _canWatchFromStart(target!.channel, target.program!);
    final height = CableBoxProgramDropdown.estimatedHeight(
      showRecord: showRecord,
      showWatchFromStart: showWatchFromStart,
      hScale: _hScale,
    );
    final vOffset = _gridVerticalController.hasClients ? _gridVerticalController.offset : 0;
    final cellTop =
        _topBandHeight + _headerHeight + _statusStripHeight + _focusedRow * _rowHeight - vOffset;
    final top = cellTop + _rowHeight;
    final viewportHeight = MediaQuery.sizeOf(context).height;
    final maxTop = math.max(0.0, viewportHeight - height - 16 * _hScale);
    return top.clamp(0.0, maxTop);
  }

  // --- Context-menu actions -------------------------------------------------

  Future<void> _showEpgDetailsForMenu(LiveTvChannel channel) async {
    final support = _iptvSupportFor(channel);
    if (support == null) return;
    await showEpgChannelDetailSheet(context, support: support, channel: channel);
  }

  Future<void> _assignEpgForMenu(LiveTvChannel channel) async {
    final support = _iptvSupportFor(channel);
    if (support == null) return;
    // 1.6.45 I4: Assign EPG opened from the menu — #23 froze here,
    // twice, with no note for it. The candidate build that follows
    // runs two whole-list sorts on the UI thread (see the freeze
    // paper §5 S1); the `assign-loaded` note in the Assign screen
    // proves whether it ever returned.
    MainThreadWatchdog.instance.note('assign-open');
    await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) =>
            IptvEpgAssignScreen(support: support, channelKey: channel.key, channelName: channel.title ?? channel.key),
      ),
    );
  }

  /// Open the channel in an external player. IPTV only: the URL is a
  /// static direct-play URL. Plex/Jellyfin sessions must stay alive
  /// for their transcode URLs, and the external player has no
  /// session-keeping path — so those channels never get the row.
  /// Note: the raw panel URL bypasses the tunnel proxy, so on a WiFi
  /// that blocks the panel it will refuse the same way the preview
  /// does; the row is still the user's choice (e.g. on mobile data).
  Future<void> _openExternalPlayerForMenu(LiveTvChannel channel) async {
    final support = _iptvSupportFor(channel);
    if (support == null) return;
    final session = await support.startPlayback(channel.key);
    if (session == null) return;
    try {
      final url = await session.streamUrlAt();
      if (url == null || url.isEmpty) return;
      if (!mounted) return;
      await ExternalPlayerService.launch(context: context, videoUrl: url);
    } finally {
      await session.discard();
    }
  }

  /// 1.6.49 (g)-E: push the channel programme-list view for [channel],
  /// focused on [initialProgram] (the menu's programme, if any).
  void _openChannelPrograms(LiveTvChannel channel, LiveTvProgram? initialProgram) {
    if (!mounted) return;
    unawaited(
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => CableBoxChannelProgramsScreen(
            channel: channel,
            initialProgram: initialProgram,
            loadPrograms: (from, to) => _loadChannelPrograms(channel, from, to),
            onActivateProgram: (program) => _activateChannelProgram(channel, program),
          ),
        ),
      ),
    );
  }

  /// Programmes for one channel over [from]..[to]: the IPTV per-channel
  /// EPG fetch when the channel is IPTV, otherwise the server schedule
  /// filtered to the channel.
  Future<List<LiveTvProgram>> _loadChannelPrograms(LiveTvChannel channel, DateTime from, DateTime to) async {
    final support = _iptvSupportFor(channel);
    if (support != null) {
      return support.fetchEpgForChannel(channel.key, from: from, to: to);
    }
    final client = _clientForChannel(channel);
    if (client == null) return const [];
    final programs = await client.liveTv.fetchSchedule(from: from, to: to).timeout(const Duration(seconds: 30));
    final matching = programs.where((p) => liveTvProgramMatchesChannel(p, channel)).toList()
      ..sort((a, b) => (a.beginsAt ?? 0).compareTo(b.beginsAt ?? 0));
    return matching;
  }

  /// ENTER on a programme in the channel-list view: the guide's
  /// activation — airing tunes live, a started programme with catch-up
  /// tunes from its start. Future programmes have no action here (the
  /// detail card already shows them); the view pops first so the tune
  /// lands on the visible preview.
  void _activateChannelProgram(LiveTvChannel channel, LiveTvProgram program) {
    final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    if (program.isCurrentlyAiring) {
      Navigator.of(context).maybePop();
      _tuneOrFullscreen(channel);
      return;
    }
    final beginsAt = program.beginsAt;
    if (beginsAt != null && beginsAt <= now && channel.offersCatchUpForProgramStart(beginsAt)) {
      Navigator.of(context).maybePop();
      unawaited(
        _tunePreview(channel, catchUpStartEpoch: beginsAt, catchUpProgrammeTitle: program.displayTitle),
      );
    }
  }

  Future<void> _openSettingsForMenu() async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SettingsScreen()));
  }

  Future<void> _manageVisibilityForMenu() async {
    // The categories screen is per-connection: the selected group's
    // server first, else the first IPTV connection behind the guide.
    String? serverId;
    final group = _selectedGroup;
    if (group is CableBoxServerGroup) {
      serverId = group.serverId;
    } else if (group is CableBoxCategoryGroup) {
      serverId = group.serverId;
    }
    MediaServerClient? client;
    if (serverId != null) {
      client = context.read<MultiServerProvider>().getClientForServer(ServerId(serverId));
    }
    client ??= _firstIptvClient();
    if (client is! IptvClient) return;
    // Capture into a final: the promotion above does not survive into
    // the route builder closure.
    final iptvClient = client;
    await Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => IptvCategoriesScreen(connection: iptvClient.connection)));
  }

  IptvClient? _firstIptvClient() {
    final multiServer = context.read<MultiServerProvider>();
    for (final channel in widget.channels) {
      final serverId = channel.serverId;
      if (serverId == null) continue;
      final client = multiServer.getClientForServer(ServerId(serverId));
      if (client is IptvClient) return client;
    }
    return null;
  }

  void _openRecordingsFullScreen() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => RecordingsTab(
          key: const ValueKey('cable_box_recordings'),
          onNavigateUp: () {},
          onBack: () => Navigator.of(context).pop(),
        ),
      ),
    );
  }

  void _jumpToChannelFromSearch(LiveTvChannel channel) {
    // The search runs over the full lineup; drop the group filter so
    // the target row exists to land on (same rule as the usual guide
    // search), then focus its channel cell.
    final index = _filteredChannels.indexWhere((c) => liveTvChannelScopeKey(c) == liveTvChannelScopeKey(channel));
    if (index < 0) {
      setState(() {
        _selectedGroup = const CableBoxAllChannelsGroup();
        _focusedRow = 0;
        _focusedCell = -1;
        _focusedProgram = null;
      });
      _dataVersionNotifier.value++;
      _focusVersionNotifier.value++;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final after = _filteredChannels.indexWhere(
          (c) => liveTvChannelScopeKey(c) == liveTvChannelScopeKey(channel),
        );
        if (after >= 0) {
          setState(() {
            _focusedRow = after;
            _focusedCell = -1;
            _focusedProgram = null;
          });
          _focusVersionNotifier.value++;
          _ensureRowVisible(after);
        }
      });
      return;
    }
    setState(() {
      _focusedRow = index;
      _focusedCell = -1;
      _focusedProgram = null;
    });
    _focusVersionNotifier.value++;
    _ensureRowVisible(index);
  }

  void _jumpToProgramFromSearch(LiveTvChannel channel, LiveTvProgram program) {
    _jumpToChannelFromSearch(channel);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final programs = _getProgramsForChannel(channel);
      final index = programs.indexWhere((p) => p.beginsAt == program.beginsAt);
      if (index < 0) return;
      setState(() {
        _focusedCell = index;
        _focusedProgram = programs[index];
      });
      _focusVersionNotifier.value++;
      _ensureProgramVisible();
    });
  }

  // --- Grid area (empty states + skeleton) ---------------------------------

  Widget _buildGridArea(List<LiveTvChannel> filtered) {
    if (widget.isLoading && !_hasLoadedOnce) {
      return _buildSkeletonGrid();
    }
    if (widget.error != null) {
      return Container(
        color: _background,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                widget.error!,
                style: TextStyle(color: Colors.white, fontSize: 16 * _hScale),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 16 * _hScale),
              FilledButton(onPressed: widget.onRetryLoad, child: Text(t.common.retry)),
            ],
          ),
        ),
      );
    }
    if (widget.channels.isEmpty) {
      return _buildEmptyMessage(t.liveTv.noChannels);
    }
    if (widget.allChannelsHidden) {
      return Container(
        color: _background,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                t.liveTv.cableBox.allChannelsHidden,
                style: TextStyle(color: Colors.white, fontSize: 16 * _hScale),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 16 * _hScale),
              FilledButton(
                onPressed: _manageVisibilityForMenu,
                child: Text(t.liveTv.cableBox.manageVisibility),
              ),
            ],
          ),
        ),
      );
    }
    if (filtered.isEmpty) {
      return _buildEmptyMessage(
        _selectedGroup is CableBoxFavoritesGroup
            ? t.liveTv.cableBox.noFavoriteChannels
            : t.liveTv.cableBox.noChannelsInGroup,
      );
    }
    return _buildGrid(filtered);
  }

  Widget _buildEmptyMessage(String message) {
    return Container(
      color: _background,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            message,
            style: TextStyle(color: Colors.white, fontSize: 16 * _hScale),
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }

  /// First load: grey skeleton rows, never a blocking spinner.
  Widget _buildSkeletonGrid() {
    return Container(
      color: _background,
      child: ListView.builder(
        physics: const NeverScrollableScrollPhysics(),
        itemExtent: _rowHeight,
        itemCount: 8,
        itemBuilder: (context, i) => Padding(
          padding: EdgeInsets.symmetric(vertical: 4 * _hScale, horizontal: 16 * _wScale),
          child: Row(
            children: [
              Container(
                width: _channelColumnWidth * 0.5,
                height: _rowHeight * 0.5,
                decoration: BoxDecoration(color: _cell, borderRadius: BorderRadius.circular(8)),
              ),
              SizedBox(width: 16 * _wScale),
              Expanded(
                child: Container(
                  height: _rowHeight * 0.6,
                  decoration: BoxDecoration(color: _cell, borderRadius: BorderRadius.circular(8)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // --- Grid ------------------------------------------------------------------

  Widget _buildGrid(List<LiveTvChannel> filtered) {
    // The 30 s tick rebuilds the visible rows too, so "past" dimming and
    // the current-programme highlight stay true as programmes end — the
    // rebuild only ever touches the rows on screen.
    return ValueListenableBuilder<int>(
      valueListenable: _nowTickNotifier,
      builder: (context, _, _) => Container(
        color: _background,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Channel column — synced vertically with the grid, never
            // scrollable on its own.
            SizedBox(
              width: _channelColumnWidth,
              child: ListView.builder(
                controller: _channelVerticalController,
                physics: const NeverScrollableScrollPhysics(),
                itemExtent: _rowHeight,
                itemCount: filtered.length,
                itemBuilder: (context, i) => _buildChannelCell(filtered[i], i),
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                controller: _gridHorizontalController,
                scrollDirection: Axis.horizontal,
                child: SizedBox(
                  width: _gridContentWidth,
                  child: Stack(
                    children: [
                      CustomScrollView(
                        controller: _gridVerticalController,
                        slivers: [
                          SliverList(
                            delegate: SliverChildBuilderDelegate(
                              (context, i) => _buildProgramRow(filtered[i], i),
                              childCount: filtered.length,
                            ),
                          ),
                        ],
                      ),
                      ValueListenableBuilder<int>(
                        valueListenable: _nowTickNotifier,
                        builder: (context, _, _) {
                          final x = _nowLineX;
                          if (x == null) return const SizedBox.shrink();
                          return Positioned(
                            left: x,
                            top: 0,
                            bottom: 0,
                            child: Container(width: 2, color: const Color(0xFF384C5C)),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// A channel cell, listening to the focus/data/tick notifiers instead
  /// of rebuilding on every `setState` (1.6.40 item 13) — same memo
  /// rule as the programme rows.
  Widget _buildChannelCell(LiveTvChannel channel, int row) {
    return ListenableBuilder(
      listenable: _rowRebuildListenable,
      builder: (context, _) => _channelCellMemoized(channel, row),
    );
  }

  Widget _channelCellMemoized(LiveTvChannel channel, int row) {
    final scopeKey = liveTvChannelScopeKey(channel);
    final isFocused =
        _focusZone == _CableBoxZone.grid && _hasFocus && _focusedRow == row && _focusedCell == -1;
    final isFavorite = widget.isFavoriteChannel?.call(channel) ?? false;
    final key = (scopeKey, isFocused, isFavorite, _rowHeight);
    final cached = _channelCellMemo[row];
    if (cached != null && cached.$1 == key) return cached.$2;
    final built = _buildChannelCellContent(channel, row, isFocused, isFavorite);
    _channelCellMemo[row] = (key, built);
    return built;
  }

  Widget _buildChannelCellContent(LiveTvChannel channel, int row, bool isFocused, bool isFavorite) {
    final client = _clientForChannel(channel);
    return SizedBox(
      height: _rowHeight,
      child: Padding(
        padding: EdgeInsets.only(right: 8 * _wScale, bottom: 4 * _hScale, top: 4 * _hScale),
        child: Material(
          color: isFocused ? Colors.white : _cell,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          child: InkWell(
            borderRadius: BorderRadius.circular(8),
            canRequestFocus: false,
            onTap: () => _onChannelCellTap(channel, row),
            onLongPress: () => _onChannelCellLongPress(channel, row),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 10 * _wScale),
              child: Row(
                children: [
                  SizedBox(
                    width: 44 * _wScale,
                    child: Text(
                      '${row + 1}',
                      style: TextStyle(
                        color: isFocused ? Colors.black : Colors.white,
                        // 1.6.49 F6: 24 px (paper: no source gives
                        // TiviMate's number size; 24 is the
                        // conservative step, confirm on device). The
                        // 44 px number slot fits 2 digits at 24 px.
                        fontSize: 24 * _guideSizeFactor * _hScale,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  _buildLogoTile(channel, client, isFocused),
                  SizedBox(width: 10 * _wScale),
                  Expanded(
                    child: Text(
                      channel.displayName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: isFocused ? Colors.black : Colors.white, fontSize: 28 * _guideSizeFactor * _hScale),
                    ),
                  ),
                  if (isFavorite)
                    AppIcon(Symbols.star_rounded, size: 16, color: isFocused ? Colors.black : _accent),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Logo tile, 84×56 at the reference size. Falls back to the channel's
  /// initials when there is no logo.
  Widget _buildLogoTile(LiveTvChannel channel, MediaServerClient? client, bool isFocused) {
    final width = 84 * _guideSizeFactor * _wScale;
    final height = 56 * _guideSizeFactor * _hScale;
    final child = channel.thumb != null && client != null
        ? OptimizedMediaImage.thumb(
            client: client,
            imagePath: channel.thumb,
            width: width,
            height: height,
            fit: BoxFit.contain,
          )
        : Center(
            child: Text(
              _channelInitials(channel),
              style: TextStyle(
                color: isFocused ? Colors.black : _mutedText,
                fontSize: 14 * _hScale,
                fontWeight: FontWeight.w700,
              ),
            ),
          );
    return SizedBox(
      width: width,
      height: height,
      child: Container(
        decoration: BoxDecoration(
          color: isFocused ? Colors.white : _panel,
          borderRadius: BorderRadius.circular(6),
        ),
        child: child,
      ),
    );
  }

  String _channelInitials(LiveTvChannel channel) {
    final name = channel.displayName.trim();
    if (name.isEmpty) return '?';
    final letters = name.replaceAll(RegExp(r'[^A-Za-z0-9]'), '');
    if (letters.isEmpty) return name.characters.first;
    return letters.substring(0, math.min(2, letters.length)).toUpperCase();
  }

  /// A programme row, listening to the focus/data/tick notifiers instead
  /// of rebuilding on every `setState` (1.6.40 item 13). The builder
  /// re-runs on a bump, but the memo key decides whether the subtree
  /// really rebuilds — a focus move repaints only the rows whose key
  /// changed.
  Widget _buildProgramRow(LiveTvChannel channel, int row) {
    return ListenableBuilder(
      listenable: _rowRebuildListenable,
      builder: (context, _) => _programRowMemoized(channel, row),
    );
  }

  Widget _programRowMemoized(LiveTvChannel channel, int row) {
    // Lazy per-visible-row EPG fetch (same rule as the usual guide).
    _ensureIptvEpg(channel);
    final programs = _getProgramsForChannel(channel);
    // 1.6.52 (d/F8): the first programme row landing — first-paint →
    // first-row time, in the submitted log.
    if (programs.isNotEmpty && !_guideFirstRowNoted) {
      _guideFirstRowNoted = true;
      final now = DateTime.now();
      final fromOpen = _guideOpenStartedAt == null ? null : now.difference(_guideOpenStartedAt!).inMilliseconds;
      final fromPaint = _guideFirstPaintAt == null ? null : now.difference(_guideFirstPaintAt!).inMilliseconds;
      MainThreadWatchdog.instance.note('guide-first-row');
      appLogger.i(
        'CableBoxGuide: first row after ${fromOpen ?? '?'}ms from open (${fromPaint ?? '?'}ms from first paint)',
      );
    }
    final scopeKey = liveTvChannelScopeKey(channel);
    final isRefused = _iptvEpgRefused.contains(scopeKey);
    final isFailed = _iptvEpgFailed.contains(scopeKey);
    // Visible horizontal window ± one slot, so blocks scroll into view
    // already built.
    final hOffset = _gridHorizontalController.hasClients ? _gridHorizontalController.offset : 0;
    final viewportWidth = MediaQuery.sizeOf(context).width - _channelColumnWidth;
    final visibleStart = _gridStartEpoch + ((hOffset - _slotWidth) / _pxPerSecond).floor();
    final visibleEnd = _gridStartEpoch + ((hOffset + viewportWidth + _slotWidth) / _pxPerSecond).ceil();
    final focusOnRow = _focusZone == _CableBoxZone.grid && _hasFocus && _focusedRow == row;
    final focusedCell = focusOnRow ? _focusedCell : -1;
    // Past/current fingerprint: the 30 s tick must still re-dim blocks
    // whose programmes end — and only those rows rebuild.
    final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    final fingerprint = StringBuffer();
    for (final program in programs) {
      final pEnd = program.endsAt ?? _gridEndEpoch;
      final pStart = program.beginsAt ?? _gridStartEpoch;
      if (pEnd > visibleStart && pStart < visibleEnd) {
        fingerprint.write(pEnd <= now ? 'p' : (program.isCurrentlyAiring ? 'c' : 'f'));
      }
    }
    final key = (
      programs: programs,
      programsLength: programs.length,
      focusOnRow: focusOnRow,
      focusedCell: focusedCell,
      refused: isRefused,
      failed: isFailed,
      rowHeight: _rowHeight,
      visibleStart: visibleStart,
      visibleEnd: visibleEnd,
      pastFingerprint: fingerprint.toString(),
      scopeKey: scopeKey,
      // 1.6.52 (c): the second line depends on the episode-line
      // switch — a toggle must rebuild the rows, not serve the memo.
      showEpisodeLine: _showEpisodeLine,
    );
    final cached = _programRowMemo[row];
    if (cached != null && cached.$1 == key) return cached.$2;
    final built = _buildProgramRowContent(channel, row, programs, isRefused, isFailed, visibleStart, visibleEnd);
    _programRowMemo[row] = (key, built);
    return built;
  }

  Widget _buildProgramRowContent(
    LiveTvChannel channel,
    int row,
    List<LiveTvProgram> programs,
    bool isRefused,
    bool isFailed,
    int visibleStart,
    int visibleEnd,
  ) {
    return SizedBox(
      height: _rowHeight,
      child: Stack(
        children: [
          for (var i = 0; i < programs.length; i++)
            if ((programs[i].endsAt ?? _gridEndEpoch) > visibleStart &&
                (programs[i].beginsAt ?? _gridStartEpoch) < visibleEnd)
              _buildProgramBlock(channel, programs[i], row, i),
          if (isRefused)
            _buildRowNotice(t.liveTv.cableBox.panelRefused, onAssignEpg: () => _assignEpgForMenu(channel))
          else if (isFailed && programs.isEmpty)
            _buildRowNotice(
              t.liveTv.guideLoadFailed,
              onTap: () => _retryIptvEpg(channel),
              onAssignEpg: () => _assignEpgForMenu(channel),
            ),
        ],
      ),
    );
  }

  Widget _buildRowNotice(String text, {VoidCallback? onTap, VoidCallback? onAssignEpg}) {
    final label = Align(
      alignment: Alignment.centerLeft,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 12 * _wScale),
        child: Text(
          text,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(color: _mutedText, fontSize: 14 * _hScale),
        ),
      ),
    );
    final tappable = onTap == null ? label : GestureDetector(onTap: onTap, child: label);
    if (onAssignEpg == null) return tappable;
    return Row(
      children: [
        Expanded(child: tappable),
        GestureDetector(
          onTap: onAssignEpg,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 12 * _wScale),
            child: Text(
              t.liveTv.cableBox.assignEpg,
              maxLines: 1,
              style: TextStyle(color: _accent, fontSize: 14 * _hScale, fontWeight: FontWeight.w600),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildProgramBlock(LiveTvChannel channel, LiveTvProgram program, int row, int cell) {
    final start = program.beginsAt ?? _gridStartEpoch;
    final end = program.endsAt ?? _gridEndEpoch;
    final left = math.max(0, start - _gridStartEpoch) * _pxPerSecond;
    final right = (end - _gridStartEpoch) * _pxPerSecond;
    final width = math.max(8.0, right - left - 4 * _wScale);
    final isFocused = _focusZone == _CableBoxZone.grid && _hasFocus && _focusedRow == row && _focusedCell == cell;
    final isPast = end <= DateTime.now().millisecondsSinceEpoch ~/ 1000;
    final showText = width > 60 * _wScale;
    return Positioned(
      left: left,
      top: 4 * _hScale,
      width: width,
      height: _rowHeight - 8 * _hScale,
      child: GestureDetector(
        onTap: () => _onProgramCellTap(channel, program, row, cell),
        onLongPress: () => _onProgramCellLongPress(channel, program, row, cell),
        child: Container(
          decoration: BoxDecoration(
            color: isFocused ? Colors.white : (isPast ? _cellPast : _cell),
            borderRadius: BorderRadius.circular(8),
          ),
          padding: EdgeInsets.symmetric(horizontal: 10 * _wScale, vertical: 6 * _hScale),
          child: showText
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        // Record dot, only for scheduled recordings.
                        if (_isRecordingScheduled(program))
                          Container(
                            width: 8,
                            height: 8,
                            margin: EdgeInsets.only(right: 6 * _wScale),
                            decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle),
                          ),
                        Expanded(
                          child: Text(
                            program.displayTitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: isFocused ? Colors.black : Colors.white,
                              fontSize: 28 * _guideSizeFactor * _hScale,
                              // 1.6.42: the line height is pinned, not the
                              // font's natural one — at 28/15 px the two
                              // lines must fit the 76 px row's 56 px
                              // content box in every font (the test font
                              // runs taller than Roboto and overflowed).
                              // 1.6.49 F3: 28 px title (×1.15 ≈ 32) +
                              // 15 px summary (≈ 17) ≈ 49 px, fits the
                              // 56 px box; it did NOT fit the old 44 px
                              // box, which is why the title was 20 px.
                              height: 1.15,
                              // 1.6.49 (g)-F: the now-airing title has
                              // the same weight as every other programme
                              // (w400) — TiviMate marks "now" only with
                              // the now-line, not a semibold title.
                              fontWeight: FontWeight.w400,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (width > 140 * _wScale) _buildProgramCellSecondLine(program, isFocused),
                  ],
                )
              : null,
        ),
      ),
    );
  }

  /// 1.6.52 (c): the programme cell's second line. The description is
  /// gone — no second line by default. When the setting is on, the line
  /// is the episode name/number ([LiveTvProgram.episodeLine]); a
  /// programme with no episode name/number shows no second line.
  /// Returns a zero-size widget (not null) so the Column keeps its
  /// shape — callers gate on width, not on this.
  Widget _buildProgramCellSecondLine(LiveTvProgram program, bool isFocused) {
    if (!_showEpisodeLine) return const SizedBox.shrink();
    final episodeLine = program.episodeLine;
    if (episodeLine == null || episodeLine.isEmpty) return const SizedBox.shrink();
    return Text(
      episodeLine,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        color: isFocused ? Colors.black54 : _mutedText,
        fontSize: 15 * _guideSizeFactor * _hScale,
        // 1.6.42: pinned line height, see the title above — the two
        // lines must fit the row.
        height: 1.15,
      ),
    );
  }

  // --- Groups column ---------------------------------------------------------

  Widget _buildGroupsColumn() {
    final rows = _groupRows;
    return Positioned(
      left: 0,
      top: 0,
      bottom: 0,
      width: _groupsWidth,
      child: AnimatedBuilder(
        animation: _groupsSlide,
        builder: (context, child) {
          return Transform.translate(offset: Offset(-_groupsWidth * (1 - _groupsSlide.value), 0), child: child);
        },
        child: Container(
          decoration: BoxDecoration(
            color: _background,
            border: Border(right: BorderSide(color: _panel, width: 1)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildGroupsSearchButton(),
              Padding(
                padding: EdgeInsets.fromLTRB(16 * _wScale, 20 * _hScale, 16 * _wScale, 8 * _hScale),
                child: Text(
                  t.liveTv.cableBox.groups,
                  style: TextStyle(color: Colors.white, fontSize: 20 * _hScale, fontWeight: FontWeight.w700),
                ),
              ),
              Expanded(
                child: ListView.builder(
                  controller: _groupsScrollController,
                  itemExtent: 56 * _guideSizeFactor * _hScale,
                  itemCount: rows.length,
                  itemBuilder: (context, i) {
                    final row = rows[i];
                    final isFocused =
                        _focusZone == _CableBoxZone.groups && !_groupsSearchFocused && _groupsFocusIndex == i;
                    if (row is _GroupServerHeaderRow) {
                      return _buildGroupHeaderRow(row, isFocused);
                    }
                    final item = row as _GroupItemRow;
                    return _buildGroupItemRow(item, isFocused, item.group == _selectedGroup);
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// 1.6.42: "Search channels" at the very top of the groups column,
  /// above the Groups heading — a fixed button, not a scrolling row,
  /// styled like the group rows (white pill when focused). D-pad: Up
  /// from row 0 focuses it, Up from it wraps to the last row, Down
  /// from it returns to row 0, OK opens the guide search.
  Widget _buildGroupsSearchButton() {
    final isFocused = _focusZone == _CableBoxZone.groups && _groupsSearchFocused;
    return InkWell(
      onTap: _openSearch,
      child: Container(
        height: 56 * _guideSizeFactor * _hScale,
        color: isFocused ? Colors.white : Colors.transparent,
        padding: EdgeInsets.symmetric(horizontal: 16 * _wScale),
        child: Row(
          children: [
            AppIcon(
              Symbols.search_rounded,
              size: 18,
              color: isFocused ? Colors.black : Colors.white,
            ),
            SizedBox(width: 10 * _wScale),
            Expanded(
              child: Text(
                t.liveTv.cableBox.searchChannels,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: isFocused ? Colors.black : Colors.white,
                  fontSize: 16 * _hScale,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGroupHeaderRow(_GroupServerHeaderRow row, bool isFocused) {
    return InkWell(
      onTap: () => _toggleServerExpanded(row),
      child: Container(
        color: isFocused ? Colors.white : Colors.transparent,
        padding: EdgeInsets.symmetric(horizontal: 16 * _wScale),
        child: Row(
          children: [
            Expanded(
              child: Text(
                row.serverName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: isFocused ? Colors.black : Colors.white,
                  fontSize: 16 * _hScale,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            AppIcon(
              row.expanded ? Symbols.keyboard_arrow_up_rounded : Symbols.keyboard_arrow_down_rounded,
              size: 20,
              color: isFocused ? Colors.black : _mutedText,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGroupItemRow(_GroupItemRow item, bool isFocused, bool isSelected) {
    final isServerScoped = item.group is CableBoxServerGroup || item.group is CableBoxCategoryGroup;
    return InkWell(
      onTap: () => _selectGroup(item.group),
      child: Container(
        color: isFocused
            ? Colors.white
            : isSelected
                ? _panel
                : Colors.transparent,
        padding: EdgeInsets.only(left: (isServerScoped ? 40 : 16) * _wScale, right: 16 * _wScale),
        child: Row(
          children: [
            if (item.icon != null) ...[
              AppIcon(
                item.icon!,
                size: 18,
                color: isFocused ? Colors.black : (isSelected ? _accent : Colors.white),
              ),
              SizedBox(width: 10 * _wScale),
            ],
            Expanded(
              child: Text(
                item.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: isFocused ? Colors.black : Colors.white,
                  fontSize: 16 * _hScale,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
            ),
            if (isSelected && !isFocused)
              AppIcon(Symbols.check_rounded, size: 18, color: _accent),
          ],
        ),
      ),
    );
  }
}

/// Small outlined button on the preview's failed card.
class _PreviewPaneButton extends StatelessWidget {
  const _PreviewPaneButton({required this.label, required this.onPressed, this.focused = false});

  final String label;
  final VoidCallback onPressed;

  /// 1.6.46 M5: D-pad focus — the focused action gets the accent border
  /// (the guide's `_accent`, 0xFF2196F3) so the preview zone is
  /// navigable without touch.
  final bool focused;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        foregroundColor: Colors.white,
        side: BorderSide(
          color: focused ? const Color(0xFF2196F3) : Colors.white54,
          width: focused ? 2 : 1,
        ),
      ),
      child: Text(label),
    );
  }
}
