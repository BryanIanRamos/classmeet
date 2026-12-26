/// A programming language a code block can show (D-50), with what the
/// highlighter needs to colour it. [plain] colours nothing: for program
/// output or pseudo-code.
enum CodeLanguage {
  python(
    'Python',
    lineComment: '#',
    blockComments: false,
    tripleQuotes: true,
    keywordList:
        'and as assert async await break case class continue def del elif '
        'else except finally for from global if import in is lambda match '
        'nonlocal not or pass raise return try while with yield',
    literalList: 'True False None',
    typeList: 'int float str bool list dict set tuple bytes object',
  ),
  javascript(
    'JavaScript',
    lineComment: '//',
    backticks: true,
    keywordList:
        'async await break case catch class const continue debugger '
        'default delete do else export extends finally for function if '
        'import in instanceof let new of return static super switch this '
        'throw try typeof var void while with yield',
    literalList: 'true false null undefined NaN Infinity',
  ),
  java(
    'Java',
    lineComment: '//',
    keywordList:
        'abstract assert break case catch class continue default do else '
        'enum extends final finally for if implements import instanceof '
        'interface native new package private protected public record '
        'return static super switch synchronized this throw throws try '
        'var void volatile while yield',
    literalList: 'true false null',
    typeList: 'boolean byte char double float int long short',
  ),
  c(
    'C',
    lineComment: '//',
    preprocessor: true,
    keywordList:
        'auto break case const continue default do else enum extern for '
        'goto if inline register restrict return sizeof static struct '
        'switch typedef union volatile while',
    literalList: 'true false NULL',
    typeList:
        'bool char double float int long short signed unsigned void '
        'size_t FILE',
  ),
  cpp(
    'C++',
    lineComment: '//',
    preprocessor: true,
    keywordList:
        'alignas alignof auto break case catch class const const_cast '
        'constexpr continue decltype default delete do dynamic_cast else '
        'enum explicit export extern final for friend goto if inline '
        'mutable namespace new noexcept operator override private '
        'protected public register reinterpret_cast return sizeof static '
        'static_assert static_cast struct switch template this throw try '
        'typedef typeid typename union using virtual volatile while',
    literalList: 'true false nullptr NULL',
    typeList:
        'bool char double float int long short signed unsigned void '
        'size_t wchar_t string vector',
  ),
  plain('Code', lineComment: null, blockComments: false);

  const CodeLanguage(
    this.label, {
    required this.lineComment,
    this.blockComments = true,
    this.tripleQuotes = false,
    this.backticks = false,
    this.preprocessor = false,
    this.keywordList = '',
    this.literalList = '',
    this.typeList = '',
  });

  /// Shown on the block, e.g. "Python".
  final String label;

  /// Starts a comment that runs to the end of the line (`#`, `//`).
  final String? lineComment;

  /// Has `/* … */` comments.
  final bool blockComments;

  /// Has `"""…"""` and `'''…'''` strings, which may span lines.
  final bool tripleQuotes;

  /// Has `` `…` `` template strings, which may span lines.
  final bool backticks;

  /// Has `#include`-style lines.
  final bool preprocessor;

  // Each word list is one string, words a space apart; the sets are made
  // the first time they are asked for.
  final String keywordList;
  final String literalList;
  final String typeList;

  static final _sets = <(CodeLanguage, int), Set<String>>{};

  Set<String> _set(int which, String words) => _sets[(this, which)] ??= {
    for (final word in words.split(' '))
      if (word.isNotEmpty) word,
  };

  Set<String> get keywords => _set(0, keywordList);

  /// Coloured like numbers: `true`, `None`, `null` …
  Set<String> get literals => _set(1, literalList);

  /// Built-in types; names that start with a capital count as types too.
  Set<String> get types => _set(2, typeList);

  /// The language named [name] (a label, an enum name or a usual short
  /// name such as `py`, `js`, `c++`), or [plain] when none matches.
  static CodeLanguage fromName(String? name) {
    final key = name?.trim().toLowerCase() ?? '';
    for (final language in values) {
      if (language.name == key || language.label.toLowerCase() == key) {
        return language;
      }
    }
    return switch (key) {
      'py' => python,
      'js' || 'node' => javascript,
      'cplusplus' || 'c plus plus' => cpp,
      _ => plain,
    };
  }
}
