// Prints whether Tandoor has a newer stable release than TANDOOR_VERSION.
//
//   dart run tool/check_tandoor_release.dart
//
// Output (one line, for the workflow in tool/workflows/tandoor-release.yml):
//   none               nothing newer
//   minor <version>    a newer 2.x release
//   major <version>    a release of 3.x or later
//
// Drafts and pre-releases are ignored. Reads the public GitHub REST API; sends
// GITHUB_TOKEN if set, to get a higher rate limit.

import 'dart:convert';
import 'dart:io';

const _releasesUrl =
    'https://api.github.com/repos/TandoorRecipes/recipes/releases?per_page=100';

/// A stable `major.minor.patch` version.
typedef Version = ({int major, int minor, int patch});

/// Parses `2.6.15` or `v2.6.15`. Returns null for anything else, including
/// pre-release tags such as `2.7.0-beta.1`.
Version? parseVersion(String? input) {
  final match = RegExp(r'^v?(\d+)\.(\d+)\.(\d+)$')
      .firstMatch(input?.trim() ?? '');
  if (match == null) return null;
  return (
    major: int.parse(match.group(1)!),
    minor: int.parse(match.group(2)!),
    patch: int.parse(match.group(3)!),
  );
}

String formatVersion(Version v) => '${v.major}.${v.minor}.${v.patch}';

int compareVersions(Version a, Version b) {
  if (a.major != b.major) return a.major.compareTo(b.major);
  if (a.minor != b.minor) return a.minor.compareTo(b.minor);
  return a.patch.compareTo(b.patch);
}

/// The highest stable version in a GitHub `releases` response, ignoring drafts,
/// pre-releases and tags that aren't plain versions. Null if there is none.
Version? latestStable(Object? releases) {
  if (releases is! List) return null;
  Version? latest;
  for (final release in releases) {
    if (release is! Map) continue;
    if (release['draft'] == true || release['prerelease'] == true) continue;
    final tag = release['tag_name'];
    final version = parseVersion(tag is String ? tag : null);
    if (version == null) continue;
    if (latest == null || compareVersions(version, latest) > 0) {
      latest = version;
    }
  }
  return latest;
}

/// `none`, `minor <version>` or `major <version>` for [current] and [latest].
/// "minor" covers every newer release within the current major version.
String classify(Version current, Version? latest) {
  if (latest == null || compareVersions(latest, current) <= 0) return 'none';
  final kind = latest.major > current.major ? 'major' : 'minor';
  return '$kind ${formatVersion(latest)}';
}

Future<void> main() async {
  final root = File.fromUri(Platform.script).parent.parent.path;
  final pinned = File('$root/TANDOOR_VERSION').readAsStringSync();
  final current = parseVersion(pinned);
  if (current == null) {
    stderr.writeln('TANDOOR_VERSION is not a version: "${pinned.trim()}"');
    exitCode = 1;
    return;
  }

  final client = HttpClient();
  try {
    final request = await client.getUrl(Uri.parse(_releasesUrl));
    request.headers.set('Accept', 'application/vnd.github+json');
    request.headers.set('User-Agent', 'yumdoor-release-check');
    final token = Platform.environment['GITHUB_TOKEN'];
    if (token != null && token.isNotEmpty) {
      request.headers.set('Authorization', 'Bearer $token');
    }
    final response = await request.close();
    final body = await response.transform(utf8.decoder).join();
    if (response.statusCode != 200) {
      stderr.writeln('GitHub answered ${response.statusCode}: $body');
      exitCode = 1;
      return;
    }
    final latest = latestStable(jsonDecode(body));
    if (latest == null) {
      stderr.writeln('No stable release found in the GitHub response');
      exitCode = 1;
      return;
    }
    stdout.writeln(classify(current, latest));
  } on Object catch (e) {
    stderr.writeln('Could not check for a Tandoor release: $e');
    exitCode = 1;
  } finally {
    client.close();
  }
}
