import '../../models/note_lists.dart';
import '../../models/reader.dart';
import 'classroom_samples.dart';

const _week1Highlighted = 'A computer follows the input–process–output cycle.';

const _w1 = 'week-1';

/// Frame 87: week-1 has two sections; other reviewers one short section each.
/// Design sentences are verbatim; the truncated ones (…) are completed.
const sampleSections = <String, List<ReaderSection>>{
  ite13ReviewerId: [
    ReaderSection(
      id: '$ite13ReviewerId-1',
      materialId: ite13ReviewerId,
      number: '1',
      title: 'First normal form (1NF)',
      paragraphs: [
        'A table is in first normal form when every column holds one '
            'atomic value and every row can be told apart by its key.',
        'Repeating groups break 1NF. Columns such as phone1, phone2 and '
            'phone3 move to their own table, one row per phone number.',
      ],
    ),
    ReaderSection(
      id: '$ite13ReviewerId-2',
      materialId: ite13ReviewerId,
      number: '2',
      title: 'Second normal form (2NF)',
      paragraphs: [
        'A table in 1NF is in second normal form when every non-key column '
            'depends on the whole primary key, not on part of it.',
        'In Enrollment(student_id, course_id, course_title), the course '
            'title depends on course_id alone, so it moves to a Course '
            'table.',
      ],
    ),
    ReaderSection(
      id: '$ite13ReviewerId-3',
      materialId: ite13ReviewerId,
      number: '3',
      title: 'Third normal form (3NF)',
      paragraphs: [
        'A table in 2NF is in third normal form when no non-key column '
            'depends on another non-key column.',
        'If Student keeps zip_code and city, and the city follows from the '
            'zip code, the city moves to a table keyed by zip code. Every '
            'non-key column depends on the key, the whole key, and nothing '
            'but the key.',
      ],
    ),
  ],
  _w1: [
    ReaderSection(
      id: 'week-1-1-1',
      materialId: _w1,
      number: '1.1',
      title: 'What is a computer?',
      paragraphs: [
        'A computer is an electronic device that accepts data as input, '
            'processes that data using instructions, and produces useful '
            'output.',
        _week1Highlighted,
        'For example, typing on a keyboard provides input. The computer '
            'processes it and displays the result on the screen as output.',
      ],
    ),
    ReaderSection(
      id: 'week-1-1-2',
      materialId: _w1,
      number: '1.2',
      title: 'Parts of a computer',
      paragraphs: [
        'The core components of a modern desktop computer work seamlessly '
            'together, with the CPU processing instructions, memory holding '
            'data temporarily, and storage keeping files for the long term.',
        'Input devices such as the keyboard and mouse send data in, while '
            'output devices such as the monitor and speakers present the '
            'results.',
        'The motherboard connects all of these parts, and the power supply '
            'delivers electricity to them.',
      ],
    ),
  ],
  'week-2': [
    ReaderSection(
      id: 'week-2-2-1',
      materialId: 'week-2',
      number: '2.1',
      title: 'Binary, decimal and hexadecimal',
      paragraphs: [
        'Computers store everything as binary numbers, using only the '
            'digits 0 and 1.',
        'Decimal uses ten digits (0 to 9), while hexadecimal uses sixteen '
            'symbols (0 to 9 and A to F) and is a shorter way to write '
            'binary.',
      ],
    ),
  ],
  'week-3': [
    ReaderSection(
      id: 'week-3-3-1',
      materialId: 'week-3',
      number: '3.1',
      title: 'Computer hardware',
      paragraphs: [
        'Hardware is the physical part of a computer that you can touch, '
            'such as the CPU, memory, storage drives and peripherals.',
        'RAM is fast and temporary, while a hard drive or SSD keeps your '
            'files even when the power is off.',
      ],
    ),
  ],
  'week-4': [
    ReaderSection(
      id: 'week-4-4-1',
      materialId: 'week-4',
      number: '4.1',
      title: 'Computer software',
      paragraphs: [
        'Software is the set of programs and instructions that tell the '
            'hardware what to do.',
        'System software, such as an operating system, manages the '
            'computer, while application software helps users do tasks '
            'like writing or browsing.',
      ],
    ),
  ],
  'data-structure-reviewer': [
    ReaderSection(
      id: 'data-structure-reviewer-1',
      materialId: 'data-structure-reviewer',
      number: '1.1',
      title: 'Arrays and linked lists',
      paragraphs: [
        'An array stores items in consecutive memory, so any item can be '
            'reached by its index.',
        'A linked list stores each item with a link to the next one, which '
            'makes inserting and removing items easy.',
      ],
      // sample (D-50): code blocks.
      codes: [
        ReaderCode(
          language: 'c',
          after: 1,
          code:
              'int scores[5] = {90, 85, 77, 92, 88};\n'
              '\n'
              '// Index 0 is the first item\n'
              'printf("%d\\n", scores[3]);  /* 92 */',
        ),
      ],
    ),
  ],
  'data-structures-reviewer': [
    ReaderSection(
      id: 'data-structures-reviewer-1',
      materialId: 'data-structures-reviewer',
      number: '1.1',
      title: 'Stacks and queues',
      paragraphs: [
        'A stack is last in, first out: the newest item is removed first.',
        'A queue is first in, first out: the oldest item is removed first.',
      ],
      // sample (D-50): code blocks.
      codes: [
        ReaderCode(
          language: 'python',
          after: 1,
          code:
              'stack = []\n'
              'stack.append("a")\n'
              'stack.append("b")\n'
              'print(stack.pop())  # b: the newest item',
        ),
        ReaderCode(
          language: 'javascript',
          after: 2,
          code:
              'const queue = ["a", "b"];\n'
              'queue.push("c");\n'
              'console.log(queue.shift()); // "a": the oldest item',
        ),
      ],
    ),
  ],
  // Shared by other students (D-35): Ara Matias and Joshua Bete.
  'data-structures-algorithms': [
    ReaderSection(
      id: 'data-structures-algorithms-1',
      materialId: 'data-structures-algorithms',
      number: '1.1',
      title: 'What an algorithm is',
      paragraphs: [
        'An algorithm is a finite list of steps that solves a problem, such '
            'as sorting a list or finding an item in it.',
        'Its efficiency is described with Big-O notation: a linear search '
            'is O(n), while a binary search on a sorted list is O(log n).',
      ],
      // sample (D-50): code blocks.
      codes: [
        ReaderCode(
          language: 'python',
          after: 2,
          code:
              'def binary_search(items, target):\n'
              '    low, high = 0, len(items) - 1\n'
              '    while low <= high:\n'
              '        mid = (low + high) // 2\n'
              '        if items[mid] == target:\n'
              '            return mid\n'
              '        if items[mid] < target:\n'
              '            low = mid + 1\n'
              '        else:\n'
              '            high = mid - 1\n'
              '    return -1',
        ),
      ],
    ),
    ReaderSection(
      id: 'data-structures-algorithms-2',
      materialId: 'data-structures-algorithms',
      number: '1.2',
      title: 'Trees and graphs',
      paragraphs: [
        'A tree is a hierarchy of nodes with one root; each node has at '
            'most one parent.',
        'A graph is a set of nodes joined by edges, with no root and '
            'possibly cycles, like a map of roads between towns.',
      ],
    ),
  ],
  'visual-computing-fundamentals': [
    ReaderSection(
      id: 'visual-computing-fundamentals-1',
      materialId: 'visual-computing-fundamentals',
      number: '1.1',
      title: 'Pixels and resolution',
      paragraphs: [
        'A digital image is a grid of pixels; each pixel holds one colour.',
        'Resolution is the number of pixels across and down: more pixels '
            'show more detail but take more memory.',
      ],
    ),
    ReaderSection(
      id: 'visual-computing-fundamentals-2',
      materialId: 'visual-computing-fundamentals',
      number: '1.2',
      title: 'Colour models',
      paragraphs: [
        'Screens mix red, green and blue light (RGB); printers mix cyan, '
            'magenta, yellow and black ink (CMYK).',
      ],
    ),
  ],
  // Shared by the student's friends (D-43): Ara Dela Cruz and Joshua Reyes.
  'binary-hex-cheat-sheet': [
    ReaderSection(
      id: 'binary-hex-cheat-sheet-1',
      materialId: 'binary-hex-cheat-sheet',
      number: '1',
      title: 'Binary to decimal',
      paragraphs: [
        'Write the place values under the bits from the right: 1, 2, 4, 8, '
            '16. Add the values under each 1.',
        'Example: 1101 is 8 + 4 + 1, which is 13.',
      ],
    ),
    ReaderSection(
      id: 'binary-hex-cheat-sheet-2',
      materialId: 'binary-hex-cheat-sheet',
      number: '2',
      title: 'Binary to hexadecimal',
      paragraphs: [
        'Group the bits in fours from the right; each group is one hex '
            'digit from 0 to F.',
        'Example: 1010 1111 is AF, because 1010 is 10 (A) and 1111 is 15 '
            '(F).',
      ],
    ),
  ],
  'sql-joins-notes': [
    ReaderSection(
      id: 'sql-joins-notes-1',
      materialId: 'sql-joins-notes',
      number: '1',
      title: 'Inner join',
      paragraphs: [
        'An inner join keeps only the rows that match in both tables.',
        'Students joined to Enrollments on student_id lists only students '
            'who are enrolled in something.',
      ],
    ),
    ReaderSection(
      id: 'sql-joins-notes-2',
      materialId: 'sql-joins-notes',
      number: '2',
      title: 'Left join',
      paragraphs: [
        'A left join keeps every row of the left table; where the right '
            'table has no match, its columns are NULL.',
        'Use it to find students with no enrollment: left join, then keep '
            'the rows where enrollment_id IS NULL.',
      ],
    ),
  ],
};

/// CS10: the week-1 reviewer's summary.
const sampleWeek1Summary = ReaderSummary(
  materialId: _w1,
  intro: 'Review the essentials from the Week 1 reviewer.',
  points: [
    ReaderPoint(
      title: 'Input → Process → Output',
      detail: 'A computer receives data, processes it, and presents a result.',
    ),
    ReaderPoint(
      title: 'The CPU',
      detail:
          'The processor executes the instructions that tell a computer what '
          'to do.',
    ),
    ReaderPoint(
      title: 'Memory and storage',
      detail:
          'RAM is temporary working memory. Storage retains data when power '
          'is off.',
    ),
  ],
);

/// CS11: the week-1 reviewer's worked example.
const sampleWeek1Example = WorkedExample(
  materialId: _w1,
  title: 'From keystroke to screen',
  intro:
      'Typing a letter shows how input, processing, and output work together.',
  steps: [
    ReaderPoint(title: 'Input', detail: 'You press a key on the keyboard.'),
    ReaderPoint(
      title: 'Processing',
      detail: 'The computer interprets the keystroke.',
    ),
    ReaderPoint(title: 'Output', detail: 'The display shows the letter.'),
  ],
);

/// Summary intro of a reviewer without its own (provisional, GAP-53).
const genericSummaryIntro = 'Review the essentials from this reviewer.';

/// Name used in the AI "Based on your … Reviewer" label.
const sampleMaterialLabels = <String, String>{
  ite13ReviewerId: 'Reviewer: 1NF to 3NF',
  _w1: 'Week 1: Computer Basics',
  'week-2': 'Week 2: Number Systems',
  'week-3': 'Week 3: Hardware',
  'week-4': 'Week 4: Software',
  'data-structure-reviewer': 'Data Structure',
  'data-structures-reviewer': 'Data Structures',
  'data-structures-algorithms': 'Data Structures and Algorithms',
  'visual-computing-fundamentals': 'Visual Computing Fundamentals',
  'binary-hex-cheat-sheet': 'Binary and Hex Cheat Sheet',
  'sql-joins-notes': 'SQL Joins Notes',
};

/// The text a [Highlight]'s `start`/`end` index into: the section's
/// paragraphs joined by a blank line.
String sectionText(ReaderSection section) => section.text;

/// The existing highlight on frame 87.
final sampleHighlights = <Highlight>[
  Highlight(
    id: 'highlight-1',
    materialId: _w1,
    sectionId: 'week-1-1-1',
    start: sectionText(sampleSections[_w1]![0]).indexOf(_week1Highlighted),
    end:
        sectionText(sampleSections[_w1]![0]).indexOf(_week1Highlighted) +
        _week1Highlighted.length,
    text: _week1Highlighted,
  ),
];

/// Frame 88: Computer → Input, Process, Output, Storage. The topic,
/// description and captions are for the mind map view (CS9). // sample
const sampleMindMap = MindMap(
  materialId: _w1,
  root: MindMapNode(
    id: 'computer',
    label: 'Computer',
    children: [
      MindMapNode(
        id: 'input',
        label: 'Input',
        caption: 'Data and instructions come in',
      ),
      MindMapNode(
        id: 'process',
        label: 'Process',
        caption: 'The CPU works on the data',
      ),
      MindMapNode(
        id: 'output',
        label: 'Output',
        caption: 'Results are shown or sent',
      ),
      MindMapNode(
        id: 'storage',
        label: 'Storage',
        caption: 'Data is kept for later',
      ),
    ],
  ),
  summary: 'Input → Process → Output',
  caption: 'This diagram summarizes the core concepts from your reviewer.',
  topic: 'COMPUTER BASICS',
  description: 'A computer takes in data, works on it, and gives back results.',
);

/// The "Computer Basics Mind Map" material (CS8's second row): the week-1
/// map as a material of its own.
final sampleComputerBasicsMindMap = sampleMindMap.copyWith(
  materialId: 'week-1-mind-map',
);

/// CS9: "OSI Model" in seven layers, from Application (07) down to Physical
/// (01), as the design lists them.
const sampleOsiMindMap = MindMap(
  materialId: 'osi-model-mind-map',
  root: MindMapNode(
    id: 'osi',
    label: 'OSI Model',
    children: [
      MindMapNode(
        id: 'application',
        label: '07 · Application',
        caption: 'Services an app uses',
      ),
      MindMapNode(
        id: 'presentation',
        label: '06 · Presentation',
        caption: 'Data format and encoding',
      ),
      MindMapNode(
        id: 'session',
        label: '05 · Session',
        caption: 'Manages a conversation',
      ),
      MindMapNode(
        id: 'transport',
        label: '04 · Transport',
        caption: 'App-to-app delivery',
      ),
      MindMapNode(
        id: 'network',
        label: '03 · Network',
        caption: 'Routing between networks',
      ),
      MindMapNode(
        id: 'data-link',
        label: '02 · Data link',
        caption: 'Local delivery',
      ),
      MindMapNode(
        id: 'physical',
        label: '01 · Physical',
        caption: 'Signals and bits',
      ),
    ],
  ),
  summary: 'Application → … → Physical',
  caption: 'Seven layers, from the app down to the cable.',
  topic: 'NETWORKING',
  description: 'Seven layers explain how information moves through a network.',
);

/// Frame 89: the week-1 reviewer is 06:24 long.
const week1AudioLength = Duration(minutes: 6, seconds: 24);

/// Splits the sections into sentences timed in proportion to their length;
/// the last one ends at [total].
/// Where a transcript splits a paragraph: after a sentence's end (not
/// after a list number like "1." at a line's start) and at line breaks.
final _sentenceBreak = RegExp(
  r'(?<=[.!?])(?<!^\d{1,3}\.)\s+|\n+',
  multiLine: true,
);

Transcript buildTranscript(
  String materialId,
  List<ReaderSection> sections, {
  Duration? total,
}) {
  final sentences = <String>[
    for (final section in sections)
      for (final paragraph in section.paragraphs)
        // A written list (D-42) is read a line at a time, bullets left out.
        for (final sentence in NoteLists.spoken(
          paragraph,
        ).split(_sentenceBreak))
          if (sentence.trim().isNotEmpty) sentence.trim(),
  ];
  final length = total ?? Duration(seconds: sentences.length * 12);
  final chars = sentences.fold<int>(0, (sum, s) => sum + s.length);
  var cursor = Duration.zero;
  var used = 0;
  final timed = <TranscriptSentence>[];
  for (var i = 0; i < sentences.length; i++) {
    used += sentences[i].length;
    final end = i == sentences.length - 1
        ? length
        : Duration(milliseconds: length.inMilliseconds * used ~/ chars);
    timed.add(TranscriptSentence(text: sentences[i], start: cursor, end: end));
    cursor = end;
  }
  return Transcript(materialId: materialId, total: length, sentences: timed);
}

/// CP7's visual summary of the week-1 reviewer.
const sampleWeek1VisualSummary = VisualSummary(
  materialId: 'week-1',
  title: 'Input → Process → Output',
  intro: 'Your visual summary groups the lesson into three connected ideas.',
  ideas: [
    ReaderPoint(title: 'Input', detail: 'Keyboard and mouse'),
    ReaderPoint(title: 'Processing', detail: 'CPU and memory'),
    ReaderPoint(title: 'Output', detail: 'Display and speakers'),
  ],
);

/// The intro of another reviewer's visual summary, with [count] ideas.
/// Provisional (GAP-56).
String visualSummaryIntro(int count) =>
    'Your visual summary groups the lesson into $count connected '
    '${count == 1 ? 'idea' : 'ideas'}.';
