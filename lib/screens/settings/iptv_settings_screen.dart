import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:provider/provider.dart';

import '../../connection/connection.dart';
import '../../connection/connection_registry.dart';
import '../../profiles/profile_connection_cleanup.dart';
import 'iptv_connection_persistence.dart';
import '../../i18n/app_locale_utils.dart';
import '../../i18n/strings.g.dart';
import '../../media/ids.dart';
import '../../media/iptv_client.dart';
import '../../media/iptv_live_tv.dart';
import '../../services/background_work_diagnostics_service.dart';
import '../../services/device_performance.dart';
import '../../services/download_manager_service.dart';
import '../../services/iptv/iptv_background_sync.dart';
import '../../services/iptv/iptv_catalog_cache.dart';
import '../../services/iptv/panel_reachability_store.dart';
import '../../services/iptv/iptv_epg_sources.dart';
import '../../services/iptv/iptv_refusal_log.dart';
import '../../services/iptv/iptv_search_index.dart';
import '../../services/iptv/xtream_api.dart';
import '../../profiles/active_profile_provider.dart';
import '../../providers/multi_server_provider.dart';
import '../../screens/livetv/live_tv_mini_player.dart';
import '../../screens/profile/profile_teardown.dart';
import '../../services/settings_service.dart' as settings;
import '../../utils/app_logger.dart';
import '../../utils/connectivity_link_type.dart';
import '../../utils/dialogs.dart';
import '../../utils/formatters.dart';
import '../../utils/media_server_http_client.dart' show AbortController;
import '../../utils/snackbar_helper.dart';
import '../../widgets/app_icon.dart';
import '../../widgets/focusable_list_tile.dart';
import '../../widgets/focused_scroll_scaffold.dart';
import '../../widgets/setting_tile.dart';
import '../../widgets/settings_builder.dart';
import '../../widgets/settings_section.dart';
import 'iptv_epg_sources_screen.dart';
import 'add_connection_screen.dart';
import 'iptv_categories_screen.dart';
import 'iptv_refusals_screen.dart';
import 'playback_settings_screen.dart';
import 'settings_utils.dart';

/// IPTV settings area (Settings → IPTV), modelled on TiviMate's Settings.
///
/// One screen for everything IPTV: the connections (M3U + Xtream Codes),
/// per-connection channel-group enable/disable, playlist refresh, the
/// guide/catch-up badge, the EPG / TV guide settings (days, interval,
/// past days, update on start, time offset, manual update/clear), and a
/// link to the player settings IPTV uses. Every row here is wired to real
/// behaviour — nothing is a dead toggle.
/// Things TiviMate has that PlenTV cannot do yet (recording, multi-view,
/// a parental PIN) are deliberately left out; see IPTV_FIXES_NOTES.md.
/// The EPG update-time label (PlezTV 1.2.0, §3.3): minutes after
/// midnight as HH:MM, or Off for -1.
String _updateTimeLabel(int minutes) {
  if (minutes < 0) return t.iptv.epgUpdateTimeOff;
  return '${(minutes ~/ 60).toString().padLeft(2, '0')}:${(minutes % 60).toString().padLeft(2, '0')}';
}

class IptvSettingsScreen extends StatelessWidget {
  const IptvSettingsScreen({super.key, this.backgroundWorkDiagnosticsService});

  /// Injectable diagnostics service for tests; defaults to the singleton.
  final BackgroundWorkDiagnosticsService? backgroundWorkDiagnosticsService;

  @override
  Widget build(BuildContext context) {
    return FocusedScrollScaffold(
      title: Text(t.iptv.title),
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          sliver: SliverToBoxAdapter(child: Text(t.iptv.intro, style: Theme.of(context).textTheme.bodyMedium)),
        ),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          sliver: SliverToBoxAdapter(
            child: SettingsGroup(
              title: t.iptv.connections,
              children: [
                _IptvConnectionsList(),
                // 1.2.19, L-23: a panel remembered unreachable on this
                // network shows its verdict here with a manual Retry.
                const _PanelReachabilityTile(),
                SettingNavigationTile(
                  icon: Symbols.add_link_rounded,
                  title: t.iptv.addConnection,
                  subtitle: t.iptv.addConnectionDescription,
                  onTap: () {
                    final active = context.read<ActiveProfileProvider>().active;
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => AddConnectionScreen(targetProfile: active)),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
        const SliverPadding(padding: EdgeInsets.only(top: 24)),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          sliver: SliverToBoxAdapter(
            child: SettingsGroup(
              title: t.iptv.playlist,
              children: [
                SettingNavigationTile(
                  icon: Symbols.refresh_rounded,
                  title: t.iptv.refreshPlaylists,
                  subtitle: t.iptv.refreshPlaylistsDescription,
                  onTap: () => _refreshPlaylists(context),
                ),
                // Build #23: the catalog (channels, movies, series) is
                // synced to a local index once and searched locally —
                // how often it re-downloads, plus a manual refresh.
                SettingSelectionTile<int>(
                  pref: settings.SettingsService.iptvCatalogSyncIntervalHours,
                  // Build v1.0.13 (R4): the periodic job follows the
                  // interval — a change re-registers it (update, so the
                  // schedule is preserved); manual-only cancels it.
                  onAfterWrite: (hours) => IptvBackgroundSync.applyInterval(hours),
                  icon: Symbols.schedule_rounded,
                  title: t.iptv.catalogSyncInterval,
                  subtitleBuilder: (hours) => hours == 0
                      ? t.iptv.epgManualOnly
                      : hours == 168
                          ? t.iptv.catalogSyncWeekly
                          : t.iptv.epgHoursCount(n: hours),
                  options: [6, 12, 24, 168, 0]
                      .map(
                        (hours) => DialogOption(
                          value: hours,
                          title: hours == 0
                              ? t.iptv.epgManualOnly
                              : hours == 168
                                  ? t.iptv.catalogSyncWeekly
                                  : t.iptv.epgHoursCount(n: hours),
                        ),
                      )
                      .toList(),
                ),
                SettingNavigationTile(
                  icon: Symbols.sync_rounded,
                  title: t.iptv.catalogSyncNow,
                  subtitle: t.iptv.catalogSyncNowDescription,
                  onTap: () => _syncCatalogNow(context),
                ),
                // 1.2.7 (two modes, the owner 2026-11-13 ~14:19 EST): "Low RAM"
                // (default, first install — only the categories turned on
                // are stored) or "Instant search" (opt-in — the whole
                // catalog is stored, more RAM + a larger cache file).
                // Picking a mode flips the prune switch and re-syncs
                // every Xtream catalog in the same progress dialog
                // "Sync catalog now" uses, so the memos, disk cache and
                // search index agree under the new mode.
                SettingSelectionTile<String>(
                  pref: settings.SettingsService.iptvCatalogMode,
                  onAfterWrite: (mode) => _applyCatalogMode(context, mode),
                  icon: Symbols.memory_rounded,
                  title: t.iptv.catalogMode,
                  subtitleBuilder: (mode) => mode == IptvClient.catalogModeInstantSearch
                      ? t.iptv.catalogModeInstantSearchDescription
                      : t.iptv.catalogModeLowRamDescription,
                  options: [
                    DialogOption(
                      value: IptvClient.catalogModeLowRam,
                      title: t.iptv.catalogModeLowRam,
                      subtitle: t.iptv.catalogModeLowRamDescription,
                    ),
                    DialogOption(
                      value: IptvClient.catalogModeInstantSearch,
                      title: t.iptv.catalogModeInstantSearch,
                      subtitle: t.iptv.catalogModeInstantSearchDescription,
                    ),
                  ],
                ),
                const _CatalogCacheSizeTile(),
                // 1.2.19, L-43: the one-tap "Low-end mode" preset.
                _LowEndModeTile(
                  onCatalogModeChanged: (context, mode) => _applyCatalogMode(context, mode),
                ),
                _BackgroundSyncTile(
                  diagnostics: backgroundWorkDiagnosticsService,
                ),
                // 1.2.19 (L-42): Wi-Fi-only large downloads — off by
                // default (mobile data is the working path: home WiFi
                // is Trex-blocked). On, the feed and the catalog sync
                // defer large types on metered links and say so in
                // the last-run tile instead of failing silently.
                SettingSwitchTile(
                  pref: settings.SettingsService.iptvLargeDownloadsWifiOnly,
                  icon: Symbols.wifi_rounded,
                  title: t.iptv.largeDownloadsWifiOnly,
                  subtitle: t.iptv.largeDownloadsWifiOnlyDescription,
                ),
                // 1.4.4: pause IPTV downloads while a stream plays — off by
                // default (downloads keep running while you watch).
                SettingSwitchTile(
                  pref: settings.SettingsService.iptvPauseDownloadsWhileWatching,
                  icon: Symbols.pause_rounded,
                  title: t.iptv.pauseDownloadsWhileWatching,
                  subtitle: t.iptv.pauseDownloadsWhileWatchingDescription,
                ),
                // 1.4.61: download run timeout — how long one native run
                // may transfer before it pauses and picks up where it left
                // off. 2 minutes by default; longer runs need fewer pauses
                // on slow connections. A change applies to downloads
                // started after it; a running download keeps its old
                // timeout. (The write reaches the native config through
                // SettingsMutationService, like the Wi-Fi-only policy.)
                SettingSelectionTile<int>(
                  pref: settings.SettingsService.iptvDownloadRunTimeoutMinutes,
                  icon: Symbols.timer_rounded,
                  title: t.iptv.downloadRunTimeout,
                  subtitleBuilder: (minutes) => t.iptv.downloadRunTimeoutDescription(minutes: minutes),
                  options: [
                    for (final minutes in DownloadManagerService.downloadRunTimeoutMinutesOptions)
                      DialogOption(
                        value: minutes,
                        title: t.iptv.downloadRunTimeoutMinutes(minutes: minutes),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SliverPadding(padding: EdgeInsets.only(top: 24)),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          sliver: SliverToBoxAdapter(
            child: SettingsGroup(
              title: t.iptv.guideAndCatchUp,
              children: [
                SettingSwitchTile(
                  pref: settings.SettingsService.iptvShowCatchUpBadge,
                  icon: Symbols.history_rounded,
                  title: t.iptv.showCatchUpBadge,
                  subtitle: t.iptv.showCatchUpBadgeDescription,
                ),
              ],
            ),
          ),
        ),
        const SliverPadding(padding: EdgeInsets.only(top: 24)),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          sliver: SliverToBoxAdapter(
            child: ValueListenableBuilder<String>(
              // The User-Agent row's subtitle shows the resolved value, so
              // it must rebuild when the custom text changes too — not
              // just when the choice changes (the selection tile only
              // listens to the choice pref).
              valueListenable: settings.SettingsService.instance.listenable(
                settings.SettingsService.iptvXtreamUserAgentCustom,
              ),
              builder: (_, _, _) => SettingsGroup(
                title: t.iptv.xtreamSection,
                children: [
                  SettingSelectionTile<String>(
                    pref: settings.SettingsService.iptvXtreamUserAgent,
                    icon: Symbols.badge_rounded,
                    title: t.iptv.xtreamUserAgent,
                    subtitleBuilder: _xtreamUserAgentSubtitle,
                    options: [
                      DialogOption(value: XtreamUserAgent.choicePlayer, title: t.iptv.xtreamUserAgentPlayer),
                      DialogOption(value: XtreamUserAgent.choiceVlc, title: t.iptv.xtreamUserAgentVlc),
                      DialogOption(
                        value: XtreamUserAgent.choiceSmarters,
                        title: t.iptv.xtreamUserAgentSmarters,
                      ),
                      DialogOption(
                        value: XtreamUserAgent.choiceBrowser,
                        title: t.iptv.xtreamUserAgentBrowser,
                      ),
                      DialogOption(value: XtreamUserAgent.choiceCustom, title: t.iptv.xtreamUserAgentCustom),
                    ],
                  ),
                  ValueListenableBuilder<String>(
                    valueListenable: settings.SettingsService.instance.listenable(
                      settings.SettingsService.iptvXtreamUserAgent,
                    ),
                    builder: (_, choice, _) {
                      if (choice != XtreamUserAgent.choiceCustom) return const SizedBox.shrink();
                      return SettingTextTile(
                        pref: settings.SettingsService.iptvXtreamUserAgentCustom,
                        icon: Symbols.edit_rounded,
                        title: t.iptv.xtreamUserAgentCustomTitle,
                        emptyHint: t.iptv.xtreamUserAgentCustomHint,
                        emptyError: t.iptv.xtreamUserAgentCustomEmpty,
                      );
                    },
                  ),
                  // The refusal log is about the Xtream connection, so its
                  // row lives in this section (not its own group — a group
                  // titled "Connection refusals" holding a row titled the
                  // same would say it twice).
                  const _RefusalsTile(),
                ],
              ),
            ),
          ),
        ),
        const SliverPadding(padding: EdgeInsets.only(top: 24)),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          sliver: SliverToBoxAdapter(
            child: SettingsGroup(
              title: t.iptv.epgSection,
              children: [
                SettingSelectionTile<int>(
                  pref: settings.SettingsService.iptvEpgDaysToLoad,
                  icon: Symbols.calendar_month_rounded,
                  title: t.iptv.epgDaysToLoad,
                  subtitleBuilder: (days) => t.iptv.epgDaysCount(n: days),
                  options: [1, 2, 3, 4, 7]
                      .map((days) => DialogOption(value: days, title: t.iptv.epgDaysCount(n: days)))
                      .toList(),
                ),
                SettingSelectionTile<int>(
                  pref: settings.SettingsService.iptvEpgUpdateIntervalHours,
                  icon: Symbols.schedule_rounded,
                  title: t.iptv.epgUpdateInterval,
                  subtitleBuilder: (hours) =>
                      hours == 0 ? t.iptv.epgManualOnly : t.iptv.epgHoursCount(n: hours),
                  options: [6, 12, 24, 0]
                      .map(
                        (hours) => DialogOption(
                          value: hours,
                          title: hours == 0 ? t.iptv.epgManualOnly : t.iptv.epgHoursCount(n: hours),
                        ),
                      )
                      .toList(),
                ),
                SettingSelectionTile<int>(
                  pref: settings.SettingsService.iptvEpgPastDays,
                  icon: Symbols.history_rounded,
                  title: t.iptv.epgPastDays,
                  subtitleBuilder: (days) =>
                      days == 0 ? t.iptv.epgPastDaysNone : t.iptv.epgDaysCount(n: days),
                  options: [0, 1, 2, 3, 7]
                      .map(
                        (days) => DialogOption(
                          value: days,
                          title: days == 0 ? t.iptv.epgPastDaysNone : t.iptv.epgDaysCount(n: days),
                        ),
                      )
                      .toList(),
                ),
                SettingSwitchTile(
                  pref: settings.SettingsService.iptvEpgUpdateOnStart,
                  icon: Symbols.rocket_launch_rounded,
                  title: t.iptv.epgUpdateOnStart,
                  subtitle: t.iptv.epgUpdateOnStartDescription,
                ),
                SettingSelectionTile<int>(
                  pref: settings.SettingsService.iptvEpgTimeOffsetMinutes,
                  icon: Symbols.timelapse_rounded,
                  title: t.iptv.epgTimeOffset,
                  subtitleBuilder: (minutes) =>
                      minutes == 0 ? t.iptv.epgNoOffset : t.iptv.epgOffsetMinutes(n: minutes),
                  options: [-120, -60, -30, 0, 30, 60, 120]
                      .map(
                        (minutes) => DialogOption(
                          value: minutes,
                          title: minutes == 0 ? t.iptv.epgNoOffset : t.iptv.epgOffsetMinutes(n: minutes),
                        ),
                      )
                      .toList(),
                ),
                SettingSelectionTile<int>(
                  pref: settings.SettingsService.iptvEpgUpdateTimeMinutes,
                  icon: Symbols.schedule_rounded,
                  title: t.iptv.epgUpdateTime,
                  subtitleBuilder: _updateTimeLabel,
                  options: [-1, 0, 120, 240, 360]
                      .map((minutes) => DialogOption(value: minutes, title: _updateTimeLabel(minutes)))
                      .toList(),
                ),
                SettingSwitchTile(
                  pref: settings.SettingsService.iptvEpgUpdateOnPlaylistChange,
                  icon: Symbols.sync_rounded,
                  title: t.iptv.epgUpdateOnPlaylistChange,
                  subtitle: t.iptv.epgUpdateOnPlaylistChangeDescription,
                ),
                _WorkingNavigationTile(
                  icon: Symbols.refresh_rounded,
                  title: t.iptv.epgUpdateNow,
                  subtitle: t.iptv.epgUpdateNowDescription,
                  onTap: () => _updateEpgNow(context),
                ),
                SettingNavigationTile(
                  icon: Symbols.delete_sweep_rounded,
                  title: t.iptv.epgClearGuide,
                  subtitle: t.iptv.epgClearGuideDescription,
                  onTap: () => _clearEpgGuide(context),
                ),
                const _EpgLastUpdatedTile(),
            // 1.6.32, D4: the loaded guide's counts — the referent for
            // "the counts above" in the Update-now dialog, which
            // previously pointed at counts that did not exist here.
            const _EpgGuideCountsTile(),
              ],
            ),
          ),
        ),
        const SliverPadding(padding: EdgeInsets.only(top: 24)),
        const SliverPadding(
          padding: EdgeInsets.symmetric(horizontal: 16),
          sliver: SliverToBoxAdapter(child: _EpgSourcesGroup()),
        ),
        const SliverPadding(padding: EdgeInsets.only(top: 24)),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          sliver: SliverToBoxAdapter(
            child: SettingsGroup(
              title: t.iptv.player,
              children: [
                SettingNavigationTile(
                  icon: Symbols.play_circle_rounded,
                  title: t.iptv.playerSettings,
                  subtitle: t.iptv.playerSettingsDescription,
                  destinationBuilder: (context) => const PlaybackSettingsScreen(),
                ),
              ],
            ),
          ),
        ),
        const SliverPadding(padding: EdgeInsets.only(top: 24)),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          sliver: SliverToBoxAdapter(
            child: SettingsGroup(
              title: t.iptv.miniPlayerTitle,
              children: [const _MiniPlayerDiagnosticTile()],
            ),
          ),
        ),
        const SliverPadding(padding: EdgeInsets.only(bottom: 24)),
      ],
    );
  }

  /// Subtitle for the Xtream User-Agent row: the UA string that will
  /// actually be sent, so Custom shows the custom text — or "Custom · VLC"
  /// when the custom text is blank, which is the fallback the resolver
  /// applies. Reads the custom pref synchronously; the row rebuilds when
  /// the choice or the custom text changes (see the group wrapper above).
  String _xtreamUserAgentSubtitle(String choice) {
    final custom = settings.SettingsService.instance.read(settings.SettingsService.iptvXtreamUserAgentCustom);
    final resolved = XtreamUserAgent.resolve(choice, custom);
    return choice == XtreamUserAgent.choiceCustom && custom.trim().isEmpty
        ? '${t.iptv.xtreamUserAgentCustom} · $resolved'
        : resolved;
  }

  /// Drop every IPTV client's in-memory catalog so the next Live TV /
  /// Library load re-fetches channels, movies and series from the
  /// provider. A rebind would recreate every server's client (including
  /// Plex/Jellyfin); this only touches IPTV. The EPG cache is busted too
  /// (TiviMate's "update on playlist change": a refreshed playlist gets a
  /// fresh guide with it).
  /// "Sync catalog now" (build #23): a manual refresh of the local
  /// search index — the popup the owner asked for, "refreshing Trex details"
  /// while it loads all the titles for movies, TV (series) and
  /// channels. The dialog shows per-type progress, Cancel stops it
  /// (already-synced types stay), and dismissing it leaves the sync
  /// running in the background.
  Future<void> _syncCatalogNow(BuildContext context) async {
    final registry = context.read<ConnectionRegistry>();
    final multiServer = context.read<MultiServerProvider>();
    final connections = await registry.list();
    final clients = <IptvClient>[];
    for (final connection in connections) {
      if (connection is! XtreamConnection) continue;
      final client = multiServer.getClientForServer(ServerId(connection.id));
      if (client is IptvClient) clients.add(client);
    }
    if (!context.mounted) return;
    if (clients.isEmpty) {
      showSuccessSnackBar(context, t.iptv.noConnections);
      return;
    }
    await showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (_) => _CatalogSyncDialog(clients: clients),
    );
  }

  /// Apply a picked catalog mode (1.2.7, two modes): flip the prune
  /// switch, then re-sync every Xtream catalog so the memos, disk cache
  /// and search index agree under the new mode — the same forced sync
  /// "Sync catalog now" runs, in the same progress dialog (per-type
  /// progress, Cancel stops it, dismissing leaves it running in the
  /// background). Picking the mode that is already active changes
  /// nothing, so it skips the re-sync. A switch with no IPTV
  /// connections just saves the mode; it applies on the next sync. M3U
  /// playlists keep their raw cached text in both modes (the prune
  /// governs the Xtream catalog stores).
  Future<void> _applyCatalogMode(BuildContext context, String mode) async {
    // Already on this mode: the switch already matches, so a re-sync
    // would re-download the whole catalog for nothing.
    if ((mode == IptvClient.catalogModeInstantSearch) == !IptvClient.pruneHiddenCatalogRows) return;
    // 1.2.19, L-31: confirm BEFORE flipping anything — the flip
    // re-downloads the whole catalog (~1.5 GB) with per-type progress in
    // the sync dialog that follows. On a metered connection the dialog
    // says so plainly. The setting tile already wrote the new mode
    // (onAfterWrite runs after the write), so a Cancel puts the setting
    // back to the mode the runtime prune flag still holds — otherwise
    // the setting and the catalog would disagree until the next sync.
    final onCellular = await _isCellularOnly();
    if (!context.mounted) return;
    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: true,
      builder: (context) => AlertDialog(
        title: Text(t.iptv.catalogRedownloadConfirmTitle),
        content: Text(
          onCellular
              ? t.iptv.catalogRedownloadConfirmCellular
              : t.iptv.catalogRedownloadConfirm,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(t.common.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(t.iptv.catalogRedownloadConfirmAction),
          ),
        ],
      ),
    );
    if (!context.mounted) return;
    if (confirmed != true) {
      final settingsService = await settings.SettingsService.getInstance();
      await settingsService.write(
        settings.SettingsService.iptvCatalogMode,
        IptvClient.pruneHiddenCatalogRows
            ? IptvClient.catalogModeLowRam
            : IptvClient.catalogModeInstantSearch,
      );
      return;
    }
    IptvClient.applyCatalogMode(mode);
    final registry = context.read<ConnectionRegistry>();
    final multiServer = context.read<MultiServerProvider>();
    final connections = await registry.list();
    final clients = <IptvClient>[];
    for (final connection in connections) {
      if (connection is! XtreamConnection) continue;
      final client = multiServer.getClientForServer(ServerId(connection.id));
      if (client is IptvClient) clients.add(client);
    }
    if (!context.mounted) return;
    if (clients.isEmpty) {
      showSuccessSnackBar(context, t.iptv.catalogModeNoConnections);
      return;
    }
    await showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (_) => _CatalogSyncDialog(clients: clients),
    );
  }

  /// Whether the current link is cellular-only (1.2.19, L-31 metered
  /// guard). An unreadable link reads as unmetered — the confirm dialog
  /// still appears, just without the mobile-data warning. Never throws.
  Future<bool> _isCellularOnly() async {
    try {
      final results = await Connectivity().checkConnectivity();
      return results.isCellularOnly;
    } catch (_) {
      return false;
    }
  }

  Future<void> _refreshPlaylists(BuildContext context) async {
    final registry = context.read<ConnectionRegistry>();
    final multiServer = context.read<MultiServerProvider>();
    final connections = await registry.list();
    for (final connection in connections) {
      if (connection is! M3uConnection && connection is! XtreamConnection) continue;
      final client = multiServer.getClientForServer(ServerId(connection.id));
      if (client is IptvClient) {
        client.clearCatalogCache();
        final liveTv = client.liveTv;
        if (liveTv is IptvLiveTvSupport) await liveTv.refreshEpgCache();
      }
    }
    if (!context.mounted) return;
    showSuccessSnackBar(context, t.iptv.refreshDone);
  }

  /// "Update now" (1.2.3 RC2): bust every IPTV client's EPG cache AND
  /// load its feeds once, then report the outcome in a dialog — so the
  /// action earns its message instead of claiming "Guide updated" for
  /// a cache clear that downloads nothing. A feed that fails is named
  /// (denied / not answering / loaded-but-empty), not hidden behind a
  /// success snackbar. The fetch is deferred no longer: the guide's
  /// next build serves what this just downloaded.
  ///
  /// The dialog is shown unawaited on purpose: the caller (the working
  /// tile) must finish — and clear its spinner — as soon as the report
  /// APPEARS, not when the user dismisses it. 1.6.32, D2: when a feed
  /// is still downloading in the background, the tile instead keeps
  /// its spinner until the download settles (below) — the dialog shows
  /// the live progress meanwhile, so the download is visible in both
  /// places.
  Future<void> _updateEpgNow(BuildContext context) async {
    final registry = context.read<ConnectionRegistry>();
    final multiServer = context.read<MultiServerProvider>();
    final connections = await registry.list();
    final reports = <({
      String name,
      List<IptvEpgFeedOutcome> outcomes,
      bool feedRefreshBackground,
      int channelsTotal,
      IptvLiveTvSupport support,
    })>[];
    final backgroundSupports = <IptvLiveTvSupport>[];
    for (final connection in connections) {
      if (connection is! M3uConnection && connection is! XtreamConnection) continue;
      final client = multiServer.getClientForServer(ServerId(connection.id));
      final liveTv = client?.liveTv;
      if (liveTv is IptvLiveTvSupport) {
        final result = await liveTv.updateEpgNow();
        reports.add((
          name: connection.displayName,
          outcomes: result.feedOutcomes,
          feedRefreshBackground: result.feedRefreshBackground,
          channelsTotal: result.channelsTotal,
          support: liveTv,
        ));
        if (result.feedRefreshBackground) backgroundSupports.add(liveTv);
      }
    }
    if (!context.mounted) return;
    if (reports.isEmpty) {
      showSuccessSnackBar(context, t.iptv.noConnections);
      return;
    }
    unawaited(
      showDialog<void>(
        context: context,
        builder: (context) => _EpgUpdateNowDialog(reports: reports),
      ),
    );
    // 1.6.32, D2: keep the tile spinner until the background download
    // finishes — the dialog shows live progress meanwhile, and the tile
    // behind it keeps spinning until the guide actually lands.
    if (backgroundSupports.isNotEmpty) {
      await Future.wait(backgroundSupports.map((s) => s.waitForFeedRefresh()));
    }
  }


  /// "Clear guide": empty every IPTV client's EPG cache and leave the
  /// guide empty (hour placeholders) until the next refresh.
  Future<void> _clearEpgGuide(BuildContext context) async {
    final registry = context.read<ConnectionRegistry>();
    final multiServer = context.read<MultiServerProvider>();
    final connections = await registry.list();
    for (final connection in connections) {
      if (connection is! M3uConnection && connection is! XtreamConnection) continue;
      final client = multiServer.getClientForServer(ServerId(connection.id));
      final liveTv = client?.liveTv;
      if (liveTv is IptvLiveTvSupport) await liveTv.clearEpgCache();
    }
    if (!context.mounted) return;
    showSuccessSnackBar(context, t.iptv.epgCleared);
  }
}

/// The "Update now" report dialog (1.2.3), stateful since 1.6.32 (D2):
/// while a feed is still downloading in the background, the dialog
/// polls the in-flight feed progress (the same getter the Reload row
/// polls) and shows a spinner + downloaded bytes under the report —
/// before this the dialog had no progress at all, and the tile behind
/// it had already cleared its spinner, so a background download was
/// invisible everywhere. When the download settles, the row says so.
/// Match counts (1.6.32, D3) come from the cached channel list, so the
/// outcome lines name "matched X of Y channels" instead of only the
/// feed's own size.
class _EpgUpdateNowDialog extends StatefulWidget {
  const _EpgUpdateNowDialog({required this.reports});

  final List<({
    String name,
    List<IptvEpgFeedOutcome> outcomes,
    bool feedRefreshBackground,
    int channelsTotal,
    IptvLiveTvSupport support,
  })> reports;

  @override
  State<_EpgUpdateNowDialog> createState() => _EpgUpdateNowDialogState();
}

class _EpgUpdateNowDialogState extends State<_EpgUpdateNowDialog> {
  Timer? _progressTimer;

  /// In-flight feed progress per background support (keyed by the
  /// support's feed cache key), and the keys whose download settled.
  final _feedProgress = <String, ({int received, int? totalBytes})>{};
  final _downloadFinished = <String>{};

  /// Consecutive polls with no progress change (1.6.32): the timer
  /// stops after 10 of these (5 s of stall) once at least one report
  /// has been seen — a stalled download leaves the last bytes on
  /// screen instead of polling forever. Before the first report the
  /// timer keeps running (the download is still starting). This also
  /// keeps `pumpAndSettle` working: a periodic timer never settles,
  /// so an unbounded poll would hang any test that pumps while the
  /// dialog is open.
  var _unchangedTicks = 0;

  List<IptvLiveTvSupport> get _backgroundSupports => [
    for (final report in widget.reports)
      if (report.feedRefreshBackground) report.support,
  ];

  @override
  void initState() {
    super.initState();
    if (_backgroundSupports.isEmpty) return;
    _progressTimer = Timer.periodic(const Duration(milliseconds: 500), (_) => _pollFeedProgress());
  }

  void _pollFeedProgress() {
    if (!mounted) return;
    var changed = false;
    for (final support in _backgroundSupports) {
      final key = support.xtreamFeedCacheKey;
      if (_downloadFinished.contains(key)) continue;
      final progress = support.feedDownloadProgress(key);
      if (progress != null) {
        if (_feedProgress[key] != progress) {
          _feedProgress[key] = progress;
          changed = true;
        }
      } else if (!support.hasInFlightFeedLoad) {
        // No bytes in flight and no load running: the download settled.
        _downloadFinished.add(key);
        changed = true;
      }
      // No progress yet but a load is running: the download started
      // and no bytes have arrived — the row shows a bare spinner.
    }
    if (changed) {
      _unchangedTicks = 0;
      setState(() {});
    } else if (_feedProgress.isNotEmpty) {
      // A download that stops producing bytes for 5 s is stalled —
      // stop polling and leave the last bytes on screen. (Before the
      // first report, keep polling: the download is still starting.)
      if (++_unchangedTicks >= 10) {
        _progressTimer?.cancel();
        _progressTimer = null;
      }
    }
    if (_downloadFinished.length == _backgroundSupports.length) {
      _progressTimer?.cancel();
      _progressTimer = null;
    }
  }

  @override
  void dispose() {
    _progressTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(t.iptv.epgUpdateNow),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final report in widget.reports) ...[
            if (widget.reports.length > 1)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(report.name, style: Theme.of(context).textTheme.titleSmall),
              ),
            // 1.4.4 F6: the outcomes below are the previous feed's —
            // the fresh feed is still downloading in the background.
            if (report.feedRefreshBackground)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(t.iptv.epgReloadFeedRefreshingBackground),
              ),
            if (report.feedRefreshBackground) _liveProgressRow(report.support),
            if (report.outcomes.isEmpty)
              Text(t.iptv.epgUpdated)
            else
              for (final outcome in report.outcomes)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text(epgFeedOutcomeLine(outcome, report.channelsTotal)),
                ),
          ],
        ],
      ),
      actions: [TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(t.common.ok))],
    );
  }

  /// The live progress row for one background download (1.6.32, D2):
  /// a spinner + downloaded bytes while it runs, a finished line when
  /// it settles, a bare spinner before the first bytes arrive.
  Widget _liveProgressRow(IptvLiveTvSupport support) {
    final key = support.xtreamFeedCacheKey;
    final progress = _feedProgress[key];
    final finished = _downloadFinished.contains(key);
    final String text;
    if (finished) {
      text = t.iptv.epgUpdateNowDownloadFinished;
    } else if (progress == null) {
      text = t.iptv.epgUpdateNowDownloading;
    } else {
      final receivedText = ByteFormatter.formatBytes(progress.received);
      final detail =
          (progress.totalBytes != null && progress.totalBytes! > 0)
              ? t.iptv.catalogSyncProgressOf(
                  received: receivedText,
                  total: ByteFormatter.formatBytes(progress.totalBytes!),
                )
              : receivedText;
      text = t.iptv.epgUpdateNowDownloadingBytes(detail: detail);
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          if (!finished)
            const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
          if (!finished) const SizedBox(width: 8),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }
}

/// A navigation tile that shows a spinner while its async action runs
/// (1.2.3: Update now must show it is working, not just clear the
/// cache and claim success). Taps while running are ignored. The
/// settings screen is a StatelessWidget, so the working state lives
/// here instead of on the screen.
class _WorkingNavigationTile extends StatefulWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Future<void> Function() onTap;

  const _WorkingNavigationTile({required this.icon, required this.title, required this.subtitle, required this.onTap});

  @override
  State<_WorkingNavigationTile> createState() => _WorkingNavigationTileState();
}

class _WorkingNavigationTileState extends State<_WorkingNavigationTile> {
  var _working = false;

  @override
  Widget build(BuildContext context) {
    return SettingNavigationTile(
      icon: widget.icon,
      title: widget.title,
      subtitle: widget.subtitle,
      trailing: _working
          ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
          : null,
      onTap: () async {
        if (_working) return;
        setState(() => _working = true);
        try {
          await widget.onTap();
        } finally {
          if (mounted) setState(() => _working = false);
        }
      },
    );
  }
}


/// "Connection refusals" row (build #27): opens the refusal log. The
/// subtitle is the count (or the empty line); it rebuilds when a refusal
/// lands because it listens to the log's notifier.
class _RefusalsTile extends StatefulWidget {
  const _RefusalsTile();

  @override
  State<_RefusalsTile> createState() => _RefusalsTileState();
}

class _RefusalsTileState extends State<_RefusalsTile> {
  @override
  void initState() {
    super.initState();
    unawaited(IptvRefusalLog.instance.ensureLoaded());
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<List<IptvRefusalEntry>>(
      valueListenable: IptvRefusalLog.instance.entriesNotifier,
      builder: (context, entries, _) {
        return SettingNavigationTile(
          icon: Symbols.block_rounded,
          title: t.iptv.refusalsTitle,
          subtitle: entries.isEmpty ? t.iptv.refusalsEmpty : t.iptv.refusalsCount(n: entries.length),
          destinationBuilder: (context) => const IptvRefusalsScreen(),
        );
      },
    );
  }
}

/// "Refreshing Trex details" popup (build #23): a manual catalog sync
/// with per-type progress (Live TV / Movies / TV Series) and a Cancel
/// button. The sync runs in the background even if the dialog is
/// dismissed (barrier-dismissible); Cancel aborts between types and
/// already-synced types stay. Done closes it once every type has
/// finished or been skipped.
class _CatalogSyncDialog extends StatefulWidget {
  const _CatalogSyncDialog({required this.clients});

  final List<IptvClient> clients;

  @override
  State<_CatalogSyncDialog> createState() => _CatalogSyncDialogState();
}

class _CatalogSyncDialogState extends State<_CatalogSyncDialog> {
  final _abort = AbortController();
  final _progress = <String, IptvSearchSyncProgress>{};
  // 1.6.32, D1: when each type's download started, for the elapsed /
  // rate line — the first 'fetching' report is the fetch start.
  final _fetchStartedAt = <String, DateTime>{};
  bool _done = false;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    unawaited(_run());
  }

  Future<void> _run() async {
    var failed = false;
    for (final client in widget.clients) {
      if (_abort.isAborted) break;
      try {
        final result = await client.syncSearchIndex(
          force: true,
          abort: _abort,
          onProgress: (p) {
            if (!mounted) return;
            setState(() {
              if (p.phase == 'fetching' && !_fetchStartedAt.containsKey(p.type)) {
                _fetchStartedAt[p.type] = DateTime.now();
              }
              _progress[p.type] = p;
            });
          },
        );
        // A per-type fetch failure is recorded in the result's skipped
        // map, not thrown — without this the dialog said "Catalog
        // synced" with every row reading "failed" (the owner, 2026-11-11:
        // manual refresh, all three types timed out). `hasFailure`
        // (v1.0.16) is the rule: a skipped type is a failure except
        // 'up-to-date' and 'partial-kept' — a warm-partial refuse keeps
        // the landed rows, so the footer must read Done, not Failed.
        if (result.hasFailure) {
          failed = true;
        }
      } catch (_) {
        // Aborted between types, or a client-level failure: the other
        // types/clients keep their last state; the dialog reports it.
        failed = true;
      }
    }
    if (!mounted) return;
    setState(() {
      _done = true;
      _failed = failed;
    });
  }

  String _typeLabel(String type) => switch (type) {
    IptvSearchIndex.typeLive => t.iptv.catalogSyncLive,
    IptvSearchIndex.typeMovie => t.iptv.catalogSyncMovies,
    _ => t.iptv.catalogSyncSeries,
  };

  String _phaseText(IptvSearchSyncProgress p) {
    // 1.6.34 (P-02): a manual sync joining a sync already running
    // renders as a waiting line, not a spinner.
    if (p.phase == 'waiting') return t.iptv.catalogSyncWaiting;
    if (p.phase == 'done') return p.partial ? '${p.rows} · partial' : '${p.rows}';
    // 'partial-kept' reads as 'partial' on the row (v1.0.16): the type
    // kept its landed rows and the row already read "partial" on a
    // refuse — the distinct reason is for the footer, not the row.
    // 1.2.19, L-14: 'tier-skipped' reads in plain words, not as a code.
    // 'storage-full' (1.2.19 L-20) reads as plain words, not the raw key.
    if (p.phase == 'skipped') {
      if (p.reason == 'partial-kept') return 'partial';
      if (p.reason == 'tier-skipped') return t.iptv.syncSkippedLowMemory;
      if (p.reason == 'storage-full') return t.iptv.syncSkippedStorageFull;
      // 1.6.34 (P-15): a deferred series is coming, not skipped — the
      // follow-up syncs it in the background after the first frame.
      if (p.reason == 'deferred') return t.iptv.syncDeferredSeries;
      return p.reason ?? '';
    }
    // 1.6.11 (background sync): download percent while fetching, so
    // the load shows movement instead of "…" for minutes.
    if (p.phase == 'fetching') {
      final total = p.totalBytes;
      final received = p.receivedBytes;
      if (total != null && total > 0 && received != null) {
        return '${(received * 100 ~/ total).clamp(0, 100)}%';
      }
      return '…';
    }
    if (p.phase == 'writing') return '${p.rows}…';
    return '';
  }

  /// The progress bar + detail line under a type row while it is
  /// downloading (1.6.32, D1): the old dialog showed only a 20px
  /// spinner and '…' — no bar, no percentage, no byte count — because
  /// the provider sends no Content-Length and the phase text only
  /// renders a percentage when the total is known. The bar is
  /// determinate when the total is known and indeterminate (animated)
  /// when it is not, and the line always names bytes received, the
  /// rate, and the elapsed time, so a minutes-long first-run download
  /// reads as progress, not as stuck.
  Widget? _progressSubtitle(String type) {
    final p = _progress[type];
    if (p == null || p.phase != 'fetching') return null;
    final received = p.receivedBytes;
    if (received == null) return null;
    final total = p.totalBytes;
    final value = (total != null && total > 0) ? (received / total).clamp(0.0, 1.0) : null;
    final startedAt = _fetchStartedAt[type];
    final elapsed = startedAt == null ? Duration.zero : DateTime.now().difference(startedAt);
    // Rate needs at least a second of elapsed time, or the first
    // report divides by ~0 and reads absurd.
    final rate = elapsed.inMilliseconds >= 1000 ? received * 1000 ~/ elapsed.inMilliseconds : null;
    final receivedText = ByteFormatter.formatBytes(received);
    String detail;
    if (total != null && total > 0) {
      detail = t.iptv.catalogSyncProgressOf(received: receivedText, total: ByteFormatter.formatBytes(total));
      if (rate != null) detail += ' · ${ByteFormatter.formatBytes(rate)}/s';
    } else {
      detail = t.iptv.catalogSyncProgressUnknown(received: receivedText);
      if (rate != null) detail += ' · ${ByteFormatter.formatBytes(rate)}/s';
      detail += ' · ${_formatElapsed(elapsed)}';
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(height: 4),
        LinearProgressIndicator(value: value),
        const SizedBox(height: 4),
        Text(detail, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }

  String _formatElapsed(Duration d) {
    final minutes = d.inMinutes;
    final seconds = d.inSeconds % 60;
    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AlertDialog(
      title: Text(t.iptv.catalogSyncTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final type in IptvSearchIndex.types)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(_typeLabel(type)),
              subtitle: _progressSubtitle(type),
              trailing: _progress[type] == null
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                  : Text(_phaseText(_progress[type]!), style: theme.textTheme.bodyMedium),
            ),
          if (_done)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                _failed ? t.iptv.catalogSyncFailed : t.iptv.catalogSyncDone,
                style: theme.textTheme.bodyMedium,
              ),
            ),
        ],
      ),
      actions: [
        if (!_done)
          TextButton(
            onPressed: () {
              _abort.abort();
              Navigator.of(context).pop();
            },
            child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
          )
        else
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(MaterialLocalizations.of(context).okButtonLabel),
          ),
      ],
    );
  }
}

/// "IPTV cache size" status row (build #23): how big the local catalog
/// is — the search index file plus the disk catalogs across all IPTV
/// connections. Not tappable — it is a status, not an action. Rebuilds
/// when the first Xtream client's index state changes (a sync finishing
/// updates the size).
class _CatalogCacheSizeTile extends StatefulWidget {
  const _CatalogCacheSizeTile();

  @override
  State<_CatalogCacheSizeTile> createState() => _CatalogCacheSizeTileState();
}

class _CatalogCacheSizeTileState extends State<_CatalogCacheSizeTile> {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final multiServer = context.watch<MultiServerProvider>();
    final clients = [
      for (final id in multiServer.serverIds)
        multiServer.getClientForServer(ServerId(id)),
    ].whereType<IptvClient>().toList();
    final notifier = clients.isNotEmpty ? clients.first.searchIndexStateNotifier : null;
    return ValueListenableBuilder<IptvSearchIndexState>(
      valueListenable: notifier ?? ValueNotifier(const IptvSearchIndexState.empty()),
      builder: (context, state, _) {
        return FutureBuilder<int>(
          future: _totalCacheBytes(clients),
          builder: (context, snapshot) {
            final bytes = snapshot.data ?? 0;
            final size = bytes == 0 ? t.iptv.catalogCacheEmpty : ByteFormatter.formatBytes(bytes);
            final counts = state.totalRows == 0
                ? ''
                : ' · ${state.rowCounts[IptvSearchIndex.typeLive] ?? 0} / '
                    '${state.rowCounts[IptvSearchIndex.typeMovie] ?? 0} / '
                    '${state.rowCounts[IptvSearchIndex.typeSeries] ?? 0}';
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                crossAxisAlignment: .start,
                children: [
                  AppIcon(Symbols.storage_rounded, fill: 1),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: .start,
                      children: [
                        Text(t.iptv.catalogCacheSize, style: theme.textTheme.titleMedium),
                        const SizedBox(height: 2),
                        Text('$size$counts', style: theme.textTheme.bodyMedium),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<int> _totalCacheBytes(List<IptvClient> clients) async {
    var total = await IptvSearchIndex.totalFileSizeBytes();
    const cache = IptvCatalogDiskCache();
    for (final client in clients) {
      total += await cache.sizeBytes(client.connection.id);
    }
    return total;
  }
}

/// "Background sync" status tile (build v1.0.13, R4.3): the last
/// periodic background run — when it ran, what happened — plus the
/// background-work diagnostics verdict when the OS is deferring the
/// job, so a run that never lands explains itself instead of looking
/// broken. Not tappable — it is a status, not an action. Re-reads the
/// last-run record whenever a run writes one (via
/// [IptvBackgroundSync.lastRunVersion]).
/// 1.2.19, L-23: one row per IPTV connection whose panel is remembered
/// unreachable on this network (24 h verdict). Plain words + a manual
/// Retry: clears the verdict and re-runs the health probe now. Renders
/// nothing when no verdict is active.
class _PanelReachabilityTile extends StatefulWidget {
  const _PanelReachabilityTile();

  @override
  State<_PanelReachabilityTile> createState() => _PanelReachabilityTileState();
}

class _PanelReachabilityTileState extends State<_PanelReachabilityTile> {
  late Future<List<({Connection connection, String networkId, DateTime recordedAt})>> _verdicts;
  bool _retrying = false;

  @override
  void initState() {
    super.initState();
    _verdicts = _loadVerdicts();
  }

  Future<List<({Connection connection, String networkId, DateTime recordedAt})>> _loadVerdicts() async {
    final registry = context.read<ConnectionRegistry>();
    final connections = await registry.watchConnections().first;
    final iptv = connections
        .where((c) => c is M3uConnection || c is XtreamConnection)
        .toList(growable: false);
    final networkId = await PanelReachabilityStore.currentNetworkId();
    final found = <({Connection connection, String networkId, DateTime recordedAt})>[];
    for (final connection in iptv) {
      final verdict = await PanelReachabilityStore.readVerdict(connectionId: connection.id);
      if (verdict == null || verdict.networkId != networkId) continue;
      if (DateTime.now().difference(verdict.recordedAt) >= PanelReachabilityStore.verdictTtl) continue;
      found.add((connection: connection, networkId: verdict.networkId, recordedAt: verdict.recordedAt));
    }
    return found;
  }

  Future<void> _retry(String connectionId) async {
    setState(() => _retrying = true);
    await PanelReachabilityStore.clearVerdict(connectionId: connectionId);
    if (!mounted) return;
    // 1.4.3 G3: the manual Retry also clears the 403 breaker for this
    // connection. Clearing the verdict alone would leave the breaker's
    // in-memory flag holding the panel shut for the rest of its
    // cooldown, so the retry the owner just asked for would fire
    // nothing. A deliberate retry re-fires once.
    final client = context.read<MultiServerProvider>().getClientForServer(ServerId(connectionId));
    if (client is IptvClient) client.clear403Cooldown();
    await context.read<MultiServerProvider>().checkServerHealth();
    if (!mounted) return;
    setState(() {
      _retrying = false;
      _verdicts = _loadVerdicts();
    });
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<({Connection connection, String networkId, DateTime recordedAt})>>(
      future: _verdicts,
      builder: (context, snapshot) {
        final verdicts = snapshot.data ?? const [];
        if (verdicts.isEmpty) return const SizedBox.shrink();
        final theme = Theme.of(context);
        return Column(
          children: [
            for (final verdict in verdicts)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const AppIcon(Symbols.wifi_off_rounded, fill: 1),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            t.iptv.panelUnreachableTitle(name: verdict.connection.displayName),
                            style: theme.textTheme.titleMedium,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            t.iptv.panelUnreachableBody(
                              when: _when(verdict.recordedAt),
                              network: verdict.networkId,
                            ),
                            style: theme.textTheme.bodyMedium,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    TextButton(
                      onPressed: _retrying ? null : () => _retry(verdict.connection.id),
                      child: Text(t.common.retry),
                    ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }

  String _when(DateTime recordedAt) => DateFormat.MMMd(
        LocaleSettings.currentLocale.intlLocaleName,
      ).add_jm().format(recordedAt);
}

/// 1.2.19, L-43: the one-tap "Low-end mode" preset row. On: applies the
/// T1/T2 defaults (Low RAM catalog, 1-day guide, reduced effects) and
/// routes the catalog-mode change through the confirm + re-sync flow.
/// On again: restores the snapshotted settings the same way. The row's
/// subtitle follows the snapshot pref, so it updates when the preset is
/// applied or restored.
///
/// Edge case, documented: if the user cancels the catalog-mode confirm,
/// the other two toggles stay applied and the row still reads On — the
/// snapshot is the restore source, and restoring is a no-op for the
/// catalog mode that never changed.
class _LowEndModeTile extends StatefulWidget {
  const _LowEndModeTile({required this.onCatalogModeChanged});

  /// Routes a catalog-mode change through the confirm + re-sync flow.
  final Future<void> Function(BuildContext context, String mode) onCatalogModeChanged;

  @override
  State<_LowEndModeTile> createState() => _LowEndModeTileState();
}

class _LowEndModeTileState extends State<_LowEndModeTile> {
  bool _busy = false;

  Future<void> _toggle() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final settingsService = await settings.SettingsService.getInstance();
      if (settingsService.isLowEndModeActive) {
        final restoredMode = await settingsService.restoreLowEndModePreset();
        if (!mounted) return;
        await widget.onCatalogModeChanged(context, restoredMode);
      } else {
        await settingsService.applyLowEndModePreset();
        if (!mounted) return;
        await widget.onCatalogModeChanged(context, IptvClient.catalogModeLowRam);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SettingValueBuilder<String>(
      pref: settings.SettingsService.lowEndModeSnapshot,
      builder: (context, snapshot, _) {
        final active = snapshot.isNotEmpty;
        return SettingNavigationTile(
          icon: Symbols.speed_rounded,
          title: t.iptv.lowEndMode,
          subtitle: active ? t.iptv.lowEndModeOn : t.iptv.lowEndModeOff,
          onTap: _busy ? null : _toggle,
        );
      },
    );
  }
}

class _BackgroundSyncTile extends StatefulWidget {
  const _BackgroundSyncTile({this.diagnostics});

  final BackgroundWorkDiagnosticsService? diagnostics;

  @override
  State<_BackgroundSyncTile> createState() => _BackgroundSyncTileState();
}

class _BackgroundSyncTileState extends State<_BackgroundSyncTile> {
  Map<String, Object?>? _record;
  bool _loaded = false;

  BackgroundWorkDiagnosticsService get _diagnostics =>
      widget.diagnostics ?? BackgroundWorkDiagnosticsService.instance;

  @override
  void initState() {
    super.initState();
    _load();
    IptvBackgroundSync.lastRunVersion.addListener(_load);
  }

  @override
  void dispose() {
    IptvBackgroundSync.lastRunVersion.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    final record = await IptvBackgroundSync.readLastRun();
    if (!mounted) return;
    setState(() {
      _record = record;
      _loaded = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListenableBuilder(
      listenable: _diagnostics,
      builder: (context, _) {
        final status = _diagnostics.status;
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            crossAxisAlignment: .start,
            children: [
              AppIcon(Symbols.schedule_rounded, fill: 1),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: .start,
                  children: [
                    Text(t.iptv.backgroundSync, style: theme.textTheme.titleMedium),
                    const SizedBox(height: 2),
                    Text(_summaryLine(), style: theme.textTheme.bodyMedium),
                    // 1.2.19, L-35: the partial counts say how many types
                    // failed, not why — say it in plain words under the
                    // summary.
                    if (_lastSyncFailedReason() != null) ...[
                      const SizedBox(height: 2),
                      Text(_lastSyncFailedReason()!, style: theme.textTheme.bodyMedium),
                    ],
                    // 1.2.19, L-14: on the survival tier there is no
                    // background sync — say plainly that the catalog can
                    // be stale.
                    if (DevicePerformance.isSurvivalMode) ...[
                      const SizedBox(height: 2),
                      Text(
                        t.iptv.survivalSyncNote,
                        style: theme.textTheme.bodyMedium,
                      ),
                    ],
                    if (_diagnostics.isSupported && status.probed && !status.isHealthy) ...[
                      const SizedBox(height: 2),
                      Text(_verdictLine(status), style: theme.textTheme.bodyMedium),
                    ],
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  String _summaryLine() {
    final record = _record;
    if (!_loaded) return '';
    if (record == null) return t.iptv.backgroundSyncNever;
    final ranAtMs = record['ranAtMs'] as int?;
    final date = ranAtMs == null
        ? ''
        : DateFormat.MMMd(LocaleSettings.currentLocale.intlLocaleName).add_jm().format(
              DateTime.fromMillisecondsSinceEpoch(ranAtMs),
            );
    final skipped = record['skipped'] as String?;
    final outcome = switch (skipped) {
      'playing' => t.iptv.backgroundSyncSkippedPlaying,
      'already-running' => t.iptv.backgroundSyncSkippedRunning,
      'load-failed' => t.iptv.backgroundSyncSkippedLoad,
      // L-20: refused below 200 MB free — plain words, not the raw key.
      'storage-full' => t.iptv.syncSkippedStorageFullDetail,
      _ => _outcomeSummary(record),
    };
    if (date.isEmpty) return outcome;
    return '${t.iptv.backgroundSyncLastRun(date: date)} \u00b7 $outcome';
  }

  /// Plain-words failure line for the last run (1.2.19, L-35): the
  /// partial counts say how many types failed, not why. The record's
  /// `retry` flag means a transport failure (the panel did not answer);
  /// a failed outcome without it means the panel answered with an
  /// error. Null when the last run did not fail.
  String? _lastSyncFailedReason() {
    final record = _record;
    if (record == null) return null;
    final connections = record['connections'];
    var failed = 0;
    if (connections is Map) {
      for (final outcomes in connections.values) {
        if (outcomes is! Map) continue;
        for (final outcome in outcomes.values) {
          if (outcome == 'failed') failed++;
        }
      }
    }
    if (failed == 0) return null;
    if (record['retry'] == true) return t.iptv.lastSyncFailedNoAnswer;
    return t.iptv.lastSyncFailedError;
  }

  String _outcomeSummary(Map<String, Object?> record) {
    final connections = record['connections'];
    var synced = 0;
    var failed = 0;
    var deferred = 0;
    var total = 0;
    if (connections is Map) {
      for (final outcomes in connections.values) {
        if (outcomes is! Map) continue;
        for (final outcome in outcomes.values) {
          total++;
          if (outcome == 'synced' || outcome == 'up-to-date') {
            synced++;
          } else if (outcome == 'failed') {
            failed++;
          } else if (outcome == 'metered-deferred') {
            deferred++;
          }
        }
      }
    }
    if (total == 0) return t.iptv.backgroundSyncNoConnections;
    // 1.2.19 (L-4/L-42): a deferred type is neither synced nor failed
    // — it is waiting for an unmetered link. Name it, or a fully
    // deferred run would read as a silent partial.
    if (deferred > 0 && synced + failed == 0) return t.iptv.backgroundSyncMeteredDeferred;
    if (failed == 0 && synced == total) return t.iptv.backgroundSyncAllSynced;
    if (deferred == 0) return t.iptv.backgroundSyncPartial(synced: synced, failed: failed);
    return '${t.iptv.backgroundSyncPartial(synced: synced, failed: failed)} · ${t.iptv.backgroundSyncMeteredDeferred}';
  }

  String _verdictLine(BackgroundWorkStatus status) {
    if (status.isBlocked) return t.downloads.backgroundWarning.statusBlocked;
    return t.downloads.backgroundWarning.statusDegraded;
  }
}

/// "Last updated" status lines for the EPG section (1.1.2 D9): the stored
/// timestamp of the last EPG fetch that stored a programme across all IPTV
/// clients ("Last updated", or "Never" before the first load), plus the
/// stored timestamp of the last fetch ATTEMPT ("Last attempt: ...") — an
/// attempt that failed or returned empty still stamps the attempt line,
/// so the two can never be confused again. Not tappable — it is a status,
/// not an action.
class _EpgLastUpdatedTile extends StatelessWidget {
  const _EpgLastUpdatedTile();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ValueListenableBuilder<String>(
      valueListenable: settings.SettingsService.instance.listenable(
        settings.SettingsService.iptvEpgLastUpdated,
      ),
      builder: (context, stamp, _) {
        final updated = DateTime.tryParse(stamp);
        final text = updated == null
            ? t.iptv.epgNeverUpdated
            : '${DateFormat.MMMd(LocaleSettings.currentLocale.intlLocaleName).format(updated)} · '
                  '${formatClockTime(updated, is24Hour: MediaQuery.alwaysUse24HourFormatOf(context))}';
        // 1.1.2 D9: the attempt line is its own listenable — a fetch that
        // failed or returned empty stamps the attempt without touching
        // "Last updated" above. The full line is one Text widget
        // ("Last attempt: ...") so the bare "Never" finder in the
        // settings test still matches only the data line above.
        return ValueListenableBuilder<String>(
          valueListenable: settings.SettingsService.instance.listenable(
            settings.SettingsService.iptvEpgLastAttempt,
          ),
          builder: (context, attemptStamp, _) {
            final attempted = DateTime.tryParse(attemptStamp);
            final attemptText = attempted == null
                ? t.iptv.epgNeverUpdated
                : '${DateFormat.MMMd(LocaleSettings.currentLocale.intlLocaleName).format(attempted)} · '
                      '${formatClockTime(attempted, is24Hour: MediaQuery.alwaysUse24HourFormatOf(context))}';
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                crossAxisAlignment: .start,
                children: [
                  AppIcon(Symbols.update_rounded, fill: 1),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: .start,
                      children: [
                        Text(t.iptv.epgLastUpdated, style: theme.textTheme.titleMedium),
                        const SizedBox(height: 2),
                        Text(text, style: theme.textTheme.bodyMedium),
                        const SizedBox(height: 4),
                        Text(
                          t.iptv.epgLastAttemptLine(stamp: attemptText),
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

/// The loaded guide's counts row (1.6.32, D4): "X programmes · Y
/// channels" from the last feed load — the referent for "the counts
/// above" in the Update-now dialog, which previously pointed at
/// counts that did not exist on this screen. Reads the persisted
/// counts pref (written when a feed lands), so it survives a restart.
/// Before the first load it reads "No guide loaded yet" — not a bare
/// "Never", so the settings test's one-"Never" finder (the Last
/// updated line) keeps matching exactly one widget.
class _EpgGuideCountsTile extends StatelessWidget {
  const _EpgGuideCountsTile();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ValueListenableBuilder<String>(
      valueListenable: settings.SettingsService.instance.listenable(
        settings.SettingsService.iptvEpgLastGuideCounts,
      ),
      builder: (context, counts, _) {
        final parts = counts.split('|');
        final channels = parts.length == 2 ? int.tryParse(parts[0]) : null;
        final programs = parts.length == 2 ? int.tryParse(parts[1]) : null;
        final text = (channels == null || programs == null)
            ? t.iptv.epgGuideCountsEmpty
            : t.iptv.epgSourceStatusDetail(programs: programs, channels: channels);
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            crossAxisAlignment: .start,
            children: [
              AppIcon(Symbols.bar_chart_rounded, fill: 1),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: .start,
                  children: [
                    Text(t.iptv.epgGuideCounts, style: theme.textTheme.titleMedium),
                    const SizedBox(height: 2),
                    Text(text, style: theme.textTheme.bodyMedium),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// "Mini-player" diagnostic (build #15): what the last Live TV tune did —
/// which channel, which backend (mpv / ExoPlayer), whether a first frame
/// was ever reported, how the surface was revealed, and whether the native
/// video rect was sent. If the video is black again, this row names the
/// failed step instead of another "still black". Not tappable — a status.
class _MiniPlayerDiagnosticTile extends StatelessWidget {
  const _MiniPlayerDiagnosticTile();

  String _revealLine(LiveTvMiniPlayerDiagnostic diagnostic) {
    final ms = diagnostic.msToReveal;
    return switch (diagnostic.reveal) {
      LiveTvMiniPlayerReveal.event => t.iptv.miniPlayerRevealEvent(ms: ms ?? 0),
      LiveTvMiniPlayerReveal.latch => t.iptv.miniPlayerRevealLatch(ms: ms ?? 0),
      LiveTvMiniPlayerReveal.watchdog => t.iptv.miniPlayerRevealWatchdog(ms: ms ?? 0),
      LiveTvMiniPlayerReveal.none => t.iptv.miniPlayerRevealNone,
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final diagnostic = LiveTvMiniPlayerController.lastDiagnostic;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppIcon(Symbols.live_tv_rounded, fill: 1),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(t.iptv.miniPlayerTitle, style: theme.textTheme.titleMedium),
                const SizedBox(height: 2),
                if (diagnostic == null)
                  Text(t.iptv.miniPlayerNone, style: theme.textTheme.bodyMedium)
                else ...[
                  Text(
                    t.iptv.miniPlayerChannel(channel: diagnostic.channelName, backend: diagnostic.backend),
                    style: theme.textTheme.bodyMedium,
                  ),
                  Text(_revealLine(diagnostic), style: theme.textTheme.bodyMedium),
                  Text(
                    diagnostic.restartObserved ? t.iptv.miniPlayerRestartYes : t.iptv.miniPlayerRestartNo,
                    style: theme.textTheme.bodyMedium,
                  ),
                  Text(
                    diagnostic.videoRectSent ? t.iptv.miniPlayerRectYes : t.iptv.miniPlayerRectNo,
                    style: theme.textTheme.bodyMedium,
                  ),
                  if (diagnostic.videoRect != null)
                    Text(
                      t.iptv.miniPlayerRectValues(rect: diagnostic.videoRect!),
                      style: theme.textTheme.bodyMedium,
                    ),
                  if (diagnostic.failReason != null)
                    Text(
                      t.iptv.miniPlayerFailReason(reason: diagnostic.failReason!),
                      style: theme.textTheme.bodyMedium,
                    ),
                  // 1.6.52 (a1): what the tune actually decoded with, which
                  // video output was active, how the rect wait ended, how
                  // long video took to arrive, and whether the memo
                  // forced software decode.
                  if (diagnostic.decoderName != null)
                    Text(
                      t.iptv.miniPlayerDecoder(decoder: diagnostic.decoderName!),
                      style: theme.textTheme.bodyMedium,
                    ),
                  if (diagnostic.voTarget != null)
                    Text(
                      t.iptv.miniPlayerVo(vo: diagnostic.voTarget!),
                      style: theme.textTheme.bodyMedium,
                    ),
                  if (diagnostic.rectWaitOutcome != null)
                    Text(
                      t.iptv.miniPlayerRectOutcome(outcome: diagnostic.rectWaitOutcome!),
                      style: theme.textTheme.bodyMedium,
                    ),
                  if (diagnostic.msToFirstVideoPacket != null)
                    Text(
                      t.iptv.miniPlayerTimeToVideo(ms: diagnostic.msToFirstVideoPacket!),
                      style: theme.textTheme.bodyMedium,
                    ),
                  if (diagnostic.memoForced) Text(t.iptv.miniPlayerMemoForced, style: theme.textTheme.bodyMedium),
                  if (diagnostic.surfaceReadyAtOpen != null)
                    Text(
                      t.iptv.miniPlayerSurfaceReady(ready: diagnostic.surfaceReadyAtOpen! ? 'yes' : 'no'),
                      style: theme.textTheme.bodyMedium,
                    ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The user's IPTV connections, live from the registry. Each row shows the
/// user-given name plus its source label (M3U / Xtream Codes) and how many
/// categories are turned off; tapping one opens the Categories screen for
/// that connection (build #15, item 5).
class _IptvConnectionsList extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final registry = context.read<ConnectionRegistry>();
    return StreamBuilder<List<Connection>>(
      stream: registry.watchConnections(),
      builder: (context, snapshot) {
        final connections = (snapshot.data ?? const <Connection>[])
            .where((c) => c is M3uConnection || c is XtreamConnection)
            .toList(growable: false);
        if (connections.isEmpty) {
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Column(
              crossAxisAlignment: .start,
              children: [
                Text(t.iptv.noConnections, style: Theme.of(context).textTheme.titleSmall),
                const SizedBox(height: 2),
                Text(t.iptv.noConnectionsHint, style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          );
        }
        return Column(
          children: [
            for (final connection in connections) ...[
              _IptvConnectionTile(connection: connection),
              // 1.6.35 (issue #11): the delete button lives UNDERNEATH
              // each connection — the only way to remove an IPTV
              // connection. A three-dot menu would hide it; the tile
              // above keeps opening Categories.
              _IptvConnectionRemoveButton(connection: connection, connections: connections),
              if (connection is XtreamConnection || connection is M3uConnection)
                _HiddenChannelsTile(connection: connection),
              if (connection is XtreamConnection)
                _IptvCatalogDiagnostics(connection: connection),
            ],
          ],
        );
      },
    );
  }
}

/// EPG sources, one row per IPTV connection (PlezTV 1.2.0, §3.1): each
/// row opens the sources screen for that connection (provider guide +
/// added XMLTV sources, Reload TV details, Channels without guide).
/// Hidden entirely when there are no IPTV connections.
class _EpgSourcesGroup extends StatelessWidget {
  const _EpgSourcesGroup();

  @override
  Widget build(BuildContext context) {
    final registry = context.read<ConnectionRegistry>();
    return StreamBuilder<List<Connection>>(
      stream: registry.watchConnections(),
      builder: (context, snapshot) {
        final connections = (snapshot.data ?? const <Connection>[])
            .where((c) => c is M3uConnection || c is XtreamConnection)
            .toList(growable: false);
        if (connections.isEmpty) return const SizedBox.shrink();
        return SettingsGroup(
          title: t.iptv.epgSourcesTitle,
          children: [
            for (final connection in connections)
              SettingNavigationTile(
                icon: Symbols.rss_feed_rounded,
                title: connection.displayName,
                subtitle: t.iptv.epgSourcesDescription,
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => IptvEpgSourcesScreen(connection: connection)),
                  );
                },
              ),
          ],
        );
      },
    );
  }
}

class _IptvConnectionTile extends StatelessWidget {
  final Connection connection;

  const _IptvConnectionTile({required this.connection});

  String get _sourceLabel => switch (connection) {
    M3uConnection() => 'M3U',
    XtreamConnection() => 'Xtream Codes',
    _ => connection.displayLabel,
  };

  String _subtitle(BuildContext context) {
    final (ids, initials) = switch (connection) {
      M3uConnection(:final hiddenCategoryIds, :final hiddenCategoryInitials) =>
        (hiddenCategoryIds.length, hiddenCategoryInitials.length),
      XtreamConnection(:final hiddenCategoryIds, :final hiddenCategoryInitials) =>
        (hiddenCategoryIds.length, hiddenCategoryInitials.length),
      _ => (0, 0),
    };
    // Both lists hide categories — the initials hide whole groups at once
    // — so "All categories on" is only true when BOTH are empty.
    final filter = switch ((ids, initials)) {
      (0, 0) => t.iptv.categoriesAllOn,
      (_, 0) => t.iptv.categoriesOff(count: ids),
      (0, _) => t.iptv.groupsOff(count: initials),
      (_, _) => '${t.iptv.categoriesOff(count: ids)} · ${t.iptv.groupsOff(count: initials)}',
    };
    // 1.6.35 (issue #11): two connections can share a name, a username
    // and a URL, so the subtitle names the added date — the one field
    // that tells the twins apart — and the expired state. The manager's
    // unfiltered auth-error set, not the provider's visibility-filtered
    // one: a hidden connection is still expired.
    final addedDate = DateFormat.yMMMd(
      LocaleSettings.currentLocale.intlLocaleName,
    ).format(connection.createdAt.toLocal());
    final expired = context.select<MultiServerProvider, bool>(
      (p) => p.serverManager.authErrorServerIds.contains(connection.id),
    );
    final parts = ['$_sourceLabel · ${t.explore.detail.addedOn(date: addedDate)}'];
    if (expired) parts.add(t.iptv.sessionExpired);
    parts.add(filter);
    return parts.join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    return SettingNavigationTile(
      icon: Symbols.live_tv_rounded,
      title: connection.displayName,
      subtitle: _subtitle(context),
      // Build #15, item 5: the tile opens the ONE Categories screen for
      // this connection. Toggles there apply immediately (persist + swap
      // in place), so there is no result to handle and no rebind.
      onTap: () {
        Navigator.of(
          context,
        ).push(MaterialPageRoute(builder: (_) => IptvCategoriesScreen(connection: connection)));
      },
    );
  }
}

/// Delete button underneath one IPTV connection (1.6.35, issue #11):
/// the only way to remove an IPTV connection. Runs the shared
/// [removeIptvConnectionEverywhere] routine — registry row, runtime
/// client, catalog, guide, favorites and downloads — then settles the
/// session so the Live TV tab re-derives (gone when the last IPTV
/// connection goes) or the active profile rebinds. The invented local
/// profile named after the connection is NOT touched here: deleting it
/// is the user's choice in Profiles, not a consequence of removing a
/// connection.
class _IptvConnectionRemoveButton extends StatefulWidget {
  final Connection connection;

  /// Every IPTV connection in the list, for the confirmation tail: a
  /// same-name twin still working, or the last IPTV connection.
  final List<Connection> connections;

  const _IptvConnectionRemoveButton({required this.connection, required this.connections});

  @override
  State<_IptvConnectionRemoveButton> createState() => _IptvConnectionRemoveButtonState();
}

class _IptvConnectionRemoveButtonState extends State<_IptvConnectionRemoveButton> {
  var _busy = false;

  /// The current removal phase's label, for the progress dialog (1.6.36,
  /// issue #13). Removing a Trex-scale connection takes seconds; the
  /// dialog names what is being cleared instead of leaving a dead
  /// screen. The label is a [ValueNotifier] because the button itself
  /// unmounts the moment the registry row goes (the list is a
  /// StreamBuilder on the registry), so the dialog must own its own
  /// state — the button's `setState` cannot carry it.
  String _progressLabel(IptvRemovalStep? step) => switch (step) {
    null || IptvRemovalStep.removingConnection => t.iptv.removeConnectionProgressRemoving,
    IptvRemovalStep.stoppingService => t.iptv.removeConnectionProgressStopping,
    IptvRemovalStep.clearingSearch => t.iptv.removeConnectionProgressSearch,
    IptvRemovalStep.clearingCatalog => t.iptv.removeConnectionProgressCatalog,
    IptvRemovalStep.clearingGuide => t.iptv.removeConnectionProgressGuide,
    IptvRemovalStep.clearingFavorites => t.iptv.removeConnectionProgressFavorites,
    IptvRemovalStep.releasingDownloads => t.iptv.removeConnectionProgressDownloads,
  };

  Future<void> _remove() async {
    if (_busy) return;
    final connection = widget.connection;
    final hasSameNameTwin = widget.connections.any(
      (c) => c.id != connection.id && c.displayName == connection.displayName,
    );
    final isLastIptv = widget.connections.length == 1;
    final addedDate = DateFormat.yMMMd(
      LocaleSettings.currentLocale.intlLocaleName,
    ).format(connection.createdAt.toLocal());
    final base = t.iptv.removeConnectionMessage(name: connection.displayName, addedDate: addedDate);
    final tail = hasSameNameTwin
        ? t.iptv.removeConnectionOtherKeepsWorking(name: connection.displayName)
        : isLastIptv
        ? t.iptv.removeConnectionLastIptv
        : '';
    final confirmed = await showDeleteConfirmation(
      context,
      title: t.iptv.removeConnectionTitle,
      message: tail.isEmpty ? base : '$base $tail',
      confirmText: t.profiles.removeConnection,
    );
    if (!confirmed || !mounted) return;
    setState(() => _busy = true);
    final scope = SessionTeardownScope.of(context);
    // The progress dialog appears only if the removal is still running
    // after a short delay (fast removals and the blocked-while-playing
    // return never flash it). Dismissing it only hides the indicator —
    // the removal keeps running and the result snackbar still shows.
    final progress = ValueNotifier<IptvRemovalStep?>(null);
    var removalDone = false;
    BuildContext? dialogContext;
    void closeProgressDialog() {
      if (dialogContext != null && dialogContext!.mounted) {
        Navigator.of(dialogContext!).pop();
      }
    }

    Future<void> showProgressDialog() async {
      await Future<void>.delayed(const Duration(milliseconds: 400));
      if (removalDone || !mounted) return;
      await showDialog<void>(
        context: context,
        barrierDismissible: true,
        builder: (dialogCtx) {
          dialogContext = dialogCtx;
          return AlertDialog(
            title: Text(t.iptv.removeConnectionProgressTitle(name: connection.displayName)),
            content: ValueListenableBuilder<IptvRemovalStep?>(
              valueListenable: progress,
              builder: (context, step, _) => Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  const SizedBox(width: 12),
                  Flexible(child: Text(_progressLabel(step))),
                ],
              ),
            ),
          );
        },
      );
    }

    unawaited(showProgressDialog());
    try {
      final result = await scope.cleanup.removeIptvConnectionEverywhere(
        connection,
        onStep: (step) => progress.value = step,
      );
      removalDone = true;
      closeProgressDialog();
      if (result == IptvConnectionRemoval.blockedWhilePlaying) {
        // The row stays (nothing was removed), but the feedback goes
        // through the root messenger like the other outcomes — the
        // button may unmount under a later removal.
        showGlobalErrorSnackBar(t.iptv.removeConnectionBlockedPlaying);
        return;
      }
      final navigatedAway = await settleSessionAfterRemoval(scope, rebindIfActiveKept: true);
      if (!navigatedAway) {
        // Global, not local: this button unmounts the moment its row
        // disappears from the list, so a context-bound snackbar would
        // never show.
        showGlobalSuccessSnackBar(t.iptv.removeConnectionRemoved(name: connection.displayName));
      }
    } catch (e, st) {
      removalDone = true;
      closeProgressDialog();
      appLogger.w('Failed to remove IPTV connection ${connection.id}', error: e, stackTrace: st);
      showGlobalErrorSnackBar(t.iptv.removeConnectionFailed(name: connection.displayName));
    } finally {
      removalDone = true;
      if (mounted) setState(() => _busy = false);
      progress.dispose();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Padding(
        padding: const EdgeInsets.only(left: 16, right: 16, bottom: 8),
        child: TextButton.icon(
          onPressed: _busy ? null : _remove,
          icon: const AppIcon(Symbols.delete_rounded),
          label: Text(t.iptv.removeConnectionButton),
          style: TextButton.styleFrom(foregroundColor: Theme.of(context).colorScheme.error),
        ),
      ),
    );
  }
}

/// Hidden channels for one IPTV connection (build #17, §9): the un-hide
/// path for the guide's long-press "Hide channel". The count loads on
/// first build (a cheap prefs read); channel names resolve from the live
/// lineup only when first expanded (disk-first, no extra network when
/// warm). Each row has an Unhide button, plus an "Unhide all" action. A
/// channel gone from the playlist keeps its raw channel key as its name.
class _HiddenChannelsTile extends StatefulWidget {
  final Connection connection;

  const _HiddenChannelsTile({required this.connection});

  @override
  State<_HiddenChannelsTile> createState() => _HiddenChannelsTileState();
}

class _HiddenChannelsTileState extends State<_HiddenChannelsTile> {
  Set<String> _hiddenKeys = {};
  Map<String, String> _namesByKey = {};
  bool _namesLoaded = false;
  bool _loadingNames = false;

  IptvLiveTvSupport? _boundSupport() {
    try {
      final client = context.read<MultiServerProvider>().getClientForServer(ServerId(widget.connection.id));
      if (client is! IptvClient) return null;
      final support = client.liveTv;
      return support is IptvLiveTvSupport ? support : null;
    } catch (_) {
      return null;
    }
  }

  @override
  void initState() {
    super.initState();
    unawaited(_loadKeys());
  }

  Future<void> _loadKeys() async {
    final support = _boundSupport();
    if (support == null) return;
    final keys = await support.loadHiddenChannels();
    if (!mounted) return;
    setState(() => _hiddenKeys = keys);
  }

  Future<void> _loadNames() async {
    if (_namesLoaded || _loadingNames) return;
    setState(() => _loadingNames = true);
    try {
      final client = context.read<MultiServerProvider>().getClientForServer(ServerId(widget.connection.id));
      if (client is IptvClient) {
        final channels = await client.iptvChannels();
        if (!mounted) return;
        setState(() {
          _namesByKey = {for (final c in channels) c.key: c.title ?? c.key};
          _namesLoaded = true;
        });
      }
    } finally {
      if (mounted) setState(() => _loadingNames = false);
    }
  }

  String _channelKey(String stored) => stored.split('\u0000').last;

  String _nameFor(String stored) => _namesByKey[_channelKey(stored)] ?? _channelKey(stored);

  Future<void> _unhide(String stored) async {
    final support = _boundSupport();
    if (support == null) return;
    await support.unhideChannelKey(_channelKey(stored));
    if (!mounted) return;
    setState(() => _hiddenKeys = _hiddenKeys.where((k) => k != stored).toSet());
  }

  Future<void> _unhideAll() async {
    final support = _boundSupport();
    if (support == null) return;
    await support.unhideAllChannels();
    if (!mounted) return;
    setState(() => _hiddenKeys = {});
  }

  @override
  Widget build(BuildContext context) {
    return ExpansionTile(
      leading: const Icon(Symbols.visibility_off_rounded),
      title: Text(t.iptv.hiddenChannelsTitle),
      subtitle: Text(
        _hiddenKeys.isEmpty
            ? t.iptv.hiddenChannelsNone
            : t.iptv.hiddenChannelsCount(count: _hiddenKeys.length),
      ),
      onExpansionChanged: (expanded) {
        if (expanded) unawaited(_loadNames());
      },
      children: [
        if (_loadingNames)
          const Padding(padding: EdgeInsets.all(16), child: Center(child: CircularProgressIndicator()))
        else
          for (final stored in _hiddenKeys)
            ListTile(
              title: Text(_nameFor(stored)),
              trailing: TextButton(
                onPressed: () => unawaited(_unhide(stored)),
                child: Text(t.liveTv.unhide),
              ),
            ),
        if (_hiddenKeys.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Align(
              alignment: .centerRight,
              child: TextButton(
                onPressed: () => unawaited(_unhideAll()),
                child: Text(t.iptv.unhideAll),
              ),
            ),
          ),
      ],
    );
  }
}

/// The category-initials filter for one IPTV connection (build #8 Task 4,
/// redesigned build #10), grouped with the categories on the IPTV settings
/// screen: the initials that keep repeating across this connection's
/// CATEGORY names, each with a switch to turn every category carrying it
/// off. Collapsed by default; the checklist loads its initials only when
/// first expanded.
///
/// Unlike the edit screen's deferred save, a toggle here persists
/// immediately (registry upsert + rebind, like the edit screen's caller
/// does after Save), so the filter applies everywhere at once.
/// On-device series catalog readout (build #10, diagnosis recommendation
/// 6): what this phone loaded from the series catalog — the unfiltered
/// row count, the series category count, per-category row counts for the
/// first few categories, and how many initials/categories are turned off.
/// Collapsed by default; loads only when first expanded, through its own
/// [IptvClient] (created from [connection], closed on dispose), like the
/// initials checklist. Xtream only — M3U has no series catalog.
class _IptvCatalogDiagnostics extends StatefulWidget {
  final XtreamConnection connection;

  const _IptvCatalogDiagnostics({required this.connection});

  @override
  State<_IptvCatalogDiagnostics> createState() => _IptvCatalogDiagnosticsState();
}

class _IptvCatalogDiagnosticsState extends State<_IptvCatalogDiagnostics> {
  bool _expanded = false;
  bool _loading = false;
  bool _failed = false;
  IptvCatalogDiagnostics? _diagnostics;

  Future<void> _load() async {
    if (_loading) return;
    setState(() {
      _loading = true;
      _failed = false;
    });
    // The probe runs on the BOUND client (the one that ran the searches),
    // not a fresh one — resolve it, falling back to a fresh client when
    // the connection isn't bound.
    IptvClient? liveClient;
    try {
      final bound = context.read<MultiServerProvider>().getClientForServer(ServerId(widget.connection.id));
      if (bound is IptvClient) liveClient = bound;
    } catch (_) {
      liveClient = null;
    }
    final client = liveClient ?? IptvClient.forConnection(widget.connection);
    try {
      final diagnostics = await client.seriesCatalogDiagnostics();
      if (!mounted) return;
      setState(() {
        _diagnostics = diagnostics;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _failed = true);
    } finally {
      // Only close a client we created; the bound one belongs to the manager.
      if (liveClient == null) client.close();
      if (mounted) setState(() => _loading = false);
    }
  }

  /// One section line of the last-search readout.
  String _lastSearchSectionLine(String section, IptvSearchSectionDiagnostics s) {
    if (s.skipped) return t.iptv.lastSearchSectionSkipped(section: section);
    if (s.loadRows < 0) {
      return t.iptv.lastSearchSectionLoadNeverLanded(
        section: section,
        returned: s.returned,
        sweep: s.sweepMatches,
        partial: s.partialMatches,
        hidden: s.hiddenMatches,
        ms: s.ms,
      );
    }
    return t.iptv.lastSearchSection(
      section: section,
      returned: s.returned,
      loadRows: s.loadRows,
      loadMs: s.loadMs,
      source: s.loadSource.isEmpty ? '?' : s.loadSource,
      sweep: s.sweepMatches,
      partial: s.partialMatches,
      hidden: s.hiddenMatches,
      ms: s.ms,
    );
  }

  /// The "Last search" readout, rendered synchronously from the bound
  /// client's in-memory getter — never gated on the series probe (UI-2).
  /// Lives above the probe section so it is visible the moment the row is
  /// expanded, even while the probe is still spinning.
  Widget _buildLastSearch(ThemeData theme) {
    final lastSearch = boundIptvClient(context, widget.connection.id)?.lastSearchDiagnostics;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(t.iptv.lastSearchTitle, style: theme.textTheme.titleSmall),
        if (lastSearch == null)
          Text(t.iptv.lastSearchNone, style: theme.textTheme.bodySmall)
        else ...[
          Text(
            t.iptv.lastSearchQuery(
              query: lastSearch.query,
              totalMs: lastSearch.totalMs,
              scoped: lastSearch.scoped ? t.iptv.lastSearchScopedSuffix : '',
            ),
            style: theme.textTheme.bodySmall,
          ),
          Text(
            _lastSearchSectionLine('Movies', lastSearch.movies),
            style: theme.textTheme.bodySmall,
          ),
          Text(
            _lastSearchSectionLine('Series', lastSearch.series),
            style: theme.textTheme.bodySmall,
          ),
          Text(
            _lastSearchSectionLine('Live TV', lastSearch.live),
            style: theme.textTheme.bodySmall,
          ),
        ],
      ],
    );
  }

  /// The "Guide coverage" readout (build #17, §10), rendered
  /// synchronously from the bound client's in-memory EPG cache — the
  /// guide only fetches visible rows, so the cached set IS the visible
  /// guide. Shows the share of loaded channels with programmes, the
  /// split by source (feed by tvg-id / feed by name / short guide /
  /// none), and the feed's distinct channel-id count.
  Widget _buildGuideCoverage(ThemeData theme) {
    final client = boundIptvClient(context, widget.connection.id);
    final support = client?.liveTv;
    final coverage = support is IptvLiveTvSupport ? support.guideCoverage() : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(t.iptv.guideCoverageTitle, style: theme.textTheme.titleSmall),
        if (coverage == null || coverage.total == 0)
          Text(t.iptv.guideCoverageNone, style: theme.textTheme.bodySmall)
        else ...[
          Text(
            t.iptv.guideCoverageLine(
              percent: coverage.percentWithPrograms,
              withPrograms: coverage.withPrograms,
              total: coverage.total,
            ),
            style: theme.textTheme.bodySmall,
          ),
          Text(
            t.iptv.guideCoverageSplit(
              byId: coverage.fromFeedById,
              byName: coverage.fromFeedByName,
              shortEpg: coverage.fromShortEpg,
              none: coverage.none,
            ),
            style: theme.textTheme.bodySmall,
          ),
          if (coverage.unknown > 0)
            Text(t.iptv.guideCoverageUnknown(count: coverage.unknown), style: theme.textTheme.bodySmall),
          if (coverage.feedChannelIds > 0)
            Text(t.iptv.guideCoverageFeedIds(count: coverage.feedChannelIds), style: theme.textTheme.bodySmall),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final diagnostics = _diagnostics;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FocusableListTile(
          title: Text(t.iptv.catalogDiagnosticsTitle, style: theme.textTheme.titleSmall),
          subtitle: Text(t.iptv.catalogDiagnosticsHint, style: theme.textTheme.bodySmall),
          trailing: AppIcon(
            _expanded ? Symbols.expand_less_rounded : Symbols.expand_more_rounded,
            fill: 1,
          ),
          onTap: () {
            setState(() => _expanded = !_expanded);
            if (_expanded && diagnostics == null) unawaited(_load());
          },
        ),
        if (_expanded)
          Padding(
            padding: const EdgeInsets.only(left: 16, right: 16, bottom: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildLastSearch(theme),
                const SizedBox(height: 8),
                _buildGuideCoverage(theme),
                const SizedBox(height: 8),
                _loading
                    ? Text(t.iptv.catalogDiagnosticsLoading, style: theme.textTheme.bodySmall)
                    : _failed
                        ? Row(
                            children: [
                              Expanded(
                                child: Text(t.iptv.catalogDiagnosticsFailed, style: theme.textTheme.bodySmall),
                              ),
                              TextButton(
                                onPressed: _load,
                                child: Text(t.common.retry),
                              ),
                            ],
                          )
                        : diagnostics == null
                            ? Text(t.iptv.catalogDiagnosticsFailed, style: theme.textTheme.bodySmall)
                            : Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    t.iptv.catalogDiagnosticsUnfilteredRows(count: diagnostics.unfilteredSeriesRows),
                                    style: theme.textTheme.bodySmall,
                                  ),
                                  Text(
                                    t.iptv.catalogDiagnosticsCategoryCount(count: diagnostics.seriesCategoryCount),
                                    style: theme.textTheme.bodySmall,
                                  ),
                                  for (final entry in diagnostics.perCategorySeriesRows.entries)
                                    Text(
                                      t.iptv.catalogDiagnosticsPerCategory(
                                        category: entry.key,
                                        count: entry.value,
                                      ),
                                      style: theme.textTheme.bodySmall,
                                    ),
                                  Text(
                                    t.iptv.catalogDiagnosticsDisabledInitials(
                                      count: diagnostics.hiddenCategoryInitialsCount,
                                    ),
                                    style: theme.textTheme.bodySmall,
                                  ),
                                  Text(
                                    t.iptv.catalogDiagnosticsDisabledCategories(
                                      count: diagnostics.hiddenCategoriesCount,
                                    ),
                                    style: theme.textTheme.bodySmall,
                                  ),
                                ],
                              ),
              ],
            ),
          ),
      ],
    );
  }
}
