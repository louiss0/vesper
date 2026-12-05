# Nocterm Form Components

Reusable terminal field components and form composition for [Nocterm](https://pub.dev/packages/nocterm).

Field components own their own editing and answer state. Forms arrange those fields, aggregate their current values by label, and emit one fixed submission map when Submit is activated. The package intentionally does not validate answers; validation and side effects belong to the consuming application.

## Features

- Standalone state-owning field components for text, numbers, dates and times, files, colors, choices, and booleans.
- `SingleForm` for presenting all fields together.
- `PaginatedForm` for fixed page sequences whose inactive fields retain state without receiving focus.
- Deterministic label-keyed submission maps that include every registered field.
- Presentation helpers such as sections, frames, notes, labels, and help text.

## Usage

```dart
import 'package:nocterm/nocterm.dart';
import 'package:nocterm_form_components/nocterm_form_components.dart';

Future<void> main() async {
  Map<String, Object?>? submission;

  await runApp(
    NoctermApp(
      title: 'Example form',
      child: SingleForm(
        onSubmit: (values) {
          submission = values;
          shutdownApp();
        },
        children: const [
          TextInput(label: 'name'),
          CheckboxField(label: 'subscribe'),
        ],
      ),
    ),
  );

  // Validate and act on the fixed label-keyed map here.
  print(submission);
}
```

A paginated form uses the same field components inside fixed pages:

```dart
PaginatedForm(
  onSubmit: (values) {
    // Handle the complete label-keyed map.
  },
  pages: const [
    FormPage(
      title: 'Profile',
      children: [TextInput(label: 'name')],
    ),
    FormPage(
      title: 'Contact',
      children: [EmailInput(label: 'email')],
    ),
  ],
)
```

Labels must be unique within a form. Later edits do not mutate an already emitted submission map.

### Color theming

The structural theme chooses layout; the ambient color theme chooses colors. `PaginatedForm` exposes no color configuration — supply colors through `NoctermApp(theme:)` or a `TuiTheme` ancestor. The package provides 44 certified ambient color themes as immutable color-only constants in a separate themes library, in addition to Nocterm's 6 compatibility themes:

```dart
import 'package:nocterm/nocterm.dart';
import 'package:nocterm_form_components/themes.dart';

await runApp(
  NoctermApp(
    theme: tokyoNight,
    child: MyForm(),
  ),
);
```

There is no runtime theme registry; choose a constant directly. See [docs/ambient-color-themes.md](docs/ambient-color-themes.md) for the certified and compatibility theme list, provenance, and audit command. Each structural theme follows a documented semantic color-role mapping; see [docs/paginated_form_color_roles.md](docs/paginated_form_color_roles.md).

## Examples

Run the minimal example:

```sh
dart run example/nocterm_form_components_example.dart
```

Run the same developer questionnaire in either form presentation:

```sh
dart run example/questionnaire_example.dart single
dart run example/questionnaire_example.dart paginated
```

Run the paginated registration example with application-owned Zema validation:

```sh
dart run example/registration_example.dart [cardShell|minimal|summaryAside|stepperHeader|modalFrame|inverseBands] [auto|dark|light|nord|dracula|catppuccinMocha|gruvboxDark]
```

Run the themed `SingleForm` examples. Without a theme argument, the example lists five dark and five light certified ambient color themes; each scenario is a different kind of form with at most five field components:

```sh
dart run example/themed_single_form_examples.dart
dart run example/themed_single_form_examples.dart tokyoNight
dart run example/themed_single_form_examples.dart githubLight
```
