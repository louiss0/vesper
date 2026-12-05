import 'dart:convert';
import 'dart:io';

import 'package:nocterm/nocterm.dart';
import 'package:nocterm_form_components/themes.dart';
import 'package:test/test.dart';

void expectColor(Color actual, int expected) {
  expect(actual, Color(expected));
}

int parseHexColor(String value) {
  return int.parse(value.substring(1), radix: 16);
}

void expectThemeMatchesAuditEntry(
  TuiThemeData theme,
  Map<String, Object?> auditEntry,
) {
  final colors = auditEntry['colors']! as Map<String, Object?>;
  final actualColors = <String, Color>{
    'background': theme.background,
    'onBackground': theme.onBackground,
    'surface': theme.surface,
    'onSurface': theme.onSurface,
    'primary': theme.primary,
    'onPrimary': theme.onPrimary,
    'secondary': theme.secondary,
    'onSecondary': theme.onSecondary,
    'error': theme.error,
    'onError': theme.onError,
    'success': theme.success,
    'onSuccess': theme.onSuccess,
    'warning': theme.warning,
    'onWarning': theme.onWarning,
    'outline': theme.outline,
    'outlineVariant': theme.outlineVariant,
    'selectionColor': theme.selectionColor,
  };

  for (final entry in actualColors.entries) {
    expect(
      entry.value,
      Color(parseHexColor(colors[entry.key]! as String)),
      reason: "${auditEntry['name']} ${entry.key}",
    );
  }
}

void main() {
  test('certified ambient color themes expose exact approved colors', () {
    expect(tokyoNight.brightness, Brightness.dark);
    expectColor(tokyoNight.background, 0x1a1b26);
    expectColor(tokyoNight.onBackground, 0xc0caf5);
    expectColor(tokyoNight.surface, 0x292a34);
    expectColor(tokyoNight.onSurface, 0xc0caf5);
    expectColor(tokyoNight.primary, 0x7aa2f7);
    expectColor(tokyoNight.onPrimary, 0x000000);
    expectColor(tokyoNight.secondary, 0x7dcfff);
    expectColor(tokyoNight.onSecondary, 0x000000);
    expectColor(tokyoNight.error, 0xf7768e);
    expectColor(tokyoNight.onError, 0x000000);
    expectColor(tokyoNight.success, 0x9ece6a);
    expectColor(tokyoNight.onSuccess, 0x000000);
    expectColor(tokyoNight.warning, 0xf2f218);
    expectColor(tokyoNight.onWarning, 0x000000);
    expectColor(tokyoNight.outline, 0xaa9db5);
    expectColor(tokyoNight.outlineVariant, 0x635e6e);
    expectColor(tokyoNight.selectionColor, 0x283457);
  });

  test(
    'certified ambient color theme constants stay synchronized with audit data',
    () {
      final themes = <String, TuiThemeData>{
        'tokyoNight': tokyoNight,
        'tokyoNightMoon': tokyoNightMoon,
        'catppuccinFrappe': catppuccinFrappe,
        'catppuccinMacchiato': catppuccinMacchiato,
        'rosePine': rosePine,
        'rosePineMoon': rosePineMoon,
        'kanagawaWave': kanagawaWave,
        'kanagawaDragon': kanagawaDragon,
        'everforestDarkHard': everforestDarkHard,
        'gruvboxMaterialDark': gruvboxMaterialDark,
        'flexokiDark': flexokiDark,
        'sonokai': sonokai,
        'githubDarkDimmed': githubDarkDimmed,
        'nightfox': nightfox,
        'duskfox': duskfox,
        'oxocarbon': oxocarbon,
        'melangeDark': melangeDark,
        'zenbonesDark': zenbonesDark,
        'andromeda': andromeda,
        'horizon': horizon,
        'poimandres': poimandres,
        'materialOcean': materialOcean,
        'tokyoNightDay': tokyoNightDay,
        'catppuccinLatte': catppuccinLatte,
        'rosePineDawn': rosePineDawn,
        'everforestLightMed': everforestLightMed,
        'gruvboxLight': gruvboxLight,
        'gruvboxMaterialLight': gruvboxMaterialLight,
        'flexokiLight': flexokiLight,
        'githubLight': githubLight,
        'atomOneLight': atomOneLight,
        'dayfox': dayfox,
        'melangeLight': melangeLight,
        'zenbones': zenbones,
        'poimandresWhite': poimandresWhite,
        'selenizedLight': selenizedLight,
        'alabaster': alabaster,
        'bauhausLight': bauhausLight,
        'farmhouseLight': farmhouseLight,
        'luminaDuskLight': luminaDuskLight,
        'luminaEspressoLight': luminaEspressoLight,
        'ainuAttusLight': ainuAttusLight,
        'xcodeLight': xcodeLight,
        'aizomeKamenozoki': aizomeKamenozoki,
      };
      final auditFile = File('tool/certified_themes.json');
      final auditData =
          jsonDecode(auditFile.readAsStringSync()) as Map<String, Object?>;
      final auditEntries = (auditData['themes']! as List<Object?>)
          .cast<Map<String, Object?>>();

      expect(themes, hasLength(44));
      expect(auditEntries, hasLength(44));
      expect(
        auditEntries.map((entry) => entry['name']).toSet(),
        themes.keys.toSet(),
      );
      expect(
        auditEntries.where((entry) => entry['brightness'] == 'dark'),
        hasLength(greaterThanOrEqualTo(15)),
      );
      expect(
        auditEntries.where((entry) => entry['brightness'] == 'light'),
        hasLength(greaterThanOrEqualTo(15)),
      );

      for (final auditEntry in auditEntries) {
        final name = auditEntry['name']! as String;
        final theme = themes[name]!;
        expect(
          theme.brightness,
          auditEntry['brightness'] == 'dark'
              ? Brightness.dark
              : Brightness.light,
          reason: '$name brightness',
        );
        expectThemeMatchesAuditEntry(theme, auditEntry);
      }
    },
  );
}
