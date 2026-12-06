import 'package:nocterm/nocterm.dart';

import '../core/form_action.dart';
import '../core/form_controller.dart';
import '../core/form_scope.dart';

/// A form that presents all of its field components together in one body.
///
/// A single form is composition plus aggregation: it arranges sibling
/// field components in deterministic order, provides Tab/Shift+Tab focus
/// traversal through the visible fields and actions, and emits one fixed
/// label-keyed map when the user activates Submit. It has no page model
/// and no validation gate: the consuming application decides what the
/// emitted values mean and what happens next.
///
/// ### Basic usage
///
/// ```dart
/// SingleForm(
///   onSubmit: (values) => print(values),
///   children: const [
///     TextInput(label: 'name'),
///     EmailInput(label: 'email'),
///   ],
/// );
/// ```
///
/// ### Custom submit button (`submitLabel`)
///
/// Use [submitLabel] to match the action to the workflow instead of the
/// default `'Submit'`:
///
/// ```dart
/// SingleForm(
///   submitLabel: 'Create project',
///   onSubmit: (values) => print(values),
///   children: const [
///     TextInput(label: 'project name'),
///   ],
/// );
/// ```
///
/// ### External coordination (`controller`)
///
/// Supply a [FormController] via [controller] when the parent needs to read
/// a live snapshot before submit or drive focus programmatically:
///
/// ```dart
/// final controller = FormController();
///
/// SingleForm(
///   controller: controller,
///   onSubmit: (values) => print(values),
///   children: const [
///     TextInput(label: 'host'),
///     IntegerStepperField(label: 'port', initialValue: 8080),
///   ],
/// );
/// ```
class SingleForm extends StatefulComponent {
  const SingleForm({
    super.key,
    required this.children,
    required this.onSubmit,
    this.submitLabel = 'Submit',
    this.controller,
  });

  /// The form body, typically field components in display order.
  final List<Component> children;

  /// Called with the fixed label-keyed submission map when Submit is
  /// activated. Validation, side effects, and closing behavior belong to
  /// the consuming application.
  final void Function(Map<String, Object?> values) onSubmit;

  /// The visible label of the submit action.
  final String submitLabel;

  /// An externally owned controller. When omitted the form creates and
  /// owns one. Supply one to inspect focus or drive the form externally.
  final FormController? controller;

  @override
  State<SingleForm> createState() => _SingleFormState();
}

class _SingleFormState extends State<SingleForm> {
  late final FormController _controller =
      component.controller ?? FormController();

  void _submit() {
    component.onSubmit(_controller.snapshot());
  }

  bool _handleRootKey(KeyboardEvent event) {
    if (event.logicalKey == LogicalKey.tab) {
      _controller.moveFocus(event.isShiftPressed ? -1 : 1);
      return true;
    }
    return false;
  }

  @override
  Component build(BuildContext context) {
    return FormScope(
      controller: _controller,
      child: Focusable(
        focused: true,
        onKeyEvent: _handleRootKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ...component.children,
            FormAction(
              label: component.submitLabel,
              primary: true,
              onActivated: _submit,
            ),
          ],
        ),
      ),
    );
  }
}
