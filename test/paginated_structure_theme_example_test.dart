import 'package:nocterm/nocterm.dart';
import 'package:nocterm_form_components/nocterm_form_components.dart';
import 'package:test/test.dart';

import '../example/paginated_structure_theme_example.dart';

void main() {
  group('paginated structure theme example color axis', () {
    test('offers the six built-in Nocterm color themes', () {
      expect(paginatedStructureColorThemes.map((entry) => entry.name), [
        'dark',
        'light',
        'nord',
        'dracula',
        'catppuccinMocha',
        'gruvboxDark',
      ]);
      expect(paginatedStructureColorThemes.map((entry) => entry.data), [
        TuiThemeData.dark,
        TuiThemeData.light,
        TuiThemeData.nord,
        TuiThemeData.dracula,
        TuiThemeData.catppuccinMocha,
        TuiThemeData.gruvboxDark,
      ]);
    });

    test('resolves color theme names and rejects unknown names', () {
      expect(
        paginatedStructureColorThemeForName('nord'),
        same(TuiThemeData.nord),
      );
      expect(
        paginatedStructureColorThemeForName('catppuccinMocha'),
        same(TuiThemeData.catppuccinMocha),
      );
      expect(paginatedStructureColorThemeForName('neon'), isNull);
    });

    test(
      'the example form paints semantic roles from every ambient color theme',
      () async {
        for (final entry in paginatedStructureColorThemes) {
          await testNocterm(
            'paginated example ${entry.name} color axis',
            size: const Size(100, 30),
            (tester) async {
              await tester.pumpComponent(
                buildPaginatedStructureThemeExample(
                  colorTheme: entry.data,
                  structureTheme: PaginatedFormStructureTheme.inverseBands,
                ),
              );

              final header = tester.terminalState
                  .findText('Step 1/3: Profile')
                  .first;
              final cell = tester.terminalState.getCellAt(header.x, header.y)!;
              expect(
                cell.style.color,
                entry.data.onPrimary,
                reason: '${entry.name} header foreground',
              );
              expect(
                cell.style.backgroundColor,
                entry.data.primary,
                reason: '${entry.name} header background',
              );

              final corner = tester.terminalState.getCellAt(0, 0)!;
              expect(
                corner.style.backgroundColor,
                entry.data.background,
                reason: '${entry.name} canvas background',
              );
              expect(
                corner.style.color,
                entry.data.onBackground,
                reason: '${entry.name} canvas foreground',
              );
            },
          );
        }
      },
    );

    test(
      'the example form pages under a non-default ambient color theme',
      () async {
        await testNocterm(
          'paginated example light theme paging',
          size: const Size(100, 30),
          (tester) async {
            await tester.pumpComponent(
              buildPaginatedStructureThemeExample(
                colorTheme: TuiThemeData.light,
                structureTheme: PaginatedFormStructureTheme.cardShell,
              ),
            );

            expect(
              tester.terminalState.containsText('Step 1/3: Profile'),
              isTrue,
            );
            expect(tester.terminalState.containsText('full name'), isTrue);
            expect(tester.terminalState.containsText('[ Next > ]'), isTrue);

            // Page one holds two fields before the Next action.
            await tester.sendTab();
            await tester.sendTab();
            await tester.sendEnter();
            await tester.pump();

            expect(
              tester.terminalState.containsText('Step 2/3: Preferences'),
              isTrue,
            );
            expect(
              tester.terminalState.containsText('primary interest'),
              isTrue,
            );
          },
        );
      },
    );
  });
}
