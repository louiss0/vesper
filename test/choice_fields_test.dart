import 'package:nocterm/nocterm.dart' hide isEmpty;
import 'package:vesper/vesper.dart';
import 'package:test/test.dart';

Future<void> sendCtrlU(NoctermTester tester) {
  return tester.sendKeyEvent(
    const KeyboardEvent(
      logicalKey: LogicalKey.keyU,
      modifiers: ModifierKeys(ctrl: true),
    ),
  );
}

const contactOptions = [
  ChoiceOption<String>(
    value: 'email',
    label: 'Email',
    description: 'Fastest response',
  ),
  ChoiceOption<String>(value: 'phone', label: 'Phone'),
  ChoiceOption<String>(value: 'letter', label: 'Letter', disabled: true),
];

const topicOptions = [
  ChoiceOption<String>(value: 'forms', label: 'Forms'),
  ChoiceOption<String>(value: 'validation', label: 'Validation'),
  ChoiceOption<String>(value: 'theming', label: 'Theming'),
];

void main() {
  group('RadioList', () {
    test('owns a typed nullable answer and arrows do not commit', () async {
      await testNocterm('radio list state', (tester) async {
        await tester.pumpComponent(
          RadioList<String>(label: 'contact', options: contactOptions),
        );

        final state = tester.findState<RadioListState<String>>();
        expect(state.value, isNull);
        expect(state.readValue(), isNull);
        expect(tester.terminalState.containsText('contact'), isTrue);
        expect(tester.terminalState.containsText('Email'), isTrue);
        expect(tester.terminalState.containsText('Fastest response'), isTrue);

        await tester.sendArrowDown();
        expect(state.value, isNull);
        await tester.sendEnter();
        expect(state.value, 'phone');
        expect(state.readValue(), 'phone');

        await sendCtrlU(tester);
        expect(state.value, isNull);
      });
    });

    test('skips disabled options during keyboard movement', () async {
      await testNocterm('radio disabled movement', (tester) async {
        await tester.pumpComponent(
          RadioList<String>(label: 'contact', options: contactOptions),
        );

        final state = tester.findState<RadioListState<String>>();
        expect(state.highlightedIndex, 0);
        await tester.sendArrowDown();
        expect(state.highlightedIndex, 1);
        await tester.sendArrowDown();
        expect(state.highlightedIndex, 0);
      });
    });

    test('initial value seeds rather than controls the answer', () async {
      await testNocterm('radio initial value', (tester) async {
        await tester.pumpComponent(
          RadioList<String>(
            label: 'contact',
            options: contactOptions,
            initialValue: 'email',
          ),
        );

        final state = tester.findState<RadioListState<String>>();
        expect(state.value, 'email');
        await tester.sendArrowDown();
        await tester.sendKey(LogicalKey.space);
        expect(state.value, 'phone');
      });
    });

    test('duplicate option values are invalid', () {
      expect(
        () => RadioList<String>(
          label: 'broken',
          options: const [
            ChoiceOption(value: 'same', label: 'One'),
            ChoiceOption(value: 'same', label: 'Two'),
          ],
        ),
        throwsArgumentError,
      );
    });
  });

  group('CompactSingleSelect', () {
    test('expands inline, cancels unchanged, and commits explicitly', () async {
      await testNocterm('compact single', (tester) async {
        await tester.pumpComponent(
          CompactSingleSelect<String>(
            label: 'contact',
            options: contactOptions,
          ),
        );

        final state = tester.findState<CompactSingleSelectState<String>>();
        expect(state.value, isNull);
        expect(state.isExpanded, isFalse);
        expect(tester.terminalState.containsText('Select…'), isTrue);
        expect(tester.terminalState.containsText('Phone'), isFalse);

        await tester.sendEnter();
        expect(state.isExpanded, isTrue);
        expect(state.value, isNull);
        expect(tester.terminalState.containsText('Phone'), isTrue);

        await tester.sendArrowDown();
        expect(state.value, isNull);
        await tester.sendEscape();
        expect(state.isExpanded, isFalse);
        expect(state.value, isNull);

        await tester.sendKey(LogicalKey.space);
        await tester.sendArrowDown();
        await tester.sendEnter();
        expect(state.isExpanded, isFalse);
        expect(state.value, 'phone');

        await sendCtrlU(tester);
        expect(state.value, isNull);
      });
    });

    test('tab cancels expansion without committing', () async {
      await testNocterm('compact single tab cancel', (tester) async {
        await tester.pumpComponent(
          CompactSingleSelect<String>(
            label: 'contact',
            options: contactOptions,
          ),
        );

        final state = tester.findState<CompactSingleSelectState<String>>();
        await tester.sendEnter();
        await tester.sendArrowDown();
        await tester.sendTab();

        expect(state.isExpanded, isFalse);
        expect(state.value, isNull);
      });
    });

    test('uses a configurable placeholder', () async {
      await testNocterm('compact single placeholder', (tester) async {
        await tester.pumpComponent(
          CompactSingleSelect<String>(
            label: 'contact',
            options: contactOptions,
            placeholder: 'Choose contact',
          ),
        );

        expect(tester.terminalState.containsText('Choose contact'), isTrue);
      });
    });
  });

  group('CheckboxGroup', () {
    test('is null until touched and preserves user selection order', () async {
      await testNocterm('checkbox group order', (tester) async {
        await tester.pumpComponent(
          CheckboxGroup<String>(label: 'topics', options: topicOptions),
        );

        final state = tester.findState<CheckboxGroupState<String>>();
        expect(state.values, isNull);
        expect(state.readValue(), isNull);

        await tester.sendArrowDown();
        await tester.sendKey(LogicalKey.space);
        expect(state.values, ['validation']);
        await tester.sendArrowDown();
        await tester.sendKey(LogicalKey.space);
        expect(state.values, ['validation', 'theming']);
        expect(state.readValue(), ['validation', 'theming']);

        final exposed = state.values!;
        expect(() => exposed.add('forms'), throwsUnsupportedError);

        await tester.sendArrowUp();
        await tester.sendKey(LogicalKey.space);
        expect(state.values, ['theming']);
        await tester.sendArrowDown();
        await tester.sendKey(LogicalKey.space);
        expect(state.values, isEmpty);

        await sendCtrlU(tester);
        expect(state.values, isNull);
      });
    });

    test('deduplicates initial values in first-selection order', () async {
      await testNocterm('checkbox initial order', (tester) async {
        await tester.pumpComponent(
          CheckboxGroup<String>(
            label: 'topics',
            options: topicOptions,
            initialValues: const ['theming', 'forms', 'theming'],
          ),
        );

        final state = tester.findState<CheckboxGroupState<String>>();
        expect(state.values, ['theming', 'forms']);
      });
    });

    test('prevents selections above the configured maximum', () async {
      await testNocterm('checkbox maximum', (tester) async {
        await tester.pumpComponent(
          CheckboxGroup<String>(
            label: 'topics',
            options: topicOptions,
            maxSelections: 1,
          ),
        );

        final state = tester.findState<CheckboxGroupState<String>>();
        await tester.sendKey(LogicalKey.space);
        expect(state.values, ['forms']);
        await tester.sendArrowDown();
        await tester.sendKey(LogicalKey.space);
        expect(state.values, ['forms']);
        expect(
          tester.terminalState.containsText('At most 1 selection'),
          isTrue,
        );
      });
    });
  });

  group('CompactMultiSelect', () {
    test(
      'uses temporary editing state and commits in selection order',
      () async {
        await testNocterm('compact multi commit', (tester) async {
          await tester.pumpComponent(
            CompactMultiSelect<String>(label: 'topics', options: topicOptions),
          );

          final state = tester.findState<CompactMultiSelectState<String>>();
          expect(state.values, isNull);
          expect(state.isExpanded, isFalse);

          await tester.sendEnter();
          expect(state.isExpanded, isTrue);
          expect(state.values, isNull);

          await tester.sendArrowDown();
          await tester.sendKey(LogicalKey.space);
          expect(state.values, isNull);
          await tester.sendArrowDown();
          await tester.sendKey(LogicalKey.space);
          await tester.sendEnter();

          expect(state.isExpanded, isFalse);
          expect(state.values, ['validation', 'theming']);
          expect(tester.terminalState.containsText('Validation'), isTrue);
        });
      },
    );

    test('escape and focus loss cancel uncommitted changes', () async {
      await testNocterm('compact multi cancel', (tester) async {
        await tester.pumpComponent(
          CompactMultiSelect<String>(
            label: 'topics',
            options: topicOptions,
            initialValues: const ['forms'],
          ),
        );

        final state = tester.findState<CompactMultiSelectState<String>>();
        await tester.sendEnter();
        await tester.sendArrowDown();
        await tester.sendKey(LogicalKey.space);
        await tester.sendEscape();
        expect(state.isExpanded, isFalse);
        expect(state.values, ['forms']);

        await tester.sendEnter();
        await tester.sendArrowDown();
        await tester.sendKey(LogicalKey.space);
        await tester.sendTab();
        expect(state.isExpanded, isFalse);
        expect(state.values, ['forms']);
      });
    });

    test('ctrl+u clears the nullable answer', () async {
      await testNocterm('compact multi clear', (tester) async {
        await tester.pumpComponent(
          CompactMultiSelect<String>(
            label: 'topics',
            options: topicOptions,
            initialValues: const ['forms'],
          ),
        );

        final state = tester.findState<CompactMultiSelectState<String>>();
        await tester.sendEnter();
        await sendCtrlU(tester);
        expect(state.values, isNull);
        expect(state.isExpanded, isFalse);
      });
    });
  });

  group('choice contract details', () {
    test('initial-selection flags seed but do not control answers', () async {
      await testNocterm('initial-selection flags', (tester) async {
        await tester.pumpComponent(
          Column(
            children: [
              RadioList<String>(
                label: 'contact',
                options: const [
                  ChoiceOption(value: 'email', label: 'Email'),
                  ChoiceOption(
                    value: 'phone',
                    label: 'Phone',
                    initiallySelected: true,
                  ),
                ],
              ),
              CheckboxGroup<String>(
                label: 'topics',
                options: const [
                  ChoiceOption(
                    value: 'forms',
                    label: 'Forms',
                    initiallySelected: true,
                  ),
                  ChoiceOption(value: 'validation', label: 'Validation'),
                  ChoiceOption(
                    value: 'theming',
                    label: 'Theming',
                    initiallySelected: true,
                  ),
                ],
              ),
            ],
          ),
        );

        expect(tester.findState<RadioListState<String>>().value, 'phone');
        expect(tester.findState<CheckboxGroupState<String>>().values, [
          'forms',
          'theming',
        ]);
      });
    });

    test('horizontal radio lists use left and right movement', () async {
      await testNocterm('horizontal radio', (tester) async {
        await tester.pumpComponent(
          RadioList<String>(
            label: 'contact',
            options: contactOptions,
            horizontal: true,
          ),
        );

        final state = tester.findState<RadioListState<String>>();
        await tester.sendArrowRight();
        expect(state.highlightedIndex, 1);
        expect(state.value, isNull);
        await tester.sendEnter();
        expect(state.value, 'phone');
        await tester.sendArrowLeft();
        expect(state.value, 'phone');
        await tester.sendEnter();
        expect(state.value, 'email');
      });
    });

    test('compact single-select skips disabled options', () async {
      await testNocterm('compact disabled movement', (tester) async {
        await tester.pumpComponent(
          CompactSingleSelect<String>(
            label: 'contact',
            options: const [
              ChoiceOption(value: 'email', label: 'Email'),
              ChoiceOption(value: 'phone', label: 'Phone', disabled: true),
              ChoiceOption(value: 'letter', label: 'Letter'),
            ],
          ),
        );

        final state = tester.findState<CompactSingleSelectState<String>>();
        await tester.sendEnter();
        await tester.sendArrowDown();
        expect(state.highlightedIndex, 2);
        await tester.sendEnter();
        expect(state.value, 'letter');
      });
    });

    test(
      'committing an untouched compact multi-select answers empty',
      () async {
        await testNocterm('compact multi empty commit', (tester) async {
          await tester.pumpComponent(
            CompactMultiSelect<String>(label: 'topics', options: topicOptions),
          );

          final state = tester.findState<CompactMultiSelectState<String>>();
          await tester.sendEnter();
          await tester.sendEnter();
          expect(state.values, isEmpty);
          expect(state.values, isNotNull);
        });
      },
    );

    test('missing seeded multiple-choice values are preserved', () async {
      await testNocterm('missing seeded choice', (tester) async {
        await tester.pumpComponent(
          CheckboxGroup<String>(
            label: 'topics',
            options: topicOptions,
            initialValues: const ['missing'],
          ),
        );

        final state = tester.findState<CheckboxGroupState<String>>();
        await tester.sendKey(LogicalKey.space);
        expect(state.values, ['missing', 'forms']);
        await tester.sendKey(LogicalKey.space);
        expect(state.values, ['missing']);
      });
    });

    test('shift+tab cancels compact expansion', () async {
      await testNocterm('shift tab cancel', (tester) async {
        await tester.pumpComponent(
          CompactMultiSelect<String>(label: 'topics', options: topicOptions),
        );

        final state = tester.findState<CompactMultiSelectState<String>>();
        await tester.sendEnter();
        await tester.sendKeyEvent(
          const KeyboardEvent(
            logicalKey: LogicalKey.tab,
            modifiers: ModifierKeys(shift: true),
          ),
        );
        expect(state.isExpanded, isFalse);
        expect(state.values, isNull);
      });
    });

    test('form focus loss cancels compact multi-select editing', () async {
      await testNocterm('compact form focus loss', (tester) async {
        await tester.pumpComponent(
          SingleForm(
            onSubmit: (_) {},
            children: [
              CompactMultiSelect<String>(
                label: 'topics',
                options: topicOptions,
              ),
              const CheckboxField(label: 'subscribe'),
            ],
          ),
        );

        final state = tester.findState<CompactMultiSelectState<String>>();
        await tester.sendEnter();
        await tester.sendKey(LogicalKey.space);
        await tester.sendTab();

        expect(state.isExpanded, isFalse);
        expect(state.values, isNull);
        expect(tester.terminalState.containsText('> subscribe'), isTrue);
      });
    });
  });

  test(
    'choice fields participate in form aggregation with typed values',
    () async {
      await testNocterm('choice form aggregation', (tester) async {
        Map<String, Object?>? submitted;
        await tester.pumpComponent(
          SingleForm(
            onSubmit: (values) => submitted = values,
            children: [
              RadioList<String>(label: 'contact', options: contactOptions),
              CheckboxGroup<String>(label: 'topics', options: topicOptions),
            ],
          ),
        );

        await tester.sendEnter();
        await tester.sendTab();
        await tester.sendKey(LogicalKey.space);
        await tester.sendTab();
        await tester.sendEnter();

        expect(submitted, {
          'contact': 'email',
          'topics': ['forms'],
        });
        expect(
          () => (submitted!['topics']! as List).add('bad'),
          throwsUnsupportedError,
        );
      });
    },
  );
}
