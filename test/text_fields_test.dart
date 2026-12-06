import 'package:nocterm/nocterm.dart';
import 'package:vesper/vesper.dart';
import 'package:test/test.dart';

void main() {
  group('single-line text input', () {
    test(
      'works standalone, renders its label, and preserves exact text',
      () async {
        await testNocterm('standalone text input', (tester) async {
          await tester.pumpComponent(
            const TextInput(label: 'name', initialValue: 'Ada'),
          );

          expect(tester.terminalState.containsText('name'), isTrue);
          expect(tester.terminalState.containsText('Ada'), isTrue);

          await tester.enterText('  Lovelace!');
          final state = tester.findState<TextInputState>();
          expect(state.text, 'Ada  Lovelace!');
          expect(state.readValue(), 'Ada  Lovelace!');
          expect(state.isFocused, isTrue);
        });
      },
    );

    test('registers with a form and emits the live exact answer', () async {
      await testNocterm('text input form registration', (tester) async {
        Map<String, Object?>? submitted;
        await tester.pumpComponent(
          SingleForm(
            onSubmit: (values) => submitted = values,
            children: const [
              TextInput(label: 'name'),
              EmailInput(label: 'email', initialValue: 'ada@example'),
            ],
          ),
        );

        expect(tester.terminalState.containsText('> name'), isTrue);
        await tester.enterText('Ada');
        await tester.sendTab();
        expect(tester.terminalState.containsText('> email'), isTrue);
        await tester.sendTab();
        await tester.sendEnter();

        expect(submitted, {'name': 'Ada', 'email': 'ada@example'});
        expect(submitted!.keys.toList(), ['name', 'email']);
      });
    });
  });

  group('semantic single-line inputs', () {
    test('email, URL, and telephone preserve malformed text exactly', () async {
      await testNocterm('semantic exact text', (tester) async {
        Map<String, Object?>? submitted;
        await tester.pumpComponent(
          SingleForm(
            onSubmit: (values) => submitted = values,
            children: const [
              EmailInput(label: 'email'),
              UrlInput(label: 'url'),
              TelephoneInput(label: 'phone'),
            ],
          ),
        );

        await tester.enterText(' not-an-email ');
        await tester.sendTab();
        await tester.enterText('example..com//');
        await tester.sendTab();
        await tester.enterText('call me maybe');
        await tester.sendTab();
        await tester.sendEnter();

        expect(submitted, {
          'email': ' not-an-email ',
          'url': 'example..com//',
          'phone': 'call me maybe',
        });
      });
    });
  });

  group('Enter behavior', () {
    test('single-line plain Enter does not submit or change pages', () async {
      await testNocterm('single-line enter ownership', (tester) async {
        var submissions = 0;
        await tester.pumpComponent(
          PaginatedForm(
            onSubmit: (_) => submissions++,
            pages: const [
              FormPage(
                title: 'Input',
                children: [TextInput(label: 'name')],
              ),
              FormPage(title: 'Other', children: []),
            ],
          ),
        );

        await tester.sendEnter();

        expect(tester.terminalState.containsText('Step 1/2: Input'), isTrue);
        expect(submissions, 0);
        expect(tester.findState<TextInputState>().text, '');
      });
    });

    test(
      'multiline plain Enter inserts a newline without changing pages',
      () async {
        await testNocterm('multiline enter ownership', (tester) async {
          var submissions = 0;
          await tester.pumpComponent(
            PaginatedForm(
              onSubmit: (_) => submissions++,
              pages: const [
                FormPage(
                  title: 'Feedback',
                  children: [
                    MultilineTextInput(
                      label: 'feedback',
                      initialValue: 'first',
                      maxLines: 4,
                    ),
                  ],
                ),
                FormPage(title: 'Other', children: []),
              ],
            ),
          );

          await tester.sendEnter();
          await tester.enterText('second');

          expect(
            tester.terminalState.containsText('Step 1/2: Feedback'),
            isTrue,
          );
          expect(submissions, 0);
          expect(tester.findState<TextInputState>().text, 'first\nsecond');
        });
      },
    );
  });

  group('password input', () {
    test(
      'masks only the display while the exact text remains the answer',
      () async {
        await testNocterm('password masking', (tester) async {
          Map<String, Object?>? submitted;
          await tester.pumpComponent(
            SingleForm(
              onSubmit: (values) => submitted = values,
              children: const [
                PasswordInput(label: 'password', initialValue: 'secret'),
              ],
            ),
          );

          expect(tester.terminalState.containsText('••••••'), isTrue);
          expect(tester.terminalState.containsText('secret'), isFalse);
          expect(tester.findState<TextInputState>().text, 'secret');

          await tester.sendTab();
          await tester.sendEnter();
          expect(submitted, {'password': 'secret'});
        });
      },
    );
  });

  group('search input', () {
    test('Ctrl+U clears the current exact search text', () async {
      await testNocterm('search clear', (tester) async {
        await tester.pumpComponent(
          const SearchInput(label: 'search', initialValue: 'forms'),
        );

        expect(tester.findState<TextInputState>().text, 'forms');
        await tester.sendKeyEvent(
          const KeyboardEvent(
            logicalKey: LogicalKey.keyU,
            modifiers: ModifierKeys(ctrl: true),
          ),
        );
        expect(tester.findState<TextInputState>().text, '');
      });
    });
  });

  group('suggested text input', () {
    test(
      'highlights, accepts, and inserts the app-supplied suggestion value',
      () async {
        await testNocterm('suggestion acceptance', (tester) async {
          await tester.pumpComponent(
            const SuggestedTextInput(
              label: 'city',
              suggestions: [
                TextSuggestion(label: 'London', value: 'LON'),
                TextSuggestion(label: 'Lisbon', value: 'LIS'),
                TextSuggestion(label: 'Paris', value: 'PAR'),
              ],
            ),
          );

          expect(tester.terminalState.containsText('London'), isTrue);
          expect(tester.terminalState.containsText('> London'), isFalse);

          await tester.sendArrowDown();
          expect(tester.terminalState.containsText('> London'), isTrue);
          await tester.sendArrowDown();
          expect(tester.terminalState.containsText('> Lisbon'), isTrue);

          await tester.sendEnter();
          final state = tester.findState<TextInputState>();
          expect(state.text, 'LIS');
          expect(tester.terminalState.containsText('> Lisbon'), isFalse);
        });
      },
    );

    test(
      'escape dismisses hints and arbitrary unmatched free text remains',
      () async {
        await testNocterm('suggestion free text', (tester) async {
          Map<String, Object?>? submitted;
          await tester.pumpComponent(
            SingleForm(
              onSubmit: (values) => submitted = values,
              children: const [
                SuggestedTextInput(
                  label: 'city',
                  suggestions: [TextSuggestion(label: 'London')],
                ),
              ],
            ),
          );

          expect(tester.terminalState.containsText('London'), isTrue);
          await tester.sendEscape();
          expect(tester.terminalState.containsText('London'), isFalse);

          await tester.enterText('nowhere');
          await tester.sendTab();
          await tester.sendEnter();
          expect(submitted, {'city': 'nowhere'});
        });
      },
    );

    test(
      'typing filters hints by label without constraining the answer',
      () async {
        await testNocterm('suggestion filtering', (tester) async {
          await tester.pumpComponent(
            const SuggestedTextInput(
              label: 'city',
              suggestions: [
                TextSuggestion(label: 'London'),
                TextSuggestion(label: 'Lisbon'),
                TextSuggestion(label: 'Paris'),
              ],
            ),
          );

          await tester.enterText('li');
          expect(tester.terminalState.containsText('Lisbon'), isTrue);
          expect(tester.terminalState.containsText('London'), isFalse);
          expect(tester.terminalState.containsText('Paris'), isFalse);
          expect(tester.findState<TextInputState>().text, 'li');
        });
      },
    );
  });

  group('initial values', () {
    test('seed state instead of controlling it across rebuilds', () async {
      await testNocterm('initial value seeding', (tester) async {
        await tester.pumpComponent(const _SeedHarness());

        await tester.enterText(' typed');
        expect(tester.findState<TextInputState>().text, 'seed typed');

        tester.findState<_SeedHarnessState>().changeInitial('replacement');
        await tester.pump();
        expect(tester.findState<TextInputState>().text, 'seed typed');
      });
    });
  });
}

class _SeedHarness extends StatefulComponent {
  const _SeedHarness();

  @override
  State createState() => _SeedHarnessState();
}

class _SeedHarnessState extends State<_SeedHarness> {
  String initial = 'seed';

  void changeInitial(String value) {
    setState(() => initial = value);
  }

  @override
  Component build(BuildContext context) {
    return TextInput(label: 'name', initialValue: initial);
  }
}
