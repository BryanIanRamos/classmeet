import 'package:classmeet/core/code/code_highlighter.dart';
import 'package:classmeet/core/code/code_language.dart';
import 'package:flutter_test/flutter_test.dart';

typedef K = CodeTokenKind;

/// The pieces of [code]'s first line that are not plain, as
/// `kind:text` strings.
List<String> colored(String code, CodeLanguage lang, {int line = 0}) => [
  for (final t in CodeHighlighter.lines(code, lang)[line])
    if (t.kind != K.plain) '${t.kind.name}:${t.text}',
];

const samples = {
  CodeLanguage.python: '''
# Sum the list
def total(nums: list) -> int:
    """Adds them up.
    Every one."""
    s = 0
    for n in nums:
        s += n * 1.5e2
    print(f"Total: {s}", 'ok')
    return None
''',
  CodeLanguage.javascript: '''
// Greet
const name = `Ana
and Ben`;
function greet(who) {
  /* say hi */
  console.log("Hi " + who, 0x1F);
  return true;
}
''',
  CodeLanguage.java: '''
public class Main {
  public static void main(String[] args) {
    int x = 10; // ten
    Scanner in = new Scanner(System.in);
    System.out.println("x = " + x);
  }
}
''',
  CodeLanguage.c: '''
#include <stdio.h>
int main(void) {
  /* print
     twice */
  printf("%d\\n", 42);
  return 0;
}
''',
  CodeLanguage.cpp: '''
#include <iostream>
using namespace std;
int main() {
  vector<int> v = {1, 2};
  cout << v.size() << endl; // 2
  return nullptr == NULL;
}
''',
};

void main() {
  group('every character lands in one piece', () {
    for (final MapEntry(key: lang, value: code) in samples.entries) {
      test(lang.label, () {
        final lines = CodeHighlighter.lines(code, lang);
        final joined = [
          for (final line in lines) line.map((t) => t.text).join(),
        ].join('\n');
        expect(joined, code.substring(0, code.length - 1));
        for (final line in lines) {
          for (final t in line) {
            expect(t.text, isNotEmpty);
            expect(t.text, isNot(contains('\n')));
          }
        }
      });
    }

    test('plain colours nothing', () {
      final lines = CodeHighlighter.lines(
        'if x: "y" # z\n42',
        CodeLanguage.plain,
      );
      expect(lines, hasLength(2));
      expect(lines.expand((l) => l).every((t) => t.kind == K.plain), isTrue);
    });
  });

  group('lines', () {
    test('a trailing line break adds no empty line; empty lines stay', () {
      final lines = CodeHighlighter.lines('a\n\nb\n', CodeLanguage.python);
      expect(lines, hasLength(3));
      expect(lines[1], isEmpty);
    });

    test('tabs become four spaces and CRLF becomes LF', () {
      expect(CodeHighlighter.normalize('a\r\n\tb\rc'), 'a\n    b\nc');
    });
  });

  group('Python', () {
    const py = CodeLanguage.python;
    test('comment, keyword, function, type', () {
      expect(colored('# hi', py), ['comment:# hi']);
      expect(colored('def total(nums: list) -> int:', py), [
        'keyword:def',
        'function:total',
        'type:list',
        'type:int',
      ]);
    });

    test('a triple-quoted string spans lines', () {
      final lines = CodeHighlighter.lines(samples[py]!, py);
      expect(lines[2].last.kind, K.string);
      expect(lines[3].single.kind, K.string);
      expect(lines[3].single.text, '    Every one."""');
      expect(lines[4].map((t) => t.kind), contains(K.number));
    });

    test('numbers, f-strings and literals', () {
      expect(colored('s += n * 1.5e2', py), ['number:1.5e2']);
      expect(colored('print(f"T: {s}", \'ok\')', py), [
        'function:print',
        'string:"T: {s}"',
        'string:\'ok\'',
      ]);
      expect(colored('return None', py), ['keyword:return', 'number:None']);
    });

    test('a name with digits is not a number', () {
      expect(colored('x1 = y2', py), isEmpty);
    });
  });

  group('JavaScript', () {
    const js = CodeLanguage.javascript;
    test('a template string spans lines', () {
      final lines = CodeHighlighter.lines(samples[js]!, js);
      expect(colored(samples[js]!, js, line: 1), [
        'keyword:const',
        'string:`Ana',
      ]);
      expect(lines[2].first.kind, K.string);
      expect(lines[2].first.text, 'and Ben`');
    });

    test('block comment, hex number, literal', () {
      expect(colored('/* say hi */ x', js), ['comment:/* say hi */']);
      expect(colored('console.log("Hi", 0x1F);', js), [
        'function:log',
        'string:"Hi"',
        'number:0x1F',
      ]);
      expect(colored('return true;', js), ['keyword:return', 'number:true']);
    });
  });

  group('Java', () {
    const java = CodeLanguage.java;
    test('capitalised names are types; ALL_CAPS stay plain', () {
      expect(colored('Scanner in = new Scanner(System.in);', java), [
        'type:Scanner',
        'keyword:new',
        'type:Scanner',
        'type:System',
      ]);
      expect(colored('int MAX_SIZE = 10;', java), ['type:int', 'number:10']);
    });

    test('a line comment after code', () {
      expect(colored('int x = 10; // ten', java), [
        'type:int',
        'number:10',
        'comment:// ten',
      ]);
    });
  });

  group('C and C++', () {
    test('#include and its file', () {
      expect(colored('#include <stdio.h>', CodeLanguage.c), [
        'keyword:#include',
        'string:<stdio.h>',
      ]);
      expect(colored('  #define N 5', CodeLanguage.c), [
        'keyword:#define',
        'number:5',
      ]);
    });

    test('a # inside a line is not a directive', () {
      expect(colored('x = y # z', CodeLanguage.c), isEmpty);
    });

    test('a block comment spans lines; escapes stay in the string', () {
      final lines = CodeHighlighter.lines(samples[CodeLanguage.c]!, .c);
      expect(lines[2].last.kind, K.comment);
      expect(lines[3].single.text, '     twice */');
      expect(colored(samples[CodeLanguage.c]!, .c, line: 4), [
        'function:printf',
        'string:"%d\\n"',
        'number:42',
      ]);
    });

    test('C++ keywords, types and literals', () {
      const cpp = CodeLanguage.cpp;
      expect(colored('using namespace std;', cpp), [
        'keyword:using',
        'keyword:namespace',
      ]);
      expect(colored('vector<int> v;', cpp), ['type:vector', 'type:int']);
      expect(colored('return nullptr == NULL;', cpp), [
        'keyword:return',
        'number:nullptr',
        'number:NULL',
      ]);
    });
  });

  test('an unclosed string stops at the end of its line', () {
    final lines = CodeHighlighter.lines(
      'x = "open\ny = 2',
      CodeLanguage.python,
    );
    expect(lines[0].last.text, '"open');
    expect(colored('x = "open\ny = 2', .python, line: 1), ['number:2']);
  });

  test('an unclosed block comment runs to the end', () {
    final lines = CodeHighlighter.lines('/* a\nb', CodeLanguage.java);
    expect(lines[1].single.kind, K.comment);
  });

  group('fromName', () {
    test('labels, enum names and short names', () {
      expect(CodeLanguage.fromName('Python'), CodeLanguage.python);
      expect(CodeLanguage.fromName('py'), CodeLanguage.python);
      expect(CodeLanguage.fromName('JS'), CodeLanguage.javascript);
      expect(CodeLanguage.fromName('c++'), CodeLanguage.cpp);
      expect(CodeLanguage.fromName('cpp'), CodeLanguage.cpp);
      expect(CodeLanguage.fromName(' Java '), CodeLanguage.java);
    });

    test('unknown or missing is plain', () {
      expect(CodeLanguage.fromName('cobol'), CodeLanguage.plain);
      expect(CodeLanguage.fromName(null), CodeLanguage.plain);
    });
  });
}
