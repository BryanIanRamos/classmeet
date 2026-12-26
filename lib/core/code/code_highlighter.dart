import 'code_language.dart';

/// What a piece of code is, for its colour (D-50).
enum CodeTokenKind { plain, keyword, string, number, comment, type, function }

/// A piece of one line of code and what it is.
final class CodeToken {
  const CodeToken(this.kind, this.text);

  final CodeTokenKind kind;
  final String text;

  @override
  String toString() => '${kind.name}(${text.replaceAll('\n', r'\n')})';
}

/// Splits code into lines of coloured pieces, for a code block (D-50).
///
/// A light, hand-written highlighter for short teaching snippets in the
/// languages of [CodeLanguage], not a parser: it knows comments, strings,
/// numbers, keywords, types, function calls and `#include` lines. Every
/// character of the code lands in exactly one piece, so joining a line's
/// pieces gives the line back.
abstract final class CodeHighlighter {
  /// Line breaks become `\n` and tabs four spaces, so columns line up the
  /// same on every phone.
  static String normalize(String code) => code
      .replaceAll('\r\n', '\n')
      .replaceAll('\r', '\n')
      .replaceAll('\t', '    ');

  /// [code] (after [normalize]) as lines of pieces. An empty line is an
  /// empty list; a trailing line break does not add a last empty line.
  static List<List<CodeToken>> lines(String code, CodeLanguage language) {
    var text = normalize(code);
    if (text.endsWith('\n')) text = text.substring(0, text.length - 1);
    final lines = <List<CodeToken>>[[]];
    for (final token in _scan(text, language)) {
      final parts = token.text.split('\n');
      for (var i = 0; i < parts.length; i++) {
        if (i > 0) lines.add([]);
        if (parts[i].isNotEmpty) _add(lines.last, token.kind, parts[i]);
      }
    }
    return lines;
  }

  /// Adds a piece to [line], joining it to the last one when they look the
  /// same.
  static void _add(List<CodeToken> line, CodeTokenKind kind, String text) {
    if (line.isNotEmpty && line.last.kind == kind) {
      line.last = CodeToken(kind, line.last.text + text);
    } else {
      line.add(CodeToken(kind, text));
    }
  }

  static final _number = RegExp(
    r'0[xXbB][0-9a-fA-F_]+[lLuU]*|(\d[\d_]*)?\.?\d[\d_]*([eE][+-]?\d+)?[fFlLuUjJ]*',
  );
  static final _word = RegExp(r'[A-Za-z_$][A-Za-z0-9_$]*');
  static final _lowercase = RegExp('[a-z]');

  static Iterable<CodeToken> _scan(String text, CodeLanguage lang) sync* {
    if (lang == CodeLanguage.plain) {
      if (text.isNotEmpty) yield CodeToken(CodeTokenKind.plain, text);
      return;
    }
    var plainStart = 0;
    var i = 0;
    // Only spaces since the start of the line: where `#include` may begin.
    var lineStart = true;

    Iterable<CodeToken> flush(int end) sync* {
      if (end > plainStart) {
        yield CodeToken(CodeTokenKind.plain, text.substring(plainStart, end));
      }
    }

    while (i < text.length) {
      final c = text[i];
      int? end;
      var kind = CodeTokenKind.plain;

      final lineComment = lang.lineComment;
      if (lineComment != null && text.startsWith(lineComment, i)) {
        end = _lineEnd(text, i);
        kind = CodeTokenKind.comment;
      }
      // `#include <stdio.h>`: the directive, then a <file> as a string.
      if (end == null && lang.preprocessor && lineStart && c == '#') {
        yield* flush(i);
        final word = _word.matchAsPrefix(text, i + 1);
        final wordEnd = word?.end ?? i + 1;
        yield CodeToken(CodeTokenKind.keyword, text.substring(i, wordEnd));
        i = wordEnd;
        plainStart = i;
        final open = text.indexOf('<', i);
        final lineEnd = _lineEnd(text, i);
        if (open >= 0 &&
            open < lineEnd &&
            text.substring(i, open).trim() == '') {
          final close = text.indexOf('>', open);
          if (close >= 0 && close < lineEnd) {
            yield* flush(open);
            yield CodeToken(
              CodeTokenKind.string,
              text.substring(open, close + 1),
            );
            i = close + 1;
            plainStart = i;
          }
        }
        lineStart = false;
        continue;
      }
      if (end == null && lang.blockComments && text.startsWith('/*', i)) {
        final close = text.indexOf('*/', i + 2);
        end = close < 0 ? text.length : close + 2;
        kind = CodeTokenKind.comment;
      }
      if (end == null &&
          lang.tripleQuotes &&
          (text.startsWith('"""', i) || text.startsWith("'''", i))) {
        final quote = text.substring(i, i + 3);
        final close = text.indexOf(quote, i + 3);
        end = close < 0 ? text.length : close + 3;
        kind = CodeTokenKind.string;
      }
      if (end == null &&
          (c == '"' || c == "'" || (c == '`' && lang.backticks))) {
        end = _stringEnd(text, i, multiline: c == '`');
        kind = CodeTokenKind.string;
      }
      if (end == null && _startsNumber(text, i)) {
        final m = _number.matchAsPrefix(text, i);
        if (m != null && m.end > i) {
          end = m.end;
          kind = CodeTokenKind.number;
        }
      }
      if (end == null) {
        final m = _word.matchAsPrefix(text, i);
        if (m != null) {
          end = m.end;
          kind = _wordKind(text, m.group(0)!, end, lang);
        }
      }

      if (end == null || kind == CodeTokenKind.plain) {
        // Plain text grows until the next coloured piece.
        final next = end ?? i + 1;
        for (var k = i; k < next; k++) {
          if (text[k] == '\n') {
            lineStart = true;
          } else if (text[k] != ' ') {
            lineStart = false;
          }
        }
        i = next;
        continue;
      }
      yield* flush(i);
      yield CodeToken(kind, text.substring(i, end));
      lineStart = text.substring(i, end).endsWith('\n');
      i = end;
      plainStart = i;
    }
    yield* flush(text.length);
  }

  /// A digit, or a dot before a digit. (Names such as `x1` never get
  /// here: a name is read whole.)
  static bool _startsNumber(String text, int i) {
    bool digitAt(int k) =>
        k < text.length &&
        text.codeUnitAt(k) >= 0x30 &&
        text.codeUnitAt(k) <= 0x39;
    return digitAt(i) || (text[i] == '.' && digitAt(i + 1));
  }

  static CodeTokenKind _wordKind(
    String text,
    String word,
    int end,
    CodeLanguage lang,
  ) {
    if (lang.keywords.contains(word)) return CodeTokenKind.keyword;
    if (lang.literals.contains(word)) return CodeTokenKind.number;
    if (lang.types.contains(word)) return CodeTokenKind.type;
    final capital = word.codeUnitAt(0) >= 0x41 && word.codeUnitAt(0) <= 0x5A;
    // `Scanner`, `ArrayList`: a capital and some lowercase. ALL_CAPS
    // constants stay plain.
    if (capital && _lowercase.hasMatch(word)) return CodeTokenKind.type;
    var k = end;
    while (k < text.length && text[k] == ' ') {
      k++;
    }
    if (k < text.length && text[k] == '(') return CodeTokenKind.function;
    return CodeTokenKind.plain;
  }

  /// Where a line ends: the `\n`, or the end of the text.
  static int _lineEnd(String text, int i) {
    final n = text.indexOf('\n', i);
    return n < 0 ? text.length : n;
  }

  /// Just past the quote that closes the string starting at [i]. A `\`
  /// escapes the next character. A string that is not closed stops at the
  /// end of its line (or of the text, when [multiline]).
  static int _stringEnd(String text, int i, {required bool multiline}) {
    final quote = text[i];
    var k = i + 1;
    while (k < text.length) {
      final c = text[k];
      if (c == r'\' && k + 1 < text.length && text[k + 1] != '\n') {
        k += 2;
        continue;
      }
      if (c == quote) return k + 1;
      if (c == '\n' && !multiline) return k;
      k++;
    }
    return text.length;
  }
}
