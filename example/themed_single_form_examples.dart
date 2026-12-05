import 'dart:io';

import 'package:nocterm/nocterm.dart';
import 'package:nocterm_form_components/nocterm_form_components.dart';
import 'package:nocterm_form_components/themes.dart' as certified;

typedef SingleFormFieldsBuilder = List<Component> Function();

class ThemedSingleFormExample {
  const ThemedSingleFormExample({
    required this.themeKey,
    required this.title,
    required this.theme,
    required this.buildFields,
  });

  final String themeKey;
  final String title;
  final TuiThemeData theme;
  final SingleFormFieldsBuilder buildFields;
}

/// Demonstration-only selection wiring for this example executable.
///
/// The package itself intentionally exposes certified ambient color themes as
/// constants, not as a runtime registry.
const themedSingleFormExamples = <ThemedSingleFormExample>[
  ThemedSingleFormExample(
    themeKey: 'tokyoNight',
    title: 'CLI project setup',
    theme: certified.tokyoNight,
    buildFields: cliProjectSetupFields,
  ),
  ThemedSingleFormExample(
    themeKey: 'rosePine',
    title: 'Team access invite',
    theme: certified.rosePine,
    buildFields: teamAccessInviteFields,
  ),
  ThemedSingleFormExample(
    themeKey: 'kanagawaWave',
    title: 'Incident triage',
    theme: certified.kanagawaWave,
    buildFields: incidentTriageFields,
  ),
  ThemedSingleFormExample(
    themeKey: 'everforestDarkHard',
    title: 'Release deployment',
    theme: certified.everforestDarkHard,
    buildFields: releaseDeploymentFields,
  ),
  ThemedSingleFormExample(
    themeKey: 'oxocarbon',
    title: 'Database backup',
    theme: certified.oxocarbon,
    buildFields: databaseBackupFields,
  ),
  ThemedSingleFormExample(
    themeKey: 'githubLight',
    title: 'Issue report',
    theme: certified.githubLight,
    buildFields: issueReportFields,
  ),
  ThemedSingleFormExample(
    themeKey: 'gruvboxLight',
    title: 'Event registration',
    theme: certified.gruvboxLight,
    buildFields: eventRegistrationFields,
  ),
  ThemedSingleFormExample(
    themeKey: 'rosePineDawn',
    title: 'Customer feedback',
    theme: certified.rosePineDawn,
    buildFields: customerFeedbackFields,
  ),
  ThemedSingleFormExample(
    themeKey: 'selenizedLight',
    title: 'Editorial planning',
    theme: certified.selenizedLight,
    buildFields: editorialPlanningFields,
  ),
  ThemedSingleFormExample(
    themeKey: 'xcodeLight',
    title: 'App preferences',
    theme: certified.xcodeLight,
    buildFields: appPreferencesFields,
  ),
];

ThemedSingleFormExample? themedSingleFormExampleForThemeKey(String themeKey) {
  for (final example in themedSingleFormExamples) {
    if (example.themeKey == themeKey) {
      return example;
    }
  }
  return null;
}

void printThemedSingleFormExamplesUsage({IOSink? sink}) {
  final output = sink ?? stdout;
  output.writeln(
    'Usage: dart run example/themed_single_form_examples.dart [theme]',
  );
  output.writeln('');
  output.writeln('Available themed SingleForm examples:');
  for (final example in themedSingleFormExamples) {
    output.writeln(
      '  ${example.themeKey.padRight(20)} '
      '${example.theme.brightness.name.padRight(5)}  ${example.title}',
    );
  }
}

Future<void> main(List<String> args) async {
  if (args.isEmpty || args.first == 'help' || args.first == '--help') {
    printThemedSingleFormExamplesUsage();
    return;
  }

  final example = themedSingleFormExampleForThemeKey(args.first);
  if (example == null) {
    stderr.writeln('Unknown themed SingleForm example: ${args.first}');
    printThemedSingleFormExamplesUsage(sink: stderr);
    exitCode = 64;
    return;
  }

  Map<String, Object?>? submission;
  await runApp(
    NoctermApp(
      title: '${example.title} — ${example.themeKey}',
      theme: example.theme,
      child: SingleForm(
        onSubmit: (values) {
          submission = values;
          shutdownApp();
        },
        children: example.buildFields(),
      ),
    ),
  );

  final values = submission;
  if (values != null) {
    stdout.writeln('Submitted ${example.themeKey} values:');
    for (final entry in values.entries) {
      stdout.writeln('  ${entry.key}: ${entry.value}');
    }
  }
}

List<Component> cliProjectSetupFields() {
  return [
    const TextInput(
      label: 'project name',
      placeholder: 'prompt-forge',
      width: 42,
    ),
    const UrlInput(
      label: 'repository url',
      placeholder: 'https://github.com/example/prompt-forge',
      width: 42,
    ),
    CompactSingleSelect<String>(
      label: 'license',
      initialValue: 'mit',
      options: const [
        ChoiceOption(value: 'mit', label: 'MIT'),
        ChoiceOption(value: 'apache', label: 'Apache-2.0'),
        ChoiceOption(value: 'bsd', label: 'BSD-3-Clause'),
      ],
    ),
    const CheckboxField(label: 'initialize git repository', initialValue: true),
    const MultilineTextInput(
      label: 'project description',
      placeholder: 'What should this CLI help people do?',
      width: 48,
      maxLines: 2,
    ),
  ];
}

List<Component> teamAccessInviteFields() {
  return [
    const TextInput(label: 'full name', placeholder: 'Ada Lovelace', width: 42),
    const EmailInput(
      label: 'work email',
      placeholder: 'ada@example.com',
      width: 42,
    ),
    RadioList<String>(
      label: 'access role',
      initialValue: 'member',
      horizontal: true,
      options: const [
        ChoiceOption(value: 'member', label: 'Member'),
        ChoiceOption(value: 'admin', label: 'Admin'),
        ChoiceOption(value: 'auditor', label: 'Auditor'),
      ],
    ),
    const DateField(label: 'access expiration'),
    const YesNoField(label: 'send invitation email'),
  ];
}

List<Component> incidentTriageFields() {
  return [
    const TextInput(
      label: 'incident summary',
      placeholder: 'Elevated API error rate',
      width: 48,
    ),
    CompactSingleSelect<String>(
      label: 'severity',
      placeholder: 'Choose severity…',
      options: const [
        ChoiceOption(value: 'sev1', label: 'SEV1 - critical'),
        ChoiceOption(value: 'sev2', label: 'SEV2 - major'),
        ChoiceOption(value: 'sev3', label: 'SEV3 - minor'),
      ],
    ),
    const SuggestedTextInput(
      label: 'owning team',
      placeholder: 'Start typing a team',
      width: 42,
      suggestions: [
        TextSuggestion(label: 'Platform'),
        TextSuggestion(label: 'Payments'),
        TextSuggestion(label: 'Infrastructure'),
      ],
    ),
    CompactMultiSelect<String>(
      label: 'notification channels',
      initialValues: const ['status-page'],
      maxSelections: 3,
      options: const [
        ChoiceOption(value: 'status-page', label: 'Status page'),
        ChoiceOption(value: 'slack', label: 'Slack'),
        ChoiceOption(value: 'email', label: 'Email'),
      ],
    ),
    const MultilineTextInput(
      label: 'customer impact',
      placeholder: 'Who is affected and how?',
      width: 52,
      maxLines: 2,
    ),
  ];
}

List<Component> releaseDeploymentFields() {
  return [
    const TextInput(
      label: 'service name',
      placeholder: 'billing-api',
      width: 42,
    ),
    CompactSingleSelect<String>(
      label: 'environment',
      initialValue: 'staging',
      options: const [
        ChoiceOption(value: 'staging', label: 'Staging'),
        ChoiceOption(value: 'production', label: 'Production'),
        ChoiceOption(value: 'canary', label: 'Canary'),
      ],
    ),
    const TextInput(
      label: 'release version',
      placeholder: '2025.04.18',
      width: 30,
    ),
    const SwitchField(label: 'dry run', initialValue: true),
    const FilePathInput(
      label: 'rollback plan',
      selectionKind: FileSelectionKind.file,
      width: 48,
    ),
  ];
}

List<Component> databaseBackupFields() {
  return [
    const SuggestedTextInput(
      label: 'database cluster',
      placeholder: 'Start typing a cluster',
      width: 42,
      suggestions: [
        TextSuggestion(label: 'primary'),
        TextSuggestion(label: 'analytics'),
        TextSuggestion(label: 'archive'),
      ],
    ),
    const FilePathInput(
      label: 'backup destination',
      selectionKind: FileSelectionKind.directory,
      width: 48,
    ),
    const TimeField(label: 'backup time'),
    const IntegerStepperField(
      label: 'retention days',
      initialValue: 30,
      minimum: 1,
      maximum: 90,
    ),
    const CheckboxField(
      label: 'verify backup after writing',
      initialValue: true,
    ),
  ];
}

List<Component> issueReportFields() {
  return [
    const TextInput(
      label: 'issue summary',
      placeholder: 'Autocomplete closes unexpectedly',
      width: 48,
    ),
    const UrlInput(
      label: 'reference url',
      placeholder: 'https://example.com/reproduction',
      width: 48,
    ),
    CompactSingleSelect<String>(
      label: 'impact',
      placeholder: 'Choose impact…',
      options: const [
        ChoiceOption(value: 'blocker', label: 'Blocks work'),
        ChoiceOption(value: 'annoying', label: 'Slows work'),
        ChoiceOption(value: 'minor', label: 'Minor inconvenience'),
      ],
    ),
    const MultilineTextInput(
      label: 'reproduction steps',
      placeholder: '1. Open the example\n2. Type…',
      width: 52,
      maxLines: 2,
    ),
    const CheckboxField(label: 'include diagnostic output', initialValue: true),
  ];
}

List<Component> eventRegistrationFields() {
  return [
    const TextInput(
      label: 'attendee name',
      placeholder: 'Grace Hopper',
      width: 42,
    ),
    const EmailInput(
      label: 'email',
      placeholder: 'grace@example.com',
      width: 42,
    ),
    const TelephoneInput(
      label: 'telephone',
      placeholder: '+1 555 0100',
      width: 34,
    ),
    const DateField(label: 'attendance date'),
    const MultilineTextInput(
      label: 'dietary notes',
      placeholder: 'Allergies or meal requirements',
      width: 48,
      maxLines: 2,
    ),
  ];
}

List<Component> customerFeedbackFields() {
  return [
    const IntegerStepperField(
      label: 'overall rating',
      initialValue: 4,
      minimum: 1,
      maximum: 5,
    ),
    RadioList<String>(
      label: 'feedback category',
      initialValue: 'usability',
      horizontal: true,
      options: const [
        ChoiceOption(value: 'bug', label: 'Bug'),
        ChoiceOption(value: 'usability', label: 'Usability'),
        ChoiceOption(value: 'feature', label: 'Feature'),
      ],
    ),
    const MultilineTextInput(
      label: 'comments',
      placeholder: 'What worked well or needs attention?',
      width: 52,
      maxLines: 2,
    ),
    const EmailInput(
      label: 'follow-up email',
      placeholder: 'you@example.com',
      width: 42,
    ),
    const YesNoField(label: 'may we contact you'),
  ];
}

List<Component> editorialPlanningFields() {
  return [
    const TextInput(
      label: 'article title',
      placeholder: 'Designing calm terminal tools',
      width: 48,
    ),
    const MonthField(label: 'publication month'),
    CompactSingleSelect<String>(
      label: 'section',
      initialValue: 'engineering',
      options: const [
        ChoiceOption(value: 'engineering', label: 'Engineering'),
        ChoiceOption(value: 'design', label: 'Design'),
        ChoiceOption(value: 'operations', label: 'Operations'),
      ],
    ),
    const IntegerStepperField(
      label: 'target word count',
      initialValue: 800,
      minimum: 100,
      maximum: 5000,
      step: 100,
    ),
    const FilePathInput(
      label: 'draft file',
      selectionKind: FileSelectionKind.file,
      width: 48,
    ),
  ];
}

List<Component> appPreferencesFields() {
  return [
    const TextInput(
      label: 'display name',
      placeholder: 'Terminal Operator',
      width: 42,
    ),
    const ColorTextInput(label: 'accent color', initialValue: '#0f68a0'),
    CompactSingleSelect<String>(
      label: 'landing page',
      initialValue: 'dashboard',
      options: const [
        ChoiceOption(value: 'dashboard', label: 'Dashboard'),
        ChoiceOption(value: 'activity', label: 'Activity'),
        ChoiceOption(value: 'settings', label: 'Settings'),
      ],
    ),
    const SwitchField(label: 'notifications enabled', initialValue: true),
    const YesNoField(label: 'send weekly digest'),
  ];
}
