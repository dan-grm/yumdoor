import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:yaml/yaml.dart';

import '../../tool/check_tandoor_release.dart';

void main() {
  Version v(String s) => parseVersion(s)!;

  group('parseVersion', () {
    test('accepts plain and v-prefixed versions', () {
      expect(parseVersion('2.6.15'), (major: 2, minor: 6, patch: 15));
      expect(parseVersion('v2.6.15\n'), (major: 2, minor: 6, patch: 15));
    });

    test('rejects pre-releases and malformed input', () {
      for (final input in [
        '2.7.0-beta.1',
        '2.7',
        '2.7.x',
        'latest',
        '',
        ' ',
        '1.2.3.4',
        '-1.0.0',
      ]) {
        expect(parseVersion(input), isNull, reason: input);
      }
      expect(parseVersion(null), isNull);
    });
  });

  group('classify', () {
    final current = v('2.6.15');

    Map<String, Object?> release(
      String tag, {
      bool draft = false,
      bool prerelease = false,
    }) => {'tag_name': tag, 'draft': draft, 'prerelease': prerelease};

    List<String> run(List<String> tags) =>
        classify(current, [for (final tag in tags) release(tag)]);

    test('same or older is none', () {
      expect(run(['2.6.15', '2.6.14', '1.9.9']), ['none']);
      expect(run([]), ['none']);
    });

    test('newer 2.x is minor, the newest one wins', () {
      expect(run(['2.6.16']), ['minor 2.6.16']);
      expect(run(['2.7.0', '2.10.0', '2.9.3']), ['minor 2.10.0']);
    });

    test('3.x or later is major', () {
      expect(run(['3.0.0']), ['major 3.0.0']);
      expect(run(['10.1.2', '3.0.0']), ['major 10.1.2']);
    });

    test('a 3.x release does not hide a newer 2.x', () {
      expect(run(['3.0.0', '2.7.0']), ['minor 2.7.0', 'major 3.0.0']);
    });

    test('ignores drafts, pre-releases and malformed tags', () {
      expect(
        classify(current, [
          release('2.9.0', draft: true),
          release('2.8.0', prerelease: true),
          release('2.7.0-beta.1'),
          release('nightly'),
          {'tag_name': null},
          'junk',
          release('2.6.16'),
        ]),
        ['minor 2.6.16'],
      );
    });

    test('handles responses that are not a release list', () {
      expect(classify(current, {'message': 'rate limited'}), ['none']);
      expect(classify(current, null), ['none']);
    });
  });

  test(
    'the workflow is valid YAML with the permissions the issue asks for',
    () {
      final text = File('tool/workflows/tandoor-release.yml')
          .readAsStringSync();
      final workflow = loadYaml(text) as YamlMap;

      expect(workflow['permissions'], {'contents': 'read', 'issues': 'write'});
      final triggers = workflow['on'] as YamlMap;
      expect(triggers.keys, containsAll(['schedule', 'workflow_dispatch']));
      expect(workflow['jobs'], isA<YamlMap>());

      // Once the workflow has been copied to .github/workflows, keep the two
      // in sync.
      final live = File('.github/workflows/tandoor-release.yml');
      if (live.existsSync()) expect(live.readAsStringSync(), text);
    },
  );
}
