import '../../models/create.dart';
import '../../models/quiz.dart';

/// Id of the design's one quiz (122, 123). The route samples use it too.
const sampleQuizId = 'intro-computing';

/// Id of the design's question (124-128): "Which part of the computer ...".
const sampleQuestionId = '$sampleQuizId-q1';

/// 122 "My quizzes" and the Play hub's continue banner (INC-5: the banner
/// shows this quiz, not the design's "Intro to C Programming").
const sampleIntroComputingQuiz = Quiz(
  id: sampleQuizId,
  title: 'Intro to Computing Quiz',
  classCode: 'ITE13',
  questionCount: 20,
  difficulty: Difficulty.mixed,
  // 123 shows these two chips. No Identification question exists yet
  // (GAP-16), so the questions below are multiple choice or true/false only.
  types: {QuestionType.multipleChoice, QuestionType.identification},
  bestPercent: 85,
);

/// Id of the AI-generated "Week 2: Number Systems Quiz" (CS5, QS1, GQ).
const numberSystemsQuizId = 'number-systems';

/// CS5 "Week 2: Number Systems Quiz" (ITE13 · AI-generated · 10 questions):
/// played as a generated quiz (QS1, GQ1–GQ28).
const sampleNumberSystemsQuiz = Quiz(
  id: numberSystemsQuizId,
  title: 'Week 2: Number Systems Quiz',
  classCode: 'ITE13',
  questionCount: 10,
  difficulty: Difficulty.mixed,
  types: {QuestionType.multipleChoice},
  isAiGenerated: true,
);

/// Id of the "Programming Basics Quiz" (D-50): questions with code.
const programmingBasicsQuizId = 'programming-basics';

/// "Programming Basics Quiz" (D-50; sample, no Figma frame): 8 "what does
/// this print?" questions, each with a short snippet in Python,
/// JavaScript, Java, C or C++.
const sampleProgrammingBasicsQuiz = Quiz(
  id: programmingBasicsQuizId,
  title: 'Programming Basics Quiz',
  classCode: 'ITE13',
  questionCount: 8,
  difficulty: Difficulty.easy,
  types: {QuestionType.multipleChoice, QuestionType.trueOrFalse},
);

/// "My quizzes" in CS5's order, then the code quiz (D-50).
const List<Quiz> sampleQuizzes = [
  sampleIntroComputingQuiz,
  sampleNumberSystemsQuiz,
  sampleProgrammingBasicsQuiz,
];

const _tf = ['True', 'False'];

/// Where the questions come from, under the feedback card (v2 QF3/QF4).
const sampleIntroComputingSource = 'Week 1 · Computer Basics';

/// The topic above each question ("INTRO TO COMPUTING", QS2, QS3).
const sampleIntroComputingTopic = 'Intro to Computing';

Question _mc(
  int n,
  String prompt,
  List<String> options,
  int correct,
  String explanation,
) => Question(
  id: '$sampleQuizId-q$n',
  prompt: prompt,
  category: sampleIntroComputingTopic,
  options: options,
  correctIndex: correct,
  explanation: explanation,
  sourceLabel: sampleIntroComputingSource,
);

Question _tfq(int n, String prompt, bool answer, String explanation) =>
    Question(
      id: '$sampleQuizId-q$n',
      prompt: prompt,
      category: sampleIntroComputingTopic,
      type: QuestionType.trueOrFalse,
      options: _tf,
      correctIndex: answer ? 0 : 1,
      explanation: explanation,
      sourceLabel: sampleIntroComputingSource,
    );

/// The 20 questions of [sampleIntroComputingQuiz]. Question 1 is the design's
/// (124-126) and question 2 v2's (QS2, QF3, QF4); the other 18 are written for the fake and are plain
/// introduction-to-computing facts. Questions 1 to 12 double as the "Week 1:
/// Computer Basics" pool for generated quizzes.
final List<Question> sampleIntroComputingQuestions = [
  const Question(
    id: sampleQuestionId,
    prompt:
        'Which part of the computer carries out instructions from programs?',
    category: sampleIntroComputingTopic,
    options: ['Monitor', 'Central Processing Unit', 'Hard drive', 'Keyboard'],
    correctIndex: 1,
    explanation:
        'The CPU executes program instructions and performs calculations and '
        'control operations.',
    sourceLabel: sampleIntroComputingSource,
  ),
  _mc(
    2,
    'Which device is used to enter text into a computer?',
    ['Monitor', 'Printer', 'Keyboard', 'Speaker'],
    2,
    'A keyboard is an input device used to enter letters, numbers, and '
        'symbols. A monitor displays information instead.',
  ),
  _mc(
    3,
    'What does RAM stand for?',
    [
      'Random Access Memory',
      'Read Always Memory',
      'Rapid Application Module',
      'Remote Access Machine',
    ],
    0,
    'RAM is Random Access Memory, the computer’s short-term working memory.',
  ),
  _tfq(
    4,
    'RAM keeps its contents when the computer is turned off.',
    false,
    'RAM is volatile, so its contents are lost when the power is off.',
  ),
  _mc(
    5,
    'Which of these is system software?',
    ['Word processor', 'Operating system', 'Web browser', 'Spreadsheet'],
    1,
    'An operating system manages the computer and runs other programs.',
  ),
  _mc(
    6,
    'How many bits are in one byte?',
    ['4', '8', '16', '32'],
    1,
    'One byte is made of 8 bits.',
  ),
  _tfq(
    7,
    'Binary numbers use only the digits 0 and 1.',
    true,
    'Binary is a base-2 system, so each digit is either 0 or 1.',
  ),
  _mc(
    8,
    'Which of these is an output device?',
    ['Mouse', 'Scanner', 'Printer', 'Microphone'],
    2,
    'A printer produces output on paper; the others bring data in.',
  ),
  _mc(
    9,
    'Which component is used for long-term storage of files?',
    ['RAM', 'Hard drive', 'CPU', 'Monitor'],
    1,
    'A hard drive keeps files even when the computer is switched off.',
  ),
  _mc(
    10,
    'What does URL stand for?',
    [
      'Uniform Resource Locator',
      'Universal Reading Link',
      'United Resource List',
      'Uniform Retrieval Language',
    ],
    0,
    'A URL is a Uniform Resource Locator, the address of a web page.',
  ),
  _tfq(
    11,
    'The Internet and the World Wide Web are exactly the same thing.',
    false,
    'The Web is a service that runs on top of the Internet, which is the '
        'global network itself.',
  ),
  _mc(
    12,
    'Which of these is a web browser?',
    ['Google Chrome', 'Windows', 'Microsoft Excel', 'Linux'],
    0,
    'Google Chrome is a browser; Windows and Linux are operating systems.',
  ),
  _mc(
    13,
    'Which unit of storage is the largest?',
    ['Byte', 'Kilobyte', 'Megabyte', 'Gigabyte'],
    3,
    'A gigabyte is about a thousand megabytes.',
  ),
  _tfq(
    14,
    'Software means the physical parts of a computer.',
    false,
    'The physical parts are hardware; software is the programs that run on it.',
  ),
  _mc(
    15,
    'What is the main circuit board of a computer called?',
    ['Motherboard', 'Power supply', 'Keyboard', 'Heat sink'],
    0,
    'The motherboard connects the CPU, memory and other components.',
  ),
  _mc(
    16,
    'What does an operating system do?',
    [
      'Manages the computer’s hardware and software resources',
      'Only stores photos',
      'Only protects against viruses',
      'Only displays web pages',
    ],
    0,
    'It coordinates hardware, runs programs and gives users an interface.',
  ),
  _tfq(
    17,
    'A file named photo.jpg is most likely an image.',
    true,
    'The .jpg extension marks a JPEG image file.',
  ),
  _mc(
    18,
    'What is the binary number 101 in decimal?',
    ['3', '4', '5', '6'],
    2,
    '101 in binary is 1×4 + 0×2 + 1×1 = 5.',
  ),
  _mc(
    19,
    'Which of these is an application program?',
    ['Microsoft Excel', 'Operating system', 'Device driver', 'Firmware'],
    0,
    'Excel is an application that helps users do a task; the others are '
        'system-level software.',
  ),
  _mc(
    20,
    'Which unit is used to measure CPU clock speed?',
    ['Gigahertz', 'Megapixel', 'Decibel', 'Lumen'],
    0,
    'Clock speed is measured in hertz, commonly gigahertz (GHz).',
  ),
];

/// Where the Number Systems questions come from, and their topic ("WEEK 2 ·
/// NUMBER SYSTEMS" above each question, QS1, GQ).
const sampleNumberSystemsSource = 'Week 2 · Number Systems';

Question _ns(
  int n,
  String prompt,
  List<String> options,
  int correct,
  String explanation,
) => Question(
  id: '$numberSystemsQuizId-q$n',
  prompt: prompt,
  category: sampleNumberSystemsSource,
  options: options,
  correctIndex: correct,
  explanation: explanation,
  sourceLabel: sampleNumberSystemsSource,
);

/// The 10 questions of [sampleNumberSystemsQuiz], as in QS1 and GQ1–GQ27.
/// The explanations are the design's, after its "Correct answer: …", which
/// the feedback card adds.
final List<Question> sampleNumberSystemsQuestions = [
  _ns(
    1,
    'What is the decimal value of the binary number 1010?',
    ['8', '10', '12', '16'],
    1,
    'From left to right, the digits in 1010 have place values of 8, 4, 2, '
        'and 1. The 1s are in the 8 and 2 places, so 8 + 2 = 10.',
  ),
  _ns(
    2,
    'What is the binary form of decimal 6?',
    ['100', '101', '110', '111'],
    2,
    'In binary, 110 represents 4 + 2 + 0, which equals 6.',
  ),
  _ns(
    3,
    'What is the base of the decimal number system?',
    ['2', '8', '10', '16'],
    2,
    'Decimal uses ten digits, 0 through 9, so its base is 10.',
  ),
  _ns(
    4,
    'Which of these digits can appear in a binary number?',
    ['2', '1', '3', '9'],
    1,
    'Binary uses only two digits: 0 and 1.',
  ),
  _ns(
    5,
    'What is binary 1000 in decimal?',
    ['4', '6', '8', '10'],
    2,
    'The leftmost 1 in 1000 occupies the eights place. The remaining places '
        'are all zero.',
  ),
  _ns(
    6,
    'How many distinct digits does hexadecimal use?',
    ['8', '10', '12', '16'],
    3,
    'Hexadecimal uses 0–9 and A–F, for sixteen distinct digits.',
  ),
  _ns(
    7,
    'What is hexadecimal A in decimal?',
    ['9', '10', '11', '16'],
    1,
    'After 9, hexadecimal uses A to represent decimal 10.',
  ),
  _ns(
    8,
    'What is the binary form of decimal 3?',
    ['01', '10', '11', '100'],
    2,
    'Binary 11 adds the twos place and the ones place, giving 3.',
  ),
  _ns(
    9,
    'Which number system uses digits 0 through 7?',
    ['Binary', 'Decimal', 'Hexadecimal', 'Octal'],
    3,
    'Octal is base 8, so its digits run from 0 through 7.',
  ),
  _ns(
    10,
    'What is binary 1111 in decimal?',
    ['12', '14', '15', '16'],
    2,
    'Add the four place values: 8 + 4 + 2 + 1 = 15.',
  ),
];

/// RQ5's fill-in-the-blank question: typed, its one option is the answer.
/// The design has no explanation for it; this one is written for the fake.
/// Not in [sampleNumberSystemsQuiz] (10 multiple choice); a quiz generated
/// from Week 2 with more than 10 questions reaches it.
const sampleNumberSystemsBlank = Question(
  id: '$numberSystemsQuizId-blank-1',
  prompt: 'Binary uses the digits 0 and ____.',
  category: sampleNumberSystemsSource,
  type: QuestionType.fillInTheBlanks,
  options: ['1'],
  correctIndex: 0,
  explanation: 'Binary is base 2, so its only digits are 0 and 1.',
  sourceLabel: sampleNumberSystemsSource,
);

/// The question "Quiz me" asks on a sentence of a reviewer (RQ1), by
/// material id: week 1 asks the design's ("Which device is used to enter
/// text into a computer?", question 2 of the sample quiz), week 2 the first
/// Number Systems question. The other reviewers have none yet.
final Map<String, Question> sampleReaderQuizQuestions = {
  'week-1': sampleIntroComputingQuestions[1],
  'week-2': sampleNumberSystemsQuestions.first,
};

const normalizationQuizId = 'ite13-quiz-4';

/// The class quiz of the assigned quiz demo (AQ1–AQ4, CF5): "Quiz 4:
/// Normalization", assigned to ITE13. It is a class's quiz, not one of the
/// user's, so it is served by id but never listed.
const sampleNormalizationQuiz = Quiz(
  id: normalizationQuizId,
  title: 'Quiz 4: Normalization',
  classCode: 'ITE13',
  questionCount: 2,
  difficulty: Difficulty.mixed,
);

/// The line above each of its questions ("ITE13 · NORMALIZATION · DEMO ONLY"
/// in capitals, AQ1).
const sampleNormalizationTopic = 'ITE13 · Normalization · Demo only';

/// The two sample questions of [sampleNormalizationQuiz] (AQ1, AQ2). The
/// design shows no answers (an assigned quiz hides them until the due date);
/// the right options and explanations are written for the fake.
const List<Question> sampleNormalizationQuestions = [
  Question(
    id: '$normalizationQuizId-q1',
    prompt: 'What is the main purpose of database normalization?',
    category: sampleNormalizationTopic,
    options: [
      'Reduce repeated data',
      'Increase the number of rows',
      'Store all data in one field',
      'Remove all primary keys',
    ],
    correctIndex: 0,
    explanation:
        'Normalization organizes tables so each fact is stored once, which '
        'cuts repeated data and update mistakes.',
    sourceLabel: 'ITE13 · Normalization',
  ),
  Question(
    id: '$normalizationQuizId-q2',
    prompt: 'Which change helps a table meet first normal form (1NF)?',
    category: sampleNormalizationTopic,
    options: [
      'Use a list of values in each cell',
      'Store one value in each cell',
      'Remove the column headings',
      'Repeat groups of columns',
    ],
    correctIndex: 1,
    explanation:
        'First normal form needs atomic values: one value in each cell and '
        'no repeating groups.',
    sourceLabel: 'ITE13 · Normalization',
  ),
];

/// Id of Ara Dela Cruz's "Networking Basics Quiz" (D-43).
const networkingBasicsQuizId = 'networking-basics';

/// A friend's quiz, shared by link (D-43): served by id, never listed in
/// the student's quizzes.
const sampleNetworkingBasicsQuiz = Quiz(
  id: networkingBasicsQuizId,
  title: 'Networking Basics Quiz',
  classCode: 'ITE13',
  questionCount: 5,
  difficulty: Difficulty.easy,
  types: {QuestionType.multipleChoice},
);

const _networkingSource = 'Networking Basics';

Question _nb(
  int n,
  String prompt,
  List<String> options,
  int correct,
  String explanation,
) => Question(
  id: '$networkingBasicsQuizId-q$n',
  prompt: prompt,
  category: _networkingSource,
  options: options,
  correctIndex: correct,
  explanation: explanation,
  sourceLabel: _networkingSource,
);

/// The 5 questions of [sampleNetworkingBasicsQuiz].
final List<Question> sampleNetworkingBasicsQuestions = [
  _nb(
    1,
    'Which device connects different networks and forwards packets '
        'between them?',
    ['Switch', 'Router', 'Hub', 'Modem'],
    1,
    'A router reads each packet’s IP address and sends it on towards '
        'the right network.',
  ),
  _nb(
    2,
    'What does DNS turn a domain name into?',
    ['A MAC address', 'A port number', 'An IP address', 'A password'],
    2,
    'DNS looks up the IP address behind a name such as classmeet.app.',
  ),
  _nb(
    3,
    'Which network covers a single building or campus?',
    ['LAN', 'WAN', 'MAN', 'PAN'],
    0,
    'A local area network (LAN) links devices close together, such as '
        'one school.',
  ),
  _nb(
    4,
    'Which protocol gives devices an IP address automatically?',
    ['HTTP', 'FTP', 'DHCP', 'SMTP'],
    2,
    'DHCP hands out IP addresses to devices as they join the network.',
  ),
  _nb(
    5,
    'Which port does HTTPS use by default?',
    ['21', '80', '443', '8080'],
    2,
    'HTTPS uses port 443; plain HTTP uses port 80.',
  ),
];

const _programmingSource = 'Programming Basics';

/// What most code questions ask.
const _prints = 'What does this code print?';

Question _pb(
  int n,
  String language,
  String code,
  List<String> options,
  int correct,
  String explanation, {
  String prompt = _prints,
  QuestionType type = QuestionType.multipleChoice,
}) => Question(
  id: '$programmingBasicsQuizId-q$n',
  prompt: prompt,
  category: _programmingSource,
  type: type,
  options: options,
  correctIndex: correct,
  explanation: explanation,
  sourceLabel: _programmingSource,
  code: code,
  codeLanguage: language,
);

/// The 8 questions of [sampleProgrammingBasicsQuiz] (D-50), each with code.
final List<Question> sampleProgrammingBasicsQuestions = [
  _pb(
    1,
    'python',
    'x = 3\n'
        'y = x * 2\n'
        'print(x + y)',
    ['6', '9', '12', '32'],
    1,
    'y is 3 × 2 = 6, so x + y is 3 + 6 = 9.',
  ),
  _pb(
    2,
    'javascript',
    'let s = "Hi";\n'
        's += "!";\n'
        'console.log(s.length);',
    ['2', '3', '4', 'Hi!'],
    1,
    's becomes "Hi!", which has 3 characters.',
  ),
  _pb(
    3,
    'java',
    'int total = 0;\n'
        'for (int i = 1; i <= 3; i++) {\n'
        '  total += i;\n'
        '}\n'
        'System.out.println(total);',
    ['3', '5', '6', '10'],
    2,
    'The loop adds 1, 2 and 3: 1 + 2 + 3 = 6.',
  ),
  _pb(
    4,
    'c',
    'int a = 7, b = 2;\n'
        'printf("%d", a / b);',
    ['2', '3', '3.5', '4'],
    1,
    'Dividing two ints in C drops the remainder: 7 / 2 is 3.',
  ),
  _pb(
    5,
    'python',
    'nums = [4, 8, 15]\n'
        'print(nums[1])',
    ['4', '8', '15', 'An error'],
    1,
    'Lists count from 0, so nums[1] is the second item, 8.',
  ),
  _pb(
    6,
    'cpp',
    'int x = 5;\n'
        'x++;\n'
        'cout << x * 2 << endl;',
    ['10', '11', '12', '6'],
    2,
    'x++ makes x 6, and 6 × 2 is 12.',
  ),
  _pb(
    7,
    'python',
    'print(10 // 3 == 3)',
    _tf,
    0,
    '// divides and drops the remainder: 10 // 3 is 3, so it prints True.',
    prompt: 'True or false: this code prints True.',
    type: QuestionType.trueOrFalse,
  ),
  _pb(
    8,
    'javascript',
    'const items = ["a", "b", "c"];\n'
        'console.log(items.indexOf("c"));',
    ['1', '2', '3', '-1'],
    1,
    'indexOf counts from 0: "a" is 0, "b" is 1 and "c" is 2.',
  ),
];
