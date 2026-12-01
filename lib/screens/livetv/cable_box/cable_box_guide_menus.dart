// 1.6.37 (cable box guide beta): the overlays above the beta guide —
// the future-programme dropdown, the programme detail view, the long-OK
// context menu, and the TiviMate-style search overlay. Each overlay is a
// `Focus` with autofocus and its own `onKeyEvent`: BACK closes it,
// Up/Down move inside it, Select activates, and every other key is
// swallowed so the grid behind never moves. The screen positions them
// (Positioned + tap-outside barrier in its Stack); these widgets only
// paint their own panel.
//
// Colours / geometry (TiviMate 5.x, measured — spec §2.2, §4.1): bg
// #131619, panel #232629, cells #1B1E21, accent #2196F3, header
// #90CAF9, focus = white pill. Section headers blue 20 px, menu rows
// 56 px pitch, context sheet 512 px wide.
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:provider/provider.dart';

import '../../../focus/dpad_navigator.dart';
import '../../../focus/focusable_text_field.dart';
import '../../../focus/key_event_utils.dart';
import '../../../i18n/strings.g.dart';
import '../../../media/ids.dart';
import '../../../media/media_server_client.dart';
import '../../../models/livetv_channel.dart';
import '../../../models/livetv_program.dart';
import '../../../providers/multi_server_provider.dart';
import '../../../services/lowend/slow_op_log.dart';
import '../../../services/main_thread_watchdog.dart';
import '../../../services/settings_service.dart';
import '../../../widgets/app_icon.dart';
import '../../../widgets/optimized_media_image.dart';

/// One selectable group in the groups column.
sealed class CableBoxGroup {
  const CableBoxGroup();
}

/// Every visible channel, all servers.
final class CableBoxAllChannelsGroup extends CableBoxGroup {
  const CableBoxAllChannelsGroup();
}

/// Every favourite channel, all servers.
final class CableBoxFavoritesGroup extends CableBoxGroup {
  const CableBoxFavoritesGroup();
}

/// Every channel on one server.
final class CableBoxServerGroup extends CableBoxGroup {
  const CableBoxServerGroup(this.serverId);
  final String serverId;

  @override
  bool operator ==(Object other) => other is CableBoxServerGroup && other.serverId == serverId;

  @override
  int get hashCode => serverId.hashCode;
}

/// One provider category on one server.
final class CableBoxCategoryGroup extends CableBoxGroup {
  const CableBoxCategoryGroup(this.serverId, this.categoryId);
  final String serverId;
  final String categoryId;

  @override
  bool operator ==(Object other) =>
      other is CableBoxCategoryGroup && other.serverId == serverId && other.categoryId == categoryId;

  @override
  int get hashCode => Object.hash(serverId, categoryId);
}

/// The target a menu / dropdown / detail view acts on: the channel plus
/// the focused programme, if the focus is on a programme cell.
typedef CableBoxMenuTarget = ({LiveTvChannel channel, LiveTvProgram? program});

const _bg = Color(0xFF131619);
const _panel = Color(0xFF232629);
const _cell = Color(0xFF1B1E21);
const _accent = Color(0xFF2196F3);
const _headerBlue = Color(0xFF90CAF9);

double _wScale(BuildContext context) => MediaQuery.sizeOf(context).width / 1920;
double _hScale(BuildContext context) => MediaQuery.sizeOf(context).height / 1080;

/// 1.6.46 S2: the cable-box guide size factor (DIAGNOSIS_1.6.46 §5.3) —
/// one factor applied to the guide's @1080 reference constants, before
/// `_wScale` / `_hScale`. Standard (1.0×) reproduces the verified 1.6.45
/// values exactly; Compact (0.875×) and Large (1.125×) are uniform spec
/// steps, not TiviMate measurements. Unknown values clamp to Standard.
double cableBoxGuideSizeFactor() {
  return switch (SettingsService.instance.read(SettingsService.liveTvGuideSize)) {
    'compact' => 0.875,
    'large' => 1.125,
    _ => 1.0,
  };
}

String _formatTimeRange(LiveTvProgram program) {
  final start = program.startTime;
  final end = program.endTime;
  if (start == null || end == null) return '';
  return '${DateFormat('hh:mm').format(start)} — ${DateFormat('hh:mm a').format(end)}';
}

/// A key handler shared by the overlays: BACK closes (via the app's
/// back helper, so the AppleTV Menu key behaves the same as elsewhere),
/// and every other key is swallowed — the grid behind never moves.
/// [onKey] handles the overlay's own keys first and returns handled
/// when it consumed the event.
KeyEventResult cableBoxOverlayKeyEvent(
  KeyEvent event,
  VoidCallback onClose,
  KeyEventResult Function(KeyEvent event) onKey,
) {
  // 1.6.42: a long-press's held Select must never reach the menu that
  // just opened under it. The long-press controller arms this
  // suppressor when the menu opens; without the fence the held key's
  // auto-repeats confirm the menu's focused row (Settings) before the
  // user ever sees the menu. Checked before the overlay's own keys —
  // the suppressor only matches Select, so BACK and the arrows pass.
  if (SelectKeyUpSuppressor.consumeIfSuppressed(event)) return KeyEventResult.handled;
  final back = handleBackKeyAction(event, onClose);
  if (back != KeyEventResult.ignored) return back;
  final own = onKey(event);
  if (own != KeyEventResult.ignored) return own;
  return KeyEventResult.handled;
}

// --- Future-programme dropdown -------------------------------------------

enum _DropdownAction { watchFromStart, record, description }

/// Anchored menu under the focused programme: Watch from start (when
/// the programme has started and the channel offers catch-up), Record
/// (when a DVR applies) and Program description. Positioned by the
/// screen under the focused cell; the screen's tap-outside barrier
/// closes it.
class CableBoxProgramDropdown extends StatefulWidget {
  const CableBoxProgramDropdown({
    super.key,
    required this.target,
    required this.dvrApplies,
    required this.onRecord,
    required this.onDescription,
    required this.onClose,
    this.onWatchFromStart,
  });

  final CableBoxMenuTarget target;
  final bool dvrApplies;
  final Future<void> Function() onRecord;
  final VoidCallback onDescription;
  final VoidCallback onClose;

  /// Null hides the row: Watch from start only applies to a programme
  /// that has started on a catch-up channel.
  final VoidCallback? onWatchFromStart;

  static const double widthAt1920 = 480;
  static const double _rowHeightAt1080 = 64;
  static const double _verticalPaddingAt1080 = 8;

  /// The height the screen needs to clamp the anchor: rows × row height
  /// + padding, at the current vertical scale. Must match [build].
  static double estimatedHeight({
    required bool showRecord,
    required bool showWatchFromStart,
    required double hScale,
  }) {
    final rows = (showWatchFromStart ? 1 : 0) + (showRecord ? 1 : 0) + 1;
    return (rows * _rowHeightAt1080 + 2 * _verticalPaddingAt1080) * hScale;
  }

  @override
  State<CableBoxProgramDropdown> createState() => _CableBoxProgramDropdownState();
}

class _CableBoxProgramDropdownState extends State<CableBoxProgramDropdown> {
  int _focusedIndex = 0;

  // The overlay takes focus explicitly: `autofocus: true` is
  // discarded by the framework when the scope already has a focused
  // child (the guide node), so BACK and Up/Down would keep driving
  // the grid instead of this menu. An explicit post-frame
  // requestFocus (same pattern as the other overlays) takes it.
  final _focusNode = FocusNode(debugLabel: 'cable_box_dropdown');

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focusNode.requestFocus();
    });
  }

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  int get _rowCount => _actions.length;

  /// The rows in display order (1.6.49 (g)-D: Watch from start leads
  /// the programme actions, as in TiviMate). The key handler and the
  /// build both read this list, so the focused index can never drift
  /// from the row it activates.
  List<_DropdownAction> get _actions {
    final actions = <_DropdownAction>[];
    if (widget.onWatchFromStart != null) actions.add(_DropdownAction.watchFromStart);
    if (widget.dvrApplies) actions.add(_DropdownAction.record);
    actions.add(_DropdownAction.description);
    return actions;
  }

  KeyEventResult _handleKeyEvent(FocusNode _, KeyEvent event) {
    return cableBoxOverlayKeyEvent(event, widget.onClose, (event) {
      final key = event.logicalKey;
      if (!event.isActionable) return KeyEventResult.ignored;
      if (key.isUpKey) {
        setState(() => _focusedIndex = (_focusedIndex - 1 + _rowCount) % _rowCount);
        return KeyEventResult.handled;
      }
      if (key.isDownKey) {
        setState(() => _focusedIndex = (_focusedIndex + 1) % _rowCount);
        return KeyEventResult.handled;
      }
      if (key.isSelectKey && event is KeyDownEvent) {
        switch (_actions[_focusedIndex.clamp(0, _rowCount - 1)]) {
          case _DropdownAction.watchFromStart:
            widget.onWatchFromStart?.call();
          case _DropdownAction.record:
            unawaited(widget.onRecord());
          case _DropdownAction.description:
            widget.onDescription();
        }
        return KeyEventResult.handled;
      }
      return KeyEventResult.ignored;
    });
  }

  @override
  Widget build(BuildContext context) {
    final wScale = _wScale(context);
    final hScale = _hScale(context);
    final rows = <Widget>[];
    final actions = _actions;
    for (var index = 0; index < actions.length; index++) {
      switch (actions[index]) {
        case _DropdownAction.watchFromStart:
          rows.add(
            _DropdownRow(
              icon: Symbols.restart_alt_rounded,
              label: t.liveTv.cableBox.watchFromStart,
              focused: _focusedIndex == index,
              height: CableBoxProgramDropdown._rowHeightAt1080 * hScale,
              onTap: () => widget.onWatchFromStart?.call(),
            ),
          );
        case _DropdownAction.record:
          rows.add(
            _DropdownRow(
              icon: Symbols.fiber_manual_record_rounded,
              iconColor: Colors.red,
              label: t.liveTv.cableBox.record,
              focused: _focusedIndex == index,
              height: CableBoxProgramDropdown._rowHeightAt1080 * hScale,
              onTap: () => unawaited(widget.onRecord()),
            ),
          );
        case _DropdownAction.description:
          rows.add(
            _DropdownRow(
              icon: Symbols.description_rounded,
              label: t.liveTv.cableBox.programDescription,
              focused: _focusedIndex == index,
              height: CableBoxProgramDropdown._rowHeightAt1080 * hScale,
              onTap: widget.onDescription,
            ),
          );
      }
    }
    return Focus(
      focusNode: _focusNode,
      onKeyEvent: _handleKeyEvent,
      child: Material(
        color: _panel,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          width: CableBoxProgramDropdown.widthAt1920 * wScale,
          padding: EdgeInsets.symmetric(vertical: CableBoxProgramDropdown._verticalPaddingAt1080 * hScale),
          child: Column(mainAxisSize: MainAxisSize.min, children: rows),
        ),
      ),
    );
  }
}

class _DropdownRow extends StatelessWidget {
  const _DropdownRow({
    required this.icon,
    required this.label,
    required this.focused,
    required this.height,
    required this.onTap,
    this.iconColor,
  });

  final IconData icon;
  final String label;
  final bool focused;
  final double height;
  final VoidCallback onTap;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    final content = Container(
      height: height,
      decoration: BoxDecoration(
        color: focused ? Colors.white : Colors.transparent,
        borderRadius: BorderRadius.circular(8),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          AppIcon(icon, size: 24, color: focused ? Colors.black : (iconColor ?? Colors.white)),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: focused ? Colors.black : Colors.white,
                fontSize: 18,
                fontWeight: focused ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ),
        ],
      ),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: InkWell(onTap: onTap, borderRadius: BorderRadius.circular(8), child: content),
    );
  }
}

// --- Programme detail ----------------------------------------------------

/// The beta detail view: title, channel + group, time + remaining, full
/// description, and Watch / Watch from start / Record where they apply.
/// Centred by the screen over a tap-outside barrier. Past programmes
/// with no catch-up show "Not available" instead of Watch from start.
class CableBoxProgramDetail extends StatefulWidget {
  const CableBoxProgramDetail({
    super.key,
    required this.target,
    required this.groupLabel,
    required this.dvrApplies,
    required this.isRecordingScheduled,
    required this.onWatch,
    required this.onWatchFromStart,
    required this.onRecord,
    required this.onClose,
  });

  final CableBoxMenuTarget target;
  final String groupLabel;
  final bool dvrApplies;
  final bool isRecordingScheduled;
  final VoidCallback onWatch;
  final VoidCallback onWatchFromStart;
  final Future<void> Function() onRecord;
  final VoidCallback onClose;

  @override
  State<CableBoxProgramDetail> createState() => _CableBoxProgramDetailState();
}

class _CableBoxProgramDetailState extends State<CableBoxProgramDetail> {
  int _focusedIndex = 0;

  // Explicit focus (see the dropdown state): `autofocus: true` is
  // discarded while the guide node holds focus.
  final _focusNode = FocusNode(debugLabel: 'cable_box_detail');

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focusNode.requestFocus();
    });
  }

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  LiveTvProgram? get _program => widget.target.program;

  bool get _isPast {
    final program = _program;
    if (program == null) return false;
    final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    return (program.endsAt ?? 0) <= now && !program.isCurrentlyAiring;
  }

  bool get _offersCatchUp {
    final program = _program;
    if (program?.beginsAt == null) return false;
    return widget.target.channel.offersCatchUpForProgramStart(program!.beginsAt!);
  }

  List<_DetailAction> get _actions {
    final actions = <_DetailAction>[_DetailAction.watch];
    final program = _program;
    // Watch from start needs the programme to have started (a future
    // programme has nothing to catch up on yet) and the channel to
    // offer catch-up from its start — airing or past, same rule.
    final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    final started = program?.beginsAt != null && program!.beginsAt! <= now;
    if (started && _offersCatchUp) actions.add(_DetailAction.watchFromStart);
    if (widget.dvrApplies && program != null) actions.add(_DetailAction.record);
    return actions;
  }

  KeyEventResult _handleKeyEvent(FocusNode _, KeyEvent event) {
    return cableBoxOverlayKeyEvent(event, widget.onClose, (event) {
      final key = event.logicalKey;
      if (!event.isActionable) return KeyEventResult.ignored;
      final actions = _actions;
      if (actions.isEmpty) return KeyEventResult.ignored;
      if (key.isLeftKey) {
        setState(() => _focusedIndex = (_focusedIndex - 1 + actions.length) % actions.length);
        return KeyEventResult.handled;
      }
      if (key.isRightKey) {
        setState(() => _focusedIndex = (_focusedIndex + 1) % actions.length);
        return KeyEventResult.handled;
      }
      if (key.isUpKey || key.isDownKey) {
        // One row of buttons — vertical keys do nothing, but must not
        // reach the grid behind.
        return KeyEventResult.handled;
      }
      if (key.isSelectKey && event is KeyDownEvent) {
        switch (actions[_focusedIndex.clamp(0, actions.length - 1)]) {
          case _DetailAction.watch:
            widget.onWatch();
          case _DetailAction.watchFromStart:
            widget.onWatchFromStart();
          case _DetailAction.record:
            unawaited(widget.onRecord());
        }
        return KeyEventResult.handled;
      }
      return KeyEventResult.ignored;
    });
  }

  @override
  Widget build(BuildContext context) {
    final wScale = _wScale(context);
    final hScale = _hScale(context);
    final program = _program;
    final channel = widget.target.channel;
    final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    final minutesLeft = program?.endsAt == null ? null : math.max(0, ((program!.endsAt! - now) ~/ 60));
    final actions = _actions;
    final showNotAvailable = _isPast && !_offersCatchUp;

    return Focus(
      focusNode: _focusNode,
      onKeyEvent: _handleKeyEvent,
      child: Material(
        color: _panel,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          width: math.min(960 * wScale, MediaQuery.sizeOf(context).width - 32 * wScale),
          padding: EdgeInsets.all(24 * wScale),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                program?.displayTitle ?? channel.displayName,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 28 * hScale,
                  fontWeight: FontWeight.w600,
                ),
              ),
              SizedBox(height: 8 * hScale),
              Text(
                '${channel.displayName} • ${widget.groupLabel}',
                style: TextStyle(color: Colors.white70, fontSize: 18 * hScale),
              ),
              SizedBox(height: 8 * hScale),
              Row(
                children: [
                  if (program != null)
                    Text(
                      _formatTimeRange(program),
                      style: TextStyle(color: _headerBlue, fontSize: 18 * hScale),
                    ),
                  if (program != null && program.isCurrentlyAiring) ...[
                    SizedBox(width: 12 * wScale),
                    Container(
                      padding: EdgeInsets.symmetric(horizontal: 8 * wScale, vertical: 2 * hScale),
                      decoration: BoxDecoration(color: Colors.red, borderRadius: BorderRadius.circular(4)),
                      child: Text(
                        t.liveTv.now,
                        style: TextStyle(color: Colors.white, fontSize: 14 * hScale, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                  if (minutesLeft != null && program != null && program.isCurrentlyAiring) ...[
                    SizedBox(width: 12 * wScale),
                    Text(
                      t.liveTv.cableBox.minutesRemaining(minutes: minutesLeft),
                      style: TextStyle(color: Colors.white70, fontSize: 16 * hScale),
                    ),
                  ],
                  if (widget.isRecordingScheduled) ...[
                    SizedBox(width: 12 * wScale),
                    AppIcon(Symbols.fiber_manual_record_rounded, size: 16, color: Colors.red),
                  ],
                ],
              ),
              if (program?.summary != null && program!.summary!.isNotEmpty) ...[
                SizedBox(height: 16 * hScale),
                Text(
                  program.summary!,
                  maxLines: 6,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: Colors.white, fontSize: 18 * hScale, height: 1.4),
                ),
              ],
              if (showNotAvailable) ...[
                SizedBox(height: 16 * hScale),
                Text(
                  t.liveTv.cableBox.notAvailable,
                  style: TextStyle(color: Colors.white54, fontSize: 16 * hScale),
                ),
              ],
              if (actions.isNotEmpty) ...[
                SizedBox(height: 24 * hScale),
                Row(
                  children: [
                    for (var i = 0; i < actions.length; i++) ...[
                      if (i > 0) SizedBox(width: 12 * wScale),
                      _DetailButton(
                        label: switch (actions[i]) {
                          _DetailAction.watch => t.liveTv.cableBox.watch,
                          _DetailAction.watchFromStart => t.liveTv.cableBox.watchFromStart,
                          _DetailAction.record =>
                            widget.isRecordingScheduled
                                ? '● ${t.liveTv.cableBox.record}'
                                : t.liveTv.cableBox.record,
                        },
                        focused: _focusedIndex == i,
                        onTap: () {
                          switch (actions[i]) {
                            case _DetailAction.watch:
                              widget.onWatch();
                            case _DetailAction.watchFromStart:
                              widget.onWatchFromStart();
                            case _DetailAction.record:
                              unawaited(widget.onRecord());
                          }
                        },
                      ),
                    ],
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

enum _DetailAction { watch, watchFromStart, record }

class _DetailButton extends StatelessWidget {
  const _DetailButton({required this.label, required this.focused, required this.onTap});

  final String label;
  final bool focused;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(24),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        decoration: BoxDecoration(
          color: focused ? Colors.white : _cell,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: focused ? Colors.black : Colors.white,
            fontSize: 18,
            fontWeight: focused ? FontWeight.w600 : FontWeight.w400,
          ),
        ),
      ),
    );
  }
}

// --- Long-OK context menu -------------------------------------------------

/// The right-side sheet (512 px wide, 16 px off top/right): Program,
/// Channel and Group sections. The Channel options row opens a second
/// page inside the same sheet (Assign EPG, EPG details, Hide/Show
/// category); BACK on that page returns to the main page. Manage
/// Favorites and Reorder channels are phase 2 — deliberately absent.
/// The programme section also offers "Open in external player"
/// (IPTV only), and Settings sits at the very top.
class CableBoxContextMenu extends StatefulWidget {
  const CableBoxContextMenu({
    super.key,
    required this.target,
    required this.selectedGroup,
    required this.isFavorite,
    required this.channelCategory,
    required this.onToggleFavorite,
    required this.onHideChannel,
    required this.onToggleCategory,
    required this.dvrApplies,
    required this.canHide,
    required this.canAssignEpg,
    required this.onRecord,
    required this.onDescription,
    this.onWatchFromStart,
    required this.channelOptionsPage,
    required this.onChannelOptionsPage,
    required this.onSearch,
    required this.onShowEpgDetails,
    required this.onAssignEpg,
    required this.onManageVisibility,
    required this.onOpenRecordings,
    required this.onOpenExternalPlayer,
    required this.canOpenExternalPlayer,
    required this.onOpenChannelPrograms,
    required this.onOpenSettings,
    required this.onClose,
  });

  final CableBoxMenuTarget target;
  final CableBoxGroup selectedGroup;
  final bool isFavorite;
  final Future<({String id, String name, bool hidden})?> Function(LiveTvChannel channel)? channelCategory;
  final void Function(LiveTvChannel)? onToggleFavorite;
  final void Function(LiveTvChannel)? onHideChannel;
  final void Function(LiveTvChannel channel, String categoryId, String categoryName)? onToggleCategory;
  final bool dvrApplies;
  final bool canHide;
  final bool canAssignEpg;
  final Future<void> Function() onRecord;
  final VoidCallback onDescription;

  /// Null hides the row: Watch from start only applies to a programme
  /// that has started on a catch-up channel.
  final VoidCallback? onWatchFromStart;
  final bool channelOptionsPage;
  final ValueChanged<bool> onChannelOptionsPage;
  final VoidCallback onSearch;
  final void Function(LiveTvChannel channel) onShowEpgDetails;
  final void Function(LiveTvChannel channel) onAssignEpg;
  final VoidCallback onManageVisibility;
  final VoidCallback onOpenRecordings;

  /// Open the focused programme's channel in an external player.
  /// IPTV only — the row is hidden for Plex/Jellyfin, whose transcode
  /// URLs need a live session the external player cannot keep.
  final void Function(LiveTvChannel channel) onOpenExternalPlayer;
  final bool canOpenExternalPlayer;

  /// Open the channel programme-list view (1.6.49 (g)-E).
  final VoidCallback onOpenChannelPrograms;

  /// Open the app settings.
  final VoidCallback onOpenSettings;
  final VoidCallback onClose;

  @override
  State<CableBoxContextMenu> createState() => _CableBoxContextMenuState();
}

sealed class _MenuEntry {
  const _MenuEntry();
}

final class _MenuHeader extends _MenuEntry {
  const _MenuHeader(this.label);
  final String label;
}

final class _MenuRow extends _MenuEntry {
  const _MenuRow({required this.label, required this.icon, required this.onActivate, this.iconColor});
  final String label;
  final IconData icon;
  final VoidCallback onActivate;
  final Color? iconColor;
}

class _CableBoxContextMenuState extends State<CableBoxContextMenu> {
  int _focusedIndex = 0;
  ({String id, String name, bool hidden})? _category;
  bool _categoryResolved = false;

  // Explicit focus (see the dropdown state): `autofocus: true` is
  // discarded while the guide node holds focus.
  final _focusNode = FocusNode(debugLabel: 'cable_box_context_menu');

  @override
  void initState() {
    super.initState();
    _resolveCategory();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focusNode.requestFocus();
    });
  }

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant CableBoxContextMenu oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (liveTvChannelScopeKey(oldWidget.target.channel) != liveTvChannelScopeKey(widget.target.channel)) {
      _category = null;
      _categoryResolved = false;
      _resolveCategory();
    }
  }

  Future<void> _resolveCategory() async {
    final resolver = widget.channelCategory;
    if (resolver == null) {
      if (mounted) setState(() => _categoryResolved = true);
      return;
    }
    final category = await resolver(widget.target.channel);
    if (!mounted) return;
    setState(() {
      _category = category;
      _categoryResolved = true;
    });
  }

  List<_MenuEntry> _entries() {
    final target = widget.target;
    final channel = target.channel;
    final entries = <_MenuEntry>[];
    if (widget.channelOptionsPage) {
      entries.add(_MenuHeader(t.liveTv.cableBox.channelOptions));
      if (widget.canAssignEpg) {
        entries.add(
          _MenuRow(
            label: t.liveTv.cableBox.assignEpg,
            icon: Symbols.link_rounded,
            onActivate: () => widget.onAssignEpg(channel),
          ),
        );
        entries.add(
          _MenuRow(
            label: t.iptv.epgDetailsTitle,
            icon: Symbols.info_rounded,
            onActivate: () => widget.onShowEpgDetails(channel),
          ),
        );
      }
      final category = _category;
      if (_categoryResolved && category != null && widget.onToggleCategory != null) {
        entries.add(
          _MenuRow(
            label:
                '${category.hidden ? t.liveTv.showCategory : t.liveTv.hideCategory} — ${category.name}',
            icon: category.hidden ? Symbols.visibility_rounded : Symbols.visibility_off_rounded,
            onActivate: () {
              widget.onToggleCategory!(channel, category.id, category.name);
              widget.onClose();
            },
          ),
        );
      }
      return entries;
    }

    // 1.6.42 (TiviMate §A9.1 order): Search first, Settings second —
    // the long-OK menu used to open with focus on row 0 = Settings, so
    // a held OK key confirmed Settings before the menu was ever seen.
    // Search and Settings are top-level actions, ahead of the
    // programme / channel / group sections.
    entries.add(
      _MenuRow(
        label: t.liveTv.cableBox.search,
        icon: Symbols.search_rounded,
        onActivate: widget.onSearch,
      ),
    );
    entries.add(_MenuRow(label: t.common.settings, icon: Symbols.settings_rounded, onActivate: widget.onOpenSettings));

    if (target.program != null) {
      entries.add(_MenuHeader(t.liveTv.cableBox.programSection));
      // 1.6.49 (g)-D: Watch from start leads the programme actions
      // (TiviMate order), shown only when the programme has started
      // on a catch-up channel. Open in external player stays in the
      // channel section below (1.6.42 item-8 gap): a programme-less
      // cell still needs it.
      if (widget.onWatchFromStart != null) {
        entries.add(
          _MenuRow(
            label: t.liveTv.cableBox.watchFromStart,
            icon: Symbols.restart_alt_rounded,
            onActivate: () => widget.onWatchFromStart!(),
          ),
        );
      }
      if (widget.dvrApplies) {
        entries.add(
          _MenuRow(
            label: t.liveTv.cableBox.record,
            icon: Symbols.fiber_manual_record_rounded,
            iconColor: Colors.red,
            onActivate: () => unawaited(widget.onRecord()),
          ),
        );
      }
      entries.add(
        _MenuRow(
          label: t.liveTv.cableBox.programDescription,
          icon: Symbols.description_rounded,
          onActivate: widget.onDescription,
        ),
      );
    }

    entries.add(_MenuHeader(t.liveTv.cableBox.channelSection));
    // 1.6.49 (g)-E: the channel programme-list view, first in the
    // channel section — the same place TiviMate opens its browser.
    entries.add(
      _MenuRow(
        label: t.liveTv.cableBox.channelProgrammes,
        icon: Symbols.list_rounded,
        onActivate: widget.onOpenChannelPrograms,
      ),
    );
    // 1.6.42 (item-8 gap): the external-player row used to live under
    // the programme gate above, so a programme-less channel cell showed
    // no way to open it. It is a channel action, not a programme one —
    // it belongs here, gated only on the IPTV capability.
    if (widget.canOpenExternalPlayer) {
      entries.add(
        _MenuRow(
          label: t.externalPlayer.playInExternalPlayer,
          icon: Symbols.open_in_new_rounded,
          onActivate: () => widget.onOpenExternalPlayer(channel),
        ),
      );
    }
    if (widget.onToggleFavorite != null) {
      entries.add(
        _MenuRow(
          label: widget.isFavorite ? t.liveTv.cableBox.removeFromFavorites : t.liveTv.cableBox.addToFavorites,
          icon: Symbols.star_rounded,
          iconColor: widget.isFavorite ? _accent : null,
          // Stays open: the row flips to Remove/Add so the change is
          // visible; the parent rebuilds the menu with the new state.
          onActivate: () => widget.onToggleFavorite!(channel),
        ),
      );
    }
    if (widget.canHide && widget.onHideChannel != null) {
      entries.add(
        _MenuRow(
          label: t.liveTv.cableBox.hideChannel,
          icon: Symbols.visibility_off_rounded,
          onActivate: () {
            widget.onHideChannel!(channel);
            widget.onClose();
          },
        ),
      );
    }
    if (widget.canAssignEpg) {
      entries.add(
        _MenuRow(
          label: t.liveTv.cableBox.assignEpg,
          icon: Symbols.link_rounded,
          onActivate: () => widget.onAssignEpg(channel),
        ),
      );
    }
    entries.add(
      _MenuRow(
        label: t.liveTv.cableBox.channelOptions,
        icon: Symbols.settings_rounded,
        onActivate: () => widget.onChannelOptionsPage(true),
      ),
    );

    entries.add(_MenuHeader(t.liveTv.cableBox.groupOptions));
    entries.add(
      _MenuRow(
        label: t.liveTv.cableBox.manageVisibility,
        icon: Symbols.visibility_rounded,
        onActivate: widget.onManageVisibility,
      ),
    );
    entries.add(
      _MenuRow(
        label: t.liveTv.cableBox.recordings,
        icon: Symbols.video_library_rounded,
        onActivate: widget.onOpenRecordings,
      ),
    );
    return entries;
  }

  KeyEventResult _handleKeyEvent(FocusNode _, KeyEvent event) {
    final key = event.logicalKey;
    // BACK on the options page goes back to the main page, not out of
    // the menu — checked before the shared BACK branch runs.
    if (key.isBackKey && widget.channelOptionsPage) {
      if (event is KeyDownEvent) widget.onChannelOptionsPage(false);
      return KeyEventResult.handled;
    }
    return cableBoxOverlayKeyEvent(event, widget.onClose, (event) {
      if (!event.isActionable) return KeyEventResult.ignored;
      final rows = _entries().whereType<_MenuRow>().toList(growable: false);
      if (rows.isEmpty) return KeyEventResult.ignored;
      final focused = _focusedIndex.clamp(0, rows.length - 1);
      if (key.isUpKey) {
        setState(() => _focusedIndex = (focused - 1 + rows.length) % rows.length);
        return KeyEventResult.handled;
      }
      if (key.isDownKey) {
        setState(() => _focusedIndex = (focused + 1) % rows.length);
        return KeyEventResult.handled;
      }
      if (key.isSelectKey && event is KeyDownEvent) {
        rows[focused].onActivate();
        return KeyEventResult.handled;
      }
      return KeyEventResult.ignored;
    });
  }

  @override
  Widget build(BuildContext context) {
    final hScale = _hScale(context);
    final entries = _entries();
    final rows = entries.whereType<_MenuRow>().toList(growable: false);
    final focused = rows.isEmpty ? 0 : _focusedIndex.clamp(0, rows.length - 1);
    var rowIndex = -1;
    return Focus(
      focusNode: _focusNode,
      onKeyEvent: _handleKeyEvent,
      child: Material(
        color: _panel,
        borderRadius: BorderRadius.circular(12),
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(vertical: 8 * hScale),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final entry in entries)
                switch (entry) {
                  _MenuHeader(label: final label) => Container(
                    height: 36 * hScale,
                    alignment: Alignment.centerLeft,
                    padding: EdgeInsets.symmetric(horizontal: 20 * _wScale(context)),
                    child: Text(
                      label,
                      style: TextStyle(color: _accent, fontSize: 20 * hScale, fontWeight: FontWeight.w600),
                    ),
                  ),
                  _MenuRow() => Builder(
                    builder: (context) {
                      rowIndex++;
                      final isFocused = rowIndex == focused;
                      return _MenuRowWidget(entry: entry, focused: isFocused, height: 56 * cableBoxGuideSizeFactor() * hScale);
                    },
                  ),
                },
            ],
          ),
        ),
      ),
    );
  }
}

class _MenuRowWidget extends StatelessWidget {
  const _MenuRowWidget({required this.entry, required this.focused, required this.height});

  final _MenuRow entry;
  final bool focused;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: InkWell(
        onTap: entry.onActivate,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          height: height,
          decoration: BoxDecoration(
            color: focused ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            children: [
              AppIcon(entry.icon, size: 24, color: focused ? Colors.black : (entry.iconColor ?? Colors.white)),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  entry.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: focused ? Colors.black : Colors.white,
                    fontSize: 20,
                    fontWeight: focused ? FontWeight.w600 : FontWeight.w400,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// --- Guide options ---------------------------------------------------------
/// Guide-level options opened by the Menu key (TiviMate's guide menu):
/// Manage groups opens the per-connection categories screen (show/hide
/// groups). The channel context menu stays on long-OK. Same Focus/BACK
/// pattern and row sizing as the context menu.
class CableBoxGuideOptions extends StatefulWidget {
  const CableBoxGuideOptions({super.key, required this.onManageGroups, required this.onClose});

  final VoidCallback onManageGroups;
  final VoidCallback onClose;

  @override
  State<CableBoxGuideOptions> createState() => _CableBoxGuideOptionsState();
}

class _CableBoxGuideOptionsState extends State<CableBoxGuideOptions> {
  int _focusedIndex = 0;

  // Explicit focus (see the context menu state): `autofocus: true` is
  // discarded while the guide node holds focus.
  final _focusNode = FocusNode(debugLabel: 'cable_box_guide_options');

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focusNode.requestFocus();
    });
  }

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  List<_MenuEntry> _entries() => [
    _MenuHeader(t.liveTv.cableBox.guideOptions),
    _MenuRow(label: t.liveTv.cableBox.manageGroups, icon: Symbols.groups_rounded, onActivate: widget.onManageGroups),
  ];

  KeyEventResult _handleKeyEvent(FocusNode _, KeyEvent event) {
    return cableBoxOverlayKeyEvent(event, widget.onClose, (event) {
      if (!event.isActionable) return KeyEventResult.ignored;
      final rows = _entries().whereType<_MenuRow>().toList(growable: false);
      if (rows.isEmpty) return KeyEventResult.ignored;
      final focused = _focusedIndex.clamp(0, rows.length - 1);
      if (event.logicalKey.isUpKey) {
        setState(() => _focusedIndex = (focused - 1 + rows.length) % rows.length);
        return KeyEventResult.handled;
      }
      if (event.logicalKey.isDownKey) {
        setState(() => _focusedIndex = (focused + 1) % rows.length);
        return KeyEventResult.handled;
      }
      if (event.logicalKey.isSelectKey && event is KeyDownEvent) {
        rows[focused].onActivate();
        return KeyEventResult.handled;
      }
      return KeyEventResult.ignored;
    });
  }

  @override
  Widget build(BuildContext context) {
    final hScale = _hScale(context);
    final entries = _entries();
    final rows = entries.whereType<_MenuRow>().toList(growable: false);
    final focused = rows.isEmpty ? 0 : _focusedIndex.clamp(0, rows.length - 1);
    var rowIndex = -1;
    return Focus(
      focusNode: _focusNode,
      onKeyEvent: _handleKeyEvent,
      child: Material(
        color: _panel,
        borderRadius: BorderRadius.circular(12),
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(vertical: 8 * hScale),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final entry in entries)
                switch (entry) {
                  _MenuHeader(label: final label) => Container(
                    height: 36 * hScale,
                    alignment: Alignment.centerLeft,
                    padding: EdgeInsets.symmetric(horizontal: 20 * _wScale(context)),
                    child: Text(
                      label,
                      style: TextStyle(color: _accent, fontSize: 20 * hScale, fontWeight: FontWeight.w600),
                    ),
                  ),
                  _MenuRow() => Builder(
                    builder: (context) {
                      rowIndex++;
                      final isFocused = rowIndex == focused;
                      return _MenuRowWidget(entry: entry, focused: isFocused, height: 56 * cableBoxGuideSizeFactor() * hScale);
                    },
                  ),
                },
            ],
          ),
        ),
      ),
    );
  }
}

// --- Search overlay ------------------------------------------------------

/// TiviMate-style search: mic orb left, "Speak to search", search
/// history with a trash button, Channels / Programs shelves, and a
/// detail card for the focused programme on the right. The preview
/// keeps playing behind the opaque overlay (1.6.44: the old 60%
/// black let the guide show through while searching). Voice search
/// is not in this beta — the mic orb says so honestly. Channels match
/// by name; programmes come from the already-loaded guide only (never
/// a new fetch), capped at 30 per shelf. History lives in the
/// device-local `cableBoxGuideSearchHistory` pref, most recent first,
/// capped at 10.
class CableBoxSearchOverlay extends StatefulWidget {
  const CableBoxSearchOverlay({
    super.key,
    required this.channels,
    required this.programsByChannelScope,
    required this.isFavoriteChannel,
    required this.onChannelSelected,
    required this.onProgramSelected,
    required this.onClose,
  });

  final List<LiveTvChannel> channels;
  final Map<String, List<LiveTvProgram>> programsByChannelScope;
  final bool Function(LiveTvChannel channel)? isFavoriteChannel;
  final void Function(LiveTvChannel channel) onChannelSelected;
  final void Function(LiveTvChannel channel, LiveTvProgram program) onProgramSelected;
  final VoidCallback onClose;

  @override
  State<CableBoxSearchOverlay> createState() => _CableBoxSearchOverlayState();
}

enum _SearchShelf { history, channels, programs }

class _CableBoxSearchOverlayState extends State<CableBoxSearchOverlay> {
  static const int _resultCap = 30;
  static const int _historyCap = 10;

  final _searchController = TextEditingController();
  final _searchFocusNode = FocusNode();
  final _overlayFocusNode = FocusNode();
  final _tvTextInputController = TvTextInputController();
  // 1.6.44: the results list follows focus, like the groups list does
  // since 1.6.42 — without a controller the focused row walked off the
  // bottom of the list and Down looked dead. Instant ensureVisible,
  // no smooth-scroll (the pill must be visible on the same frame the
  // focus moves, not chasing it).
  final _resultsScrollController = ScrollController();
  final Map<String, GlobalKey> _rowKeys = {};
  String _query = '';
  List<String> _history = [];
  Map<String, LiveTvChannel> _channelByScopeKey = const {};

  /// 1.6.45 I8: how many times the filter was actually (re)computed
  /// during the current build — the count that proves or kills the
  /// "7 scans per press" claim on-device. A cache hit is not a scan,
  /// so this only increments on a real recompute (query or inputs
  /// changed). Reset per build, logged with the slow-op line only
  /// when the filter is over threshold.
  int _filterEvaluations = 0;

  /// 1.6.45 F3: the filter results are memoized per query — the
  /// getters below used to re-scan the whole catalog on every read
  /// (~7 evaluations per keystroke/Down press: `_activeShelves`,
  /// `_shelfLength`, and `build` each re-read them), which starved
  /// input at Trex scale. The cache is keyed on the normalized query
  /// and invalidated whenever the channel/program inputs change
  /// (see `didUpdateWidget`); a query change invalidates it by key.
  String? _cachedQuery;
  List<LiveTvChannel>? _cachedChannels;
  List<({LiveTvChannel channel, LiveTvProgram program})>? _cachedPrograms;

  void _invalidateFilterCache() {
    _cachedQuery = null;
    _cachedChannels = null;
    _cachedPrograms = null;
  }

  /// Which shelf holds the D-pad focus, or null when the text field
  /// holds it.
  _SearchShelf? _focusedShelf;
  int _focusedIndex = 0;

  @override
  void initState() {
    super.initState();
    _history = SettingsService.instanceOrNull?.read(SettingsService.cableBoxGuideSearchHistory) ?? const [];
    _rebuildChannelIndex();
    // The overlay takes focus explicitly: `autofocus: true` is
    // discarded by the framework when the scope already has a focused
    // child (the guide node), so typing and BACK would keep driving
    // the grid instead of this overlay. An explicit post-frame
    // requestFocus on the search field (same pattern as the other
    // overlays) takes it.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _searchFocusNode.requestFocus();
    });
  }

  @override
  void didUpdateWidget(covariant CableBoxSearchOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.channels, widget.channels)) {
      _rebuildChannelIndex();
      _invalidateFilterCache();
    }
    if (!identical(oldWidget.programsByChannelScope, widget.programsByChannelScope)) {
      _invalidateFilterCache();
    }
  }

  void _rebuildChannelIndex() {
    _channelByScopeKey = {
      for (final channel in widget.channels) liveTvChannelScopeKey(channel): channel,
    };
  }

  @override
  void dispose() {
    // 1.6.45: the search overlay closed.
    MainThreadWatchdog.instance.note('search-close');
    _searchController.dispose();
    _searchFocusNode.dispose();
    _overlayFocusNode.dispose();
    _resultsScrollController.dispose();
    super.dispose();
  }

  List<LiveTvChannel> get _matchedChannels {
    _ensureFilterCache();
    return _cachedChannels ?? const [];
  }

  List<({LiveTvChannel channel, LiveTvProgram program})> get _matchedPrograms {
    _ensureFilterCache();
    return _cachedPrograms ?? const [];
  }

  /// Recompute the filter results once per query (and per input
  /// change). A cache hit returns immediately — the whole-catalog
  /// scan runs at most once per keystroke, never once per read.
  void _ensureFilterCache() {
    final query = _query.trim().toLowerCase();
    if (_cachedQuery == query && _cachedChannels != null && _cachedPrograms != null) return;
    _cachedQuery = query;
    _filterEvaluations++;
    if (query.isEmpty) {
      _cachedChannels = const [];
      _cachedPrograms = const [];
      return;
    }
    final channelMatches = <LiveTvChannel>[];
    for (final channel in widget.channels) {
      if (channelMatches.length >= _resultCap) break;
      if (channel.displayName.toLowerCase().contains(query)) channelMatches.add(channel);
    }
    _cachedChannels = channelMatches;
    final programMatches = <({LiveTvChannel channel, LiveTvProgram program})>[];
    for (final entry in widget.programsByChannelScope.entries) {
      if (programMatches.length >= _resultCap) break;
      final channel = _channelByScopeKey[entry.key];
      if (channel == null) continue;
      for (final program in entry.value) {
        if (programMatches.length >= _resultCap) break;
        if (program.displayTitle.toLowerCase().contains(query)) {
          programMatches.add((channel: channel, program: program));
        }
      }
    }
    _cachedPrograms = programMatches;
  }

  /// Shelves with results, in order, for D-pad movement.
  List<_SearchShelf> get _activeShelves {
    if (_query.trim().isEmpty) return _history.isEmpty ? const [] : const [_SearchShelf.history];
    final shelves = <_SearchShelf>[];
    if (_matchedChannels.isNotEmpty) shelves.add(_SearchShelf.channels);
    if (_matchedPrograms.isNotEmpty) shelves.add(_SearchShelf.programs);
    return shelves;
  }

  int _shelfLength(_SearchShelf shelf) => switch (shelf) {
    _SearchShelf.history => _history.length,
    _SearchShelf.channels => _matchedChannels.length,
    _SearchShelf.programs => _matchedPrograms.length,
  };

  void _focusFirstResult() {
    final shelves = _activeShelves;
    if (shelves.isEmpty) return;
    setState(() {
      _focusedShelf = shelves.first;
      _focusedIndex = 0;
    });
    _overlayFocusNode.requestFocus();
    _ensureFocusedRowVisible();
  }

  GlobalKey _rowKeyFor(_SearchShelf shelf, int index) =>
      _rowKeys.putIfAbsent('${shelf.name}:$index', () => GlobalKey());

  /// Scrolls the focused result into view, in both directions — the
  /// list is a plain SingleChildScrollView + Column, so without this
  /// the highlight moves while the list stays still and walks off the
  /// bottom. Post-frame: the row must have laid out at its new focus
  /// state first. Minimal scroll (only when the row is out of view),
  /// instant — same shape as the 1.6.42 groups-list fix.
  void _ensureFocusedRowVisible() {
    final shelf = _focusedShelf;
    if (shelf == null) return;
    final key = _rowKeys['${shelf.name}:$_focusedIndex'];
    if (key == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final context = key.currentContext;
      if (context == null) return;
      Scrollable.ensureVisible(context, duration: Duration.zero);
    });
  }

  void _focusField() {
    setState(() => _focusedShelf = null);
    _searchFocusNode.requestFocus();
  }

  void _applyQuery(String value) {
    // 1.6.45 I4: the query changed — the #21 freeze happened after
    // search use, with no note for the filter work. Per-keystroke
    // notes are affordable only because of I7 (the ring-file write is
    // debounced; this is a memory update + a deduped channel push).
    MainThreadWatchdog.instance.note('search-filter');
    setState(() {
      _query = value;
      _focusedShelf = null;
    });
  }

  Future<void> _saveQueryToHistory(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return;
    final settings = SettingsService.instanceOrNull;
    if (settings == null) return;
    final updated = <String>[
      trimmed,
      ..._history.where((entry) => entry != trimmed),
    ].take(_historyCap).toList();
    if (mounted) setState(() => _history = updated);
    await settings.write(SettingsService.cableBoxGuideSearchHistory, updated);
  }

  Future<void> _clearHistory() async {
    final settings = SettingsService.instanceOrNull;
    if (settings != null) {
      await settings.write(SettingsService.cableBoxGuideSearchHistory, const <String>[]);
    }
    if (mounted) {
      setState(() {
        _history = [];
        _focusedShelf = null;
      });
      _searchFocusNode.requestFocus();
    }
  }

  void _runHistoryQuery(String query) {
    _searchController.text = query;
    _applyQuery(query);
    _focusFirstResult();
  }

  void _activateFocused() {
    final shelf = _focusedShelf;
    if (shelf == null) return;
    final index = _focusedIndex;
    switch (shelf) {
      case _SearchShelf.history:
        if (index < _history.length) _runHistoryQuery(_history[index]);
      case _SearchShelf.channels:
        final channels = _matchedChannels;
        if (index < channels.length) {
          unawaited(_saveQueryToHistory(_query));
          widget.onChannelSelected(channels[index]);
          widget.onClose();
        }
      case _SearchShelf.programs:
        final programs = _matchedPrograms;
        if (index < programs.length) {
          unawaited(_saveQueryToHistory(_query));
          widget.onProgramSelected(programs[index].channel, programs[index].program);
          widget.onClose();
        }
    }
  }

  LiveTvProgram? _currentProgramFor(LiveTvChannel channel) {
    final programs = widget.programsByChannelScope[liveTvChannelScopeKey(channel)] ?? const <LiveTvProgram>[];
    for (final program in programs) {
      if (program.isCurrentlyAiring) return program;
    }
    return null;
  }

  KeyEventResult _handleKeyEvent(FocusNode _, KeyEvent event) {
    return cableBoxOverlayKeyEvent(event, widget.onClose, (event) {
      final key = event.logicalKey;
      if (!event.isActionable) return KeyEventResult.ignored;
      final shelf = _focusedShelf;
      if (shelf == null) return KeyEventResult.ignored;
      final shelves = _activeShelves;
      if (shelves.isEmpty) return KeyEventResult.ignored;
      final shelfIndex = shelves.indexOf(shelf);
      if (shelfIndex < 0) return KeyEventResult.ignored;
      if (key.isUpKey) {
        if (_focusedIndex > 0) {
          setState(() => _focusedIndex--);
        } else if (shelfIndex > 0) {
          final prev = shelves[shelfIndex - 1];
          setState(() {
            _focusedShelf = prev;
            _focusedIndex = _shelfLength(prev) - 1;
          });
        } else {
          _focusField();
        }
        // 1.6.45 I4: D-pad navigation in the results — the #21 freeze
        // mechanism is a scan storm per press, so each handled press
        // names itself.
        MainThreadWatchdog.instance.note('search-navigate');
        _ensureFocusedRowVisible();
        return KeyEventResult.handled;
      }
      if (key.isDownKey) {
        if (_focusedIndex < _shelfLength(shelf) - 1) {
          setState(() => _focusedIndex++);
        } else if (shelfIndex < shelves.length - 1) {
          setState(() {
            _focusedShelf = shelves[shelfIndex + 1];
            _focusedIndex = 0;
          });
        }
        // 1.6.45 I4: see the Up branch.
        MainThreadWatchdog.instance.note('search-navigate');
        _ensureFocusedRowVisible();
        return KeyEventResult.handled;
      }
      if (key.isSelectKey && event is KeyDownEvent) {
        _activateFocused();
        return KeyEventResult.handled;
      }
      return KeyEventResult.ignored;
    });
  }

  @override
  Widget build(BuildContext context) {
    final wScale = _wScale(context);
    final hScale = _hScale(context);
    final queryEmpty = _query.trim().isEmpty;
    // 1.6.45 I8: time the filter evaluation (threshold 100 ms) and
    // count how many times the getters ran in this build — the
    // on-device proof of the "7 scans per press" claim. Logs only
    // over threshold; the Stopwatch + counter are the whole cost.
    final filterWatch = Stopwatch()..start();
    _filterEvaluations = 0;
    final channels = _matchedChannels;
    final programs = _matchedPrograms;
    final shelves = _activeShelves;
    filterWatch.stop();
    SlowOpLog.instance.record(
      'search-filter',
      filterWatch.elapsedMilliseconds,
      detail: 'scanned=${widget.channels.length} evals=$_filterEvaluations',
    );

    // The focused result's detail card: the focused programme, or the
    // focused channel's currently-airing programme.
    ({LiveTvChannel channel, LiveTvProgram program})? detail;
    final shelf = _focusedShelf;
    if (shelf == _SearchShelf.programs && _focusedIndex < programs.length) {
      detail = programs[_focusedIndex];
    } else if (shelf == _SearchShelf.channels && _focusedIndex < channels.length) {
      final current = _currentProgramFor(channels[_focusedIndex]);
      if (current != null) detail = (channel: channels[_focusedIndex], program: current);
    }

    return Focus(
      focusNode: _overlayFocusNode,
      onKeyEvent: _handleKeyEvent,
      child: Container(
        // 1.6.44: solid beta background (#131619) — the old 60% black
        // let the guide show through while searching.
        color: _bg,
        child: Padding(
          padding: EdgeInsets.all(32 * wScale),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  _MicOrb(
                    onTap: () {
                      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
                        SnackBar(content: Text(t.liveTv.cableBox.voiceSearchNotInBeta)),
                      );
                    },
                  ),
                  SizedBox(width: 16 * wScale),
                  Expanded(
                    child: FocusableTextField(
                      controller: _searchController,
                      focusNode: _searchFocusNode,
                      autofocus: true,
                      tvTextInputController: _tvTextInputController,
                      textInputAction: TextInputAction.search,
                      decoration: InputDecoration(
                        hintText: t.liveTv.cableBox.search,
                        hintStyle: const TextStyle(color: Colors.white54),
                        prefixIcon: const AppIcon(Symbols.search_rounded, color: Colors.white70),
                        filled: true,
                        fillColor: _cell,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: BorderSide.none,
                        ),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      ),
                      onChanged: _applyQuery,
                      onSubmitted: (_) {
                        unawaited(_saveQueryToHistory(_query));
                        _focusFirstResult();
                      },
                      onSelect: _focusFirstResult,
                      // 1.6.46 B1: BACK while the search field is focused
                      // closes the overlay. Without this the field's own
                      // handler swallows the press (the overlay's BACK
                      // handler never sees it while the field has focus).
                      // The IME-dismissed press is B2's half, in
                      // FocusableTextField.
                      onBack: widget.onClose,
                      onNavigateDown: shelves.isEmpty ? null : _focusFirstResult,
                    ),
                  ),
                  SizedBox(width: 16 * wScale),
                  Text(
                    t.liveTv.cableBox.speakToSearch,
                    style: TextStyle(color: Colors.white70, fontSize: 18 * hScale),
                  ),
                ],
              ),
              SizedBox(height: 24 * hScale),
              Expanded(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: SingleChildScrollView(
                        controller: _resultsScrollController,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (queryEmpty) ...[
                              Row(
                                children: [
                                  Text(
                                    t.liveTv.cableBox.searchHistory,
                                    style: TextStyle(
                                      color: _headerBlue,
                                      fontSize: 22 * hScale,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const Spacer(),
                                  IconButton(
                                    icon: const AppIcon(Symbols.delete_rounded, color: Colors.white70),
                                    tooltip: t.common.delete,
                                    onPressed: _history.isEmpty ? null : () => unawaited(_clearHistory()),
                                  ),
                                ],
                              ),
                              if (_history.isEmpty)
                                Padding(
                                  padding: EdgeInsets.only(top: 12 * hScale),
                                  child: Text(
                                    t.liveTv.cableBox.noHistory,
                                    style: TextStyle(color: Colors.white54, fontSize: 18 * hScale),
                                  ),
                                )
                              else
                                for (var i = 0; i < _history.length; i++)
                                  _SearchRow(
                                    key: _rowKeyFor(_SearchShelf.history, i),
                                    label: _history[i],
                                    icon: Symbols.history_rounded,
                                    focused: _focusedShelf == _SearchShelf.history && _focusedIndex == i,
                                    onTap: () => _runHistoryQuery(_history[i]),
                                  ),
                            ] else ...[
                              if (channels.isNotEmpty) ...[
                                _ShelfHeader(label: t.liveTv.cableBox.channels),
                                for (var i = 0; i < channels.length; i++)
                                  _SearchRow(
                                    key: _rowKeyFor(_SearchShelf.channels, i),
                                    label: channels[i].displayName,
                                    icon: null,
                                    channel: channels[i],
                                    isFavorite:
                                        widget.isFavoriteChannel?.call(channels[i]) ?? false,
                                    focused:
                                        _focusedShelf == _SearchShelf.channels && _focusedIndex == i,
                                    onTap: () {
                                      unawaited(_saveQueryToHistory(_query));
                                      widget.onChannelSelected(channels[i]);
                                      widget.onClose();
                                    },
                                  ),
                              ],
                              if (programs.isNotEmpty) ...[
                                _ShelfHeader(label: t.liveTv.cableBox.programs),
                                for (var i = 0; i < programs.length; i++)
                                  _SearchRow(
                                    key: _rowKeyFor(_SearchShelf.programs, i),
                                    label: programs[i].program.displayTitle,
                                    subtitle:
                                        '${programs[i].channel.displayName} • ${_formatTimeRange(programs[i].program)}',
                                    icon: null,
                                    focused:
                                        _focusedShelf == _SearchShelf.programs && _focusedIndex == i,
                                    onTap: () {
                                      unawaited(_saveQueryToHistory(_query));
                                      widget.onProgramSelected(programs[i].channel, programs[i].program);
                                      widget.onClose();
                                    },
                                  ),
                              ],
                              if (channels.isEmpty && programs.isEmpty)
                                Padding(
                                  padding: EdgeInsets.only(top: 12 * hScale),
                                  child: Text(
                                    t.liveTv.cableBox.noMatches(query: _query.trim()),
                                    style: TextStyle(color: Colors.white54, fontSize: 18 * hScale),
                                  ),
                                ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    if (detail != null) ...[
                      SizedBox(width: 24 * wScale),
                      SizedBox(
                        width: 420 * wScale,
                        child: _SearchDetailCard(channel: detail.channel, program: detail.program),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MicOrb extends StatelessWidget {
  const _MicOrb({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      customBorder: const CircleBorder(),
      child: Container(
        width: 56,
        height: 56,
        decoration: const BoxDecoration(color: _accent, shape: BoxShape.circle),
        child: const AppIcon(Symbols.mic_rounded, size: 28, color: Colors.white),
      ),
    );
  }
}

class _ShelfHeader extends StatelessWidget {
  const _ShelfHeader({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 4),
      child: Text(
        label,
        style: const TextStyle(color: _headerBlue, fontSize: 22, fontWeight: FontWeight.w600),
      ),
    );
  }
}

class _SearchRow extends StatelessWidget {
  const _SearchRow({
    super.key,
    required this.label,
    required this.focused,
    required this.onTap,
    this.subtitle,
    this.icon,
    this.channel,
    this.isFavorite = false,
  });

  final String label;
  final String? subtitle;
  final IconData? icon;
  final LiveTvChannel? channel;
  final bool isFavorite;
  final bool focused;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          height: 56,
          decoration: BoxDecoration(
            color: focused ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            children: [
              if (channel != null)
                _SearchChannelLogo(channel: channel!)
              else if (icon != null)
                AppIcon(icon!, size: 24, color: focused ? Colors.black : Colors.white70),
              if (channel != null || icon != null) const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: focused ? Colors.black : Colors.white,
                        fontSize: 18,
                        fontWeight: focused ? FontWeight.w600 : FontWeight.w400,
                      ),
                    ),
                    if (subtitle != null)
                      Text(
                        subtitle!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: focused ? Colors.black54 : Colors.white54,
                          fontSize: 14,
                        ),
                      ),
                  ],
                ),
              ),
              if (isFavorite)
                AppIcon(Symbols.star_rounded, size: 20, color: focused ? Colors.black : _accent),
            ],
          ),
        ),
      ),
    );
  }
}

class _SearchChannelLogo extends StatelessWidget {
  const _SearchChannelLogo({required this.channel});

  final LiveTvChannel channel;

  @override
  Widget build(BuildContext context) {
    final thumb = channel.thumb;
    MediaServerClient? client;
    final serverId = channel.serverId;
    if (thumb != null && thumb.isNotEmpty && serverId != null) {
      client = context.read<MultiServerProvider>().getClientForServer(ServerId(serverId));
    }
    if (thumb != null && thumb.isNotEmpty && client != null) {
      return SizedBox(
        width: 56,
        height: 48,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: OptimizedMediaImage.thumb(
            client: client,
            imagePath: thumb,
            width: 56,
            height: 48,
            fit: BoxFit.contain,
          ),
        ),
      );
    }
    final name = channel.displayName.trim();
    return Container(
      width: 56,
      height: 48,
      decoration: BoxDecoration(color: _cell, borderRadius: BorderRadius.circular(6)),
      alignment: Alignment.center,
      child: Text(
        name.isEmpty ? '?' : name.characters.first.toUpperCase(),
        style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w600),
      ),
    );
  }
}

class _SearchDetailCard extends StatelessWidget {
  const _SearchDetailCard({required this.channel, required this.program});

  final LiveTvChannel channel;
  final LiveTvProgram program;

  @override
  Widget build(BuildContext context) {
    final hScale = _hScale(context);
    final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    final minutesLeft = program.endsAt == null ? null : math.max(0, ((program.endsAt! - now) ~/ 60));
    return Material(
      color: _panel,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              program.displayTitle,
              style: TextStyle(color: Colors.white, fontSize: 24 * hScale, fontWeight: FontWeight.w600),
            ),
            SizedBox(height: 8 * hScale),
            Text(
              channel.displayName,
              style: TextStyle(color: Colors.white70, fontSize: 16 * hScale),
            ),
            SizedBox(height: 4 * hScale),
            Row(
              children: [
                Flexible(
                  child: Text(
                    _formatTimeRange(program),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: _headerBlue, fontSize: 16 * hScale),
                  ),
                ),
                if (minutesLeft != null && program.isCurrentlyAiring) ...[
                  const SizedBox(width: 12),
                  Text(
                    t.liveTv.cableBox.minutesRemaining(minutes: minutesLeft),
                    style: TextStyle(color: Colors.white70, fontSize: 14 * hScale),
                  ),
                ],
              ],
            ),
            if (program.summary != null && program.summary!.isNotEmpty) ...[
              SizedBox(height: 12 * hScale),
              Text(
                program.summary!,
                maxLines: 5,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: Colors.white, fontSize: 16 * hScale, height: 1.4),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
