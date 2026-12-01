// Failing-first tests for 1.6.49 (g)-E — the channel programme-list
// view (TiviMate's catch-up browser): a full view for one channel with
// day section headers, a date column on the right, and a detail card
// for the focused programme.
//
// The view is new in 1.6.49, so on the 1.6.48 base this file does not
// compile (no such widget) — that is the failing-first proof; on the
// fix the tests run and pass.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:plezy/i18n/strings.g.dart';
import 'package:plezy/models/livetv_channel.dart';
import 'package:plezy/models/livetv_program.dart';
import 'package:plezy/screens/livetv/cable_box/cable_box_channel_programs_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  DateTime at(int dayOffset, int hour, [int minute = 0]) =>
      today.add(Duration(days: dayOffset, hours: hour, minutes: minute));
  int epoch(DateTime dt) => dt.millisecondsSinceEpoch ~/ 1000;

  late LiveTvChannel channel;
  late List<LiveTvProgram> programs;
  late List<LiveTvProgram> activated;

  LiveTvProgram prog(String title, DateTime start, DateTime end, {String? summary}) => LiveTvProgram(
    key: title,
    title: title,
    summary: summary,
    beginsAt: epoch(start),
    endsAt: epoch(end),
  );

  setUp(() {
    channel = LiveTvChannel(key: '100', title: 'Trex News', serverId: 'trex');
    programs = [
      prog('Yesterday Show', at(-1, 20), at(-1, 21)),
      prog('Morning News', now.subtract(const Duration(minutes: 30)), now.add(const Duration(minutes: 30)),
        summary: 'Morning headlines and weather',
      ),
      prog('Midday News', now.add(const Duration(hours: 1)), now.add(const Duration(hours: 2))),
      prog('Tomorrow Show', at(1, 10), at(1, 11)),
      prog('Day Three Show', at(3, 10), at(3, 11)),
    ];
    activated = [];
  });

  Future<void> pumpView(WidgetTester tester) async {
    await tester.pumpWidget(
      TranslationProvider(
        child: MaterialApp(
          home: CableBoxChannelProgramsScreen(
            channel: channel,
            loadPrograms: (_, _) async => programs,
            onActivateProgram: (p) => activated.add(p),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
  }

  String dayColumnLabel(int dayOffset) {
    final day = today.add(Duration(days: dayOffset));
    return '${DateFormat('EEE').format(day)} ${day.day}';
  }

  testWidgets('renders day headers, programmes, No information, and the date column', (tester) async {
    await pumpView(tester);

    // Day section headers: Yesterday / Today / Tomorrow, then dates.
    expect(find.text(t.liveTv.yesterday), findsOneWidget);
    expect(find.text(t.liveTv.today), findsOneWidget);
    expect(find.text(t.liveTv.tomorrow), findsOneWidget);
    // Day +2 has no programmes: a "No information" row under it.
    expect(find.text(t.liveTv.cableBox.noInformation), findsWidgets);
    // The programmes themselves are listed.
    expect(find.text('Morning News'), findsWidgets);
    expect(find.text('Midday News'), findsOneWidget);
    expect(find.text('Yesterday Show'), findsOneWidget);
    // Date column: one card per day, today focused (white card = the
    // day label renders in black).
    expect(find.text(dayColumnLabel(0)), findsOneWidget);
    final todayLabel = tester.widget<Text>(find.text(dayColumnLabel(0)));
    expect(todayLabel.style?.color, Colors.black);
    // Detail card: the now-airing programme is focused on open.
    expect(find.text('Morning headlines and weather'), findsOneWidget);
  });

  testWidgets('Down moves focus to the next programme and the detail card follows', (tester) async {
    await pumpView(tester);

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pump();
    // Focus moved from Morning News to Midday News: the detail card
    // now shows Midday News (its title appears twice: row + card),
    // and Morning News is back to the row alone.
    expect(find.text('Midday News'), findsNWidgets(2));
    expect(find.text('Morning News'), findsOneWidget);
  });

  testWidgets('ENTER on the airing programme activates it', (tester) async {
    await pumpView(tester);

    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    expect(activated.map((p) => p.displayTitle), ['Morning News']);
  });

  testWidgets('selecting a day in the date column jumps the list to it', (tester) async {
    await pumpView(tester);

    // RIGHT into the date column, DOWN three times to day +3, ENTER jumps.
    // (The view's day index 1 is today, so day +3 is index 4.)
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pump();
    // The white card followed to day +3.
    final day3Label = tester.widget<Text>(find.text(dayColumnLabel(3)));
    expect(day3Label.style?.color, Colors.black);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    // The list jumped: Day Three Show is focused (detail card shows it).
    expect(find.text('Day Three Show'), findsNWidgets(2));
  });

  testWidgets('BACK pops the view', (tester) async {
    await tester.pumpWidget(
      TranslationProvider(
        child: MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => CableBoxChannelProgramsScreen(
                      channel: channel,
                      loadPrograms: (_, _) async => programs,
                      onActivateProgram: (p) => activated.add(p),
                    ),
                  ),
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Morning News'), findsWidgets);

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    // Let the pop transition finish (one pump only starts it).
    await tester.pumpAndSettle();
    expect(find.text('open'), findsOneWidget);
    expect(find.text('Morning News'), findsNothing);
  });
}
