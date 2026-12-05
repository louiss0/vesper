import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';

Map<String, Object?> validCertifiedTheme() {
  return {
    'name': 'testlight',
    'sourceName': 'Test Light',
    'brightness': 'light',
    'license': 'MIT',
    'sourceUrl': 'https://example.com/test-light',
    'licenseUrl': 'https://example.com/test-light-license',
    'colors': {
      'background': '#ffffff',
      'onBackground': '#000000',
      'surface': '#f0f0f0',
      'onSurface': '#000000',
      'primary': '#003f8f',
      'onPrimary': '#ffffff',
      'secondary': '#4a4a4a',
      'onSecondary': '#ffffff',
      'error': '#731d3f',
      'onError': '#ffffff',
      'success': '#00758c',
      'onSuccess': '#ffffff',
      'warning': '#6f6a00',
      'onWarning': '#ffffff',
      'outline': '#595959',
      'outlineVariant': '#767676',
      'selectionColor': '#b3d7ff',
    },
  };
}

Map<String, Object?> copyTheme(Map<String, Object?> theme) {
  return jsonDecode(jsonEncode(theme)) as Map<String, Object?>;
}

Future<File> writeAuditFile(
  Directory directory,
  List<Map<String, Object?>> themes,
) async {
  final file = File('${directory.path}${Platform.pathSeparator}themes.json');
  await file.writeAsString(jsonEncode({'themes': themes}));
  return file;
}

Future<ProcessResult> runThemeAudit(File file) {
  return Process.run(Platform.resolvedExecutable, [
    'run',
    'tool/theme_audit.dart',
    file.path,
  ], workingDirectory: Directory.current.path);
}

void main() {
  group('theme audit CLI', () {
    late Directory tempDirectory;

    setUp(() async {
      tempDirectory = await Directory.systemTemp.createTemp('theme_audit_test');
    });

    tearDown(() async {
      if (await tempDirectory.exists()) {
        await tempDirectory.delete(recursive: true);
      }
    });

    test('rejects an audit file without a themes list', () async {
      final file = File(
        '${tempDirectory.path}${Platform.pathSeparator}themes.json',
      );
      await file.writeAsString(jsonEncode({'themes': {}}));

      final result = await runThemeAudit(file);

      expect(result.exitCode, 1);
      expect(result.stderr, contains('themes'));
    });

    test(
      'accepts a certified ambient color theme that passes quality gates',
      () async {
        final file = await writeAuditFile(tempDirectory, [
          validCertifiedTheme(),
        ]);

        final result = await runThemeAudit(file);

        expect(
          result.exitCode,
          0,
          reason: 'stdout: ${result.stdout}\nstderr: ${result.stderr}',
        );
        expect(
          result.stdout,
          contains('1 certified ambient color theme passed'),
        );
      },
    );

    test(
      'canonical certified ambient color theme audit data passes quality gates',
      () async {
        final result = await runThemeAudit(File('tool/certified_themes.json'));

        expect(
          result.exitCode,
          0,
          reason: 'stdout: ${result.stdout}\nstderr: ${result.stderr}',
        );
        expect(
          result.stdout,
          contains('44 certified ambient color themes passed'),
        );
      },
    );

    test('rejects a certified ambient color theme with missing provenance metadata', () async {
      final theme = copyTheme(validCertifiedTheme())..remove('sourceUrl');
      final file = await writeAuditFile(tempDirectory, [theme]);

      final result = await runThemeAudit(file);

      expect(result.exitCode, 1);
      expect(result.stderr, contains('testlight'));
      expect(result.stderr, contains('sourceUrl'));
    });

    test('rejects a certified ambient color theme name that is not a Dart constant name', () async {
      final theme = copyTheme(validCertifiedTheme());
      theme['name'] = 'test-light';
      final file = await writeAuditFile(tempDirectory, [theme]);

      final result = await runThemeAudit(file);

      expect(result.exitCode, 1);
      expect(result.stderr, contains('test-light'));
      expect(result.stderr, contains('lowerCamel'));
    });

    test('rejects duplicate certified ambient color theme palettes', () async {
      final duplicate = copyTheme(validCertifiedTheme());
      duplicate['name'] = 'testlightcopy';
      duplicate['sourceName'] = 'Test Light Copy';
      final file = await writeAuditFile(tempDirectory, [
        validCertifiedTheme(),
        duplicate,
      ]);

      final result = await runThemeAudit(file);

      expect(result.exitCode, 1);
      expect(result.stderr, contains('testlightcopy'));
      expect(result.stderr, contains('duplicate palette'));
    });

    test('rejects duplicate certified ambient color theme names', () async {
      final file = await writeAuditFile(tempDirectory, [
        validCertifiedTheme(),
        validCertifiedTheme(),
      ]);

      final result = await runThemeAudit(file);

      expect(result.exitCode, 1);
      expect(result.stderr, contains('testlight'));
      expect(result.stderr, contains('duplicate'));
    });

    test('rejects malformed provenance URLs', () async {
      final theme = copyTheme(validCertifiedTheme());
      theme['sourceUrl'] = 'not-a-url';
      final file = await writeAuditFile(tempDirectory, [theme]);

      final result = await runThemeAudit(file);

      expect(result.exitCode, 1);
      expect(result.stderr, contains('testlight'));
      expect(result.stderr, contains('sourceUrl'));
      expect(result.stderr, contains('not-a-url'));
    });

    test('rejects a certified ambient color theme with invalid brightness metadata', () async {
      final theme = copyTheme(validCertifiedTheme());
      theme['brightness'] = 'auto';
      final file = await writeAuditFile(tempDirectory, [theme]);

      final result = await runThemeAudit(file);

      expect(result.exitCode, 1);
      expect(result.stderr, contains('testlight'));
      expect(result.stderr, contains('brightness'));
      expect(result.stderr, contains('auto'));
    });

    test(
      'rejects brightness metadata that contradicts the background color',
      () async {
        final theme = copyTheme(validCertifiedTheme());
        theme['brightness'] = 'dark';
        final file = await writeAuditFile(tempDirectory, [theme]);

        final result = await runThemeAudit(file);

        expect(result.exitCode, 1);
        expect(result.stderr, contains('testlight'));
        expect(result.stderr, contains('brightness'));
        expect(result.stderr, contains('background'));
      },
    );

    test(
      'rejects a certified ambient color theme without a colors object',
      () async {
        final theme = copyTheme(validCertifiedTheme())..remove('colors');
        final file = await writeAuditFile(tempDirectory, [theme]);

        final result = await runThemeAudit(file);

        expect(result.exitCode, 1);
        expect(result.stderr, contains('testlight'));
        expect(result.stderr, contains('colors'));
      },
    );

    test('rejects a certified ambient color theme with a missing semantic color role', () async {
      final theme = copyTheme(validCertifiedTheme());
      (theme['colors'] as Map<String, Object?>).remove('warning');
      final file = await writeAuditFile(tempDirectory, [theme]);

      final result = await runThemeAudit(file);

      expect(result.exitCode, 1);
      expect(result.stderr, contains('testlight'));
      expect(result.stderr, contains('warning'));
    });

    test('rejects a certified ambient color theme without a strict permissive license', () async {
      final theme = copyTheme(validCertifiedTheme());
      theme['license'] = 'GPL-3.0-or-later';
      final file = await writeAuditFile(tempDirectory, [theme]);

      final result = await runThemeAudit(file);

      expect(result.exitCode, 1);
      expect(result.stderr, contains('testlight'));
      expect(result.stderr, contains('GPL-3.0-or-later'));
    });

    test(
      'rejects a semantic accent foreground below 4.5 contrast on surface',
      () async {
        final theme = copyTheme(validCertifiedTheme());
        (theme['colors'] as Map<String, Object?>)['secondary'] = '#9a9a9a';
        final file = await writeAuditFile(tempDirectory, [theme]);

        final result = await runThemeAudit(file);

        expect(result.exitCode, 1);
        expect(result.stderr, contains('testlight'));
        expect(result.stderr, contains('secondary/surface'));
        expect(result.stderr, contains('4.5'));
      },
    );

    test('rejects a semantic text pair below 4.5 contrast after ANSI-256 quantization', () async {
      final theme = copyTheme(validCertifiedTheme());
      (theme['colors'] as Map<String, Object?>)['onBackground'] = '#cccccc';
      final file = await writeAuditFile(tempDirectory, [theme]);

      final result = await runThemeAudit(file);

      expect(result.exitCode, 1);
      expect(result.stderr, contains('testlight'));
      expect(result.stderr, contains('onBackground/background'));
      expect(result.stderr, contains('4.5'));
    });

    test('rejects a malformed semantic color value', () async {
      final theme = copyTheme(validCertifiedTheme());
      (theme['colors'] as Map<String, Object?>)['primary'] = 'blue';
      final file = await writeAuditFile(tempDirectory, [theme]);

      final result = await runThemeAudit(file);

      expect(result.exitCode, 1);
      expect(result.stderr, contains('testlight'));
      expect(result.stderr, contains('primary'));
      expect(result.stderr, contains('blue'));
    });

    test('rejects progress state colors that collapse under color-vision simulation', () async {
      final theme = copyTheme(validCertifiedTheme());
      final colors = theme['colors'] as Map<String, Object?>;
      colors['primary'] = '#4c4c4c';
      colors['outline'] = '#585858';
      final file = await writeAuditFile(tempDirectory, [theme]);

      final result = await runThemeAudit(file);

      expect(result.exitCode, 1);
      expect(result.stderr, contains('testlight'));
      expect(result.stderr, contains('primary/outline'));
      expect(result.stderr, contains('CIEDE2000'));
    });

    test(
      'rejects semantic colors that collapse under color-vision simulation',
      () async {
        final theme = copyTheme(validCertifiedTheme());
        final colors = theme['colors'] as Map<String, Object?>;
        colors['error'] = '#8c1414';
        colors['success'] = '#146414';
        final file = await writeAuditFile(tempDirectory, [theme]);

        final result = await runThemeAudit(file);

        expect(result.exitCode, 1);
        expect(result.stderr, contains('testlight'));
        expect(result.stderr, contains('error/success'));
        expect(result.stderr, contains('deuteranopia'));
        expect(result.stderr, contains('CIEDE2000'));
      },
    );
  });
}
