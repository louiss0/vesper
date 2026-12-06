import 'dart:io';

import 'package:nocterm/nocterm.dart';
import 'package:vesper/vesper.dart';

/// Minimal end-to-end example of composing public field components in a form.
Future<void> main() async {
  Map<String, Object?>? submission;
  await runApp(
    NoctermApp(
      title: 'Nocterm Form Components',
      child: SingleForm(
        onSubmit: (values) {
          submission = values;
          shutdownApp();
        },
        children: const [
          TextInput(label: 'name', placeholder: 'Ada Lovelace'),
          CheckboxField(label: 'subscribe', initialValue: true),
        ],
      ),
    ),
  );

  final values = submission;
  if (values != null) {
    stdout.writeln('Submitted: $values');
  }
}
