import 'package:flutter_test/flutter_test.dart';

import 'package:volleyball_stats/l10n/strings.dart';

void main() {
  test(
    'shared invite starts with a copyable code and includes Play Store link',
    () {
      final previousLanguage = S.lang;
      addTearDown(() => S.lang = previousLanguage);
      S.lang = AppLanguage.en;

      const code = 'club-id:invitation-id';
      final message = S.workspaceInviteShare('Valencia', code);

      expect(message.split('\n').first, code);
      expect(
        message,
        contains(
          'https://play.google.com/store/apps/details?id=com.volleystats.volleyball_stats',
        ),
      );
      expect(message, contains('Join a club with a code'));
    },
  );
}
