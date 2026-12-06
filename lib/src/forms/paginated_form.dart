import 'package:nocterm/nocterm.dart';

import '../core/form_action.dart';
import '../core/form_controller.dart';
import '../core/form_scope.dart';

/// The horizontal extent of a [PaginatedForm] within the available width.
enum PaginatedFormWidth {
  /// 60% of the available width.
  compact(0.60),

  /// 80% of the available width.
  wide(0.80),

  /// The full available width.
  full(1.0);

  const PaginatedFormWidth(this.fraction);

  /// The fraction of the available width this state occupies.
  final double fraction;
}

/// The fixed arrangement of a [PaginatedForm]'s header, page body, progress
/// metadata, and pagination actions.
///
/// A structural theme selects layout only; it carries no color palette or
/// color-theme selection. Colors come from the ambient [TuiThemeData].
enum PaginatedFormStructureTheme {
  /// A contained panel: rounded border, header, divided body, and a
  /// right-aligned action row.
  cardShell,

  /// The lowest-emphasis treatment: rules and text on the unpainted canvas.
  minimal,

  /// Page content on the canvas with progress metadata in a side panel.
  summaryAside,

  /// Step nodes above the body with a bottom action toolbar band.
  stepperHeader,

  /// A dialog-like frame: surface fill, primary border, and centered
  /// actions.
  modalFrame,

  /// Filled primary and surface bands above and below a canvas body.
  inverseBands,
}

/// One fixed page of a [PaginatedForm].
class FormPage {
  const FormPage({required this.title, required this.children});

  /// The visible page title.
  final String title;

  /// The page body, typically field components in display order.
  final List<Component> children;
}

/// A form that presents a fixed sequence of pages one at a time.
///
/// Every page stays mounted for the form's whole lifetime so component
/// state survives page changes. Inactive pages are zero-sized and clipped:
/// invisible, unfocusable, and unreachable during traversal, while their
/// values remain part of the form's aggregate state. Back moves one page
/// backward and is unavailable on the first page; Next moves one page
/// forward; Submit is available on the final page and emits values from
/// every page, including pages the user never visited. Page changes never
/// validate, clear, emit, or transform values.
///
/// ### Basic usage
///
/// ```dart
/// PaginatedForm(
///   onSubmit: (values) => print(values),
///   pages: const [
///     FormPage(
///       title: 'Account',
///       children: [TextInput(label: 'username')],
///     ),
///     FormPage(
///       title: 'Contact',
///       children: [EmailInput(label: 'email')],
///     ),
///   ],
/// );
/// ```
///
/// ### Custom navigation and submit labels (`backLabel`, `nextLabel`, `submitLabel`)
///
/// [backLabel], [nextLabel], and [submitLabel] work together to customize the
/// form's step actions:
///
/// ```dart
/// PaginatedForm(
///   backLabel: 'Previous',
///   nextLabel: 'Continue',
///   submitLabel: 'Finish setup',
///   onSubmit: (values) => print(values),
///   pages: const [
///     FormPage(title: 'Step 1', children: [TextInput(label: 'org')]),
///     FormPage(title: 'Step 2', children: [CheckboxField(label: 'agree')]),
///   ],
/// );
/// ```
///
/// ### Layout and horizontal extent (`structureTheme`, `width`)
///
/// [structureTheme] chooses how the header, page body, progress metadata, and
/// actions are arranged (without setting colors), while [width] controls how
/// much of the terminal width the centered form occupies:
///
/// ```dart
/// PaginatedForm(
///   structureTheme: PaginatedFormStructureTheme.cardShell,
///   width: PaginatedFormWidth.wide,
///   onSubmit: (values) => print(values),
///   pages: const [
///     FormPage(title: 'Basics', children: [TextInput(label: 'name')]),
///     FormPage(title: 'Confirm', children: [YesNoField(label: 'deploy')]),
///   ],
/// );
/// ```
///
/// ### External coordination (`controller`)
///
/// Pass an externally owned [FormController] via [controller] to inspect the
/// active page or read live field answers across pages (for example, to render
/// a review step):
///
/// ```dart
/// final controller = FormController();
///
/// PaginatedForm(
///   controller: controller,
///   onSubmit: (values) => print(values),
///   pages: const [
///     FormPage(title: 'Profile', children: [TextInput(label: 'name')]),
///     FormPage(title: 'Review', children: [FormNote('Ready to submit.')]),
///   ],
/// );
/// ```
class PaginatedForm extends StatefulComponent {
  const PaginatedForm({
    super.key,
    required this.pages,
    required this.onSubmit,
    this.submitLabel = 'Submit',
    this.backLabel = '< Back',
    this.nextLabel = 'Next >',
    this.controller,
    this.width = PaginatedFormWidth.full,
    this.structureTheme = PaginatedFormStructureTheme.minimal,
  });

  /// The fixed page sequence in presentation order.
  final List<FormPage> pages;

  /// Called with the fixed label-keyed submission map when Submit is
  /// activated on the final page.
  final void Function(Map<String, Object?> values) onSubmit;

  /// The visible label of the submit action.
  final String submitLabel;

  /// The visible label of the back action.
  final String backLabel;

  /// The visible label of the next action.
  final String nextLabel;

  /// An externally owned controller. When omitted the form creates and
  /// owns one.
  final FormController? controller;

  /// The horizontal extent of the form within the available width.
  final PaginatedFormWidth width;

  /// The structural arrangement of the form's header, page body, progress
  /// metadata, and pagination actions.
  final PaginatedFormStructureTheme structureTheme;

  @override
  State<PaginatedForm> createState() => _PaginatedFormState();
}

class _PaginatedFormState extends State<PaginatedForm> {
  late final FormController _controller =
      component.controller ?? FormController();

  var _pageIndex = 0;

  bool get _isFirstPage => _pageIndex == 0;
  bool get _isLastPage => _pageIndex == component.pages.length - 1;

  String get _pageHeader =>
      'Step ${_pageIndex + 1}/${component.pages.length}: '
      '${component.pages[_pageIndex].title}';

  String get _progressText {
    final filled = '█' * (_pageIndex + 1);
    final empty = '░' * (component.pages.length - _pageIndex - 1);
    return '$filled$empty ${_pageIndex + 1}/${component.pages.length}';
  }

  void _goToPage(int index) {
    setState(() {
      _pageIndex = index.clamp(0, component.pages.length - 1);
    });
    _controller.setActivePage(_pageIndex);
  }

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
        child: LayoutBuilder(
          builder: (context, constraints) {
            final theme = TuiTheme.of(context);
            final boundedHeight = constraints.maxHeight.isFinite;
            final formWidth = constraints.maxWidth.isFinite
                ? (constraints.maxWidth * component.width.fraction)
                      .floorToDouble()
                : constraints.maxWidth;
            return Align(
              alignment: Alignment.topCenter,
              child: SizedBox(
                width: formWidth,
                height: boundedHeight ? constraints.maxHeight : null,
                child: _buildStructure(
                  theme,
                  width: formWidth,
                  boundedHeight: boundedHeight,
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Component _buildStructure(
    TuiThemeData theme, {
    required double width,
    required bool boundedHeight,
  }) {
    return switch (component.structureTheme) {
      PaginatedFormStructureTheme.cardShell => _cardShell(theme, boundedHeight),
      PaginatedFormStructureTheme.minimal => _minimal(theme, boundedHeight),
      PaginatedFormStructureTheme.summaryAside => _summaryAside(
        theme,
        width,
        boundedHeight,
      ),
      PaginatedFormStructureTheme.stepperHeader => _stepperHeader(
        theme,
        boundedHeight,
      ),
      PaginatedFormStructureTheme.modalFrame => _modalFrame(
        theme,
        boundedHeight,
      ),
      PaginatedFormStructureTheme.inverseBands => _inverseBands(
        theme,
        boundedHeight,
      ),
    };
  }

  Component _cardShell(TuiThemeData theme, bool boundedHeight) {
    return Padding(
      padding: const EdgeInsets.all(1),
      child: Container(
        decoration: BoxDecoration(
          color: theme.surface,
          border: BoxBorder.all(
            color: theme.outline,
            style: BoxBorderStyle.rounded,
          ),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 2),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 1),
            _header(theme),
            const SizedBox(height: 1),
            _bodyArea(boundedHeight),
            Divider(color: theme.outlineVariant),
            _actionsRow(MainAxisAlignment.end),
            const SizedBox(height: 1),
          ],
        ),
      ),
    );
  }

  Component _minimal(TuiThemeData theme, bool boundedHeight) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 1),
          _header(theme),
          Divider(color: theme.outline),
          _bodyArea(boundedHeight, padding: const EdgeInsets.only(top: 1)),
          Divider(color: theme.outline),
          Row(
            children: [
              _backAction(surface: FormActionSurface.canvas),
              const Spacer(),
              _primaryAction(surface: FormActionSurface.canvas),
            ],
          ),
        ],
      ),
    );
  }

  Component _summaryAside(
    TuiThemeData theme,
    double width,
    bool boundedHeight,
  ) {
    final body = _summaryBody(theme, width, boundedHeight);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 2, top: 1, bottom: 1),
          child: _header(theme),
        ),
        if (boundedHeight) Expanded(child: body) else body,
        Divider(color: theme.outlineVariant),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: _actionsRow(
            MainAxisAlignment.end,
            surface: FormActionSurface.canvas,
          ),
        ),
      ],
    );
  }

  Component _summaryBody(TuiThemeData theme, double width, bool boundedHeight) {
    final asideWidth = width < 64 ? 18.0 : 24.0;
    return Row(
      crossAxisAlignment: boundedHeight
          ? CrossAxisAlignment.stretch
          : CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 7,
          child: _pagesContent(
            boundedHeight,
            padding: const EdgeInsets.symmetric(horizontal: 2),
          ),
        ),
        const SizedBox(width: 1),
        SizedBox(
          width: asideWidth,
          child: Container(
            decoration: BoxDecoration(
              color: theme.surface,
              border: BoxBorder.all(
                color: theme.outlineVariant,
                style: BoxBorderStyle.rounded,
              ),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 1),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 1),
                Text(
                  'PROGRESS',
                  style: TextStyle(
                    color: theme.secondary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(_progressText, style: TextStyle(color: theme.secondary)),
                const SizedBox(height: 1),
                for (var i = 0; i < component.pages.length; i++)
                  _summaryStep(theme, i, component.pages[i].title),
                const SizedBox(height: 1),
              ],
            ),
          ),
        ),
        const SizedBox(width: 1),
      ],
    );
  }

  Component _stepperHeader(TuiThemeData theme, bool boundedHeight) {
    return Column(
      children: [
        const SizedBox(height: 1),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < component.pages.length; i++) ...[
              _stepperNode(theme, i, component.pages[i].title),
              if (i < component.pages.length - 1)
                Text(' ─ ', style: TextStyle(color: theme.outline)),
            ],
          ],
        ),
        const SizedBox(height: 1),
        Divider(color: theme.outline),
        _bodyArea(
          boundedHeight,
          padding: const EdgeInsets.symmetric(horizontal: 4),
        ),
        Container(
          width: double.infinity,
          color: theme.surface,
          padding: const EdgeInsets.symmetric(horizontal: 1),
          child: Row(
            children: [
              _backAction(),
              Expanded(
                child: Text(
                  _progressText,
                  style: TextStyle(color: theme.secondary),
                  textAlign: TextAlign.center,
                  maxLines: 1,
                ),
              ),
              _primaryAction(),
            ],
          ),
        ),
      ],
    );
  }

  Component _modalFrame(TuiThemeData theme, bool boundedHeight) {
    return Padding(
      padding: const EdgeInsets.all(1),
      child: Container(
        decoration: BoxDecoration(
          color: theme.surface,
          border: BoxBorder.all(
            color: theme.primary,
            style: BoxBorderStyle.double,
          ),
          title: BorderTitle(
            text: ' STEP ${_pageIndex + 1}/${component.pages.length} ',
            alignment: TitleAlignment.center,
            style: TextStyle(color: theme.primary, fontWeight: FontWeight.bold),
          ),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 3),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 1),
            _header(theme),
            Divider(color: theme.outlineVariant, style: DividerStyle.double),
            _bodyArea(boundedHeight),
            Divider(color: theme.outlineVariant, style: DividerStyle.double),
            _actionsRow(MainAxisAlignment.center),
            const SizedBox(height: 1),
          ],
        ),
      ),
    );
  }

  Component _inverseBands(TuiThemeData theme, bool boundedHeight) {
    return Column(
      children: [
        Container(
          width: double.infinity,
          color: theme.primary,
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: Text(
            _pageHeader,
            style: TextStyle(
              color: theme.onPrimary,
              backgroundColor: theme.primary,
              fontWeight: FontWeight.bold,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        _bodyArea(
          boundedHeight,
          padding: const EdgeInsets.only(left: 4, top: 1, right: 4),
        ),
        Container(
          width: double.infinity,
          color: theme.surface,
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: Row(
            children: [
              _backAction(),
              const Spacer(),
              Text(_progressText, style: TextStyle(color: theme.outline)),
              const Spacer(),
              _primaryAction(),
            ],
          ),
        ),
      ],
    );
  }

  Component _bodyArea(
    bool boundedHeight, {
    EdgeInsets padding = EdgeInsets.zero,
  }) {
    final content = _pagesContent(boundedHeight, padding: padding);
    if (!boundedHeight) {
      return content;
    }
    return Expanded(child: content);
  }

  Component _pagesContent(
    bool boundedHeight, {
    EdgeInsets padding = EdgeInsets.zero,
  }) {
    final pages = _pagesColumn();
    if (!boundedHeight) {
      return Padding(padding: padding, child: pages);
    }
    return SingleChildScrollView(padding: padding, child: pages);
  }

  Component _pagesColumn() {
    final pages = component.pages;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [for (var i = 0; i < pages.length; i++) _page(i, pages[i])],
    );
  }

  Component _page(int index, FormPage page) {
    final active = index == _pageIndex;
    return SizedBox(
      width: active ? null : 0,
      height: active ? null : 0,
      child: ClipRect(
        child: FormPageScope(
          index: index,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: page.children,
          ),
        ),
      ),
    );
  }

  Component _header(TuiThemeData theme) {
    return Text(
      _pageHeader,
      style: TextStyle(color: theme.secondary, fontWeight: FontWeight.bold),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }

  Component _summaryStep(TuiThemeData theme, int index, String title) {
    final active = index == _pageIndex;
    final complete = index < _pageIndex;
    final marker = active
        ? '●'
        : complete
        ? '✓'
        : '○';
    return Text(
      '$marker $title',
      style: TextStyle(
        color: active
            ? theme.primary
            : complete
            ? theme.success
            : theme.outline,
        fontWeight: active ? FontWeight.bold : FontWeight.normal,
      ),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }

  Component _stepperNode(TuiThemeData theme, int index, String title) {
    final active = index == _pageIndex;
    final complete = index < _pageIndex;
    final color = active
        ? theme.primary
        : complete
        ? theme.success
        : theme.outline;
    return Container(
      decoration: BoxDecoration(
        color: active ? theme.primary : theme.surface,
        border: BoxBorder.all(color: color, style: BoxBorderStyle.rounded),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 1),
      child: Text(
        '${index + 1} $title',
        style: TextStyle(
          color: active ? theme.onPrimary : color,
          backgroundColor: active ? theme.primary : null,
          fontWeight: active ? FontWeight.bold : FontWeight.normal,
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }

  Component _actionsRow(
    MainAxisAlignment alignment, {
    FormActionSurface surface = FormActionSurface.surface,
  }) {
    return Row(
      mainAxisAlignment: alignment,
      children: [
        _backAction(surface: surface),
        SizedBox(width: _isFirstPage ? 0 : 1),
        _primaryAction(surface: surface),
      ],
    );
  }

  Component _backAction({
    FormActionSurface surface = FormActionSurface.surface,
  }) {
    return SizedBox(
      width: _isFirstPage ? 0 : null,
      height: _isFirstPage ? 0 : null,
      child: ClipRect(
        child: FormAction(
          label: component.backLabel,
          surface: surface,
          focusableWhen: () => !_isFirstPage,
          onActivated: () {
            if (!_isFirstPage) {
              _goToPage(_pageIndex - 1);
            }
          },
        ),
      ),
    );
  }

  Component _primaryAction({
    FormActionSurface surface = FormActionSurface.surface,
  }) {
    if (_isLastPage) {
      return FormAction(
        label: component.submitLabel,
        primary: true,
        surface: surface,
        onActivated: _submit,
      );
    }
    return FormAction(
      label: component.nextLabel,
      primary: true,
      surface: surface,
      onActivated: () => _goToPage(_pageIndex + 1),
    );
  }
}
