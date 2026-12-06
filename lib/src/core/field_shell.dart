import 'package:nocterm/nocterm.dart';

/// Shared label-plus-body chrome for field components.
///
/// Renders the field's label so the map key is visible to the user, marks
/// the focused field with a `>` indicator, and lays out the field's
/// interactive body beneath the label. Catalog field components compose
/// this shell rather than re-implementing label presentation.
///
/// ### Basic usage
///
/// ```dart
/// FieldShell(
///   label: 'custom token',
///   focused: true,
///   child: const Text('abc-123'),
/// );
/// ```
class FieldShell extends StatelessComponent {
  const FieldShell({
    super.key,
    required this.label,
    required this.focused,
    required this.child,
  });

  /// The field label rendered above the body.
  final String label;

  /// Whether the field currently holds focus.
  final bool focused;

  /// The field's interactive body.
  final Component child;

  @override
  Component build(BuildContext context) {
    final theme = TuiTheme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${focused ? '>' : ' '} $label',
          style: TextStyle(
            color: focused ? theme.primary : theme.onBackground,
            fontWeight: focused ? FontWeight.bold : FontWeight.normal,
          ),
        ),
        child,
      ],
    );
  }
}
