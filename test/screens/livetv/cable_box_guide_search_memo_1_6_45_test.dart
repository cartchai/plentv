// 1.6.45 F3 — the search overlay memoizes its filter (S2 / #21:
// every keystroke and Down press re-scanned up to 55,205 channels
// ~7 times, unmemoized — holding Down starved input and ANR'd).
//
// Written failing-first against the 1.6.45 base (6aa1e19cc): the
// overlay is pumped standalone with a counting channel list, a query
// is typed, and 30 Downs are sent. On base each Down re-evaluates
// the filter several times (build + shelf length + active shelves),
// so the list is re-iterated ~90 times for 30 presses. On the fix
// the filter is memoized per query change, so the 30 Downs cost at
// most 2 re-iterations total.
//
// The scrim + scroll-to-focused-row parts of F3 are already in via
// the cherry-picked search commit (6aa1e19cc); this file proves only
// the memoization.
//
// No live panel use — the channels are invented.

import 'dart:collection';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plezy/i18n/strings.g.dart';
import 'package:plezy/models/livetv_channel.dart';
import 'package:plezy/screens/livetv/cable_box/cable_box_guide_menus.dart';
import 'package:plezy/services/settings_service.dart';
import 'package:plezy/theme/mono_theme.dart';

import '../../test_helpers/prefs.dart';

/// A channel list that counts how many times it is iterated — the
/// filter's scan count, directly. Each `for...in` over the list (the
/// filter's evaluation) creates one iterator.
class _CountingChannelList extends ListBase<LiveTvChannel> {
  _CountingChannelList(this._inner);

  final List<LiveTvChannel> _inner;

  /// How many iterators were created (one per filter evaluation).
  int iteratorCreations = 0;

  /// How many elements the iterators visited in total.
  int elementsVisited = 0;

  @override
  int get length => _inner.length;

  @override
  set length(int value) => _inner.length = value;

  @override
  LiveTvChannel operator [](int index) => _inner[index];

  @override
  void operator []=(int index, LiveTvChannel value) => _inner[index] = value;

  @override
  Iterator<LiveTvChannel> get iterator {
    iteratorCreations++;
    return _CountingIterator(_inner.iterator, () => elementsVisited++);
  }
}

class _CountingIterator implements Iterator<LiveTvChannel> {
  _CountingIterator(this._inner, this._onMoveNext);

  final Iterator<LiveTvChannel> _inner;
  final void Function() _onMoveNext;

  @override
  LiveTvChannel get current => _inner.current;

  @override
  bool moveNext() {
    final hasNext = _inner.moveNext();
    if (hasNext) _onMoveNext();
    return hasNext;
  }
}

/// 200 channels; the 40 'Test Channel' matches sit at the END of the
/// list, so each filter evaluation visits ~190 elements before the
/// 30-result cap stops it — a near-full scan per evaluation.
List<LiveTvChannel> _channels() {
  final channels = <LiveTvChannel>[];
  for (var i = 0; i < 160; i++) {
    channels.add(LiveTvChannel(key: 'ch$i', title: 'Channel ${i.toString().padLeft(3, '0')}'));
  }
  for (var i = 160; i < 200; i++) {
    channels.add(LiveTvChannel(key: 'ch$i', title: 'Test Channel ${i.toString().padLeft(3, '0')}'));
  }
  return channels;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    resetSharedPreferencesForTest();
    LocaleSettings.setLocaleSync(AppLocale.en);
    await SettingsService.getInstance();
  });

  testWidgets('30 rapid Downs re-iterate the channel list at most twice', (tester) async {
    final counting = _CountingChannelList(_channels());
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1280, 720);
    addTearDown(() {
      tester.view.resetDevicePixelRatio();
      tester.view.resetPhysicalSize();
    });

    await tester.pumpWidget(
      TranslationProvider(
        child: MaterialApp(
          theme: monoTheme(MonoPalette.dark),
          home: Scaffold(
            body: CableBoxSearchOverlay(
              channels: counting,
              programsByChannelScope: const {},
              isFavoriteChannel: null,
              onChannelSelected: (_) {},
              onProgramSelected: (_, _) {},
              onClose: () {},
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    // Type the query: the filter evaluates once for the new query.
    await tester.enterText(find.byType(TextField), 'test');
    await tester.pump();
    expect(find.text('Test Channel 160'), findsOneWidget, reason: 'the query must match before the Downs mean anything');
    final afterQuery = counting.iteratorCreations;

    // 30 rapid Downs: the first focuses the first result (from the
    // field), the rest walk the results shelf.
    for (var i = 0; i < 30; i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pump();
    }

    // The Downs moved the highlight (the last result is focused) but
    // must not have re-run the filter: at most 2 re-iterations for
    // all 30 presses, vs ~3 per press (~90) on the unfixed overlay.
    // The focused row's label is black + semibold; an unfocused row
    // is white + regular — this proves the Downs actually moved the
    // highlight (if the keys were dropped, no row would be focused
    // and the count below would be meaningless).
    final lastLabel = tester.widget<Text>(find.text('Test Channel 189'));
    expect(lastLabel.style?.color, Colors.black, reason: 'the 30 Downs must have walked the highlight to the last result');
    expect(lastLabel.style?.fontWeight, FontWeight.w600);
    expect(
      counting.iteratorCreations - afterQuery,
      lessThanOrEqualTo(2),
      reason: '30 Downs re-iterated the list ${counting.iteratorCreations - afterQuery} times — the filter is not memoized',
    );
  });
}
