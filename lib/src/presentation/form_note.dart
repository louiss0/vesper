import 'package:nocterm/nocterm.dart';

/// A non-interactive block of instructions or information for a form.
///
/// Notes can appear before or between fields. They produce no answer entry,
/// have no validation meaning, and never add a keyboard traversal stop.
///
/// ### Basic usage
///
/// ```dart
/// const FormNote('Press Tab to move between fields.');
/// ```
///
/// ### Optional heading (`label`, `labelStyle`)
///
/// [label] renders a heading line above the note body, and [labelStyle]
/// merges style overrides onto that heading:
///
/// ```dart
/// const FormNote(
///   'Changes are applied only after you activate Submit.',
///   label: 'Before you start',
///   labelStyle: TextStyle(fontWeight: FontWeight.bold),
/// );
/// ```
///
/// ### Body styling (`style`)
///
/// Provide [style] to override the muted body style (`theme.outline`):
///
/// ```dart
/// const FormNote(
///   'Production deployments require an approved rollback plan.',
///   style: TextStyle(fontWeight: FontWeight.bold),
/// );
/// ```
///
/// ### Line clamping (`maxLines`)
///
/// Set [maxLines] to cap how many lines the body text can wrap across:
///
/// ```dart
/// const FormNote(
///   'All values are emitted as a single label-keyed map on submit.',
///   maxLines: 2,
/// );
/// ```
class FormNote extends StatelessComponent {
  const FormNote(
    this.text, {
    super.key,
    this.label,
    this.style,
    this.labelStyle,
    this.maxLines,
  });

  /// The note content.
  final String text;

  /// Optional visible label, such as `Note` or `Before you start`.
  final String? label;

  /// Optional style overrides merged over the muted body default.
  final TextStyle? style;

  /// Optional style overrides merged over the bold label default.
  final TextStyle? labelStyle;

  /// Optional maximum line count for the body. Text soft-wraps by default.
  final int? maxLines;

  @override
  Component build(BuildContext context) {
    final theme = TuiTheme.of(context);
    final label = this.label;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (label != null)
          Text(
            label,
            style: TextStyle(
              color: theme.onBackground,
              fontWeight: FontWeight.bold,
            ).merge(labelStyle),
          ),
        Text(
          text,
          style: TextStyle(color: theme.outline).merge(style),
          maxLines: maxLines,
        ),
      ],
    );
  }
}
