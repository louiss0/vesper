import 'dart:io';

import 'package:nocterm/nocterm.dart';
import 'package:vesper/vesper.dart';
import 'package:test/test.dart';

void main() {
  test('typed file path input preserves exact text as a path value', () async {
    await testNocterm('typed file path input', (tester) async {
      await tester.pumpComponent(
        const FilePathInput(label: 'output path', initialValue: 'build/out'),
      );

      expect(tester.terminalState.containsText('output path'), isTrue);
      await tester.enterText('/final artifact.txt');

      final state = tester.findState<FilePathInputState>();
      expect(state.text, 'build/out/final artifact.txt');
      expect(
        state.readValue(),
        const FilePathValue(
          'build/out/final artifact.txt',
          expectedKind: FileSelectionKind.any,
        ),
      );
      expect(state.isFocused, isTrue);
    });
  });

  test(
    'multiple typed paths preserve selection order and deduplicate',
    () async {
      await testNocterm('multiple typed paths', (tester) async {
        await tester.pumpComponent(
          const MultiFilePathInput(
            label: 'attachments',
            initialValues: ['first.txt'],
          ),
        );

        await tester.enterText('second.txt');
        await tester.sendEnter();
        await tester.enterText('first.txt');
        await tester.sendEnter();

        final state = tester.findState<MultiFilePathInputState>();
        expect(state.readValue(), [
          const FilePathValue('first.txt'),
          const FilePathValue('second.txt'),
        ]);
        expect(state.paths, ['first.txt', 'second.txt']);
      });
    },
  );

  test(
    'keyboard picker navigates parent and child then selects a file path',
    () async {
      final root = Directory.systemTemp.createTempSync('file-picker-test-');
      try {
        final child = Directory('${root.path}${Platform.pathSeparator}child')
          ..createSync();
        final file = File('${child.path}${Platform.pathSeparator}asset.txt')
          ..writeAsStringSync('contents are not loaded by the picker');

        await testNocterm('keyboard file picker', (tester) async {
          await tester.pumpComponent(
            FilePickerInput(label: 'asset', startDirectory: root.path),
          );

          final state = tester.findState<FilePickerInputState>();
          expect(state.currentDirectoryPath, root.path);
          expect(tester.terminalState.containsText('asset'), isTrue);
          expect(tester.terminalState.containsText('child'), isTrue);

          await tester.sendEnter();
          expect(state.currentDirectoryPath, child.path);

          await tester.sendEnter();
          expect(
            state.readValue(),
            FilePathValue(file.path, expectedKind: FileSelectionKind.any),
          );

          await tester.sendBackspace();
          expect(state.currentDirectoryPath, root.path);
        });
      } finally {
        root.deleteSync(recursive: true);
      }
    },
  );

  test(
    'multiple picker selection is ordered and deduplicates equivalent paths',
    () async {
      final root = Directory.systemTemp.createTempSync('multi-picker-test-');
      try {
        final first = File('${root.path}${Platform.pathSeparator}a.txt')
          ..writeAsStringSync('a');
        final second = File('${root.path}${Platform.pathSeparator}b.txt')
          ..writeAsStringSync('b');

        await testNocterm('multiple file picker', (tester) async {
          await tester.pumpComponent(
            MultiFilePickerInput(label: 'assets', startDirectory: root.path),
          );

          await tester.sendEnter();
          await tester.sendArrowDown();
          await tester.sendEnter();
          await tester.sendArrowUp();
          await tester.sendEnter();

          final state = tester.findState<MultiFilePickerInputState>();
          expect(state.readValue(), [
            FilePathValue(first.path),
            FilePathValue(second.path),
          ]);
          expect(state.paths, [first.path, second.path]);
        });
      } finally {
        root.deleteSync(recursive: true);
      }
    },
  );

  test('single picker scrolls its window so entries beyond maxEntries are reachable', () async {
    final root = Directory.systemTemp.createTempSync(
      'single-picker-window-test-',
    );
    try {
      late File lastFile;
      for (var i = 0; i < 9; i++) {
        final file = File(
          '${root.path}${Platform.pathSeparator}f${i.toString().padLeft(2, '0')}.txt',
        )..writeAsStringSync('$i');
        if (i == 8) lastFile = file;
      }

      await testNocterm('single picker window', (tester) async {
        await tester.pumpComponent(
          FilePickerInput(
            label: 'asset',
            startDirectory: root.path,
            maxEntries: 4,
          ),
        );

        expect(tester.terminalState.containsText('f08.txt'), isFalse);
        for (var i = 0; i < 8; i++) {
          await tester.sendArrowDown();
        }
        expect(tester.terminalState.containsText('f08.txt'), isTrue);

        await tester.sendEnter();
        expect(
          tester.findState<FilePickerInputState>().readValue(),
          FilePathValue(lastFile.path),
        );
      });
    } finally {
      root.deleteSync(recursive: true);
    }
  });

  test('multiple picker scrolls its window so entries beyond maxEntries are reachable', () async {
    final root = Directory.systemTemp.createTempSync(
      'multi-picker-window-test-',
    );
    try {
      late File lastFile;
      for (var i = 0; i < 9; i++) {
        final file = File(
          '${root.path}${Platform.pathSeparator}f${i.toString().padLeft(2, '0')}.txt',
        )..writeAsStringSync('$i');
        if (i == 8) lastFile = file;
      }

      await testNocterm('multiple picker window', (tester) async {
        await tester.pumpComponent(
          MultiFilePickerInput(
            label: 'assets',
            startDirectory: root.path,
            maxEntries: 4,
          ),
        );

        expect(tester.terminalState.containsText('f08.txt'), isFalse);
        for (var i = 0; i < 8; i++) {
          await tester.sendArrowDown();
        }
        expect(tester.terminalState.containsText('f08.txt'), isTrue);

        await tester.sendEnter();
        expect(tester.findState<MultiFilePickerInputState>().paths, [
          lastFile.path,
        ]);
      });
    } finally {
      root.deleteSync(recursive: true);
    }
  });

  test('file fields emit live typed values inside a single form', () async {
    final root = Directory.systemTemp.createTempSync('file-form-test-');
    try {
      final file = File('${root.path}${Platform.pathSeparator}asset.txt')
        ..writeAsStringSync('asset');

      await testNocterm('file fields in form', (tester) async {
        Map<String, Object?>? submitted;
        await tester.pumpComponent(
          SingleForm(
            onSubmit: (values) => submitted = values,
            children: [
              const FilePathInput(label: 'typed', initialValue: 'initial'),
              const MultiFilePathInput(
                label: 'typed many',
                initialValues: ['one'],
              ),
              FilePickerInput(
                label: 'picked',
                startDirectory: root.path,
                initialValue: file.path,
              ),
              MultiFilePickerInput(
                label: 'picked many',
                startDirectory: root.path,
                initialValues: [file.path],
              ),
            ],
          ),
        );

        await tester.enterText('/edited');
        for (var i = 0; i < 4; i++) {
          await tester.sendTab();
        }
        await tester.sendEnter();

        expect(submitted, isNotNull);
        final values = submitted!;
        expect(values['typed'], const FilePathValue('initial/edited'));
        expect(values['typed many'], [const FilePathValue('one')]);
        expect(values['picked'], FilePathValue(file.path));
        expect(values['picked many'], [FilePathValue(file.path)]);
      });
    } finally {
      root.deleteSync(recursive: true);
    }
  });

  test(
    'picker selects directories only when the configured kind allows them',
    () async {
      final root = Directory.systemTemp.createTempSync(
        'directory-picker-test-',
      );
      try {
        final child = Directory('${root.path}${Platform.pathSeparator}child')
          ..createSync();
        File('${root.path}${Platform.pathSeparator}file.txt').createSync();

        await testNocterm('directory picker kind', (tester) async {
          await tester.pumpComponent(
            FilePickerInput(
              label: 'target directory',
              startDirectory: root.path,
              selectionKind: FileSelectionKind.directory,
            ),
          );

          final state = tester.findState<FilePickerInputState>();
          await tester.sendKey(LogicalKey.space);
          expect(
            state.readValue(),
            FilePathValue(
              child.path,
              expectedKind: FileSelectionKind.directory,
            ),
          );

          await tester.sendArrowDown();
          await tester.sendKey(LogicalKey.space);
          expect(state.selectedPath, child.path);
        });
      } finally {
        root.deleteSync(recursive: true);
      }
    },
  );
}
