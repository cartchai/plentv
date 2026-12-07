import 'dart:async';

/// 1.6.58 F10 (#49): the post-resume fan-in, phased.
///
/// The #49 resume fired ~8 triggers in one synchronized burst (player
/// reload, stale-content refresh, Discover pass, the 54-probe race, 54
/// sync log writes) 14.5 s after a 2.5-hour background trip, and the
/// platform thread starved behind it. The fan-in now runs as explicit
/// phases after the first resumed frame, each step yielding to the event
/// loop before the next starts, with a watchdog note per phase — so the
/// resumed frame is never starved behind the next probe, and the next
/// freeze's log names where the resume stopped.
///
/// The steps are injected as callbacks (and the note sink too) so the
/// order, the yields and the notes are unit-testable without the
/// watchdog singleton or a server manager. Cross-screen ordering
/// (player restore → Discover refresh) is NOT enforceable from here —
/// the player and Discover run on their own lifecycle listeners, so
/// this class only orders the manager-side fan-in.
class PostResumeSequencer {
  PostResumeSequencer({
    required this.note,
    required this.checkServerHealth,
    required this.reconnectOfflineServers,
    required this.reoptimizeDemotedServers,
    required this.ensureIptvSearchIndexesSynced,
  });

  /// Records a watchdog note for the phase that just finished.
  final void Function(String note) note;

  /// Re-probe servers (marks stale "online" servers offline first).
  final Future<void> Function() checkServerHealth;

  /// Reconnect servers the health check just marked offline.
  final Future<void> Function() reconnectOfflineServers;

  /// Re-race endpoints for servers failed over onto remote/relay while a
  /// local endpoint is published.
  final Future<void> Function() reoptimizeDemotedServers;

  /// Sync the IPTV search indexes (only on a resume after a background
  /// trip — see [run]'s [includeIndexes]).
  final Future<void> Function() ensureIptvSearchIndexesSynced;

  /// Runs the resume fan-in in order, yielding between phases so the
  /// frame that just painted is never starved behind the next probe.
  /// [includeIndexes] gates the catalog-index sync: true only on a resume
  /// after a background trip (a plain focus regain on desktop owes no
  /// index sync, and the caller runs it separately when the probe
  /// cooldown skips this whole sequence).
  Future<void> run({required bool includeIndexes}) async {
    await checkServerHealth();
    note('resume:health-done');
    await Future.delayed(Duration.zero);
    await reconnectOfflineServers();
    note('resume:reconnect-done');
    await Future.delayed(Duration.zero);
    await reoptimizeDemotedServers();
    note('resume:probe-done');
    if (!includeIndexes) return;
    await Future.delayed(Duration.zero);
    await ensureIptvSearchIndexesSynced();
    note('resume:indexes-done');
  }
}
