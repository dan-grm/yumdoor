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

    test('same or older is none', () {
      expect(classify(current, v('2.6.15')), 'none');
      expect(classify(current, v('2.6.14')), 'none');
      expect(classify(current, v('1.9.9')), 'none');
      expect(classify(current, null), 'none');
    });

    test('newer 2.x is minor', () {
      expect(classify(current, v('2.6.16')), 'minor 2.6.16');
      expect(classify(current, v('2.7.0')), 'minor 2.7.0');
      expect(classify(current, v('2.10.0')), 'minor 2.10.0');
    });

    test('3.x or later is major', () {
      expect(classify(current, v('3.0.0')), 'major 3.0.0');
      expect(classify(current, v('10.1.2')), 'major 10.1.2');
    });
  });

  group('latestStable', () {
    Map<String, Object?> release(
      String tag, {
      bool draft = false,
      bool prerelease = false,
    }) => {'tag_name': tag, 'draft': draft, 'prerelease': prerelease};

    test('picks the highest version regardless of order', () {
      final latest = latestStable([
        release('2.6.16'),
        release('2.10.0'),
        release('2.9.3'),
      ]);
      expect(formatVersion(latest!), '2.10.0');
    });

    test('ignores drafts, pre-releases and odd tags', () {
      final latest = latestStable([
        release('2.9.0', draft: true),
        release('2.8.0', prerelease: true),
        release('2.7.0-beta.1'),
        release('nightly'),
        {'tag_name': null},
        'junk',
        release('2.6.16'),
      ]);
      expect(formatVersion(latest!), '2.6.16');
    });

    test('returns null without usable input', () {
      expect(latestStable([]), isNull);
      expect(latestStable({'message': 'rate limited'}), isNull);
      expect(latestStable(null), isNull);
      expect(latestStable([release('1.0.0-rc1', prerelease: true)]), isNull);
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
    },
  );
}
