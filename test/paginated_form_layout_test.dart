import 'package:nocterm/nocterm.dart';
import 'package:vesper/vesper.dart';
import 'package:test/test.dart';

import 'test_fields.dart';

PaginatedForm layoutForm({
  PaginatedFormWidth width = PaginatedFormWidth.wide,
  PaginatedFormStructureTheme structureTheme =
      PaginatedFormStructureTheme.minimal,
  void Function(Map<String, Object?>)? onSubmit,
}) {
  return PaginatedForm(
    width: width,
    structureTheme: structureTheme,
    onSubmit: onSubmit ?? (_) {},
    pages: const [
      FormPage(
        title: 'Identity',
        children: [TestTextField(label: 'name')],
      ),
      FormPage(
        title: 'Contact',
        children: [TestTextField(label: 'email')],
      ),
    ],
  );
}

/// Sentinel ambient theme built on [TuiThemeData.dark] where every semantic
/// color role has a distinct value, so cell assertions can prove which role
/// painted them. Values are test-local; no built-in palette hex is reused.
TuiThemeData sentinelDarkThemeData() => TuiThemeData.dark.copyWith(
  background: const Color(0x010203),
  onBackground: const Color(0x040506),
  surface: const Color(0x070809),
  onSurface: const Color(0x0a0b0c),
  primary: const Color(0x0d0e0f),
  onPrimary: const Color(0x101112),
  secondary: const Color(0x131415),
  onSecondary: const Color(0x161718),
  error: const Color(0x191a1b),
  onError: const Color(0x1e1f20),
  success: const Color(0x212223),
  onSuccess: const Color(0x242526),
  warning: const Color(0x272829),
  onWarning: const Color(0x2a2b2c),
  outline: const Color(0x2d2e2f),
  outlineVariant: const Color(0x303132),
  selectionColor: const Color(0x333435),
);

/// A second sentinel ambient theme on [TuiThemeData.light] whose role values
/// differ from [sentinelDarkThemeData], so a hard-coded color cannot satisfy
/// both palettes.
TuiThemeData sentinelLightThemeData() => TuiThemeData.light.copyWith(
  background: const Color(0xb1b2b3),
  onBackground: const Color(0xb4b5b6),
  surface: const Color(0xb7b8b9),
  onSurface: const Color(0xbabbbc),
  primary: const Color(0xbdbebf),
  onPrimary: const Color(0xc0c1c2),
  secondary: const Color(0xc3c4c5),
  onSecondary: const Color(0xc6c7c8),
  error: const Color(0xc9cacb),
  onError: const Color(0xcccdce),
  success: const Color(0xcfd0d1),
  onSuccess: const Color(0xd2d3d4),
  warning: const Color(0xd5d6d7),
  onWarning: const Color(0xd8d9da),
  outline: const Color(0xdbdcdd),
  outlineVariant: const Color(0xdedfe0),
  selectionColor: const Color(0xe1e2e3),
);

/// Both sentinel ambient themes. Structural role assertions run under each
/// so a hard-coded color cannot satisfy the suite.
final sentinelThemes = [sentinelDarkThemeData(), sentinelLightThemeData()];

/// Pumps a [layoutForm] with [structureTheme] under the ambient [themeData].
Future<void> pumpThemedLayoutForm(
  NoctermTester tester,
  TuiThemeData themeData,
  PaginatedFormStructureTheme structureTheme,
) {
  return tester.pumpComponent(
    TuiTheme(
      data: themeData,
      child: layoutForm(structureTheme: structureTheme),
    ),
  );
}

/// Returns the terminal cell at the first occurrence of [text].
Cell cellAtText(TerminalState state, String text) {
  final matches = state.findText(text);
  expect(
    matches.isNotEmpty,
    isTrue,
    reason: 'expected terminal to contain "$text"',
  );
  final cell = state.getCellAt(matches.first.x, matches.first.y);
  expect(cell, isNotNull, reason: 'expected a cell at the "$text" match');
  return cell!;
}

/// Whether [text] consists solely of [glyph] characters.
bool isGlyphRun(String text, String glyph) =>
    text.isNotEmpty && text.split('').every((c) => c == glyph);

/// Returns styled runs made up entirely of [glyph] (e.g. `─` rules or `═`
/// double rules), excluding border segments that also contain corners.
List<StyledText> glyphRuns(TerminalState state, String glyph) => state
    .getStyledText()
    .where((segment) => isGlyphRun(segment.text, glyph))
    .toList();

void main() {
  test('structural themes are the six layout-only options', () {
    expect(PaginatedFormStructureTheme.values.map((theme) => theme.name), [
      'cardShell',
      'minimal',
      'summaryAside',
      'stepperHeader',
      'modalFrame',
      'inverseBands',
    ]);
    expect(PaginatedFormWidth.values.map((width) => width.name), [
      'compact',
      'wide',
      'full',
    ]);
  });

  test(
    'width states use exactly 60, 80, and 100 percent of the screen',
    () async {
      final cases = [
        (PaginatedFormWidth.compact, 22),
        (PaginatedFormWidth.wide, 12),
        (PaginatedFormWidth.full, 2),
      ];

      for (final (width, expectedX) in cases) {
        await testNocterm(
          'paginated form ${width.name} width',
          size: const Size(100, 30),
          (tester) async {
            await tester.pumpComponent(layoutForm(width: width));
            final header = tester.terminalState
                .findText('Step 1/2: Identity')
                .first;
            expect(header.x, expectedX, reason: width.name);
          },
        );
      }
    },
  );

  test('every structural theme keeps pagination at the bottom and preserves paging', () async {
    for (final structureTheme in PaginatedFormStructureTheme.values) {
      await testNocterm(
        'paginated form ${structureTheme.name}',
        size: const Size(100, 30),
        (tester) async {
          await tester.pumpComponent(
            layoutForm(structureTheme: structureTheme),
          );

          final next = tester.terminalState.findText('Next >').first;
          expect(next.y, greaterThanOrEqualTo(25), reason: structureTheme.name);

          await tester.sendTab();
          await tester.sendEnter();
          expect(
            tester.terminalState.containsText('> email'),
            isTrue,
            reason: structureTheme.name,
          );
          expect(tester.terminalState.containsText('Submit'), isTrue);
        },
      );
    }
  });

  test('inverse bands take colors from the ambient theme instead of a coupled palette', () async {
    const primary = Color(0x123456);
    const onPrimary = Color(0xfedcba);
    final themeData = TuiThemeData.dark.copyWith(
      primary: primary,
      onPrimary: onPrimary,
    );

    await testNocterm(
      'structural theme color independence',
      size: const Size(100, 30),
      (tester) async {
        await pumpThemedLayoutForm(
          tester,
          themeData,
          PaginatedFormStructureTheme.inverseBands,
        );

        final header = tester.terminalState
            .findText('Step 1/2: Identity')
            .first;
        final cell = tester.terminalState.getCellAt(header.x, header.y)!;
        expect(cell.style.color, onPrimary);
        expect(cell.style.backgroundColor, primary);
      },
    );
  });

  test('unfocused pagination actions on the canvas use onBackground', () async {
    const onBackground = Color(0x0a1b2c);
    const onSurface = Color(0x3d4e5f);
    final themeData = TuiThemeData.dark.copyWith(
      onBackground: onBackground,
      onSurface: onSurface,
    );

    for (final structureTheme in [
      PaginatedFormStructureTheme.minimal,
      PaginatedFormStructureTheme.summaryAside,
    ]) {
      await testNocterm(
        'canvas action color ${structureTheme.name}',
        size: const Size(100, 30),
        (tester) async {
          await pumpThemedLayoutForm(tester, themeData, structureTheme);

          final next = tester.terminalState.findText('[ Next > ]').first;
          final cell = tester.terminalState.getCellAt(next.x, next.y)!;
          expect(
            cell.style.color,
            onBackground,
            reason: '${structureTheme.name} unfocused action',
          );
        },
      );
    }
  });

  test('unfocused pagination actions on a surface keep onSurface', () async {
    const onBackground = Color(0x0a1b2c);
    const onSurface = Color(0x3d4e5f);
    final themeData = TuiThemeData.dark.copyWith(
      onBackground: onBackground,
      onSurface: onSurface,
    );

    await testNocterm(
      'surface action color cardShell',
      size: const Size(100, 30),
      (tester) async {
        await pumpThemedLayoutForm(
          tester,
          themeData,
          PaginatedFormStructureTheme.cardShell,
        );

        final next = tester.terminalState.findText('[ Next > ]').first;
        final cell = tester.terminalState.getCellAt(next.x, next.y)!;
        expect(cell.style.color, onSurface);
      },
    );
  });

  test('summary aside progress label uses the secondary role', () async {
    const primary = Color(0x102030);
    const secondary = Color(0x405060);
    final themeData = TuiThemeData.dark.copyWith(
      primary: primary,
      secondary: secondary,
    );

    await testNocterm(
      'summary aside progress label color',
      size: const Size(100, 30),
      (tester) async {
        await pumpThemedLayoutForm(
          tester,
          themeData,
          PaginatedFormStructureTheme.summaryAside,
        );

        final label = tester.terminalState.findText('PROGRESS').first;
        final cell = tester.terminalState.getCellAt(label.x, label.y)!;
        expect(cell.style.color, secondary);
      },
    );
  });

  group('ambient color roles', () {
    test('card shell pairs a surface fill with outline border and outlineVariant rules', () async {
      for (final themeData in sentinelThemes) {
        await testNocterm(
          'card shell sentinel colors ${themeData.brightness.name}',
          size: const Size(100, 30),
          (tester) async {
            await pumpThemedLayoutForm(
              tester,
              themeData,
              PaginatedFormStructureTheme.cardShell,
            );
            final state = tester.terminalState;

            final header = cellAtText(state, 'Step 1/2: Identity');
            expect(header.style.color, themeData.secondary);
            expect(header.style.backgroundColor, themeData.surface);

            final corner = cellAtText(state, '╭');
            expect(corner.style.color, themeData.outline);
            expect(corner.style.backgroundColor, themeData.surface);

            final rules = glyphRuns(state, '─');
            expect(
              rules.isNotEmpty,
              isTrue,
              reason: 'expected a card shell rule',
            );
            for (final rule in rules) {
              expect(
                rule.style.color,
                themeData.outlineVariant,
                reason: 'card shell separator',
              );
              expect(rule.style.backgroundColor, themeData.surface);
            }

            final action = cellAtText(state, '[ Next > ]');
            expect(action.style.color, themeData.onSurface);
            expect(action.style.backgroundColor, themeData.surface);
          },
        );
      }
    });

    test('minimal keeps its header and rules on the unfilled canvas', () async {
      for (final themeData in sentinelThemes) {
        await testNocterm(
          'minimal sentinel colors ${themeData.brightness.name}',
          size: const Size(100, 30),
          (tester) async {
            await pumpThemedLayoutForm(
              tester,
              themeData,
              PaginatedFormStructureTheme.minimal,
            );
            final state = tester.terminalState;

            final header = cellAtText(state, 'Step 1/2: Identity');
            expect(header.style.color, themeData.secondary);
            expect(header.style.backgroundColor, isNull);

            final rules = glyphRuns(state, '─');
            expect(rules.isNotEmpty, isTrue, reason: 'expected minimal rules');
            for (final rule in rules) {
              expect(
                rule.style.color,
                themeData.outline,
                reason: 'minimal horizontal rule',
              );
              expect(rule.style.backgroundColor, isNull);
            }
          },
        );
      }
    });

    test(
      'summary aside steps follow shared progress semantics on a surface panel',
      () async {
        for (final themeData in sentinelThemes) {
          await testNocterm(
            'summary aside progress colors ${themeData.brightness.name}',
            size: const Size(100, 30),
            (tester) async {
              await pumpThemedLayoutForm(
                tester,
                themeData,
                PaginatedFormStructureTheme.summaryAside,
              );
              final state = tester.terminalState;

              final corner = cellAtText(state, '╭');
              expect(corner.style.color, themeData.outlineVariant);
              expect(corner.style.backgroundColor, themeData.surface);

              final label = cellAtText(state, 'PROGRESS');
              expect(label.style.color, themeData.secondary);
              expect(label.style.backgroundColor, themeData.surface);

              final progress = cellAtText(state, '█░ 1/2');
              expect(progress.style.color, themeData.secondary);
              expect(progress.style.backgroundColor, themeData.surface);

              // Page one: active step uses primary, upcoming uses outline.
              final active = cellAtText(state, '● Identity');
              expect(active.style.color, themeData.primary);
              expect(active.style.backgroundColor, themeData.surface);
              final upcoming = cellAtText(state, '○ Contact');
              expect(upcoming.style.color, themeData.outline);
              expect(upcoming.style.backgroundColor, themeData.surface);

              // Advance: completed uses success, the new page is active.
              await tester.sendTab();
              await tester.sendEnter();
              final advanced = tester.terminalState;

              final completed = cellAtText(advanced, '✓ Identity');
              expect(completed.style.color, themeData.success);
              expect(completed.style.backgroundColor, themeData.surface);
              final nowActive = cellAtText(advanced, '● Contact');
              expect(nowActive.style.color, themeData.primary);
              expect(nowActive.style.backgroundColor, themeData.surface);
            },
          );
        }
      },
    );

    test('stepper header pairs primary/onPrimary on the active node and follows progress semantics', () async {
      for (final themeData in sentinelThemes) {
        await testNocterm(
          'stepper header sentinel colors ${themeData.brightness.name}',
          size: const Size(100, 30),
          (tester) async {
            await pumpThemedLayoutForm(
              tester,
              themeData,
              PaginatedFormStructureTheme.stepperHeader,
            );
            final state = tester.terminalState;

            // Active node: filled primary region with onPrimary text.
            final active = cellAtText(state, '1 Identity');
            expect(active.style.color, themeData.onPrimary);
            expect(active.style.backgroundColor, themeData.primary);

            // Upcoming node and connector use outline on the surface fill.
            final upcoming = cellAtText(state, '2 Contact');
            expect(upcoming.style.color, themeData.outline);
            expect(upcoming.style.backgroundColor, themeData.surface);
            final connector = cellAtText(state, ' ─ ');
            expect(connector.style.color, themeData.outline);

            final rules = glyphRuns(state, '─');
            expect(rules.isNotEmpty, isTrue, reason: 'expected a stepper rule');
            for (final rule in rules) {
              expect(rule.style.color, themeData.outline);
            }

            // Bottom toolbar sits on surface with secondary progress text.
            final progress = cellAtText(state, '█░ 1/2');
            expect(progress.style.color, themeData.secondary);
            expect(progress.style.backgroundColor, themeData.surface);
            final action = cellAtText(state, '[ Next > ]');
            expect(action.style.color, themeData.onSurface);
            expect(action.style.backgroundColor, themeData.surface);

            // Advance: completed node turns success, next node activates.
            await tester.sendTab();
            await tester.sendEnter();
            final advanced = tester.terminalState;

            final completed = cellAtText(advanced, '1 Identity');
            expect(completed.style.color, themeData.success);
            expect(completed.style.backgroundColor, themeData.surface);
            final nowActive = cellAtText(advanced, '2 Contact');
            expect(nowActive.style.color, themeData.onPrimary);
            expect(nowActive.style.backgroundColor, themeData.primary);
          },
        );
      }
    });

    test('modal frame uses a surface body, primary border accent, and outlineVariant rules', () async {
      for (final themeData in sentinelThemes) {
        await testNocterm(
          'modal frame sentinel colors ${themeData.brightness.name}',
          size: const Size(100, 30),
          (tester) async {
            await pumpThemedLayoutForm(
              tester,
              themeData,
              PaginatedFormStructureTheme.modalFrame,
            );
            final state = tester.terminalState;

            final corner = cellAtText(state, '╔');
            expect(corner.style.color, themeData.primary);
            expect(corner.style.backgroundColor, themeData.surface);

            final title = cellAtText(state, 'STEP 1/2');
            expect(title.style.color, themeData.primary);
            expect(title.style.backgroundColor, themeData.surface);

            final header = cellAtText(state, 'Step 1/2: Identity');
            expect(header.style.color, themeData.secondary);
            expect(header.style.backgroundColor, themeData.surface);

            final rules = glyphRuns(state, '═');
            expect(
              rules.isNotEmpty,
              isTrue,
              reason: 'expected modal frame rules',
            );
            for (final rule in rules) {
              expect(
                rule.style.color,
                themeData.outlineVariant,
                reason: 'modal frame separator',
              );
              expect(rule.style.backgroundColor, themeData.surface);
            }

            final action = cellAtText(state, '[ Next > ]');
            expect(action.style.color, themeData.onSurface);
            expect(action.style.backgroundColor, themeData.surface);
          },
        );
      }
    });

    test(
      'inverse bands bottom band pairs surface fill with subdued metadata',
      () async {
        for (final themeData in sentinelThemes) {
          await testNocterm(
            'inverse bands bottom band colors ${themeData.brightness.name}',
            size: const Size(100, 30),
            (tester) async {
              await pumpThemedLayoutForm(
                tester,
                themeData,
                PaginatedFormStructureTheme.inverseBands,
              );
              final state = tester.terminalState;

              final progress = cellAtText(state, '█░ 1/2');
              expect(progress.style.color, themeData.outline);
              expect(progress.style.backgroundColor, themeData.surface);

              final action = cellAtText(state, '[ Next > ]');
              expect(action.style.color, themeData.onSurface);
              expect(action.style.backgroundColor, themeData.surface);

              // An unpainted cell in the bottom band still carries the fill.
              final filler = state.getCellAt(60, 29)!;
              expect(filler.style.backgroundColor, themeData.surface);
            },
          );
        }
      },
    );

    test(
      'focused primary action pairs onPrimary text on a primary fill',
      () async {
        for (final themeData in sentinelThemes) {
          await testNocterm(
            'focused action sentinel colors ${themeData.brightness.name}',
            size: const Size(100, 30),
            (tester) async {
              await pumpThemedLayoutForm(
                tester,
                themeData,
                PaginatedFormStructureTheme.minimal,
              );

              // One tab moves focus from the name field to Next.
              await tester.sendTab();

              final action = cellAtText(tester.terminalState, '[ Next > ]');
              expect(action.style.color, themeData.onPrimary);
              expect(action.style.backgroundColor, themeData.primary);
            },
          );
        }
      },
    );
  });
}
