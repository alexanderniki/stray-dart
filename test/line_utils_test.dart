import 'package:stray/core.dart';
import 'package:test/test.dart';

void main() {
  group('pickRandomLine', () {
    test('returns deterministic line when seed is provided', () {
      const lines = ['Line 1', 'Line 2', 'Line 3'];

      final first = pickRandomLine(lines, seed: 42);
      final second = pickRandomLine(lines, seed: 42);

      expect(first, isIn(lines));
      expect(first, equals(second));
    });

    test('always returns the single line when only one line exists', () {
      expect(pickRandomLine(['Only Line'], seed: 999), equals('Only Line'));
    });

    test('returns null when list is empty or whitespace only', () {
      expect(pickRandomLine([]), isNull);
      expect(pickRandomLine(['', '   ', '\t']), isNull);
    });

    test('strips trailing CRLF and LF from lines', () {
      final result = pickRandomLine(['Hello World\r\n'], seed: 0);
      expect(result, equals('Hello World'));
    });

    test('preserves UTF-8 and emojis intact', () {
      const lines = ['Привет, мир! 🚀', '你好，世界！'];
      final result = pickRandomLine(lines, seed: 0);
      expect(result, isIn(lines));
    });
  });

  group('formatLine', () {
    test('truncates line and appends ellipsis when length exceeds limit', () {
      const input = 'The quick brown fox jumps over the lazy dog';
      expect(formatLine(input, truncate: 15), equals('The quick brown…'));
    });

    test('leaves line unchanged when length <= truncate limit', () {
      expect(formatLine('Hello', truncate: 10), equals('Hello'));
      expect(formatLine('ExactLength', truncate: 11), equals('ExactLength'));
    });

    test('wraps line into chunks of specified width', () {
      expect(formatLine('ABCDEFGHIJ', wrap: 4), equals('ABCD\nEFGH\nIJ'));
    });

    test('leaves line unchanged when length <= wrap width', () {
      expect(formatLine('ABC', wrap: 5), equals('ABC'));
    });

    test('when width < truncate: wraps and truncates with ellipsis', () {
      expect(
        formatLine('ABCDEFGHIJKLMN', wrap: 4, truncate: 10),
        equals('ABCD\nEFGH\nIJ…'),
      );
    });

    test('when width >= truncate: ignores width and truncates only', () {
      expect(
        formatLine('ABCDEFGHIJKLMN', wrap: 10, truncate: 5),
        equals('ABCDE…'),
      );
    });
  });
}
