import 'package:nocterm/nocterm.dart';

/// Reusable visible label for a field.
///
/// This is presentational only: it does not register an answer, validate,
/// or participate in keyboard traversal. Requiredness is represented by a
/// visible text marker rather than by color alone.
///
/// ### Basic usage
///
/// ```dart
/// const FieldLabel('project name');
/// ```
///
/// ### Required marker (`required`, `requiredMarker`)
///
/// [required] toggles a textual suffix appended to [text], and
/// [requiredMarker] customizes that suffix (default `'*'`):
///
/// ```dart
/// const FieldLabel(
///   'work email',
///   required: true,
///   requiredMarker: '(required)',
/// );
/// ```
///
/// ### Focus presentation (`focused`)
///
/// Set [focused] to `true` to highlight the label using `theme.primary` and
/// bold text while keeping keyboard focus on the associated field:
///
/// ```dart
/// const FieldLabel('api key', focused: true);
/// ```
///
/// ### Custom text styling (`style`)
///
/// Provide [style] to merge overrides on top of the theme-aware default:
///
/// ```dart
/// const FieldLabel(
///   'release notes',
///   style: TextStyle(fontWeight: FontWeight.bold),
/// );
/// ```
///
/// ### Line clamping (`maxLines`)
///
/// Set [maxLines] to cap how many lines the label may wrap across:
///
/// ```dart
/// const FieldLabel('repository description', maxLines: 1);
/// ```
class FieldLabel extends StatelessComponent {
  const FieldLabel(
    this.text, {
    super.key,
    this.required = false,
    this.requiredMarker = '*',
    this.focused = false,
    this.style,
    this.maxLines,
  });

  /// The label text, normally the same string used as the form answer key.
  final String text;

  /// Whether to append a textual required marker.
  final bool required;

  /// The visible marker appended when [required] is true.
  final String requiredMarker;

  /// Whether the associated field is focused.
  ///
  /// This only changes presentation. The field editor remains the keyboard
  /// target; the label itself never becomes a Tab stop.
  final bool focused;

  /// Optional style overrides merged over the plain theme-aware default.
  final TextStyle? style;

  /// Optional maximum line count. Text soft-wraps by default.
  final int? maxLines;

  @override
  Component build(BuildContext context) {
    final theme = TuiTheme.of(context);
    final defaultStyle = TextStyle(
      color: focused ? theme.primary : theme.onBackground,
      fontWeight: focused ? FontWeight.bold : FontWeight.normal,
    );
    final suffix = required && requiredMarker.isNotEmpty
        ? ' $requiredMarker'
        : '';
    return Text(
      '$text$suffix',
      style: defaultStyle.merge(style),
      maxLines: maxLines,
    );
  }
}

/// Reusable help or description text for a field.
///
/// The piece is non-interactive and adds no answer entry, validation scope,
/// or Tab stop. It soft-wraps when the surrounding layout provides a narrow
/// bounded width.
///
/// ### Basic usage
///
/// ```dart
/// const FieldHelpText('Use lowercase letters and hyphens.');
/// ```
///
/// ### Custom text styling (`style`)
///
/// Provide [style] to override the muted default (`theme.outline`):
///
/// ```dart
/// const FieldHelpText(
///   'Stored only in memory for this session.',
///   style: TextStyle(fontWeight: FontWeight.bold),
/// );
/// ```
///
/// ### Line clamping (`maxLines`)
///
/// Set [maxLines] to limit wrapping in compact layouts:
///
/// ```dart
/// const FieldHelpText(
///   'Enter an absolute path or a path relative to the workspace root.',
///   maxLines: 2,
/// );
/// ```
class FieldHelpText extends StatelessComponent {
  const FieldHelpText(this.text, {super.key, this.style, this.maxLines});

  /// The help text shown below or beside a field editor.
  final String text;

  /// Optional style overrides merged over the muted default.
  final TextStyle? style;

  /// Optional maximum line count. Text soft-wraps by default.
  final int? maxLines;

  @override
  Component build(BuildContext context) {
    final theme = TuiTheme.of(context);
    return Text(
      text,
      style: TextStyle(color: theme.outline).merge(style),
      maxLines: maxLines,
    );
  }
}
