import 'package:nocterm/nocterm.dart';
import 'package:vesper/vesper.dart';

/// Small test-only field fixture: a single-line text field that owns its
/// answer state, appends typed characters, and preserves exact text.
///
/// This is not a catalog component; it exists so core form architecture
/// tests can exercise the public field contract.
class TestTextField extends StatefulFormField {
  const TestTextField({
    super.key,
    required super.label,
    super.standaloneFocused,
    this.initialValue = '',
  });

  final String initialValue;

  @override
  State<TestTextField> createState() => TestTextFieldState();
}

class TestTextFieldState extends FormFieldState<TestTextField> {
  late String _text = component.initialValue;

  String get text => _text;

  @override
  Object? readValue() => _text;

  @override
  Component build(BuildContext context) {
    return FieldShell(
      label: component.label,
      focused: isFocused,
      child: Focusable(
        focused: isFocused,
        onKeyEvent: (event) {
          if (event.logicalKey == LogicalKey.backspace) {
            if (_text.isNotEmpty) {
              setState(() => _text = _text.substring(0, _text.length - 1));
            }
            return true;
          }
          final character = event.character;
          if (character != null && character.isNotEmpty) {
            setState(() => _text = _text + character);
            return true;
          }
          return false;
        },
        child: Text(
          '"$_text"',
          style: TextStyle(
            color: isFocused
                ? TuiTheme.of(context).primary
                : TuiTheme.of(context).onSurface,
          ),
        ),
      ),
    );
  }
}

/// Test-only fixture holding a typed immutable value with plus/minus keys,
/// used to prove non-text state survives pagination.
class TestCounterField extends StatefulFormField {
  const TestCounterField({
    super.key,
    required super.label,
    super.standaloneFocused,
    this.initialValue = 0,
  });

  final int initialValue;

  @override
  State<TestCounterField> createState() => TestCounterFieldState();
}

class TestCounterFieldState extends FormFieldState<TestCounterField> {
  late int _value = component.initialValue;

  int get value => _value;

  @override
  Object? readValue() => _value;

  @override
  Component build(BuildContext context) {
    return FieldShell(
      label: component.label,
      focused: isFocused,
      child: Focusable(
        focused: isFocused,
        onKeyEvent: (event) {
          if (event.logicalKey == LogicalKey.arrowUp) {
            setState(() => _value++);
            return true;
          }
          if (event.logicalKey == LogicalKey.arrowDown) {
            setState(() => _value--);
            return true;
          }
          return false;
        },
        child: Text('< $_value >'),
      ),
    );
  }
}
