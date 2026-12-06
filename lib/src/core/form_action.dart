import 'package:nocterm/nocterm.dart';

import 'form_controller.dart';
import 'form_scope.dart';

/// The ambient surface a [FormAction] is rendered on.
///
/// Determines which `on*` foreground role the unfocused action text uses:
/// [FormActionSurface.surface] pairs with `onSurface` on `surface`-filled
/// regions, while [FormActionSurface.canvas] pairs with `onBackground` on
/// the ordinary terminal canvas.
enum FormActionSurface {
  /// Rendered on a `surface`-filled region.
  surface,

  /// Rendered on the ordinary terminal canvas.
  canvas,
}

/// A focusable form action such as Submit, Next, or Back.
///
/// Actions participate in the same controller-managed traversal order as
/// fields but never contribute answer entries to the submission map.
/// Enter or Space activates the action. Actions work standalone when no
/// form exists.
///
/// ### Basic usage
///
/// ```dart
/// FormAction(
///   label: 'Continue',
///   onActivated: () => print('activated'),
/// );
/// ```
///
/// ### Primary emphasis (`primary`)
///
/// Set [primary] to `true` to highlight the action with the theme's `primary`
/// fill and `onPrimary` foreground when focused:
///
/// ```dart
/// FormAction(
///   label: 'Submit',
///   primary: true,
///   onActivated: () => print('submitted'),
/// );
/// ```
///
/// ### Background pairing (`surface`)
///
/// Set [surface] to [FormActionSurface.canvas] when the action sits directly
/// on the terminal canvas (`onBackground`), or leave the default
/// [FormActionSurface.surface] when it sits on a `surface`-filled container
/// (`onSurface`):
///
/// ```dart
/// FormAction(
///   label: 'Cancel',
///   surface: FormActionSurface.canvas,
///   onActivated: () => print('cancelled'),
/// );
/// ```
///
/// ### Conditional focusability (`focusableWhen`)
///
/// Provide [focusableWhen] so the form controller skips the action during
/// Tab traversal whenever the predicate returns `false`:
///
/// ```dart
/// var canGoBack = false;
///
/// FormAction(
///   label: '< Back',
///   focusableWhen: () => canGoBack,
///   onActivated: () => print('back'),
/// );
/// ```
///
/// ### Standalone focus (`standaloneFocused`)
///
/// Outside a form, [standaloneFocused] controls whether the action accepts
/// keyboard input (defaults to `true`). Inside a form it is ignored:
///
/// ```dart
/// FormAction(
///   label: 'Preview',
///   standaloneFocused: false,
///   onActivated: () {},
/// );
/// ```
class FormAction extends StatefulComponent {
  const FormAction({
    super.key,
    required this.label,
    required this.onActivated,
    this.primary = false,
    this.standaloneFocused = true,
    this.focusableWhen,
    this.surface = FormActionSurface.surface,
  });

  /// The visible text of the action.
  final String label;

  /// Invoked when the user activates the action with Enter or Space.
  final void Function() onActivated;

  /// Whether the action is rendered as the primary action.
  final bool primary;

  /// Whether the action is keyboard-focused when used outside any form.
  final bool standaloneFocused;

  /// Optional predicate consulted during focus traversal. When it returns
  /// false the action is skipped and cannot receive focus; when omitted the
  /// action is always focusable.
  final bool Function()? focusableWhen;

  /// The surface the action is rendered on. Selects the unfocused
  /// foreground role: `onSurface` for [FormActionSurface.surface] or
  /// `onBackground` for [FormActionSurface.canvas].
  final FormActionSurface surface;

  @override
  State<FormAction> createState() => _FormActionState();
}

class _FormActionState extends State<FormAction> {
  FormController? _controller;
  int? _token;
  int? _pageIndex;

  bool get _focused {
    final controller = _controller;
    final token = _token;
    if (controller == null || token == null) {
      return component.standaloneFocused;
    }
    return controller.isFocused(token);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final controller = FormScope.maybeOf(context);
    final pageIndex = FormPageScope.maybeOf(context)?.index;
    if (controller == _controller && pageIndex == _pageIndex) {
      return;
    }
    _unregister();
    _controller = controller;
    _pageIndex = pageIndex;
    if (controller != null) {
      _token = controller.registerAction(
        pageIndex: pageIndex,
        focusableWhen: component.focusableWhen,
      );
      controller.addListener(_handleControllerChange);
    }
  }

  @override
  void dispose() {
    _unregister();
    super.dispose();
  }

  void _unregister() {
    final controller = _controller;
    final token = _token;
    if (controller != null && token != null) {
      controller.removeListener(_handleControllerChange);
      controller.unregister(token);
    }
    _controller = null;
    _token = null;
  }

  void _handleControllerChange() {
    if (mounted) {
      setState(() {});
    }
  }

  /// The unfocused foreground role paired with the action's surface:
  /// `onBackground` on the canvas, `onSurface` on a surface fill.
  Color _unfocusedForeground(TuiThemeData theme) {
    return switch (component.surface) {
      FormActionSurface.canvas => theme.onBackground,
      FormActionSurface.surface => theme.onSurface,
    };
  }

  @override
  Component build(BuildContext context) {
    final theme = TuiTheme.of(context);
    final focused = _focused;
    return Focusable(
      focused: focused,
      onKeyEvent: (event) {
        if (event.logicalKey == LogicalKey.enter ||
            event.logicalKey == LogicalKey.space) {
          component.onActivated();
          return true;
        }
        return false;
      },
      child: Text(
        '[ ${component.label} ]',
        style: TextStyle(
          color: focused
              ? (component.primary ? theme.onPrimary : theme.primary)
              : _unfocusedForeground(theme),
          backgroundColor: focused && component.primary ? theme.primary : null,
          fontWeight: focused ? FontWeight.bold : FontWeight.normal,
        ),
      ),
    );
  }
}
