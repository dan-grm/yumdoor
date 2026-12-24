import 'package:flutter_test/flutter_test.dart';
import 'package:yumdoor/domain/services/import_url.dart';

void main() {
  for (final (input, url) in [
    (' https://example.org/suppe \n', 'https://example.org/suppe'),
    ('http://example.org/a?b=c#d', 'http://example.org/a?b=c#d'),
    ('HTTPS://Example.org/Käse', 'https://example.org/K%C3%A4se'),
    ('https://example.org/recipe/12/', 'https://example.org/recipe/12/'),
    ('https://example.org/K%E4se', 'https://example.org/K%E4se'),
    (
      'https://example.org/recipe/12/?share=facebook',
      'https://example.org/recipe/12/?share=facebook',
    ),
    ('https://example.org/100%', 'https://example.org/100%25'),
  ]) {
    test('takes "$input"', () {
      expect(parseImportUrl(input).url.toString(), url);
    });
  }

  for (final input in [
    '',
    'suppe',
    'example.org/suppe',
    'ftp://example.org/suppe',
    'javascript:alert(1)',
    'https://',
    'https://exam ple.org',
    'https://a.org https://b.org',
  ]) {
    test('"$input" is no web address', () {
      expect(parseImportUrl(input).problem, ImportUrlProblem.invalid);
    });
  }

  const uuid = '1f0a2b3c-4d5e-4f60-8a7b-0123456789ab';
  for (final input in [
    'https://www.youtube.com/watch?v=1',
    'https://youtu.be/1',
    'https://YOUTU.BE/1',
    'https://tandoor.example/recipe/12/?share=$uuid',
    'https://example.org/tandoor/recipe/12/?share=$uuid',
    'https://tandoor.example/view/recipe/12/$uuid',
    'https://tandoor.example/recipe/12/%3Fshare=$uuid',
  ]) {
    test('refuses $input, which Tandoor would save from', () {
      expect(parseImportUrl(input).problem, ImportUrlProblem.unsupported);
    });
  }
}
