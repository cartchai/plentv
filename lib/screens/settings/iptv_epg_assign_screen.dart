import 'dart:async';

import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../focus/focusable_text_field.dart';
import '../../focus/input_mode_tracker.dart';
import '../../i18n/strings.g.dart';
import '../../media/iptv_live_tv.dart';
import '../../services/iptv/iptv_epg_sources.dart';
import '../../services/lowend/slow_op_log.dart';
import '../../services/main_thread_watchdog.dart';
import '../../utils/snackbar_helper.dart';
import '../../widgets/app_icon.dart';
import '../../widgets/focusable_list_tile.dart';
import '../../widgets/focused_scroll_scaffold.dart';

/// Assign EPG (§3.2, TiviMate's Assign EPG): search the LOCAL feed
/// indexes (the feeds already loaded — no network on typing) and pick
/// an entry for the channel. The mapping survives refreshes and catalog
/// syncs. A channel with an existing assignment shows it at the top
/// with a Clear action.
class IptvEpgAssignScreen extends StatefulWidget {
  final IptvLiveTvSupport support;
  final String channelKey;
  final String channelName;

  const IptvEpgAssignScreen({
    super.key,
    required this.support,
    required this.channelKey,
    required this.channelName,
  });

  @override
  State<IptvEpgAssignScreen> createState() => _IptvEpgAssignScreenState();
}

/// The Assign picker's filter with precomputed normalized keys
/// (1.6.45 F2, S6 typing lag): the normalized xmltvId + display
/// names are computed ONCE when the candidate list loads. Filtering
/// a keystroke then compares strings only — the old getter
/// re-normalized every entry's id + display names on every
/// keystroke, so typing lagged on a Trex-scale list.
@visibleForTesting
class EpgAssignFilter {
  EpgAssignFilter(List<IptvEpgFeedChannel> entries, {String Function(String) normalize = normalizeEpgChannelName})
    : _entries = entries,
      _normalize = normalize,
      _keys = entries
          .map(
            (e) => (
              id: normalize(e.xmltvId),
              names: e.displayNames.map(normalize).toList(growable: false),
            ),
          )
          .toList(growable: false);

  final List<IptvEpgFeedChannel> _entries;
  final String Function(String) _normalize;
  final List<({String id, List<String> names})> _keys;

  /// The entries matching [query], in ranked order. An empty query
  /// returns all entries. Costs one normalization (the query) per
  /// call — the entries are never re-normalized.
  List<IptvEpgFeedChannel> filter(String query) {
    final normalized = _normalize(query.trim());
    if (normalized.isEmpty) return _entries;
    // 1.2.5 Fix 9: the search is normalized — typing "cnn" finds
    // "CNN.us" — and it searches the display names too, not just the
    // raw feed id.
    final out = <IptvEpgFeedChannel>[];
    for (var i = 0; i < _entries.length; i++) {
      final key = _keys[i];
      if (key.id.contains(normalized)) {
        out.add(_entries[i]);
        continue;
      }
      if (key.names.any((name) => name.contains(normalized))) out.add(_entries[i]);
    }
    return out;
  }
}

class _IptvEpgAssignScreenState extends State<IptvEpgAssignScreen> {
  final _searchController = TextEditingController();
  EpgAssignFilter? _filter;
  IptvEpgMapping? _current;
  String _query = '';
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      if (mounted) setState(() => _query = _searchController.text);
    });
    unawaited(_load());
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    // 1.3.26 §69: the candidate list is relevance-ranked for this
    // channel, not alphabetical — the owner opened Assign for a US
    // FOX 2 and saw NL/AU/ISR/PL/FR channels first.
    // 1.6.45 I10: the candidate build is the #23 suspect — two
    // whole-list sorts on the UI thread, the ranking sort recomputing
    // every candidate's scores inside the comparator. Time it
    // (threshold 100 ms) with the entry count, so the next log says
    // how big the list was that took that long. 1.6.45 F1 fixed it
    // (score once, sort by tuple, build off-thread); the probe stays
    // to prove the fix holds at Trex scale.
    final rankWatch = Stopwatch()..start();
    final entries = await widget.support.rankedEpgFeedChannelsFor(widget.channelKey, widget.channelName);
    SlowOpLog.instance.record(
      'assign-candidates',
      rankWatch.elapsedMilliseconds,
      detail: 'entries=${entries.length}',
    );
    final current = await widget.support.epgAssignmentFor(widget.channelKey);
    if (!mounted) return;
    // 1.6.45 I4: the candidates loaded — the note that proves the
    // build returned. Its absence after `assign-open` is the freeze.
    MainThreadWatchdog.instance.note('assign-loaded');
    setState(() {
      // 1.6.45 F2: precompute the filter's normalized keys once,
      // with the candidate list — typing no longer re-normalizes
      // every entry per keystroke.
      _filter = EpgAssignFilter(entries);
      _current = current;
      _loading = false;
    });
  }

  List<IptvEpgFeedChannel> get _filtered => _filter?.filter(_query) ?? const <IptvEpgFeedChannel>[];

  Future<void> _assign(IptvEpgFeedChannel entry) async {
    // 1.6.45: a candidate was picked — the save that follows is the
    // last step of the Assign path.
    MainThreadWatchdog.instance.note('assign-picked');
    await widget.support.assignEpg(
      widget.channelKey,
      xmltvId: entry.xmltvId,
      sourceId: entry.sourceId,
    );
    if (!mounted) return;
    MainThreadWatchdog.instance.note('assign-saved');
    showSuccessSnackBar(context, t.iptv.epgAssigned);
    Navigator.of(context).pop(true);
  }

  Future<void> _clear() async {
    await widget.support.clearEpgAssignment(widget.channelKey);
    if (!mounted) return;
    MainThreadWatchdog.instance.note('assign-cleared');
    showSuccessSnackBar(context, t.iptv.epgAssignmentCleared);
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final entries = _filtered;
    return FocusedScrollScaffold(
      title: Text('${t.iptv.epgAssignTitle} · ${widget.channelName}'),
      // 1.6.46 B3: do NOT auto-focus the first content item on TV —
      // it is the filter field, and landing in it puts the user
      // inside the native IME session on open, with BACK owned by
      // the IME. The first candidate row takes focus instead (below),
      // so BACK exits the screen without ever entering the IME.
      autofocusFirstContent: false,
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          sliver: SliverToBoxAdapter(
            child: FocusableTextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: t.iptv.epgAssignSearchHint,
                prefixIcon: const AppIcon(Symbols.search_rounded),
                border: const OutlineInputBorder(),
              ),
              // 1.6.46 B3: the filter is a FocusableTextField with an
              // onBack that pops the route — BACK leaves the screen
              // from the field too, not just from the list. Arriving
              // at the field by D-pad never auto-opens the IME (an
              // explicit Select still does); the IME-dismissed press
              // closes via B2's hook in the field.
              onBack: () {
                if (mounted) Navigator.of(context).pop();
              },
              tvTextInputAutoOpenBehavior: TvTextInputAutoOpenBehavior.never,
            ),
          ),
        ),
        if (_current != null)
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            sliver: SliverToBoxAdapter(
              child: ListTile(
                leading: const AppIcon(Symbols.check_circle_rounded, fill: 1),
                title: Text(_current!.xmltvId),
                subtitle: Text(t.iptv.epgMatchMethodManual),
                trailing: TextButton(
                  onPressed: () => unawaited(_clear()),
                  child: Text(t.iptv.epgClearAssignment),
                ),
              ),
            ),
          ),
        if (_loading)
          const SliverPadding(
            padding: EdgeInsets.all(16),
            sliver: SliverToBoxAdapter(child: Center(child: CircularProgressIndicator())),
          )
        else if (entries.isEmpty)
          SliverPadding(
            padding: const EdgeInsets.all(16),
            sliver: SliverToBoxAdapter(
              child: Text(t.iptv.epgAssignEmpty, style: theme.textTheme.bodyMedium),
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            sliver: SliverList.builder(
              itemCount: entries.length,
              itemBuilder: (context, index) {
                final entry = entries[index];
                // 1.2.5 Fix 2: the human name is the title; the raw
                // feed id moves to the subtitle when one is shown.
                final displayName = entry.displayNames.isEmpty ? null : entry.displayNames.first;
                // 1.6.46 B3: the first row takes focus on open (in
                // keyboard mode) instead of the filter field above —
                // the user lands on a candidate, never inside the IME.
                return FocusableListTile(
                  autofocus: index == 0 && InputModeTracker.isKeyboardMode(context, listen: false),
                  dense: false,
                  visualDensity: VisualDensity.standard,
                  leading: const AppIcon(Symbols.live_tv_rounded),
                  title: Text(displayName ?? entry.xmltvId),
                  subtitle: Text(
                    displayName == null
                        ? '${entry.sourceName} · ${t.iptv.epgDetailsProgramsCount(n: entry.programCount)}'
                        : '${entry.xmltvId} · ${entry.sourceName} · ${t.iptv.epgDetailsProgramsCount(n: entry.programCount)}',
                  ),
                  onTap: () => unawaited(_assign(entry)),
                );
              },
            ),
          ),
        const SliverPadding(padding: EdgeInsets.only(bottom: 24)),
      ],
    );
  }
}
