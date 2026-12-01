// Channel programme-list view (1.6.49 (g)-E): TiviMate's catch-up
// browser — a full view for one channel, not a bottom sheet.
//
// Layout: a detail card for the focused programme on top; below it a
// vertical programme list (day section headers, "No information" rows
// for empty days) with a date column on the right (focused day = white
// card; selecting a day jumps the list). Focus moves instantly and the
// list scrolls with whole-row jumps (jumpTo, never animateTo) — the
// same instant feel as the guide grid.
//
// The view loads the channel's programmes for [days] (yesterday
// through +5 days) through [loadPrograms]; the guide screen supplies
// the per-backend fetch (IPTV per-channel EPG, otherwise the server
// schedule filtered to the channel).
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../../../focus/dpad_navigator.dart';
import '../../../i18n/strings.g.dart';
import '../../../models/livetv_channel.dart';
import '../../../models/livetv_program.dart';
import '../../../utils/app_logger.dart';

double _wScale(BuildContext context) => MediaQuery.sizeOf(context).width / 1920;
double _hScale(BuildContext context) => MediaQuery.sizeOf(context).height / 1080;

class CableBoxChannelProgramsScreen extends StatefulWidget {
  const CableBoxChannelProgramsScreen({
    super.key,
    required this.channel,
    this.initialProgram,
    required this.loadPrograms,
    required this.onActivateProgram,
  });

  final LiveTvChannel channel;

  /// The programme to focus on open (the guide's focused cell); null
  /// focuses the now-airing programme, else the first of today.
  final LiveTvProgram? initialProgram;

  /// Programmes for [from]..[to] (the view asks for yesterday 00:00
  /// through today + 6 days).
  final Future<List<LiveTvProgram>> Function(DateTime from, DateTime to) loadPrograms;

  /// ENTER on a programme: the guide's activation (tune live,
  /// catch-up from start, …). The screen decides what applies.
  final void Function(LiveTvProgram program) onActivateProgram;

  @override
  State<CableBoxChannelProgramsScreen> createState() => _CableBoxChannelProgramsScreenState();
}

enum _Zone { list, dates }

sealed class _ListItem {
  const _ListItem();
}

final class _DayHeaderItem extends _ListItem {
  const _DayHeaderItem(this.dayIndex);
  final int dayIndex;
}

final class _ProgramItem extends _ListItem {
  const _ProgramItem(this.program, this.dayIndex);
  final LiveTvProgram program;
  final int dayIndex;
}

final class _NoInfoItem extends _ListItem {
  const _NoInfoItem(this.dayIndex);
  final int dayIndex;
}

class _CableBoxChannelProgramsScreenState extends State<CableBoxChannelProgramsScreen> {
  static const int _dayCount = 7;
  static const double _headerHeightAt1080 = 48;
  static const double _rowHeightAt1080 = 76;

  final _focusNode = FocusNode(debugLabel: 'cable_box_channel_programs');
  final _scrollController = ScrollController();

  late final List<DateTime> _days;
  List<LiveTvProgram> _programs = const [];
  bool _loading = true;

  /// Flat list: day header, then that day's programmes (or one "No
  /// information" row when the day is empty).
  List<_ListItem> _items = const [];
  int _focusedIndex = -1;
  int _focusedDay = 0;
  _Zone _zone = _Zone.list;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    _days = List.generate(_dayCount, (i) => today.add(Duration(days: i - 1)));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focusNode.requestFocus();
    });
    unawaited(_load());
  }

  @override
  void dispose() {
    _focusNode.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final from = _days.first;
    final to = _days.last.add(const Duration(days: 1));
    List<LiveTvProgram> programs;
    try {
      programs = await widget.loadPrograms(from, to);
    } catch (e) {
      appLogger.e('Channel programmes: failed to load ${widget.channel.displayName}', error: e);
      programs = const [];
    }
    if (!mounted) return;
    programs = List.of(programs)
      ..sort((a, b) => (a.beginsAt ?? 0).compareTo(b.beginsAt ?? 0));
    setState(() {
      _programs = programs;
      _loading = false;
      _items = _buildItems();
      _focusedIndex = _initialFocusIndex();
      _focusedDay = _focusedIndex >= 0 ? (_items[_focusedIndex] as _ProgramItem).dayIndex : _todayIndex();
    });
    // Jump to the focused row instantly (no animation, no settle).
    WidgetsBinding.instance.addPostFrameCallback((_) => _ensureVisible());
  }

  int _todayIndex() {
    final today = _days[1];
    return _days.indexWhere((d) => d == today);
  }

  List<_ListItem> _buildItems() {
    final items = <_ListItem>[];
    for (var dayIndex = 0; dayIndex < _days.length; dayIndex++) {
      items.add(_DayHeaderItem(dayIndex));
      final dayStart = _days[dayIndex].millisecondsSinceEpoch ~/ 1000;
      final dayEnd = _days[dayIndex].add(const Duration(days: 1)).millisecondsSinceEpoch ~/ 1000;
      final dayPrograms = _programs
          .where((p) => (p.beginsAt ?? 0) >= dayStart && (p.beginsAt ?? 0) < dayEnd)
          .toList();
      if (dayPrograms.isEmpty) {
        items.add(_NoInfoItem(dayIndex));
      } else {
        items.addAll(dayPrograms.map((p) => _ProgramItem(p, dayIndex)));
      }
    }
    return items;
  }

  int _initialFocusIndex() {
    // The guide's focused programme first, then the now-airing one,
    // then the first programme of today, then the first overall.
    final initial = widget.initialProgram;
    if (initial != null) {
      final index = _items.indexWhere(
        (item) => item is _ProgramItem && item.program.key == initial.key,
      );
      if (index >= 0) return index;
    }
    final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    final airing = _items.indexWhere(
      (item) =>
          item is _ProgramItem &&
          (item.program.beginsAt ?? 0) <= now &&
          (item.program.endsAt ?? 0) > now,
    );
    if (airing >= 0) return airing;
    final today = _items.indexWhere((item) => item is _ProgramItem && item.dayIndex == _todayIndex());
    if (today >= 0) return today;
    return _items.indexWhere((item) => item is _ProgramItem);
  }

  String _dayLabel(int dayIndex) {
    final day = _days[dayIndex];
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    if (day == today.add(const Duration(days: -1))) return t.liveTv.yesterday;
    if (day == today) return t.liveTv.today;
    if (day == today.add(const Duration(days: 1))) return t.liveTv.tomorrow;
    return DateFormat('EEEE, MMM d').format(day);
  }

  String _dayColumnLabel(int dayIndex) {
    final day = _days[dayIndex];
    return '${DateFormat('EEE').format(day)} ${day.day}';
  }

  double _itemHeight(_ListItem item, double hScale) {
    return switch (item) {
      _DayHeaderItem() => _headerHeightAt1080 * hScale,
      _ProgramItem() => _rowHeightAt1080 * hScale,
      _NoInfoItem() => _rowHeightAt1080 * hScale,
    };
  }

  /// Offset of [index] from the list top, at the current scale.
  double _offsetOf(int index, double hScale) {
    var offset = 0.0;
    for (var i = 0; i < index && i < _items.length; i++) {
      offset += _itemHeight(_items[i], hScale);
    }
    return offset;
  }

  /// Keep the focused row on screen with an instant jump (never a
  /// smooth scroll). Whole-row jumps: the row lands fully visible.
  void _ensureVisible() {
    if (_focusedIndex < 0 || !_scrollController.hasClients) return;
    final hScale = _hScale(context);
    final offset = _offsetOf(_focusedIndex, hScale);
    final height = _itemHeight(_items[_focusedIndex], hScale);
    final viewport = _scrollController.position.viewportDimension;
    final current = _scrollController.offset;
    double? target;
    if (offset < current) {
      target = offset;
    } else if (offset + height > current + viewport) {
      target = offset + height - viewport;
    }
    if (target != null) {
      _scrollController.jumpTo(target.clamp(0.0, _scrollController.position.maxScrollExtent));
    }
  }

  void _moveFocus(int delta) {
    if (_items.isEmpty) return;
    var index = _focusedIndex;
    // Focus moves programme to programme; headers and "No
    // information" rows are never focused.
    do {
      index += delta;
    } while (index >= 0 && index < _items.length && _items[index] is! _ProgramItem);
    if (index < 0 || index >= _items.length) return;
    setState(() {
      _focusedIndex = index;
      _focusedDay = (_items[index] as _ProgramItem).dayIndex;
    });
    _ensureVisible();
  }

  void _jumpToDay(int dayIndex) {
    // First programme of that day (or the next programme after it
    // when the day is empty); focus returns to the list.
    var index = _items.indexWhere((item) => item is _ProgramItem && item.dayIndex == dayIndex);
    index = index >= 0
        ? index
        : _items.indexWhere((item) => item is _ProgramItem && item.dayIndex > dayIndex);
    if (index < 0) {
      index = _items.lastIndexWhere((item) => item is _ProgramItem);
    }
    if (index < 0) return;
    setState(() {
      _focusedDay = dayIndex;
      _focusedIndex = index;
      _zone = _Zone.list;
    });
    _ensureVisible();
  }

  KeyEventResult _handleKeyEvent(FocusNode _, KeyEvent event) {
    if (!event.isActionable) return KeyEventResult.ignored;
    final key = event.logicalKey;
    if (key.isBackKey && event is KeyDownEvent) {
      Navigator.of(context).maybePop();
      return KeyEventResult.handled;
    }
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    if (_zone == _Zone.dates) {
      if (key.isUpKey) {
        setState(() => _focusedDay = (_focusedDay - 1 + _days.length) % _days.length);
        return KeyEventResult.handled;
      }
      if (key.isDownKey) {
        setState(() => _focusedDay = (_focusedDay + 1) % _days.length);
        return KeyEventResult.handled;
      }
      if (key.isLeftKey) {
        setState(() => _zone = _Zone.list);
        return KeyEventResult.handled;
      }
      if (key.isSelectKey) {
        _jumpToDay(_focusedDay);
        return KeyEventResult.handled;
      }
      return KeyEventResult.ignored;
    }
    if (key.isUpKey) {
      _moveFocus(-1);
      return KeyEventResult.handled;
    }
    if (key.isDownKey) {
      _moveFocus(1);
      return KeyEventResult.handled;
    }
    if (key.isRightKey) {
      setState(() {
        _zone = _Zone.dates;
        if (_focusedIndex >= 0) _focusedDay = (_items[_focusedIndex] as _ProgramItem).dayIndex;
      });
      return KeyEventResult.handled;
    }
    if (key.isSelectKey) {
      final focused = _focusedIndex >= 0 ? _items[_focusedIndex] : null;
      if (focused is _ProgramItem) widget.onActivateProgram(focused.program);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  LiveTvProgram? get _focusedProgram {
    if (_focusedIndex < 0 || _focusedIndex >= _items.length) return null;
    final item = _items[_focusedIndex];
    return item is _ProgramItem ? item.program : null;
  }

  String _timeRange(LiveTvProgram program) {
    final beginsAt = program.beginsAt;
    final endsAt = program.endsAt;
    if (beginsAt == null || endsAt == null) return '';
    final start = DateTime.fromMillisecondsSinceEpoch(beginsAt * 1000);
    final end = DateTime.fromMillisecondsSinceEpoch(endsAt * 1000);
    return '${DateFormat('h:mm a').format(start)} — ${DateFormat('h:mm a').format(end)}';
  }

  @override
  Widget build(BuildContext context) {
    final wScale = _wScale(context);
    final hScale = _hScale(context);
    final focused = _focusedProgram;
    return Scaffold(
      backgroundColor: const Color(0xFF131619),
      body: Focus(
        focusNode: _focusNode,
        autofocus: true,
        onKeyEvent: _handleKeyEvent,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(32 * wScale, 24 * hScale, 32 * wScale, 8 * hScale),
              child: Text(
                widget.channel.displayName,
                style: TextStyle(color: Colors.white, fontSize: 34 * hScale, fontWeight: FontWeight.w600),
              ),
            ),
            // Detail card for the focused programme.
            if (focused != null)
              Padding(
                padding: EdgeInsets.fromLTRB(32 * wScale, 8 * hScale, 32 * wScale, 16 * hScale),
                child: Container(
                  width: double.infinity,
                  padding: EdgeInsets.all(20 * wScale),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E2429),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        focused.displayTitle,
                        style: TextStyle(color: Colors.white, fontSize: 28 * hScale, fontWeight: FontWeight.w600),
                      ),
                      SizedBox(height: 6 * hScale),
                      Text(
                        _timeRange(focused),
                        style: TextStyle(color: Colors.white70, fontSize: 18 * hScale),
                      ),
                      if (focused.summary != null && focused.summary!.isNotEmpty) ...[
                        SizedBox(height: 8 * hScale),
                        Text(
                          focused.summary!,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: Colors.white70, fontSize: 18 * hScale, height: 1.4),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator(color: Colors.white))
                  : Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: ListView.builder(
                            controller: _scrollController,
                            padding: EdgeInsets.fromLTRB(32 * wScale, 0, 8 * wScale, 32 * hScale),
                            itemCount: _items.length,
                            itemBuilder: (context, index) {
                              final item = _items[index];
                              return switch (item) {
                                _DayHeaderItem(dayIndex: final d) => SizedBox(
                                  height: _headerHeightAt1080 * hScale,
                                  child: Align(
                                    alignment: Alignment.centerLeft,
                                    child: Text(
                                      _dayLabel(d),
                                      style: TextStyle(
                                        color: Colors.white70,
                                        fontSize: 20 * hScale,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ),
                                _ProgramItem(program: final p, dayIndex: _) => _ProgramRow(
                                  program: p,
                                  focused: index == _focusedIndex && _zone == _Zone.list,
                                  height: _rowHeightAt1080 * hScale,
                                  hScale: hScale,
                                  timeRange: _timeRange(p),
                                  onTap: () {
                                    setState(() {
                                      _focusedIndex = index;
                                      _focusedDay = (_items[index] as _ProgramItem).dayIndex;
                                    });
                                    widget.onActivateProgram(p);
                                  },
                                ),
                                _NoInfoItem() => SizedBox(
                                  height: _rowHeightAt1080 * hScale,
                                  child: Align(
                                    alignment: Alignment.centerLeft,
                                    child: Text(
                                      t.liveTv.cableBox.noInformation,
                                      style: TextStyle(color: Colors.white38, fontSize: 18 * hScale),
                                    ),
                                  ),
                                ),
                              };
                            },
                          ),
                        ),
                        // Date column: one card per day; the focused
                        // day is the white card.
                        SizedBox(
                          width: 200 * wScale,
                          child: ListView.builder(
                            padding: EdgeInsets.fromLTRB(8 * wScale, 0, 32 * wScale, 32 * hScale),
                            itemCount: _days.length,
                            itemBuilder: (context, dayIndex) {
                              final focusedDay = dayIndex == _focusedDay;
                              return Padding(
                                padding: EdgeInsets.only(bottom: 8 * hScale),
                                child: GestureDetector(
                                  onTap: () => _jumpToDay(dayIndex),
                                  child: Container(
                                    height: 64 * hScale,
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color: focusedDay ? Colors.white : const Color(0xFF1E2429),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      _dayColumnLabel(dayIndex),
                                      style: TextStyle(
                                        color: focusedDay ? Colors.black : Colors.white,
                                        fontSize: 20 * hScale,
                                        fontWeight: focusedDay ? FontWeight.w600 : FontWeight.w400,
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProgramRow extends StatelessWidget {
  const _ProgramRow({
    required this.program,
    required this.focused,
    required this.height,
    required this.hScale,
    required this.timeRange,
    required this.onTap,
  });

  final LiveTvProgram program;
  final bool focused;
  final double height;
  final double hScale;
  final String timeRange;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: height,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: focused ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                program.displayTitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: focused ? Colors.black : Colors.white,
                  fontSize: 20 * hScale,
                  fontWeight: focused ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
            ),
            const SizedBox(width: 16),
            Text(
              timeRange,
              style: TextStyle(color: focused ? Colors.black54 : Colors.white70, fontSize: 16 * hScale),
            ),
          ],
        ),
      ),
    );
  }
}
