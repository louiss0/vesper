import 'package:nocterm/nocterm.dart';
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

void main() {
  group('CheckboxField', () {
    test('is a strict boolean and toggles with enter and space', () async {
      await testNocterm('checkbox field', (tester) async {
        await tester.pumpComponent(const CheckboxField(label: 'subscribe'));

        final state = tester.findState<CheckboxFieldState>();
        expect(state.value, isFalse);
        expect(state.readValue(), isFalse);
        expect(tester.terminalState.containsText('subscribe'), isTrue);

        await tester.sendKey(LogicalKey.space);
        expect(state.value, isTrue);
        await tester.sendEnter();
        expect(state.value, isFalse);
      });
    });

    test('initial value seeds the strict boolean answer', () async {
      await testNocterm('checkbox initial', (tester) async {
        await tester.pumpComponent(
          const CheckboxField(label: 'subscribe', initialValue: true),
        );

        expect(tester.findState<CheckboxFieldState>().value, isTrue);
      });
    });
  });

  group('SwitchField', () {
    test('is a strict boolean and toggles with enter and space', () async {
      await testNocterm('switch field', (tester) async {
        await tester.pumpComponent(const SwitchField(label: 'enabled'));

        final state = tester.findState<SwitchFieldState>();
        expect(state.value, isFalse);
        expect(state.readValue(), isFalse);
        expect(tester.terminalState.containsText('enabled'), isTrue);

        await tester.sendEnter();
        expect(state.value, isTrue);
        await tester.sendKey(LogicalKey.space);
        expect(state.value, isFalse);
      });
    });

    test('initial value seeds the strict boolean answer', () async {
      await testNocterm('switch initial', (tester) async {
        await tester.pumpComponent(
          const SwitchField(label: 'enabled', initialValue: true),
        );

        expect(tester.findState<SwitchFieldState>().value, isTrue);
      });
    });
  });

  group('YesNoField', () {
    test('is nullable and arrows move highlight without answering', () async {
      await testNocterm('yes no nullable', (tester) async {
        await tester.pumpComponent(const YesNoField(label: 'confirm'));

        final state = tester.findState<YesNoFieldState>();
        expect(state.value, isNull);
        expect(state.readValue(), isNull);
        expect(tester.terminalState.containsText('confirm'), isTrue);
        expect(tester.terminalState.containsText('Yes'), isTrue);
        expect(tester.terminalState.containsText('No'), isTrue);

        await tester.sendArrowRight();
        expect(state.value, isNull);
        expect(state.highlightedIndex, 1);
        await tester.sendEnter();
        expect(state.value, isFalse);

        await tester.sendArrowLeft();
        expect(state.value, isFalse);
        expect(state.highlightedIndex, 0);
        await tester.sendKey(LogicalKey.space);
        expect(state.value, isTrue);

        await sendCtrlU(tester);
        expect(state.value, isNull);
      });
    });

    test('Y and N answer directly', () async {
      await testNocterm('yes no letters', (tester) async {
        await tester.pumpComponent(const YesNoField(label: 'confirm'));

        final state = tester.findState<YesNoFieldState>();
        await tester.sendKey(LogicalKey.keyY);
        expect(state.value, isTrue);
        await tester.sendKey(LogicalKey.keyN);
        expect(state.value, isFalse);
      });
    });

    test('supports configurable affirmative and negative labels', () async {
      await testNocterm('yes no labels', (tester) async {
        await tester.pumpComponent(
          const YesNoField(
            label: 'confirm',
            yesLabel: 'Absolutely',
            noLabel: 'Never',
          ),
        );

        expect(tester.terminalState.containsText('Absolutely'), isTrue);
        expect(tester.terminalState.containsText('Never'), isTrue);
      });
    });

    test('initial value seeds without controlling later edits', () async {
      await testNocterm('yes no initial', (tester) async {
        await tester.pumpComponent(
          const YesNoField(label: 'confirm', initialValue: true),
        );

        final state = tester.findState<YesNoFieldState>();
        expect(state.value, isTrue);
        await tester.sendKey(LogicalKey.keyN);
        expect(state.value, isFalse);
      });
    });
  });

  test(
    'boolean fields participate in form aggregation as strict bools',
    () async {
      await testNocterm('boolean form aggregation', (tester) async {
        Map<String, Object?>? submitted;
        await tester.pumpComponent(
          SingleForm(
            onSubmit: (values) => submitted = values,
            children: const [
              CheckboxField(label: 'subscribe'),
              SwitchField(label: 'enabled', initialValue: true),
              YesNoField(label: 'confirm', initialValue: false),
            ],
          ),
        );

        // Toggle the first checkbox on, leave the switch seeded true, and
        // submit the nullable yes/no field's seeded false answer.
        await tester.sendEnter();
        await tester.sendTab();
        await tester.sendTab();
        await tester.sendTab();
        await tester.sendEnter();

        expect(submitted, {
          'subscribe': true,
          'enabled': true,
          'confirm': false,
        });
      });
    },
  );
}
