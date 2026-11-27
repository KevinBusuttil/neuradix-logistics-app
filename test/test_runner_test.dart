import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  group(
    'Repository test runner',
    () {
      late Directory temporary;
      late Directory checkout;
      late Directory commands;
      late File log;

      setUp(() {
        temporary = Directory.systemTemp.createTempSync('ops runner ');
        checkout = Directory('${temporary.path}/checkout with spaces')
          ..createSync();
        commands = Directory('${temporary.path}/mock commands')..createSync();
        log = File('${temporary.path}/commands.log');
        File('run_tests.sh').copySync('${checkout.path}/run_tests.sh');

        for (final command in ['dart', 'flutter']) {
          final executable = File('${commands.path}/$command')
            ..writeAsStringSync('''#!/usr/bin/env bash
set -euo pipefail
printf '%s|%s|%s\\n' "$command" "\$PWD" "\$*" >> "\$RUNNER_TEST_LOG"
if [[ "\${RUNNER_TEST_FAIL:-}" == "$command \$1" ]]; then
  exit 23
fi
''');
          final permissions = Process.runSync('chmod', ['+x', executable.path]);
          expect(permissions.exitCode, 0, reason: '${permissions.stderr}');
        }
      });

      tearDown(() {
        temporary.deleteSync(recursive: true);
      });

      ProcessResult run({String fail = ''}) => Process.runSync(
        'bash',
        ['${checkout.path}/run_tests.sh'],
        workingDirectory: temporary.path,
        environment: {
          'PATH': '${commands.path}:${Platform.environment['PATH'] ?? ''}',
          'RUNNER_TEST_LOG': log.path,
          'RUNNER_TEST_FAIL': fail,
        },
      );

      List<String> expectedCommands() {
        final root = checkout.path;
        return [
          'dart|$root|format --output=none --set-exit-if-changed lib test',
          'flutter|$root|analyze',
          'flutter|$root|test',
        ];
      }

      test('runs every check in a relocated checkout with spaces', () {
        final result = run();

        expect(result.exitCode, 0, reason: '${result.stderr}');
        expect(log.readAsLinesSync(), expectedCommands());
      });

      for (final (index, command)
          in ['dart format', 'flutter analyze', 'flutter test'].indexed) {
        test('propagates $command failure and stops remaining checks', () {
          final result = run(fail: command);

          expect(result.exitCode, 23, reason: '${result.stderr}');
          expect(log.readAsLinesSync(), expectedCommands().take(index + 1));
        });
      }
    },
    skip: Platform.isWindows ? 'The runner requires a Bash shell.' : false,
  );
}
