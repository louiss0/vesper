import 'package:nocterm/nocterm.dart';
import 'package:nocterm_form_components/nocterm_form_components.dart';
import 'package:test/test.dart';

import 'test_fields.dart';

PaginatedForm buildForm(void Function(Map<String, Object?>) onSubmit) {
  return PaginatedForm(
    onSubmit: onSubmit,
    pages: const [
      FormPage(
        title: 'Identity',
        children: [
          TestTextField(label: 'name'),
          TestCounterField(label: 'age', initialValue: 18),
        ],
      ),
      FormPage(
        title: 'Contact',
        children: [TestTextField(label: 'email')],
      ),
    ],
  );
}

Future<void> activateFocusedAction(dynamic tester) async {
  await tester.sendEnter();
}

void main() {
  test(
    'a paginated form retains field state moving backward and forward',
    () async {
      await testNocterm('state retention', (tester) async {
        await tester.pumpComponent(buildForm((_) {}));

        await tester.enterText('Ada');
        // name -> age -> Next.
        await tester.sendTab();
        await tester.sendArrowUp();
        await tester.sendTab();
        await activateFocusedAction(tester);
        expect(tester.terminalState.containsText('Step 2/2: Contact'), isTrue);

        await tester.enterText('ada@example.com');

        // email -> Back; go back to page one and confirm state survives.
        await tester.sendTab();
        await activateFocusedAction(tester);
        expect(tester.terminalState.containsText('Step 1/2: Identity'), isTrue);
        expect(tester.terminalState.containsText('"Ada"'), isTrue);
        expect(tester.terminalState.containsText('< 19 >'), isTrue);

        // Forward again: the email typed on page two is still there.
        await tester.sendTab();
        await tester.sendTab();
        await activateFocusedAction(tester);
        expect(tester.terminalState.containsText('Step 2/2: Contact'), isTrue);
        expect(tester.terminalState.containsText('"ada@example.com"'), isTrue);
      });
    },
  );

  test('inactive pages cannot receive focus', () async {
    await testNocterm('inactive focus', (tester) async {
      await tester.pumpComponent(buildForm((_) {}));

      // Focus starts on the first field of page one. Tab order on page one
      // is name -> age -> Next; the email field on the inactive page is
      // never reachable.
      expect(tester.terminalState.containsText('> name'), isTrue);
      await tester.sendTab();
      expect(tester.terminalState.containsText('> age'), isTrue);
      expect(tester.terminalState.containsText('> email'), isFalse);
      await tester.sendTab();
      // Next action focused; activating it must not happen from typing.
      // Cycle once more: focus wraps back to name, never landing on email.
      await tester.sendTab();
      expect(tester.terminalState.containsText('> name'), isTrue);
      expect(tester.terminalState.containsText('> email'), isFalse);
    });
  });

  test('back is unavailable on the first page', () async {
    await testNocterm('back availability', (tester) async {
      await tester.pumpComponent(buildForm((_) {}));
      expect(tester.terminalState.containsText('< Back'), isFalse);

      // Move to page two.
      await tester.sendTab();
      await tester.sendTab();
      await activateFocusedAction(tester);
      expect(tester.terminalState.containsText('< Back'), isTrue);
    });
  });

  test('final-page submission includes values from every page', () async {
    await testNocterm('full submission', (tester) async {
      Map<String, Object?>? submitted;
      await tester.pumpComponent(buildForm((values) => submitted = values));

      // Edit only page one, then move forward and submit on page two.
      await tester.enterText('Ada');
      await tester.sendTab();
      await tester.sendArrowUp();
      await tester.sendTab();
      await activateFocusedAction(tester);

      // On page two focus starts on its first field; tab to Submit.
      await tester.sendTab();
      await tester.sendTab();
      await activateFocusedAction(tester);

      expect(submitted, isNotNull);
      expect(submitted, {'name': 'Ada', 'age': 19, 'email': ''});
      expect(submitted!.keys.toList(), ['name', 'age', 'email']);
    });
  });

  test('submission includes values from pages never visited', () async {
    await testNocterm('unvisited pages', (tester) async {
      Map<String, Object?>? submitted;
      await tester.pumpComponent(
        PaginatedForm(
          onSubmit: (values) => submitted = values,
          pages: const [
            FormPage(
              title: 'Only page one',
              children: [TestTextField(label: 'first')],
            ),
            FormPage(
              title: 'Never edited',
              children: [
                TestTextField(label: 'second', initialValue: 'untouched'),
                TestCounterField(label: 'third', initialValue: 7),
              ],
            ),
          ],
        ),
      );

      // Go straight to page two without editing anything, then submit
      // without touching the page-two fields.
      await tester.sendTab();
      await activateFocusedAction(tester);
      await tester.sendTab();
      await tester.sendTab();
      await tester.sendTab();
      await activateFocusedAction(tester);

      expect(submitted, {'first': '', 'second': 'untouched', 'third': 7});
    });
  });

  test('page changes do not emit or transform values', () async {
    await testNocterm('no emission on paging', (tester) async {
      var submissions = 0;
      await tester.pumpComponent(buildForm((_) => submissions++));

      await tester.enterText('Ada');
      await tester.sendTab();
      await tester.sendTab();
      await activateFocusedAction(tester);
      expect(tester.terminalState.containsText('Step 2/2: Contact'), isTrue);
      expect(submissions, 0);
    });
  });

  test('enter inside a field does not submit or change pages', () async {
    await testNocterm('enter ownership', (tester) async {
      var submissions = 0;
      await tester.pumpComponent(buildForm((_) => submissions++));

      // Focus is on the name field. The fixture does not consume Enter, so
      // it bubbles without activating anything: no page change, no submit.
      await tester.sendEnter();
      expect(tester.terminalState.containsText('Step 1/2: Identity'), isTrue);
      expect(submissions, 0);
    });
  });
}
