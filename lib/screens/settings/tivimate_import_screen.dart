import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:provider/provider.dart';

import '../../connection/connection.dart';
import '../../connection/connection_registry.dart';
import '../../i18n/strings.g.dart';
import '../../media/ids.dart';
import '../../media/iptv_client.dart';
import '../../models/livetv_channel.dart';
import '../../providers/multi_server_provider.dart';
import '../../services/file_picker_service.dart';
import '../../services/tivimate/tivimate_backup.dart';
import '../../services/tivimate/tmb_codec.dart';
import '../../utils/app_logger.dart';
import '../../utils/platform_detector.dart';
import 'tivimate_backup_picker_screen.dart';
import '../../widgets/app_icon.dart';
import '../../widgets/focusable_list_tile.dart';
import '../../widgets/focused_scroll_scaffold.dart';
import '../../widgets/settings_section.dart';

/// Settings → Live TV → Import favourites from TiviMate (1.6.46).
///
/// Flow: pick a `.tmb` backup → list its sources (name, type, counts,
/// matched PlenTV connection or "no match" / Stalker greyed out) →
/// pick ONE source → pick the target connection (auto-matched on
/// host+username first) → merge by default (replace off) → report
/// naming every unmatched favourite.
///
/// LIVE TV only: only `channels.is_favorite = 1` rows are imported,
/// in TiviMate order; reorder is out of scope for v1. The `.tmb` file
/// contains the user's provider login — it is read on this device
/// only, decoded in an isolate, and never uploaded, stored, or logged
/// (the Xtream password is parsed only to discard it). Matching runs
/// against the already-synced catalog; the panel is never contacted.
/// The real-backup check is a manual on-device step, not an automated
/// test — no copy of the user's backup is ever kept.
class TivimateImportScreen extends StatefulWidget {
  const TivimateImportScreen({super.key});

  @override
  State<TivimateImportScreen> createState() => _TivimateImportScreenState();
}

enum _ImportStep { pick, sources, report }

class _TivimateImportScreenState extends State<TivimateImportScreen> {
  _ImportStep _step = _ImportStep.pick;
  bool _busy = false;
  String? _error;
  TivimateBackup? _backup;
  List<Connection> _iptvConnections = [];
  TivimateSource? _selectedSource;
  Connection? _target;
  bool _replace = false;
  TivimateImportReport? _report;
  String _reportSourceName = '';
  String _reportTargetName = '';

  List<Connection> get _targets =>
      _iptvConnections.whereType<XtreamConnection>().toList().cast<Connection>() +
      _iptvConnections.whereType<M3uConnection>().toList().cast<Connection>();

  Future<void> _pickFile() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    // 1.6.50 (issue #32): the picked file's PATH travels to the
    // isolate — never its bytes. Reading the file into memory here
    // (87 MB on the Streamer) plus the isolate-message copy of the
    // same bytes OOMs the 32-bit process. A spilled copy (the
    // no-readable-path fallback below) is deleted once decoded.
    String? spillPath;
    try {
      final path = await _readBackupPath(onSpill: (p) => spillPath = p);
      if (path == null) return; // Cancelled / backed out of the picker.
      await _decodeAndShowSources(path);
    } on PlatformException catch (e, st) {
      // 1.6.47 (issue #26): the picker failing (e.g. unknown_path for a
      // file the provider can't serve) used to fall through to the
      // catch-all below with no log line at all — the 1.6.46 debug log
      // carried nothing about the failure. Log it, and say plainly the
      // file couldn't be read from where it sits.
      appLogger.e('TiviMate import: picking the backup file failed', error: e, stackTrace: st);
      if (mounted) setState(() => _error = t.settings.tivimateImportReadFailed);
    } on FileSystemException catch (e, st) {
      appLogger.e('TiviMate import: reading the backup file failed', error: e, stackTrace: st);
      if (mounted) setState(() => _error = t.settings.tivimateImportReadFailed);
    } on TmbDecodeException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } on TivimateParseException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (e, st) {
      // Truly unknown: log it so the next debug file says what happened,
      // and keep the generic message only for this last-resort case.
      appLogger.e('TiviMate import: reading the backup failed', error: e, stackTrace: st);
      if (mounted) setState(() => _error = t.settings.tivimateImportPickFailed);
    } finally {
      if (spillPath != null) {
        try {
          File(spillPath!).deleteSync();
        } catch (_) {
          // A leftover temp copy is untidy, never fatal.
        }
      }
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Returns the picked backup's file path for [_pickFile]. On TV the
  /// in-app picker runs directly (1.6.49 (b): the Streamer has no
  /// DocumentsUI, so the system picker has nothing to handle it).
  /// Elsewhere the system picker runs, falling back to the in-app
  /// picker when the device has no app to handle it
  /// (`invalid_format_type`) instead of erroring. Returns null when
  /// the user cancels or backs out.
  ///
  /// 1.6.50 (issue #32): a path, not bytes — the decode streams from
  /// the file, so the file is never held in memory here. The one
  /// exception is a picked file the picker cannot serve as a readable
  /// path (e.g. a Drive file that isn't downloaded locally, 1.6.47):
  /// then the picker's bytes are spilled straight to a temp file and
  /// that path is returned instead ([onSpill] reports it so [_pickFile]
  /// deletes it after the decode). The spill still holds one transient
  /// copy, but only for files with no path at all.
  Future<String?> _readBackupPath({void Function(String path)? onSpill}) async {
    bool isTv = false;
    try {
      isTv = (await TvDetectionService.getInstance()).isTV;
    } catch (_) {
      isTv = false;
    }
    if (isTv) return _readBackupPathInApp();
    try {
      final result = await FilePickerService.instance.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['tmb'],
      );
      if (result == null) return null; // Cancelled (or picker already active).
      final files = result.files;
      if (files.isEmpty) {
        // The picker answered but handed nothing over — a failed read,
        // not a cancel.
        appLogger.e('TiviMate import: picker returned no file');
        if (mounted) setState(() => _error = t.settings.tivimateImportReadFailed);
        return null;
      }
      final file = files.first;
      if (file.path != null) return file.path;
      if (file.bytes != null) {
        // No readable path — spill the bytes to a temp file and decode
        // from there, so the decode path stays path-based. Sync write:
        // a real async write never completes inside the fake-async
        // zone the import screen runs under in tests, and this is a
        // rare fallback (a picked file with no readable path at all).
        // The name deliberately avoids the `tivimate-import-` prefix
        // the decode's own temp dirs use.
        final spill = File(
          '${Directory.systemTemp.path}/tmb-spill-${DateTime.now().millisecondsSinceEpoch}.tmb',
        );
        spill.writeAsBytesSync(file.bytes!);
        onSpill?.call(spill.path);
        return spill.path;
      }
      // Neither bytes nor a path: the picker couldn't serve the file.
      appLogger.e('TiviMate import: picked file has neither bytes nor a path');
      if (mounted) setState(() => _error = t.settings.tivimateImportReadFailed);
      return null;
    } on PlatformException catch (e) {
      if (e.code == 'invalid_format_type') {
        // No app can handle the system picker (no DocumentsUI) —
        // fall back to the in-app browser instead of erroring.
        appLogger.w('TiviMate import: no system picker available, falling back to the in-app browser');
        return _readBackupPathInApp();
      }
      rethrow;
    }
  }

  /// The in-app picker step: pushes [TivimateBackupPickerScreen] and
  /// returns the picked file's path. Null when the user backs out.
  /// The path — not the bytes — is what the decode takes (1.6.50):
  /// a `.tmb` backup can be 87 MB, and reading it here would put a
  /// whole copy in memory before the decode even starts.
  Future<String?> _readBackupPathInApp() async {
    final path = await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => const TivimateBackupPickerScreen()),
    );
    if (path == null) return null;
    return path;
  }

  /// Decodes the backup at [path] and moves to the sources step
  /// (1.6.48 (issue #27): this MUST go through the top-level
  /// decodeTivimateBackupInIsolate, never an inline Isolate.run
  /// closure here — a closure made in this State carries the whole
  /// widget tree into the isolate message and Isolate.run throws
  /// "object is unsendable" before the file is even looked at).
  Future<void> _decodeAndShowSources(String path) async {
    // PBKDF2 100k is real work — decode + parse off the UI thread.
    final backup = await decodeTivimateBackupInIsolate(path);
    if (!mounted) return;
    final connections = await context.read<ConnectionRegistry>().list();
    setState(() {
      _backup = backup;
      _iptvConnections = connections;
      _step = _ImportStep.sources;
      // Preselect the first importable source with favourites, and
      // its auto-matched connection when there is one.
      final importable = backup.sources.where((s) => s.importable && s.favorites.isNotEmpty).toList();
      final first = importable.isEmpty ? null : importable.first;
      _selectedSource = first;
      _target = first == null ? null : matchTivimateSource(first, connections);
    });
  }

  void _selectSource(TivimateSource source) {
    if (!source.importable) return;
    setState(() {
      _selectedSource = source;
      _target = matchTivimateSource(source, _iptvConnections) ?? _target;
    });
  }

  Future<void> _import() async {
    final source = _selectedSource;
    final target = _target;
    if (source == null || target == null) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final multiServer = context.read<MultiServerProvider>();
      final client = multiServer.getClientForServer(ServerId(target.id));
      final iptvClient = client is IptvClient ? client : null;
      if (iptvClient == null) {
        throw StateError('No live client for ${target.displayName}');
      }
      final catalog = await iptvClient.iptvChannels();
      final index = TivimateChannelIndex.fromCatalog(catalog, (channel) => iptvClient.liveUrlForChannelKey(channel.key));
      final isXtream = source.kind == TivimateSourceKind.xtream;
      final matched = <LiveTvChannel>[];
      final skipped = <({TivimateFavorite favorite, String reason})>[];
      for (final favorite in source.favorites) {
        final match = matchTivimateFavorite(favorite, index, isXtream: isXtream);
        if (match.channel != null) {
          matched.add(match.channel!);
        } else if (match.reason == 'ambiguous') {
          skipped.add((favorite: favorite, reason: 'ambiguous:${match.ambiguousCount}'));
        } else {
          skipped.add((favorite: favorite, reason: 'not-found'));
        }
      }
      final existing = await iptvClient.liveTv.fetchFavoriteChannels();
      final report = buildTivimateImport(
        matched: matched,
        skipped: skipped,
        targetSource: 'server://${target.id}/iptv',
        existing: existing,
        replace: _replace,
      );
      await iptvClient.liveTv.setFavoriteChannels(report.resulting);
      if (!mounted) return;
      setState(() {
        _report = report;
        _reportSourceName = source.name;
        _reportTargetName = target.displayName;
        _step = _ImportStep.report;
      });
    } catch (e, st) {
      // 1.6.47: log it — the 1.6.46 catch-all swallowed the failure
      // silently, so a failed import left nothing in the debug log.
      appLogger.e('TiviMate import failed', error: e, stackTrace: st);
      if (mounted) setState(() => _error = t.settings.tivimateImportFailed);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _skippedReason(String reason) {
    if (reason.startsWith('ambiguous:')) {
      final count = int.tryParse(reason.substring('ambiguous:'.length)) ?? 2;
      return t.settings.tivimateImportSkippedAmbiguous(count: count);
    }
    return t.settings.tivimateImportSkippedNotFound;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return FocusedScrollScaffold(
      title: Text(t.settings.tivimateImport),
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          sliver: SliverToBoxAdapter(
            child: Text(t.settings.tivimateImportDescription, style: theme.textTheme.bodyMedium),
          ),
        ),
        if (_step == _ImportStep.pick) ...[
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            sliver: SliverToBoxAdapter(
              child: FilledButton.icon(
                onPressed: _busy ? null : _pickFile,
                icon: const AppIcon(Symbols.upload_rounded),
                label: Text(_busy ? t.settings.tivimateImportReading : t.settings.tivimateImportPickFile),
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            sliver: SliverToBoxAdapter(
              child: Text(t.settings.tivimateImportPickHint, style: theme.textTheme.bodySmall),
            ),
          ),
          if (_busy)
            const SliverPadding(
              padding: EdgeInsets.all(16),
              sliver: SliverToBoxAdapter(child: Center(child: CircularProgressIndicator())),
            ),
        ],
        if (_step == _ImportStep.sources && _backup != null) ...[
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            sliver: SliverToBoxAdapter(
              child: SettingsGroup(
                title: t.settings.tivimateImportSources,
                children: [
                  if (_backup!.sources.isEmpty)
                    ListTile(title: Text(t.settings.tivimateImportNoSources))
                  else
                    for (final source in _backup!.sources)
                      _SourceTile(
                        source: source,
                        selected: _selectedSource == source,
                        matchedName: matchTivimateSource(source, _iptvConnections)?.displayName,
                        onTap: () => _selectSource(source),
                      ),
                ],
              ),
            ),
          ),
          if (_selectedSource != null) ...[
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              sliver: SliverToBoxAdapter(
                child: SettingsGroup(
                  title: t.settings.tivimateImportTarget,
                  children: [
                    if (_targets.isEmpty)
                      ListTile(title: Text(t.settings.tivimateImportNoConnections))
                    else
                      for (final connection in _targets)
                        FocusableListTile(
                          leading: AppIcon(
                            connection is XtreamConnection ? Symbols.live_tv_rounded : Symbols.playlist_play_rounded,
                          ),
                          title: Text(connection.displayName),
                          subtitle: Text(
                            connection is XtreamConnection
                                ? connection.serverUrl
                                : (connection as M3uConnection).playlistUrl,
                          ),
                          trailing: _target == connection
                              ? const AppIcon(Symbols.check_circle_rounded, fill: 1)
                              : null,
                          onTap: () => setState(() => _target = connection),
                        ),
                  ],
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              sliver: SliverToBoxAdapter(
                // The replace choice is per-import state, not a stored
                // setting, so this is a plain switch tile — not a
                // SettingSwitchTile, which reads a SettingsService pref.
                child: FocusableSwitchListTile(
                  secondary: const AppIcon(Symbols.swap_horiz_rounded),
                  title: Text(t.settings.tivimateImportReplace),
                  subtitle: Text(t.settings.tivimateImportReplaceDescription),
                  value: _replace,
                  onChanged: (v) => setState(() => _replace = v),
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.all(16),
              sliver: SliverToBoxAdapter(
                child: FilledButton.icon(
                  onPressed: (_busy || _target == null || _selectedSource!.favorites.isEmpty) ? null : _import,
                  icon: const AppIcon(Symbols.download_rounded),
                  label: Text(_busy ? t.settings.tivimateImporting : t.settings.tivimateImportButton),
                ),
              ),
            ),
            if (_selectedSource!.favorites.isEmpty)
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                sliver: SliverToBoxAdapter(
                  child: Text(t.settings.tivimateImportNoFavourites, style: theme.textTheme.bodyMedium),
                ),
              ),
          ],
        ],
        if (_step == _ImportStep.report && _report != null) ...[
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            sliver: SliverToBoxAdapter(
              child: SettingsGroup(
                title: t.settings.tivimateImportDoneTitle,
                children: [
                  ListTile(
                    leading: const AppIcon(Symbols.check_circle_rounded, fill: 1),
                    title: Text(
                      t.settings.tivimateImportDone(
                        imported: _report!.imported,
                        source: _reportSourceName,
                        target: _reportTargetName,
                      ),
                    ),
                    subtitle: _report!.alreadyPresent > 0
                        ? Text(
                            t.settings.tivimateImportAlreadyPresent(count: _report!.alreadyPresent),
                          )
                        : null,
                  ),
                  if (_report!.skipped.isNotEmpty) ...[
                    ListTile(
                      title: Text(t.settings.tivimateImportSkipped(count: _report!.skipped.length)),
                    ),
                    for (final skip in _report!.skipped)
                      ListTile(
                        leading: const AppIcon(Symbols.warning_rounded),
                        title: Text(skip.favorite.displayName),
                        subtitle: Text(_skippedReason(skip.reason)),
                        dense: true,
                      ),
                  ],
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.all(16),
            sliver: SliverToBoxAdapter(
              child: FilledButton.icon(
                onPressed: () {
                  setState(() {
                    _step = _ImportStep.pick;
                    _backup = null;
                    _selectedSource = null;
                    _target = null;
                    _report = null;
                    _error = null;
                  });
                },
                icon: const AppIcon(Symbols.upload_rounded),
                label: Text(t.settings.tivimateImportPickFile),
              ),
            ),
          ),
        ],
        if (_error != null)
          SliverPadding(
            padding: const EdgeInsets.all(16),
            sliver: SliverToBoxAdapter(
              child: Text(_error!, style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.error)),
            ),
          ),
      ],
    );
  }
}

/// One source row in the backup's source list. Non-importable sources
/// (Stalker, unknown) and disabled ones are shown greyed out; a
/// disabled source is still selectable, a non-importable one is not.
class _SourceTile extends StatelessWidget {
  const _SourceTile({
    required this.source,
    required this.selected,
    required this.matchedName,
    required this.onTap,
  });

  final TivimateSource source;
  final bool selected;
  final String? matchedName;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final kindLabel = switch (source.kind) {
      TivimateSourceKind.xtream => 'Xtream',
      TivimateSourceKind.m3u => 'M3U',
      TivimateSourceKind.stalker => 'Stalker',
      TivimateSourceKind.unknown => 'Unknown',
    };
    final subtitle = source.importable
        ? [
            '$kindLabel · ${source.liveChannelCount} channels',
            if (source.movieCount > 0 || source.seriesCount > 0)
              '${source.movieCount} movies · ${source.seriesCount} series',
            if (!source.enabled) t.settings.tivimateImportDisabled,
            if (matchedName != null)
              t.settings.tivimateImportMatched(name: matchedName!)
            else
              t.settings.tivimateImportNoMatch,
          ].join(' · ')
        : source.notImportableReason;
    return FocusableListTile(
      leading: AppIcon(
        source.kind == TivimateSourceKind.xtream ? Symbols.live_tv_rounded : Symbols.playlist_play_rounded,
      ),
      title: Text(source.name),
      subtitle: Text(subtitle),
      trailing: selected
          ? const AppIcon(Symbols.check_circle_rounded, fill: 1)
          : source.importable
              ? null
              : const AppIcon(Symbols.block_rounded),
      enabled: source.importable,
      selected: selected,
      onTap: source.importable ? onTap : null,
      // A disabled source shows its state in the subtitle; the tile
      // itself stays enabled so it can still be picked.
      dense: false,
    );
  }
}
