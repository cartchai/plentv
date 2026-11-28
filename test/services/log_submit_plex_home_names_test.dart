// Log redaction — Plex Home user display names (1.6.37, failing-first).
//
// The public debug logs (issues #11, #13, #14) contained lines like
// "ActiveProfileBinder: bound 1/1 Plex servers for <first name>" — the
// active Plex profile name was never redacted. Root cause: Plex Home
// users are VIRTUAL profiles (Profile.virtualPlexHome) with no Profile
// row, so collectSensitiveValuesForLogSubmit — which only reads the
// ProfileRegistry — never saw their names. The names live in the Plex
// Home users cache (SharedPreferences `plex_home_users_{connectionId}`),
// which the collector must also read.
//
// Synthetic names only — never the real profile or home-user names.
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plezy/database/app_database.dart';
import 'package:plezy/services/log_submit_service.dart';
import 'package:plezy/services/storage_service.dart';
import 'package:plezy/utils/log_redaction_manager.dart';

import '../test_helpers/prefs.dart';

const _activeName = 'Alex Rivers';
const _homeUserName = 'Sam Taylor';

List<Map<String, dynamic>> _plexHomeUsersJson() => [
      {
        'id': 1,
        'uuid': 'home-uuid-alex',
        'title': _activeName,
        'username': 'alexr',
        'email': null,
        'friendlyName': _activeName,
        'thumb': '',
        'hasPassword': false,
        'restricted': false,
        'updatedAt': null,
        'admin': true,
        'guest': false,
        'protected': false,
      },
      {
        'id': 2,
        'uuid': 'home-uuid-sam',
        'title': _homeUserName,
        'username': 'samt',
        'email': null,
        'friendlyName': null,
        'thumb': '',
        'hasPassword': false,
        'restricted': false,
        'updatedAt': null,
        'admin': false,
        'guest': false,
        'protected': false,
      },
    ];

Future<void> _seedPlexHomeCache() async {
  final storage = await StorageService.getInstance();
  await storage.savePlexHomeUsersCache('plex-conn-1', _plexHomeUsersJson());
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    resetSharedPreferencesForTest();
  });

  tearDown(LogRedactionManager.clearTrackedValues);

  group('collectPlexHomeUserNamesForLogSubmit', () {
    test('P1: gathers the cached Plex Home users names', () async {
      await _seedPlexHomeCache();

      final names = await collectPlexHomeUserNamesForLogSubmit();
      expect(names, contains(_activeName));
      expect(names, contains(_homeUserName));
      expect(names, contains('alexr'));
      expect(names, contains('samt'));
    });

    test('P2: an undecodable cache slot is skipped, the rest still read', () async {
      final storage = await StorageService.getInstance();
      await storage.savePlexHomeUsersCache('plex-conn-1', _plexHomeUsersJson());
      // A corrupt slot under another connection id must not break the read.
      await storage.prefs.setString('plex_home_users_broken', 'not-json-at-all');

      final names = await collectPlexHomeUserNamesForLogSubmit();
      expect(names, contains(_activeName));
      expect(names, contains(_homeUserName));
    });

    test('P3: empty cache returns an empty set', () async {
      expect(await collectPlexHomeUserNamesForLogSubmit(), isEmpty);
    });
  });

  group('collectSensitiveValuesForLogSubmit with Plex Home users', () {
    test('P4: the registry collector also includes the home-user names', () async {
      await _seedPlexHomeCache();
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);

      final values = await collectSensitiveValuesForLogSubmit(db);
      expect(values, contains(_activeName));
      expect(values, contains(_homeUserName));
    });

    test('P5: a synthetic log naming the active profile and a home user '
        'comes out with both replaced and everything else untouched', () async {
      await _seedPlexHomeCache();
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);
      final values = await collectSensitiveValuesForLogSubmit(db);

      const log =
          'ActiveProfileBinder: bound 1/1 Plex servers for Alex Rivers\n'
          'ActiveProfileBinder: cache lookup for Sam Taylor (account=plex-conn-1, useCache=true, preVerified=false): MISS\n'
          'Discover loaded 19 items';
      final redacted = redactDiagnosticLogForSubmit(log, extraSensitiveValues: values);

      expect(redacted, isNot(contains(_activeName)));
      expect(redacted, isNot(contains(_homeUserName)));
      expect(redacted, contains('bound 1/1 Plex servers for [REDACTED]'));
      expect(redacted, contains('cache lookup for [REDACTED]'));
      expect(redacted, contains('Discover loaded 19 items'));
    });
  });
}
