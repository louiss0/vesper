import 'package:nocterm/nocterm.dart';
import 'package:vesper/vesper.dart';
import 'package:test/test.dart';

import 'test_fields.dart';

void main() {
  test(
    'field label uses a text required marker and help wraps narrowly',
    () async {
      await testNocterm('narrow field text', size: const Size(24, 10), (
        tester,
      ) async {
        await tester.pumpComponent(
          const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FieldLabel('A very long contact label', required: true),
              FieldHelpText('Use an address where we can reach you.'),
            ],
          ),
        );

        final labelStart = tester.terminalState.findText('A very long').single;
        final labelEnd = tester.terminalState.findText('label *').single;
        expect(labelEnd.y, greaterThan(labelStart.y));

        final helpStart = tester.terminalState
            .findText('Use an address')
            .single;
        final helpEnd = tester.terminalState.findText('reach you.').single;
        expect(helpEnd.y, greaterThan(helpStart.y));
      });
    },
  );

  test('note adds no answers or tab stops inside a form', () async {
    await testNocterm('presentational traversal', size: const Size(60, 16), (
      tester,
    ) async {
      Map<String, Object?>? submitted;
      await tester.pumpComponent(
        SingleForm(
          onSubmit: (values) => submitted = values,
          children: const [
            FormNote('Answers are only used to reply to you.'),
            TestTextField(label: 'name'),
          ],
        ),
      );

      expect(
        tester.terminalState.containsText(
          'Answers are only used to reply to you.',
        ),
        isTrue,
      );
      expect(tester.terminalState.containsText('> name'), isTrue);
      await tester.sendTab();
      await tester.sendEnter();

      expect(submitted, {'name': ''});
    });
  });
}
