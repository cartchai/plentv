// 1.6.26: Settings → Live TV → 'Default tab' chooser. These tests prove
// the chooser itself: it renders with the right options for the servers
// present (Guide + Favourites always; What's On only with a Plex server;
// Recordings only with a DVR) and tapping an option writes the pref that
// LiveTvScreen reads on open. The effect of the pref on the tab itself
// (including the Favourites default and the old-toggle migration) is
// covered in `live_tv_screen_test.dart`. No live panel: fakes only.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plezy/i18n/strings.g.dart';
import 'package:plezy/providers/multi_server_provider.dart';
import 'package:plezy/screens/settings/live_tv_settings_screen.dart';
import 'package:plezy/services/multi_server_manager.dart';
import 'package:plezy/services/settings_service.dart';
import 'package:plezy/theme/mono_theme.dart';
import 'package:provider/provider.dart';

import '../../test_helpers/multi_server_fixtures.dart';
import '../../test_helpers/prefs.dart';

Future<void> _pumpPage(WidgetTester tester) async {
  final manager = MultiServerManager();
  final provider = testMultiServerProvider(manager);
  addTearDown(provider.dispose);
  await tester.pumpWidget(
    TranslationProvider(
      child: MultiProvider(
        providers: [ChangeNotifierProvider<MultiServerProvider>.value(value: provider)],
        child: MaterialApp(theme: monoTheme(MonoPalette.dark), home: const LiveTvSettingsScreen()),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() => LocaleSettings.setLocaleSync(AppLocale.en));

  setUp(() async {
    resetSharedPreferencesForTest();
    SettingsService.resetForTesting();
    await SettingsService.getInstance();
  });

  testWidgets('Default tab chooser offers Guide + Favourites with no Plex/DVR servers', (tester) async {
    await _pumpPage(tester);

    expect(find.text(t.settings.liveTvDefaultTab), findsOneWidget);
    expect(find.text(t.liveTv.guide), findsOneWidget);
    expect(find.text(t.liveTv.favorites), findsOneWidget);
    expect(find.text(t.liveTv.whatsOn), findsNothing);
    expect(find.text(t.liveTv.recordings), findsNothing);
  });

  testWidgets('tapping Favourites writes the default-tab pref', (tester) async {
    await _pumpPage(tester);

    expect(SettingsService.instance.read(SettingsService.liveTvDefaultTab), 'guide');

    // The Default tab now lives in the cable-box-guide group (1.6.46),
    // below the fold on the test viewport — bring it into view first
    // (ensureVisible jumps the page scroll; scrollUntilVisible's drag
    // does not move this scaffold's CustomScrollView).
    await tester.ensureVisible(find.text(t.liveTv.favorites));
    await tester.pumpAndSettle();
    await tester.tap(find.text(t.liveTv.favorites));
    await tester.pumpAndSettle();

    expect(SettingsService.instance.read(SettingsService.liveTvDefaultTab), 'favorites');
  });

  testWidgets('Cable box guide (beta) toggle is present, default OFF (1.6.38)', (tester) async {
    await _pumpPage(tester);

    expect(find.text(t.settings.cableBoxGuideBeta), findsOneWidget);
    expect(SettingsService.instance.read(SettingsService.cableBoxGuideBeta), isFalse);
  });

  testWidgets('tapping the beta toggle flips the pref on and off (1.6.38)', (tester) async {
    await _pumpPage(tester);

    await tester.scrollUntilVisible(find.text(t.settings.cableBoxGuideBeta), 200);
    await tester.tap(find.text(t.settings.cableBoxGuideBeta));
    await tester.pumpAndSettle();
    expect(SettingsService.instance.read(SettingsService.cableBoxGuideBeta), isTrue);

    await tester.tap(find.text(t.settings.cableBoxGuideBeta));
    await tester.pumpAndSettle();
    expect(SettingsService.instance.read(SettingsService.cableBoxGuideBeta), isFalse);
  });

  testWidgets('Cable box guide group holds beta switch, size tile and Default tab (1.6.46)', (tester) async {
    await _pumpPage(tester);

    // The new group is separate from the other Live TV options, and it
    // holds ALL cable-box-guide options — including the Default tab,
    // which moved here (not duplicated: it appears exactly once on
    // the whole screen).
    expect(find.text(t.settings.cableBoxGuideGroup), findsOneWidget);
    expect(find.text(t.settings.cableBoxGuideBeta), findsOneWidget);
    expect(find.text(t.settings.guideSize), findsOneWidget);
    expect(find.text(t.settings.guideSizeCompact), findsOneWidget);
    expect(find.text(t.settings.guideSizeStandard), findsOneWidget);
    expect(find.text(t.settings.guideSizeLarge), findsOneWidget);
    expect(find.text(t.settings.liveTvDefaultTab), findsOneWidget);
  });

  testWidgets('tapping a guide size writes the live_tv_guide_size pref (1.6.46)', (tester) async {
    await _pumpPage(tester);

    expect(SettingsService.instance.read(SettingsService.liveTvGuideSize), 'standard');

    await tester.tap(find.text(t.settings.guideSizeLarge));
    await tester.pumpAndSettle();
    expect(SettingsService.instance.read(SettingsService.liveTvGuideSize), 'large');

    await tester.tap(find.text(t.settings.guideSizeCompact));
    await tester.pumpAndSettle();
    expect(SettingsService.instance.read(SettingsService.liveTvGuideSize), 'compact');
  });
}
