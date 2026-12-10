import 'dart:ffi';

import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:provider/provider.dart';

import '../../i18n/strings.g.dart';
import '../../media/ids.dart';
import '../../media/media_server_client.dart';
import '../../providers/multi_server_provider.dart';
import '../../screens/livetv/mini_player_engine.dart';
import '../../services/device_performance.dart';
import '../../services/settings_service.dart';
import '../../widgets/app_icon.dart';
import '../../widgets/focusable_list_tile.dart';
import '../../widgets/focused_scroll_scaffold.dart';
import '../../widgets/setting_tile.dart';
import '../../widgets/settings_section.dart';
import 'settings_utils.dart';
import 'tivimate_import_screen.dart';

/// Settings → Live TV (build #15, item 1): one switch per live-TV server.
/// Turning a server off hides its channels from the guide, search, What's
/// On and the mini-player — the server's libraries are untouched. On by
/// default; hiding the last live-TV server hides the Live TV tab itself.
///
/// 1.6.26: the "Default tab" choice underneath — which tab Live TV opens
/// on the first open per app session (Guide, Favourites, What's On,
/// Recordings). It subsumes the old "Default to Favorite Channels"
/// toggle in Settings → Appearance, which is gone; a one-time migration
/// in LiveTvScreen carries the old choice over.
///
/// 1.6.46 S1: the cable-box-guide options (beta switch, guide size,
/// Default tab) live in their own visually separate group below the
/// Live TV group — the two things a user tunes when the guide feels
/// wrong (which tab it opens on, how big it is) sit together with the
/// switch that turns the guide on.
class LiveTvSettingsScreen extends StatelessWidget {
  const LiveTvSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return FocusedScrollScaffold(
      title: Text(t.liveTv.title),
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          sliver: SliverToBoxAdapter(
            child: Text(t.liveTv.settingsHint, style: Theme.of(context).textTheme.bodyMedium),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          sliver: SliverToBoxAdapter(
            child: Consumer<MultiServerProvider>(
              builder: (context, multiServer, _) {
                final serverIds = multiServer.liveTvServerIds;
                // Which tabs the Default tab choice can offer — the same
                // visibility rule as LiveTvScreen._tabStateFor (Guide
                // always; What's On only with a Plex server; Recordings
                // only with a DVR). On an IPTV-only phone this is just
                // Guide + Favourites.
                var hasPlexServer = false;
                var hasDvr = false;
                for (final id in serverIds) {
                  final serverId = ServerId(id);
                  if (multiServer.getPlexClientForServer(serverId) != null) hasPlexServer = true;
                  if (multiServer.getClientForServer(serverId)?.liveTvDvr != null) hasDvr = true;
                }
                final liveTvGroup = serverIds.isEmpty
                    ? SettingsGroup(
                        title: t.liveTv.title,
                        children: [
                          ListTile(
                            leading: const AppIcon(Symbols.live_tv_rounded, fill: 1),
                            title: Text(t.liveTv.settingsEmpty),
                            subtitle: Text(t.liveTv.settingsEmptyHint),
                          ),
                          // 1.6.46: TiviMate import stays reachable even
                          // with no connections yet (the screen explains
                          // there is nowhere to import into).
                          FocusableListTile(
                            leading: const AppIcon(Symbols.upload_rounded),
                            title: Text(t.settings.tivimateImport),
                            subtitle: Text(t.settings.tivimateImportDescription),
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(builder: (_) => const TivimateImportScreen()),
                              );
                            },
                          ),
                        ],
                      )
                    : SettingsGroup(
                        title: t.liveTv.title,
                        children: [
                          for (final serverId in serverIds)
                            FocusableSwitchListTile(
                              secondary: const AppIcon(Symbols.live_tv_rounded, fill: 1),
                              title: Text(t.liveTv.fromServer(server: multiServer.liveTvServerName(serverId))),
                              value: !multiServer.isLiveTvServerHidden(serverId),
                              onChanged: (value) => multiServer.setLiveTvServerHidden(serverId, !value),
                            ),
                          // 1.6.46: TiviMate favourites import — a
                          // .tmb backup's live favourites into one of
                          // the connections above.
                          FocusableListTile(
                            leading: const AppIcon(Symbols.upload_rounded),
                            title: Text(t.settings.tivimateImport),
                            subtitle: Text(t.settings.tivimateImportDescription),
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(builder: (_) => const TivimateImportScreen()),
                              );
                            },
                          ),
                        ],
                      );
                // 1.6.46 S1/S5: the cable-box-guide group — separate
                // from the Live TV group above, still under the Live TV
                // tab. The Default tab tile moved here (same pref key,
                // same values, no behaviour change, no migration).
                final guideGroup = SettingsGroup(
                  title: t.settings.cableBoxGuideGroup,
                  children: [
                    // 1.6.38: the cable box guide beta switch moved here
                    // from Settings → Advanced — this is the screen
                    // where live TV sources are turned on/off and the
                    // Default tab is picked. Same pref, same default
                    // OFF; takes effect straight away, no restart,
                    // because the Live TV screen rebuilds on this pref.
                    // TV, tablet and Quest only — the phone keeps the
                    // usual guide even when this is on.
                    SettingSwitchTile(
                      pref: SettingsService.cableBoxGuideBeta,
                      icon: Symbols.live_tv_rounded,
                      title: t.settings.cableBoxGuideBeta,
                      subtitle: t.settings.cableBoxGuideBetaDescription,
                    ),
                    SettingSegmentedTile<String>(
                      pref: SettingsService.liveTvGuideSize,
                      icon: Symbols.format_size_rounded,
                      title: t.settings.guideSize,
                      segments: [
                        ButtonSegment(value: 'compact', label: Text(t.settings.guideSizeCompact)),
                        ButtonSegment(value: 'standard', label: Text(t.settings.guideSizeStandard)),
                        ButtonSegment(value: 'large', label: Text(t.settings.guideSizeLarge)),
                      ],
                    ),
                    SettingSegmentedTile<String>(
                      pref: SettingsService.liveTvDefaultTab,
                      icon: Symbols.live_tv_rounded,
                      title: t.settings.liveTvDefaultTab,
                      segments: [
                        ButtonSegment(value: 'guide', label: Text(t.liveTv.guide)),
                        ButtonSegment(value: 'favorites', label: Text(t.liveTv.favorites)),
                        if (hasPlexServer) ButtonSegment(value: 'whatsOn', label: Text(t.liveTv.whatsOn)),
                        if (hasDvr) ButtonSegment(value: 'recordings', label: Text(t.liveTv.recordings)),
                      ],
                    ),
                    // 1.6.52 (e): where the beta guide opens — first
                    // channel, or where he left off (last focused
                    // channel + window, persisted by the guide).
                    SettingSegmentedTile<String>(
                      pref: SettingsService.liveTvGuideOpenPosition,
                      icon: Symbols.location_on_rounded,
                      title: t.settings.guideOpenPosition,
                      segments: [
                        ButtonSegment(value: 'channel1', label: Text(t.settings.guideOpenChannel1)),
                        ButtonSegment(value: 'resume', label: Text(t.settings.guideOpenResume)),
                      ],
                    ),
                    // 1.6.52 (c): programme cells show the episode
                    // name/number under the title instead of the
                    // description. Default OFF.
                    SettingSwitchTile(
                      pref: SettingsService.liveTvGuideShowEpisodeLine,
                      icon: Symbols.subtitles_rounded,
                      title: t.settings.guideShowEpisodeLine,
                      subtitle: t.settings.guideShowEpisodeLineDescription,
                    ),
                    // 1.6.60 F1: the mini-player engine picker. Lists
                    // exactly the engines actually built AND visible on
                    // this device (MiniPlayerEngine.builtEnginesForDevice)
                    // — no entry for a dropped or probe-gated method, and
                    // no GSY entry where its IJK libs are not in the APK
                    // (non-arm64). Default ExoPlayer (SurfaceView), the
                    // 1.6.59 behaviour. Takes effect on the next tune;
                    // switching never re-tunes the channel that's playing.
                    // 1.6.60-test1: libVLC and GSY are built here too.
                    SettingSelectionTile<String>(
                      pref: SettingsService.miniPlayerEngine,
                      icon: Symbols.live_tv_rounded,
                      title: t.settings.miniPlayerEngine,
                      subtitleBuilder: (value) => switch (MiniPlayerEngine.fromId(value)) {
                        MiniPlayerEngine.exoPlayerSurface => t.settings.miniPlayerEngineExoPlayerSurface,
                        MiniPlayerEngine.exoPlayerTexture => t.settings.miniPlayerEngineExoPlayerTexture,
                        MiniPlayerEngine.exoPlayerTextureView => t.settings.miniPlayerEngineExoPlayerTextureView,
                        MiniPlayerEngine.fvp => t.settings.miniPlayerEngineFvp,
                        MiniPlayerEngine.vlc => t.settings.miniPlayerEngineVlc,
                        MiniPlayerEngine.gsy => t.settings.miniPlayerEngineGsy,
                        _ => t.settings.miniPlayerEngineExoPlayerSurface,
                      },
                      options: [
                        for (final engine in MiniPlayerEngine.builtEnginesForDevice(
                          abi: Abi.current(),
                          sdkInt: DevicePerformance.sdkInt,
                        ))
                          DialogOption(
                            value: engine.id,
                            title: switch (engine) {
                              MiniPlayerEngine.exoPlayerSurface => t.settings.miniPlayerEngineExoPlayerSurface,
                              MiniPlayerEngine.exoPlayerTexture => t.settings.miniPlayerEngineExoPlayerTexture,
                              MiniPlayerEngine.exoPlayerTextureView => t.settings.miniPlayerEngineExoPlayerTextureView,
                              MiniPlayerEngine.fvp => t.settings.miniPlayerEngineFvp,
                              MiniPlayerEngine.vlc => t.settings.miniPlayerEngineVlc,
                              MiniPlayerEngine.gsy => t.settings.miniPlayerEngineGsy,
                              _ => t.settings.miniPlayerEngineExoPlayerSurface,
                            },
                          ),
                      ],
                    ),
                  ],
                );
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [liveTvGroup, guideGroup],
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}
