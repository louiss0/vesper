import 'package:nocterm/nocterm.dart';
import 'package:vesper/vesper.dart';
import 'package:test/test.dart';

void main() {
  group('NumericTextField', () {
    test(
      'works standalone and preserves exact unfinished or malformed text',
      () async {
        await testNocterm('numeric text exact draft', (tester) async {
          await tester.pumpComponent(
            const NumericTextField(
              label: 'amount',
              mode: NumericTextMode.decimal,
              initialValue: '-0.50',
            ),
          );

          expect(tester.terminalState.containsText('amount'), isTrue);
          await tester.enterText('x.');
          final state = tester.findState<NumericTextFieldState>();
          expect(state.text, '-0.50x.');
          expect(state.readValue(), '-0.50x.');
        });
      },
    );

    test('seeds initial text without becoming controlled', () async {
      await testNocterm('numeric text initial seed', (tester) async {
        await tester.pumpComponent(
          const NumericTextField(label: 'count', initialValue: '0012'),
        );
        final state = tester.findState<NumericTextFieldState>();
        expect(state.readValue(), '0012');

        await tester.sendBackspace();
        expect(state.readValue(), '001');
      });
    });

    test(
      'optionally steps keyboard input with clamping and snapping',
      () async {
        await testNocterm('numeric text stepping', (tester) async {
          await tester.pumpComponent(
            const NumericTextField(
              label: 'decimal',
              mode: NumericTextMode.decimal,
              initialValue: '0.3',
              minimum: 0,
              maximum: 1,
              step: 0.2,
              keyboardStepping: true,
            ),
          );

          await tester.sendArrowUp();
          var state = tester.findState<NumericTextFieldState>();
          expect(state.text, '0.4');

          for (var i = 0; i < 8; i++) {
            await tester.sendArrowUp();
          }
          expect(state.text, '1.0');
        });
      },
    );

    test(
      'participates in form emission as exact text without validation',
      () async {
        await testNocterm('numeric text form emission', (tester) async {
          Map<String, Object?>? submitted;
          await tester.pumpComponent(
            SingleForm(
              onSubmit: (values) => submitted = values,
              children: const [
                NumericTextField(label: 'amount', initialValue: '1.'),
              ],
            ),
          );

          await tester.sendTab();
          await tester.sendEnter();
          expect(submitted, {'amount': '1.'});
        });
      },
    );
  });

  group('steppers', () {
    test('integer stepper emits int and clamps arrow adjustment', () async {
      await testNocterm('integer stepper', (tester) async {
        await tester.pumpComponent(
          const IntegerStepperField(
            label: 'age',
            initialValue: 18,
            minimum: 0,
            maximum: 20,
          ),
        );

        final state = tester.findState<IntegerStepperFieldState>();
        expect(state.value, 18);
        expect(state.readValue(), isA<int>());

        await tester.sendArrowUp();
        expect(state.value, 19);
        await tester.sendArrowDown();
        await tester.sendArrowDown();
        expect(state.value, 17);
        await tester.sendKey(LogicalKey.end);
        expect(state.value, 20);
        await tester.sendArrowUp();
        expect(state.value, 20);
        await tester.sendKey(LogicalKey.home);
        expect(state.value, 0);
        expect(tester.terminalState.containsText('age'), isTrue);
      });
    });

    test(
      'decimal stepper emits double, snaps steps, and uses page increments',
      () async {
        await testNocterm('decimal stepper', (tester) async {
          await tester.pumpComponent(
            const DecimalStepperField(
              label: 'ratio',
              initialValue: 0.2,
              minimum: 0,
              maximum: 1,
              step: 0.2,
              pageStep: 0.4,
            ),
          );

          final state = tester.findState<DecimalStepperFieldState>();
          expect(state.value, isA<double>());
          await tester.sendArrowUp();
          expect(state.value, closeTo(0.4, 0.000001));
          await tester.sendKey(LogicalKey.pageUp);
          expect(state.value, closeTo(0.8, 0.000001));
          await tester.sendKey(LogicalKey.pageUp);
          expect(state.value, closeTo(1.0, 0.000001));
        });
      },
    );
  });

  group('ranges', () {
    test(
      'integer range uses typed values, step/page adjustment, and bounds',
      () async {
        await testNocterm('integer range', (tester) async {
          await tester.pumpComponent(
            const IntegerRangeField(label: 'completion', initialValue: 30),
          );

          final state = tester.findState<IntegerRangeFieldState>();
          expect(state.value, 30);
          expect(state.readValue(), isA<int>());

          await tester.sendArrowRight();
          expect(state.value, 31);
          await tester.sendArrowUp();
          expect(state.value, 41);
          await tester.sendKey(LogicalKey.end);
          expect(state.value, 100);
          await tester.sendArrowRight();
          expect(state.value, 100);
          await tester.sendKey(LogicalKey.home);
          expect(state.value, 0);
          expect(tester.terminalState.containsText('completion'), isTrue);
        });
      },
    );

    test(
      'decimal range snaps decimal steps without binary artifacts',
      () async {
        await testNocterm('decimal range', (tester) async {
          await tester.pumpComponent(
            const DecimalRangeField(
              label: 'opacity',
              minimum: 0,
              maximum: 1,
              step: 0.1,
              initialValue: 0.3,
            ),
          );

          final state = tester.findState<DecimalRangeFieldState>();
          await tester.sendArrowRight();
          expect(state.value, closeTo(0.4, 0.000001));
          expect(state.displayText, contains('0.4'));
          await tester.sendKey(LogicalKey.end);
          expect(state.value, closeTo(1.0, 0.000001));
        });
      },
    );

    test(
      'form emission contains natural typed stepper and range values',
      () async {
        await testNocterm('typed numeric form emission', (tester) async {
          Map<String, Object?>? submitted;
          await tester.pumpComponent(
            SingleForm(
              onSubmit: (values) => submitted = values,
              children: const [
                IntegerStepperField(label: 'count', initialValue: 2),
                DecimalRangeField(
                  label: 'level',
                  minimum: 0,
                  maximum: 5,
                  step: 0.5,
                  initialValue: 2.5,
                ),
              ],
            ),
          );

          await tester.sendArrowUp();
          await tester.sendTab();
          await tester.sendArrowRight();
          await tester.sendTab();
          await tester.sendEnter();

          expect(submitted, {'count': 3, 'level': 3.0});
        });
      },
    );
  });
}
