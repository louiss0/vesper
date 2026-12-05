import 'package:nocterm/nocterm.dart';
import 'package:nocterm_form_components/nocterm_form_components.dart';
import 'package:test/test.dart';

import 'test_fields.dart';

void main() {
  test('a field component works without any form', () async {
    await testNocterm('standalone field', (tester) async {
      await tester.pumpComponent(
        const TestTextField(label: 'name', initialValue: 'Ad'),
      );

      expect(tester.terminalState.containsText('name'), isTrue);
      expect(tester.terminalState.containsText('"Ad"'), isTrue);

      await tester.enterText('a');
      expect(tester.terminalState.containsText('"Ada"'), isTrue);

      final state = tester.findState<TestTextFieldState>();
      expect(state.readValue(), 'Ada');
      expect(state.isFocused, isTrue);
    });
  });

  test('a single form emits one label-keyed map of sibling values', () async {
    await testNocterm('single form emission', (tester) async {
      Map<String, Object?>? submitted;
      await tester.pumpComponent(
        SingleForm(
          onSubmit: (values) => submitted = values,
          children: const [
            TestTextField(label: 'name'),
            TestCounterField(label: 'age', initialValue: 18),
          ],
        ),
      );

      await tester.enterText('Ada');
      // name -> age
      await tester.sendTab();
      await tester.sendArrowUp();
      // age -> Submit; activation emits the map.
      await tester.sendTab();
      await tester.sendEnter();

      expect(submitted, isNotNull);
      expect(submitted, {'name': 'Ada', 'age': 19});
      expect(submitted!.keys.toList(), ['name', 'age']);
    });
  });

  test('the emitted map is fixed at submit activation', () async {
    await testNocterm('fixed emission', (tester) async {
      Map<String, Object?>? submitted;
      await tester.pumpComponent(
        SingleForm(
          onSubmit: (values) => submitted = values,
          children: const [TestTextField(label: 'name')],
        ),
      );

      await tester.enterText('Ada');
      // name -> Submit, submit, then edit again.
      await tester.sendTab();
      await tester.sendEnter();
      expect(submitted, {'name': 'Ada'});

      // Shift+Tab back to the field and keep editing; the emitted map must
      // not change.
      await tester.sendKeyEvent(
        const KeyboardEvent(
          logicalKey: LogicalKey.tab,
          modifiers: ModifierKeys(shift: true),
        ),
      );
      await tester.enterText('li');
      expect(tester.terminalState.containsText('"Adali"'), isTrue);
      expect(submitted, {'name': 'Ada'});
    });
  });

  test('the form emits without validating values', () async {
    await testNocterm('no validation gate', (tester) async {
      Map<String, Object?>? submitted;
      await tester.pumpComponent(
        SingleForm(
          onSubmit: (values) => submitted = values,
          children: const [TestTextField(label: 'name')],
        ),
      );

      // Nothing typed: empty text is emitted rather than blocked.
      await tester.sendTab();
      await tester.sendEnter();
      expect(submitted, {'name': ''});
    });
  });

  test('duplicate labels fail clearly when the form mounts', () async {
    await testNocterm('duplicate labels', (tester) async {
      Object? error;
      try {
        await tester.pumpComponent(
          SingleForm(
            onSubmit: (_) {},
            children: const [
              TestTextField(label: 'name'),
              TestTextField(label: 'name'),
            ],
          ),
        );
      } catch (e) {
        error = e;
      }
      expect(error, isA<ArgumentError>());
      expect(error.toString(), contains('name'));
    });
  });

  test('focus traversal moves through fields and the submit action', () async {
    await testNocterm('traversal', (tester) async {
      await tester.pumpComponent(
        SingleForm(
          onSubmit: (_) {},
          children: const [
            TestTextField(label: 'first'),
            TestTextField(label: 'second'),
          ],
        ),
      );

      expect(tester.terminalState.containsText('> first'), isTrue);
      await tester.sendTab();
      expect(tester.terminalState.containsText('> second'), isTrue);
      expect(tester.terminalState.containsText('> first'), isFalse);
    });
  });
}
