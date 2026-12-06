import 'package:nocterm/nocterm.dart';
import 'package:vesper/vesper.dart';
import 'package:test/test.dart';

import '../example/questionnaire_example.dart';

void main() {
  group('canonical v1 acceptance evidence', () {
    test('a field component works without any form', () async {
      await testNocterm('acceptance standalone field', (tester) async {
        await tester.pumpComponent(
          const TextInput(label: 'full name', initialValue: 'Ada'),
        );

        expect(tester.terminalState.containsText('full name'), isTrue);
        expect(tester.terminalState.containsText('Ada'), isTrue);

        await tester.enterText(' Lovelace');
        final state = tester.findState<TextInputState>();
        expect(state.isFocused, isTrue);
        expect(state.readValue(), 'Ada Lovelace');
      });
    });

    test('a single form emits one label-keyed map', () async {
      await testNocterm('acceptance single emission', (tester) async {
        Map<String, Object?>? submitted;
        await tester.pumpComponent(
          SingleForm(
            onSubmit: (values) => submitted = values,
            children: const [TextInput(label: 'name')],
          ),
        );

        await tester.enterText('Ada');
        await tester.sendTab();
        await tester.sendEnter();

        expect(submitted, isNotNull);
        expect(submitted, {'name': 'Ada'});
        expect(submitted!.keys.toList(), ['name']);
      });
    });

    test('sibling component values appear together in the map', () async {
      await testNocterm('acceptance sibling emission', (tester) async {
        Map<String, Object?>? submitted;
        await tester.pumpComponent(
          SingleForm(
            onSubmit: (values) => submitted = values,
            children: const [
              TextInput(label: 'name'),
              CheckboxField(label: 'newsletter', initialValue: true),
              YesNoField(label: 'contact permission', initialValue: false),
            ],
          ),
        );

        await tester.enterText('Ada');
        // name -> newsletter -> contact permission -> Submit.
        await tester.sendTab();
        await tester.sendTab();
        await tester.sendTab();
        await tester.sendEnter();

        expect(submitted, {
          'name': 'Ada',
          'newsletter': true,
          'contact permission': false,
        });
        expect(submitted!.keys.toList(), [
          'name',
          'newsletter',
          'contact permission',
        ]);
      });
    });

    test('duplicate labels fail clearly', () async {
      await testNocterm('acceptance duplicate labels', (tester) async {
        Object? error;
        try {
          await tester.pumpComponent(
            SingleForm(
              onSubmit: (_) {},
              children: const [
                TextInput(label: 'name'),
                EmailInput(label: 'name'),
              ],
            ),
          );
        } catch (e) {
          error = e;
        }

        expect(error, isA<ArgumentError>());
        expect(error.toString(), contains('Duplicate form field label'));
        expect(error.toString(), contains('name'));
      });
    });

    test('the emitted map is fixed at submit activation', () async {
      await testNocterm('acceptance fixed emission', (tester) async {
        Map<String, Object?>? submitted;
        await tester.pumpComponent(
          SingleForm(
            onSubmit: (values) => submitted = values,
            children: const [TextInput(label: 'name')],
          ),
        );

        await tester.enterText('Ada');
        await tester.sendTab();
        await tester.sendEnter();
        expect(submitted, {'name': 'Ada'});

        // Return to the field and continue editing after activation. The
        // previously emitted submission map remains fixed and unmodifiable.
        await tester.sendKeyEvent(
          const KeyboardEvent(
            logicalKey: LogicalKey.tab,
            modifiers: ModifierKeys(shift: true),
          ),
        );
        await tester.enterText(' Lovelace');
        expect(tester.findState<TextInputState>().text, 'Ada Lovelace');
        expect(submitted, {'name': 'Ada'});
        expect(
          () => submitted!['name'] = 'mutated',
          throwsA(isA<UnsupportedError>()),
        );
      });
    });

    test('a paginated form retains field state across Back and Next', () async {
      await testNocterm('acceptance pagination state', (tester) async {
        await tester.pumpComponent(
          PaginatedForm(
            onSubmit: (_) {},
            pages: const [
              FormPage(
                title: 'Identity',
                children: [TextInput(label: 'name')],
              ),
              FormPage(
                title: 'Contact',
                children: [EmailInput(label: 'email')],
              ),
            ],
          ),
        );

        await tester.enterText('Ada');
        await tester.sendTab();
        await tester.sendEnter();
        expect(tester.terminalState.containsText('Step 2/2: Contact'), isTrue);

        await tester.enterText('ada@example.com');
        await tester.sendTab();
        await tester.sendEnter();
        expect(tester.terminalState.containsText('Step 1/2: Identity'), isTrue);
        expect(tester.terminalState.containsText('Ada'), isTrue);

        await tester.sendTab();
        await tester.sendEnter();
        expect(tester.terminalState.containsText('Step 2/2: Contact'), isTrue);
        expect(tester.terminalState.containsText('ada@example.com'), isTrue);
      });
    });

    test('inactive pages cannot receive focus', () async {
      await testNocterm('acceptance inactive focus', (tester) async {
        await tester.pumpComponent(
          PaginatedForm(
            onSubmit: (_) {},
            pages: const [
              FormPage(
                title: 'Identity',
                children: [TextInput(label: 'name')],
              ),
              FormPage(
                title: 'Preferences',
                children: [CheckboxField(label: 'newsletter')],
              ),
            ],
          ),
        );

        final inactiveField = tester.findState<CheckboxFieldState>();
        expect(inactiveField.isFocused, isFalse);

        // Page one's traversal cycle is only name -> Next -> name. Cycling
        // repeatedly must never land on the checkbox mounted on page two.
        for (var i = 0; i < 6; i++) {
          await tester.sendTab();
          expect(inactiveField.isFocused, isFalse);
        }
      });
    });

    test(
      'final submission includes every page including unvisited field values',
      () async {
        await testNocterm('acceptance full pagination emission', (
          tester,
        ) async {
          Map<String, Object?>? submitted;
          await tester.pumpComponent(
            PaginatedForm(
              onSubmit: (values) => submitted = values,
              pages: const [
                FormPage(
                  title: 'Identity',
                  children: [TextInput(label: 'name')],
                ),
                FormPage(
                  title: 'Contact',
                  children: [
                    EmailInput(label: 'email', initialValue: 'unset@example'),
                    CheckboxField(label: 'newsletter', initialValue: true),
                  ],
                ),
              ],
            ),
          );

          await tester.enterText('Ada');
          // name -> Next, activate it. On page two focus starts on email;
          // leave both page-two fields untouched and move email -> checkbox
          // -> Back -> Submit.
          await tester.sendTab();
          await tester.sendEnter();
          await tester.sendTab();
          await tester.sendTab();
          await tester.sendTab();
          await tester.sendEnter();

          expect(submitted, {
            'name': 'Ada',
            'email': 'unset@example',
            'newsletter': true,
          });
          expect(submitted!.keys.toList(), ['name', 'email', 'newsletter']);
        });
      },
    );

    test('forms emit without validation', () async {
      await testNocterm('acceptance no validation gate', (tester) async {
        Map<String, Object?>? submitted;
        await tester.pumpComponent(
          SingleForm(
            onSubmit: (values) => submitted = values,
            children: const [EmailInput(label: 'email')],
          ),
        );

        await tester.enterText('not an email address');
        await tester.sendTab();
        await tester.sendEnter();

        expect(submitted, {'email': 'not an email address'});
      });
    });
  });

  test(
    'the questionnaire example composes in single and paginated modes',
    () async {
      await testNocterm(
        'questionnaire single example',
        size: const Size(90, 34),
        (tester) async {
          await tester.pumpComponent(
            buildQuestionnaireForm(mode: 'single', onSubmit: (_) {}),
          );

          expect(
            tester.terminalState.containsText(
              'Developer onboarding questionnaire',
            ),
            isTrue,
          );
          expect(tester.terminalState.containsText('full name'), isTrue);
        },
      );

      await testNocterm(
        'questionnaire paginated example',
        size: const Size(90, 34),
        (tester) async {
          await tester.pumpComponent(
            buildQuestionnaireForm(mode: 'paginated', onSubmit: (_) {}),
          );

          expect(
            tester.terminalState.containsText('Step 1/3: Profile'),
            isTrue,
          );
          expect(tester.terminalState.containsText('full name'), isTrue);
        },
      );
    },
  );
}
