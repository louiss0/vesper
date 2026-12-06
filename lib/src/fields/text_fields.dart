/// Text-like field components.
///
/// These components wrap Nocterm's text editor in the form-field contract:
/// each owns its editing state, renders its label by default, preserves the
/// exact current text as its answer, and works both standalone and inside a
/// form. They intentionally do not validate or normalize input.
library;

import 'package:nocterm/nocterm.dart';

import '../core/field_shell.dart';
import '../core/form_field.dart';

/// A presentational suggestion for a [SuggestedTextInput].
///
/// [label] is what the user sees and what typed text is matched against.
/// When accepted, [value] is inserted instead when one was supplied;
/// otherwise the label itself is inserted. Accepting a suggestion never
/// constrains later edits: the answer remains free text.
///
/// ### Basic usage
///
/// ```dart
/// const TextSuggestion(label: 'Platform');
/// ```
///
/// ### Separate insertion text (`value`)
///
/// Supply [value] when accepting the suggestion should insert a different
/// string than the displayed [label]:
///
/// ```dart
/// const TextSuggestion(label: 'US East (Virginia)', value: 'us-east-1');
/// ```
class TextSuggestion {
  const TextSuggestion({required this.label, this.value});

  /// The visible suggestion text.
  final String label;

  /// The app-supplied value inserted on acceptance, or null to insert [label].
  final String? value;

  /// The text inserted when this suggestion is accepted.
  String get insertionValue => value ?? label;
}

/// Shared configuration for the text-like catalog components.
abstract class _TextInputBase extends StatefulFormField {
  const _TextInputBase({
    super.key,
    required super.label,
    super.standaloneFocused,
    this.initialValue = '',
    this.placeholder,
    this.width = 38,
    this.maxLines,
    this.obscureText = false,
    this.obscuringCharacter = '•',
  }) : assert(maxLines == null || maxLines > 0),
       assert(width > 0);

  /// The initial text used to seed the independently owned editing state.
  final String initialValue;

  /// Placeholder text shown while the editor is empty.
  final String? placeholder;

  /// The editor width in terminal cells, including its border and padding.
  final double width;

  /// The maximum number of lines, or null for an unlimited multiline editor.
  final int? maxLines;

  /// Whether the editor masks the displayed text.
  final bool obscureText;

  /// The display mask used when [obscureText] is true.
  final String obscuringCharacter;
}

/// A standalone single-line text field.
///
/// The exact typed string is the answer, including whitespace and malformed
/// or unfinished input. Plain Enter is consumed by the editor and does not
/// activate form actions.
///
/// ### Basic usage
///
/// ```dart
/// const TextInput(label: 'project name');
/// ```
///
/// ### Pre-filled seed text (`initialValue`)
///
/// ```dart
/// const TextInput(label: 'project name', initialValue: 'vesper-cli');
/// ```
///
/// ### Empty-field hint (`placeholder`)
///
/// ```dart
/// const TextInput(label: 'project name', placeholder: 'my-app');
/// ```
///
/// ### Custom editor width (`width`)
///
/// ```dart
/// const TextInput(label: 'short code', width: 16);
/// ```
///
/// ### Standalone focus (`standaloneFocused`)
///
/// Outside a form, set [standaloneFocused] to `false` to render the field
/// unfocused (ignored inside a form):
///
/// ```dart
/// const TextInput(label: 'preview', standaloneFocused: false);
/// ```
class TextInput extends _TextInputBase {
  const TextInput({
    super.key,
    required super.label,
    super.standaloneFocused,
    super.initialValue,
    super.placeholder,
    super.width,
  }) : super(maxLines: 1);

  @override
  State createState() => TextInputState<TextInput>();
}

/// A standalone multiline text field.
///
/// Plain Enter inserts a newline rather than submitting, changing pages, or
/// activating a form action. Embedded newlines are preserved exactly in the
/// answer.
///
/// ### Basic usage
///
/// ```dart
/// const MultilineTextInput(label: 'description');
/// ```
///
/// ### Pre-filled multiline text (`initialValue`)
///
/// ```dart
/// const MultilineTextInput(
///   label: 'release notes',
///   initialValue: 'Initial release\nAdded CLI support',
/// );
/// ```
///
/// ### Empty-field hint (`placeholder`)
///
/// ```dart
/// const MultilineTextInput(
///   label: 'summary',
///   placeholder: 'Describe what changed...',
/// );
/// ```
///
/// ### Box dimensions (`width`, `maxLines`)
///
/// [width] sets the editor width in terminal cells and [maxLines] caps the
/// line count (default `3`, or `null` for unlimited lines):
///
/// ```dart
/// const MultilineTextInput(
///   label: 'bio',
///   width: 56,
///   maxLines: 5,
/// );
/// ```
///
/// ### Standalone focus (`standaloneFocused`)
///
/// ```dart
/// const MultilineTextInput(label: 'notes', standaloneFocused: false);
/// ```
class MultilineTextInput extends _TextInputBase {
  const MultilineTextInput({
    super.key,
    required super.label,
    super.standaloneFocused,
    super.initialValue,
    super.placeholder,
    super.width,
    super.maxLines = 3,
  });

  @override
  State createState() => TextInputState<MultilineTextInput>();
}

/// A semantic single-line search field.
///
/// Search preserves exact free text. As a small editing affordance, Ctrl+U
/// clears the current search text.
///
/// ### Basic usage
///
/// ```dart
/// const SearchInput(label: 'filter');
/// ```
///
/// ### Pre-filled query (`initialValue`)
///
/// ```dart
/// const SearchInput(label: 'filter', initialValue: 'status:open');
/// ```
///
/// ### Empty-field hint (`placeholder`)
///
/// ```dart
/// const SearchInput(label: 'filter', placeholder: 'Search packages...');
/// ```
///
/// ### Custom editor width (`width`)
///
/// ```dart
/// const SearchInput(label: 'filter', width: 50);
/// ```
///
/// ### Standalone focus (`standaloneFocused`)
///
/// ```dart
/// const SearchInput(label: 'filter', standaloneFocused: false);
/// ```
class SearchInput extends _TextInputBase {
  const SearchInput({
    super.key,
    required super.label,
    super.standaloneFocused,
    super.initialValue,
    super.placeholder,
    super.width,
  }) : super(maxLines: 1);

  @override
  State createState() => TextInputState<SearchInput>();
}

/// A semantic single-line email field.
///
/// Vesper is not a validation framework: this component preserves exactly
/// what was typed and leaves address validation to the consuming application.
///
/// ### Basic usage
///
/// ```dart
/// const EmailInput(label: 'email');
/// ```
///
/// ### Pre-filled address (`initialValue`)
///
/// ```dart
/// const EmailInput(label: 'work email', initialValue: 'ada@example.com');
/// ```
///
/// ### Empty-field hint (`placeholder`)
///
/// ```dart
/// const EmailInput(label: 'work email', placeholder: 'you@company.com');
/// ```
///
/// ### Custom editor width (`width`)
///
/// ```dart
/// const EmailInput(label: 'work email', width: 44);
/// ```
///
/// ### Standalone focus (`standaloneFocused`)
///
/// ```dart
/// const EmailInput(label: 'work email', standaloneFocused: false);
/// ```
class EmailInput extends _TextInputBase {
  const EmailInput({
    super.key,
    required super.label,
    super.standaloneFocused,
    super.initialValue,
    super.placeholder,
    super.width,
  }) : super(maxLines: 1);

  @override
  State createState() => TextInputState<EmailInput>();
}

/// A semantic single-line URL field.
///
/// The exact typed text is emitted without validation or normalization.
///
/// ### Basic usage
///
/// ```dart
/// const UrlInput(label: 'homepage');
/// ```
///
/// ### Pre-filled URL (`initialValue`)
///
/// ```dart
/// const UrlInput(label: 'repository', initialValue: 'https://example.com');
/// ```
///
/// ### Empty-field hint (`placeholder`)
///
/// ```dart
/// const UrlInput(
///   label: 'webhook',
///   placeholder: 'https://hooks.example.com/notify',
/// );
/// ```
///
/// ### Custom editor width (`width`)
///
/// ```dart
/// const UrlInput(label: 'webhook', width: 52);
/// ```
///
/// ### Standalone focus (`standaloneFocused`)
///
/// ```dart
/// const UrlInput(label: 'webhook', standaloneFocused: false);
/// ```
class UrlInput extends _TextInputBase {
  const UrlInput({
    super.key,
    required super.label,
    super.standaloneFocused,
    super.initialValue,
    super.placeholder,
    super.width,
  }) : super(maxLines: 1);

  @override
  State createState() => TextInputState<UrlInput>();
}

/// A semantic single-line telephone field.
///
/// The exact typed text is emitted without validation or normalization.
///
/// ### Basic usage
///
/// ```dart
/// const TelephoneInput(label: 'phone');
/// ```
///
/// ### Pre-filled number (`initialValue`)
///
/// ```dart
/// const TelephoneInput(label: 'on-call phone', initialValue: '+1 555-0100');
/// ```
///
/// ### Empty-field hint (`placeholder`)
///
/// ```dart
/// const TelephoneInput(label: 'phone', placeholder: '+1 555-0199');
/// ```
///
/// ### Custom editor width (`width`)
///
/// ```dart
/// const TelephoneInput(label: 'phone', width: 24);
/// ```
///
/// ### Standalone focus (`standaloneFocused`)
///
/// ```dart
/// const TelephoneInput(label: 'phone', standaloneFocused: false);
/// ```
class TelephoneInput extends _TextInputBase {
  const TelephoneInput({
    super.key,
    required super.label,
    super.standaloneFocused,
    super.initialValue,
    super.placeholder,
    super.width,
  }) : super(maxLines: 1);

  @override
  State createState() => TextInputState<TelephoneInput>();
}

/// A masked single-line password field.
///
/// Masking is display-only. The exact password string remains the answer so
/// the consuming application can perform its own authentication or storage
/// behavior. This component does not provide encryption, secure storage,
/// confirmation pairing, strength measurement, or reveal behavior.
///
/// ### Basic usage
///
/// ```dart
/// const PasswordInput(label: 'password');
/// ```
///
/// ### Custom mask glyph (`obscuringCharacter`)
///
/// Change the character rendered in place of each typed character (default
/// `'•'`):
///
/// ```dart
/// const PasswordInput(label: 'api token', obscuringCharacter: '*');
/// ```
///
/// ### Pre-filled secret (`initialValue`)
///
/// ```dart
/// const PasswordInput(label: 'passphrase', initialValue: 'temporary');
/// ```
///
/// ### Empty-field hint (`placeholder`)
///
/// ```dart
/// const PasswordInput(label: 'password', placeholder: 'Enter passphrase');
/// ```
///
/// ### Custom editor width (`width`)
///
/// ```dart
/// const PasswordInput(label: 'pin', width: 16);
/// ```
///
/// ### Standalone focus (`standaloneFocused`)
///
/// ```dart
/// const PasswordInput(label: 'password', standaloneFocused: false);
/// ```
class PasswordInput extends _TextInputBase {
  const PasswordInput({
    super.key,
    required super.label,
    super.standaloneFocused,
    super.initialValue,
    super.placeholder,
    super.width,
    super.obscuringCharacter,
  }) : super(maxLines: 1, obscureText: true);

  @override
  State createState() => TextInputState<PasswordInput>();
}

/// A free-text single-line field with inline suggestions.
///
/// Suggestions are hints, not a hidden choice constraint. Matching labels
/// appear beneath the focused editor, Arrow Up/Down moves the highlight,
/// plain Enter accepts a highlighted suggestion, and Escape dismisses the
/// list until the text changes or an arrow key reopens it. Users can still
/// submit arbitrary text that matches no suggestion.
///
/// ### Basic usage
///
/// ```dart
/// const SuggestedTextInput(label: 'region');
/// ```
///
/// ### Inline hints (`suggestions`)
///
/// Provide [TextSuggestion] entries to display prefix-matched hints while
/// focused:
///
/// ```dart
/// const SuggestedTextInput(
///   label: 'region',
///   suggestions: [
///     TextSuggestion(label: 'US East', value: 'us-east-1'),
///     TextSuggestion(label: 'EU West', value: 'eu-west-1'),
///   ],
/// );
/// ```
///
/// ### Pre-filled text (`initialValue`)
///
/// ```dart
/// const SuggestedTextInput(
///   label: 'region',
///   initialValue: 'us-east-1',
///   suggestions: [TextSuggestion(label: 'us-east-1')],
/// );
/// ```
///
/// ### Empty-field hint (`placeholder`)
///
/// ```dart
/// const SuggestedTextInput(
///   label: 'owning team',
///   placeholder: 'Start typing a team',
/// );
/// ```
///
/// ### Custom editor width (`width`)
///
/// ```dart
/// const SuggestedTextInput(label: 'cluster', width: 46);
/// ```
///
/// ### Standalone focus (`standaloneFocused`)
///
/// ```dart
/// const SuggestedTextInput(label: 'cluster', standaloneFocused: false);
/// ```
class SuggestedTextInput extends _TextInputBase {
  const SuggestedTextInput({
    super.key,
    required super.label,
    super.standaloneFocused,
    super.initialValue,
    super.placeholder,
    super.width,
    this.suggestions = const [],
  }) : super(maxLines: 1);

  /// The suggestion hints matched by their visible labels.
  final List<TextSuggestion> suggestions;

  @override
  State createState() => TextInputState<SuggestedTextInput>();
}

/// The state shared by all text-like catalog components.
///
/// Exposes the current exact text through [text], [value], and [readValue].
/// Because the controller is owned here, changing the component's initial
/// value in a later rebuild does not control or overwrite this state.
class TextInputState<T extends StatefulFormField> extends FormFieldState<T> {
  late final TextEditingController _controller;
  late String _lastText;
  var _suggestionIndex = -1;
  var _suggestionsSuppressed = false;

  _TextInputBase get _input => component as _TextInputBase;

  /// The exact current text owned by this field.
  String get text => _controller.text;

  /// The exact current answer value.
  String get value => text;

  /// The controller owned by this field.
  ///
  /// This is exposed for advanced embedding and tests. Prefer [text] or form
  /// aggregation for ordinary answer access; do not replace the controller.
  TextEditingController get controller => _controller;

  @override
  Object? readValue() => text;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: _input.initialValue);
    _lastText = _controller.text;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Component build(BuildContext context) {
    final theme = TuiTheme.of(context);
    final focused = isFocused;
    final input = _input;
    final editor = TextField(
      controller: _controller,
      focused: focused,
      obscureText: input.obscureText,
      obscuringCharacter: input.obscuringCharacter,
      maxLines: input.maxLines,
      width: input.width,
      placeholder: input.placeholder,
      placeholderStyle: TextStyle(color: theme.outline),
      style: TextStyle(color: theme.onSurface),
      cursorColor: theme.primary,
      selectionColor: theme.selectionColor,
      onChanged: _handleTextChanged,
      onKeyEvent: _handleEditorKey,
      onPaste: input.maxLines == 1 ? _rejectPasteContainingNewline : null,
      decoration: InputDecoration(
        border: BoxBorder.all(
          color: theme.outlineVariant,
          style: BoxBorderStyle.rounded,
        ),
        focusedBorder: BoxBorder.all(
          color: theme.primary,
          style: BoxBorderStyle.bold,
        ),
        fillColor: focused ? theme.selectionColor : theme.surface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 1),
      ),
    );

    return FieldShell(
      label: component.label,
      focused: focused,
      child: _buildBody(context, editor, focused),
    );
  }

  Component _buildBody(BuildContext context, Component editor, bool focused) {
    final input = component;
    if (input is! SuggestedTextInput) {
      return editor;
    }

    final matches = _matchingSuggestions(input);
    final visible = focused && !_suggestionsSuppressed && matches.isNotEmpty;
    if (!visible) {
      return editor;
    }

    final theme = TuiTheme.of(context);
    final highlight = _suggestionIndex < matches.length ? _suggestionIndex : -1;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        editor,
        for (var i = 0; i < matches.length; i++)
          Text(
            '${i == highlight ? '>' : ' '} ${matches[i].label}',
            style: TextStyle(
              color: i == highlight ? theme.primary : theme.outline,
              backgroundColor: i == highlight ? theme.selectionColor : null,
              fontWeight: i == highlight ? FontWeight.bold : FontWeight.normal,
            ),
          ),
      ],
    );
  }

  List<TextSuggestion> _matchingSuggestions(SuggestedTextInput input) {
    final query = _controller.text.toLowerCase();
    return [
      for (final suggestion in input.suggestions)
        if (suggestion.label.toLowerCase().startsWith(query)) suggestion,
    ];
  }

  void _handleTextChanged(String value) {
    if (value != _lastText) {
      _lastText = value;
      _suggestionIndex = -1;
      _suggestionsSuppressed = false;
    }
    if (mounted) {
      setState(() {});
    }
  }

  bool _rejectPasteContainingNewline(String pastedText) {
    return pastedText.contains('\n') || pastedText.contains('\r');
  }

  bool _handleEditorKey(KeyboardEvent event) {
    if (_handleSuggestionKey(event)) {
      return true;
    }

    if (_input is SearchInput && event.matches(LogicalKey.keyU, ctrl: true)) {
      _controller.text = '';
      _controller.selection = const TextSelection.collapsed(offset: 0);
      return true;
    }

    final plainEnter =
        event.logicalKey == LogicalKey.enter &&
        !event.isShiftPressed &&
        !event.isControlPressed &&
        !event.isAltPressed;
    if (plainEnter) {
      if (_input.maxLines != 1) {
        _insertNewlineAtSelection();
      }
      return true;
    }

    return false;
  }

  bool _handleSuggestionKey(KeyboardEvent event) {
    final input = component;
    if (input is! SuggestedTextInput) {
      return false;
    }

    final matches = _matchingSuggestions(input);
    final key = event.logicalKey;
    final plainEnter =
        key == LogicalKey.enter &&
        !event.isShiftPressed &&
        !event.isControlPressed &&
        !event.isAltPressed;

    if ((key == LogicalKey.arrowDown || key == LogicalKey.arrowUp) &&
        matches.isNotEmpty) {
      setState(() {
        _suggestionsSuppressed = false;
        if (_suggestionIndex < 0 || _suggestionIndex >= matches.length) {
          _suggestionIndex = key == LogicalKey.arrowDown
              ? 0
              : matches.length - 1;
        } else if (key == LogicalKey.arrowDown) {
          _suggestionIndex = (_suggestionIndex + 1) % matches.length;
        } else {
          _suggestionIndex =
              (_suggestionIndex - 1 + matches.length) % matches.length;
        }
      });
      return true;
    }

    if (plainEnter &&
        !_suggestionsSuppressed &&
        _suggestionIndex >= 0 &&
        _suggestionIndex < matches.length) {
      final accepted = matches[_suggestionIndex].insertionValue;
      _controller.text = accepted;
      _controller.selection = TextSelection.collapsed(offset: accepted.length);
      setState(() {
        _lastText = accepted;
        _suggestionIndex = -1;
        _suggestionsSuppressed = true;
      });
      return true;
    }

    if (key == LogicalKey.escape &&
        !_suggestionsSuppressed &&
        matches.isNotEmpty) {
      setState(() {
        _suggestionIndex = -1;
        _suggestionsSuppressed = true;
      });
      return true;
    }

    return false;
  }

  void _insertNewlineAtSelection() {
    final text = _controller.text;
    final selection = _controller.selection;
    final maxLines = _input.maxLines;

    if (maxLines != null && maxLines > 1) {
      final currentLines = text.split('\n').length;
      if (currentLines + 1 > maxLines) {
        return;
      }
    }

    final start = _clampOffset(selection.start, text.length);
    final end = _clampOffset(selection.end, text.length);
    final extent = _clampOffset(selection.extentOffset, text.length);
    final collapsed = start == end;

    final String newText;
    final int newOffset;
    if (!collapsed) {
      newText = '${text.substring(0, start)}\n${text.substring(end)}';
      newOffset = start + 1;
    } else {
      newText = '${text.substring(0, extent)}\n${text.substring(extent)}';
      newOffset = extent + 1;
    }

    _controller.text = newText;
    _controller.selection = TextSelection.collapsed(offset: newOffset);
  }

  static int _clampOffset(int offset, int length) {
    if (offset < 0) {
      return 0;
    }
    if (offset > length) {
      return length;
    }
    return offset;
  }
}
