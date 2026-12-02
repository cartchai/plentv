// Failing-first tests for 1.6.52 (c) — the programme cell's second line.
//
// The description line under programme titles is gone. When the setting
// is on, the second line is the episode name/number instead — and the
// EPG fields that carry it are the Plex episode fields: `index` /
// `parentIndex` (episode / season number) and `title` (the episode's own
// name when `grandparentTitle` names the series). Xtream / XMLTV
// programmes have no episode data at all, so they never show a second
// line. These tests reference `LiveTvProgram.episodeLine`, so on the
// 1.6.51 base they fail (unknown getter) and pass on the fix.
import 'package:flutter_test/flutter_test.dart';
import 'package:plezy/models/livetv_program.dart';

void main() {
  test('an episode with season and number reads S1E2 (1.6.52 c)', () {
    final program = LiveTvProgram(
      title: 'Pilot',
      grandparentTitle: 'Judge Judy',
      parentIndex: 1,
      index: 2,
    );
    expect(program.episodeLine, 'S1E2');
  });

  test('an episode with a number but no season reads E5 (1.6.52 c)', () {
    final program = LiveTvProgram(title: 'Pilot', grandparentTitle: 'Judge Judy', index: 5);
    expect(program.episodeLine, 'E5');
  });

  test('an episode with a name but no number reads the name (1.6.52 c)', () {
    final program = LiveTvProgram(title: 'Pilot', grandparentTitle: 'Judge Judy');
    expect(program.episodeLine, 'Pilot');
  });

  test('a plain programme with no episode data reads null (1.6.52 c)', () {
    final program = LiveTvProgram(title: 'Morning News', summary: 'Morning headlines and weather');
    expect(program.episodeLine, isNull);
  });

  test('a movie reads null — its title is not an episode name (1.6.52 c)', () {
    final program = LiveTvProgram(title: 'Casablanca', type: 'movie');
    expect(program.episodeLine, isNull);
  });

  test('a series entry whose title is the series name reads null (1.6.52 c)', () {
    final program = LiveTvProgram(title: 'Judge Judy', grandparentTitle: 'Judge Judy');
    expect(program.episodeLine, isNull);
  });
}
