import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plezy/theme/mono_theme.dart';
import 'package:plezy/widgets/app_menu.dart';

/// PlenTV 1.6.56 — the category dropdown must open below the status bar.
///
/// The Live TV category dropdown sits near the top of the phone screen.
/// Its menu opened flush to the top of the screen (top clamped to the
/// 8 px edge padding), so the status bar covered the first row and
/// "All categories" — the reset — could not be tapped. The menu (and
/// the anchored panel, same bug) must start below the top safe area:
/// top >= MediaQuery top padding + edge padding.
void main() {
  testWidgets('app menu anchored at the top starts below the status bar', (tester) async {
    const statusBarHeight = 40.0;
    const edgePadding = 8.0;
    // The status bar is view padding: the dialog route inherits it
    // from MaterialApp's MediaQuery (a MediaQuery wrapped around the
    // Scaffold would be shadowed by the Navigator). Physical pixels,
    // so pin the ratio to 1 or the 40 px pad reads as 40/3.
    tester.view.devicePixelRatio = 1.0;
    tester.view.padding = const FakeViewPadding(top: statusBarHeight);
    addTearDown(() {
      tester.view.resetDevicePixelRatio();
      tester.view.resetPadding();
    });

    await tester.pumpWidget(
      MaterialApp(
        theme: monoTheme(MonoPalette.dark),
        home: Scaffold(
          body: Builder(
            builder: (context) => Center(
              child: ElevatedButton(
                onPressed: () => showAppMenu<String?>(
                  context,
                  anchorRect: const Rect.fromLTWH(100, 44, 200, 40),
                  anchorAlignment: AppMenuAnchorAlignment.end,
                  entries: [
                    const AppMenuItem<String?>(value: null, label: 'All categories'),
                    for (var i = 1; i <= 30; i++) AppMenuItem<String?>(value: 'cat$i', label: 'Category $i'),
                  ],
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    expect(find.text('All categories'), findsOneWidget);
    // The first row must sit below the status bar, not under it.
    final firstRowTop = tester.getTopLeft(find.text('All categories')).dy;
    expect(firstRowTop, greaterThanOrEqualTo(statusBarHeight + edgePadding));
  });

  testWidgets('anchored panel flipped above its anchor starts below the status bar', (tester) async {
    const statusBarHeight = 40.0;
    const edgePadding = 8.0;
    tester.view.devicePixelRatio = 1.0;
    tester.view.padding = const FakeViewPadding(top: statusBarHeight);
    addTearDown(() {
      tester.view.resetDevicePixelRatio();
      tester.view.resetPadding();
    });

    await tester.pumpWidget(
      MaterialApp(
        theme: monoTheme(MonoPalette.dark),
        home: Scaffold(
          body: Builder(
            builder: (context) => Center(
              child: ElevatedButton(
                onPressed: () => showAnchoredPanel<void>(
                  context,
                  anchorRect: const Rect.fromLTWH(100, 550, 200, 40),
                  builder: (_) => const SizedBox(
                    height: 500,
                    child: Text('Panel content'),
                  ),
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    expect(find.text('Panel content'), findsOneWidget);
    final panelTop = tester.getTopLeft(find.text('Panel content')).dy;
    expect(panelTop, greaterThanOrEqualTo(statusBarHeight + edgePadding));
  });
}
