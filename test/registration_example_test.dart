import 'package:nocterm/nocterm.dart';
import 'package:vesper/vesper.dart';
import 'package:test/test.dart';
import 'package:zema/zema.dart';

import '../example/registration_example.dart';

Map<String, Object?> validRegistrationSubmission() {
  return {
    'username': 'ada_lovelace',
    'email': 'ada@example.com',
    'password': 'correct horse battery',
    'confirm password': 'correct horse battery',
    'preferred language': 'english',
    'preferred theme': 'dark',
    'timezone': 'UTC',
    'profile picture': const FilePathValue('avatar.png'),
    'biography': '',
    'website url': 'https://example.com',
  };
}

KeyboardEvent ctrlKey(LogicalKey key) =>
    KeyboardEvent(logicalKey: key, modifiers: const ModifierKeys(ctrl: true));

Future<void> activateAfterTabs(NoctermTester tester, int tabs) async {
  for (var i = 0; i < tabs; i++) {
    await tester.sendTab();
  }
  await tester.sendEnter();
}

Future<void> completeRequiredRegistration(NoctermTester tester) async {
  await tester.enterText('ada_lovelace');
  await tester.sendTab();
  await tester.enterText('ada@example.com');
  await activateAfterTabs(tester, 1);

  await tester.enterText('correct horse battery');
  await tester.sendTab();
  await tester.enterText('correct horse battery');
  await activateAfterTabs(tester, 2);

  await tester.sendEnter();
  await tester.sendTab();
  await tester.sendArrowRight();
  await tester.sendEnter();
  await tester.sendTab();
  await tester.sendEnter();
  await activateAfterTabs(tester, 2);

  await activateAfterTabs(tester, 4);
}

void main() {
  group('registration validation', () {
    test('accepts a complete submission and normalizes optional answers', () {
      final result = validateRegistrationSubmission(
        validRegistrationSubmission(),
      );

      expect(result, isA<ZemaSuccess<Registration>>());
      final registration = result.value;
      expect(registration.username, 'ada_lovelace');
      expect(registration.email, 'ada@example.com');
      expect(registration.preferredLanguage, 'english');
      expect(registration.preferredTheme, 'dark');
      expect(registration.timezone, 'UTC');
      expect(registration.profilePicturePath, 'avatar.png');
      expect(registration.biography, isNull);
      expect(registration.websiteUrl, 'https://example.com');
    });

    test(
      'rejects mismatched password confirmation at the confirmation path',
      () {
        final submission = validRegistrationSubmission();
        submission['confirm password'] = 'different password';

        final result = validateRegistrationSubmission(submission);

        expect(result, isA<ZemaFailure<Registration>>());
        final mismatch = result.errors.singleWhere(
          (issue) => issue.code == 'passwords_mismatch',
        );
        expect(mismatch.path, ['confirm password']);
        expect(mismatch.message, 'Password and confirmation must match.');
      },
    );

    test('collects field validation issues with zema paths', () {
      final submission = validRegistrationSubmission();
      submission['username'] = 'no spaces';
      submission['email'] = 'not an email';
      submission['preferred theme'] = 'neon';
      submission['website url'] = 'not a url';

      final result = validateRegistrationSubmission(submission);

      expect(result, isA<ZemaFailure<Registration>>());
      final paths = result.errors.map((issue) => issue.path.first).toSet();
      expect(
        paths,
        containsAll(['username', 'email', 'preferred theme', 'website url']),
      );
    });
  });

  group('registration paginated example', () {
    test('uses an explicit theme instead of querying terminal colors', () {
      final app = buildRegistrationApp(onRegister: (_) {});

      expect(app.theme, TuiThemeData.dark);
    });

    test('a revealable password toggles only its display mask', () async {
      await testNocterm('registration password visibility', (tester) async {
        await tester.pumpComponent(
          const RevealablePasswordInput(label: 'password'),
        );

        await tester.enterText('secret');
        expect(tester.terminalState.containsText('••••••'), isTrue);
        expect(tester.terminalState.containsText('secret'), isFalse);

        await tester.sendKeyEvent(ctrlKey(LogicalKey.keyR));
        expect(tester.terminalState.containsText('secret'), isTrue);

        await tester.sendKeyEvent(ctrlKey(LogicalKey.keyR));
        expect(tester.terminalState.containsText('secret'), isFalse);
        expect(tester.terminalState.containsText('••••••'), isTrue);
      });
    });

    test(
      'presents all five steps and validates the final registration',
      () async {
        await testNocterm(
          'registration validation summary',
          size: const Size(110, 48),
          (tester) async {
            var registrations = 0;
            await tester.pumpComponent(
              RegistrationFormExample(onRegister: (_) => registrations++),
            );

            final title = tester.terminalState
                .findText('Registration example')
                .first;
            expect((title.x, title.y), (3, 4));
            expect(
              tester.terminalState.containsText(
                'Step 1/5: Account Information',
              ),
              isTrue,
            );
            expect(tester.terminalState.containsText('username'), isTrue);
            expect(tester.terminalState.containsText('email'), isTrue);

            await activateAfterTabs(tester, 2);
            expect(
              tester.terminalState.containsText('Step 2/5: Security'),
              isTrue,
            );
            expect(tester.terminalState.containsText('password'), isTrue);
            expect(
              tester.terminalState.containsText('confirm password'),
              isTrue,
            );

            await activateAfterTabs(tester, 3);
            expect(
              tester.terminalState.containsText('Step 3/5: Preferences'),
              isTrue,
            );
            expect(
              tester.terminalState.containsText('preferred language'),
              isTrue,
            );
            expect(
              tester.terminalState.containsText('preferred theme'),
              isTrue,
            );
            expect(tester.terminalState.containsText('timezone'), isTrue);

            await activateAfterTabs(tester, 4);
            expect(
              tester.terminalState.containsText(
                'Step 4/5: Profile Information',
              ),
              isTrue,
            );
            expect(
              tester.terminalState.containsText('profile picture'),
              isTrue,
            );
            expect(tester.terminalState.containsText('biography'), isTrue);
            expect(tester.terminalState.containsText('website url'), isTrue);

            await activateAfterTabs(tester, 4);
            expect(
              tester.terminalState.containsText(
                'Step 5/5: Review & Confirmation',
              ),
              isTrue,
            );
            expect(tester.terminalState.containsText('[ Register ]'), isTrue);

            await activateAfterTabs(tester, 1);
            expect(registrations, 0);
            expect(
              tester.terminalState.containsText(
                'Correct the registration answers',
              ),
              isTrue,
            );
            expect(
              tester.terminalState.containsText(
                'username: Must be at least 3 characters',
              ),
              isTrue,
            );
          },
        );
      },
    );

    test('review shows live answers, permits editing, and registers', () async {
      await testNocterm(
        'registration review and edit',
        size: const Size(110, 52),
        (tester) async {
          Registration? registered;
          await tester.pumpComponent(
            RegistrationFormExample(onRegister: (value) => registered = value),
          );

          await completeRequiredRegistration(tester);

          expect(
            tester.terminalState.containsText(
              'Step 5/5: Review & Confirmation',
            ),
            isTrue,
          );
          expect(tester.terminalState.containsText('ada_lovelace'), isTrue);
          expect(tester.terminalState.containsText('ada@example.com'), isTrue);
          expect(tester.terminalState.containsText('english'), isTrue);
          expect(tester.terminalState.containsText('dark'), isTrue);
          expect(tester.terminalState.containsText('UTC'), isTrue);
          expect(
            tester.terminalState.containsText('correct horse battery'),
            isFalse,
          );

          await tester.sendEnter();
          expect(
            tester.terminalState.containsText('Step 4/5: Profile Information'),
            isTrue,
          );
          await activateAfterTabs(tester, 2);
          await tester.enterText('https://example.com');
          await activateAfterTabs(tester, 2);

          expect(
            tester.terminalState.containsText(
              'Step 5/5: Review & Confirmation',
            ),
            isTrue,
          );
          expect(
            tester.terminalState.containsText('https://example.com'),
            isTrue,
          );

          await activateAfterTabs(tester, 1);
          expect(registered, isNotNull);
          expect(registered!.username, 'ada_lovelace');
          expect(registered!.websiteUrl, 'https://example.com');
        },
      );
    });
  });

  group('registration example themes', () {
    test('offers the six built-in Nocterm color themes', () {
      expect(registrationColorThemes.map((entry) => entry.name), [
        'dark',
        'light',
        'nord',
        'dracula',
        'catppuccinMocha',
        'gruvboxDark',
      ]);
      expect(registrationColorThemes.map((entry) => entry.data), [
        TuiThemeData.dark,
        TuiThemeData.light,
        TuiThemeData.nord,
        TuiThemeData.dracula,
        TuiThemeData.catppuccinMocha,
        TuiThemeData.gruvboxDark,
      ]);
    });

    test('resolves color theme names and rejects unknown names', () {
      expect(registrationColorThemeForName('nord'), same(TuiThemeData.nord));
      expect(
        registrationColorThemeForName('catppuccinMocha'),
        same(TuiThemeData.catppuccinMocha),
      );
      expect(registrationColorThemeForName('neon'), isNull);
    });

    test('threads the structural and ambient themes into the app', () {
      final app = buildRegistrationApp(
        onRegister: (_) {},
        structureTheme: PaginatedFormStructureTheme.cardShell,
        colorTheme: TuiThemeData.nord,
      );

      expect(app.theme, TuiThemeData.nord);
      final child = app.child;
      expect(child, isA<RegistrationFormExample>());
      expect(
        (child! as RegistrationFormExample).structureTheme,
        PaginatedFormStructureTheme.cardShell,
      );
    });

    test('defaults to the dark ambient theme and minimal structure', () {
      final app = buildRegistrationApp(onRegister: (_) {});

      expect(app.theme, TuiThemeData.dark);
      final child = app.child! as RegistrationFormExample;
      expect(child.structureTheme, PaginatedFormStructureTheme.minimal);
    });
  });
}
