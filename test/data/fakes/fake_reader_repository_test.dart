import 'package:classmeet/data/fakes/fake_config.dart';
import 'package:classmeet/data/fakes/fake_reader_repository.dart';
import 'package:classmeet/data/fakes/samples/classroom_samples.dart';
import 'package:classmeet/data/fakes/samples/reader_samples.dart';
import 'package:classmeet/data/models/reader.dart';
import 'package:classmeet/data/repositories/repository_exception.dart';
import 'package:flutter_test/flutter_test.dart';

const _empty = FakeConfig(scenario: FakeScenario.empty, latency: Duration.zero);
const _error = FakeConfig(scenario: FakeScenario.error, latency: Duration.zero);

void main() {
  late FakeReaderRepository repo;
  setUp(() => repo = FakeReaderRepository(FakeConfig.instant));

  group('sample', () {
    test('the ITE13 class reviewer reads 1NF, 2NF, 3NF', () async {
      final sections = await repo.fetchSections(ite13ReviewerId);
      expect(sections.map((s) => '${s.number} ${s.title}'), [
        '1 First normal form (1NF)',
        '2 Second normal form (2NF)',
        '3 Third normal form (3NF)',
      ]);
      expect(sections.every((s) => s.materialId == ite13ReviewerId), isTrue);
      // The other reader views derive from the sections.
      expect(
        (await repo.fetchMindMap(ite13ReviewerId)).root.children,
        hasLength(3),
      );
      expect(await repo.fetchTranscript(ite13ReviewerId), isNotNull);
    });

    test('week-1 has the two sections of frame 87', () async {
      final sections = await repo.fetchSections('week-1');
      expect(sections.map((s) => '${s.number} ${s.title}'), [
        '1.1 What is a computer?',
        '1.2 Parts of a computer',
      ]);
      expect(
        sections[0].paragraphs,
        contains('A computer follows the input–process–output cycle.'),
      );
      expect(
        sections[0].paragraphs.last,
        startsWith('For example, typing on a keyboard provides input.'),
      );
      expect(
        sections[0].paragraphs.first,
        startsWith(
          'A computer is an electronic device that accepts data as input, '
          'processes that da',
        ),
      );
      expect(
        sections[1].paragraphs.first,
        startsWith(
          'The core components of a modern desktop computer work seamlessly '
          'together, with ',
        ),
      );
      for (final s in sections) {
        expect(s.paragraphs.length, inInclusiveRange(2, 3));
      }
    });

    test('other materials have one short section', () async {
      expect(await repo.fetchSections('week-3'), hasLength(1));
    });

    test('the sample highlight points at the sentence', () async {
      final highlights = await repo.fetchHighlights('week-1');
      expect(highlights, hasLength(1));
      final h = highlights.single;
      final section = (await repo.fetchSections(
        'week-1',
      )).firstWhere((s) => s.id == h.sectionId);
      final text = section.paragraphs.join('\n\n');
      expect(text.substring(h.start, h.end), h.text);
      expect(h.text, 'A computer follows the input–process–output cycle.');
      expect(await repo.fetchHighlights('week-2'), isEmpty);
    });

    test('mind map is Computer with four branches and the caption', () async {
      final map = await repo.fetchMindMap('week-1');
      expect(map.root.label, 'Computer');
      expect(map.root.children.map((n) => n.label), [
        'Input',
        'Process',
        'Output',
        'Storage',
      ]);
      expect(map.summary, 'Input → Process → Output');
      expect(
        map.caption,
        'This diagram summarizes the core concepts from your reviewer.',
      );
    });

    test('CS9: the OSI Model map lists seven layers, 07 down to 01', () async {
      final map = await repo.fetchMindMap('osi-model-mind-map');
      expect(map.topic, 'NETWORKING');
      expect(map.root.label, 'OSI Model');
      expect(
        map.description,
        'Seven layers explain how information moves through a network.',
      );
      expect(map.root.children.map((n) => '${n.label} / ${n.caption}'), [
        '07 · Application / Services an app uses',
        '06 · Presentation / Data format and encoding',
        '05 · Session / Manages a conversation',
        '04 · Transport / App-to-app delivery',
        '03 · Network / Routing between networks',
        '02 · Data link / Local delivery',
        '01 · Physical / Signals and bits',
      ]);
    });

    test('the Computer Basics mind map is the week-1 map', () async {
      final map = await repo.fetchMindMap('week-1-mind-map');
      expect(map.materialId, 'week-1-mind-map');
      expect(map.root.label, 'Computer');
      expect(map.topic, 'COMPUTER BASICS');
      expect(
        map.root.children.every((n) => n.caption?.isNotEmpty ?? false),
        isTrue,
      );
    });

    test('CS10: the week-1 summary has the three points', () async {
      final summary = await repo.fetchSummary('week-1');
      expect(summary.intro, 'Review the essentials from the Week 1 reviewer.');
      expect(summary.points.map((p) => p.title), [
        'Input → Process → Output',
        'The CPU',
        'Memory and storage',
      ]);
      expect(
        summary.points.last.detail,
        'RAM is temporary working memory. Storage retains data when power is '
        'off.',
      );
    });

    test('other summaries list their sections and first sentences', () async {
      final summary = await repo.fetchSummary('data-structures-reviewer');
      expect(summary.intro, 'Review the essentials from this reviewer.');
      expect(summary.points.single.title, 'Stacks and queues');
      expect(
        summary.points.single.detail,
        'A stack is last in, first out: the newest item is removed first.',
      );
    });

    test('CS11: week 1 has the keystroke example; others none', () async {
      final example = await repo.fetchWorkedExample('week-1');
      expect(example!.title, 'From keystroke to screen');
      expect(
        example.intro,
        'Typing a letter shows how input, processing, and output work '
        'together.',
      );
      expect(example.steps.map((s) => '${s.title}: ${s.detail}'), [
        'Input: You press a key on the keyboard.',
        'Processing: The computer interprets the keystroke.',
        'Output: The display shows the letter.',
      ]);
      expect(await repo.fetchWorkedExample('week-2'), isNull);
    });

    test('unknown materials throw for the summary and example', () {
      final throwsRepo = throwsA(isA<RepositoryException>());
      expect(repo.fetchSummary('nope'), throwsRepo);
      expect(repo.fetchWorkedExample('nope'), throwsRepo);
    });

    test('week 1 has the visual summary of CP7', () async {
      final summary = await repo.fetchVisualSummary('week-1');
      expect(summary.title, 'Input → Process → Output');
      expect(
        summary.intro,
        'Your visual summary groups the lesson into three connected ideas.',
      );
      expect(summary.ideas.map((i) => '${i.title}: ${i.detail}'), [
        'Input: Keyboard and mouse',
        'Processing: CPU and memory',
        'Output: Display and speakers',
      ]);
    });

    test("another reviewer's visual summary groups its map", () async {
      final summary = await repo.fetchVisualSummary('week-2');
      expect(summary.materialId, 'week-2');
      expect(summary.title, 'Binary, decimal and hexadecimal');
      expect(summary.intro, visualSummaryIntro(1));
      expect(summary.ideas.single.title, 'Binary, decimal and hexadecimal');
      final osi = await repo.fetchVisualSummary('osi-model-mind-map');
      expect(osi.ideas, hasLength(7));
      expect(osi.title.split(' → '), hasLength(3));
      expect(osi.ideas.first.detail, isNotEmpty);
      expect(
        repo.fetchVisualSummary('nope'),
        throwsA(isA<RepositoryException>()),
      );
    });

    test('other materials get a mind map from their sections', () async {
      final map = await repo.fetchMindMap('week-3');
      expect(map.root.children.single.label, 'Computer hardware');
    });

    test('week-1 transcript is 06:24 long and contiguous', () async {
      final t = await repo.fetchTranscript('week-1');
      expect(t.total, const Duration(minutes: 6, seconds: 24));
      expect(t.sentences.first.start, Duration.zero);
      expect(t.sentences.last.end, t.total);
      expect(
        t.sentences.map((s) => s.text),
        contains('A computer follows the input–process–output cycle.'),
      );
      for (var i = 1; i < t.sentences.length; i++) {
        expect(t.sentences[i].start, t.sentences[i - 1].end);
        expect(t.sentences[i].end, greaterThan(t.sentences[i].start));
      }
    });
  });

  group('writes', () {
    test('addHighlight persists and is per material', () async {
      const h = Highlight(
        id: 'h-new',
        materialId: 'week-1',
        sectionId: 'week-1-1-2',
        start: 0,
        end: 10,
        text: 'The core c',
      );
      final saved = await repo.addHighlight(h);
      expect(saved.id, 'h-new');
      final all = await repo.fetchHighlights('week-1');
      expect(all.map((x) => x.id), ['highlight-1', 'h-new']);
    });

    test('an empty id gets one assigned', () async {
      final saved = await repo.addHighlight(
        const Highlight(
          id: '',
          materialId: 'week-1',
          sectionId: 'week-1-1-1',
          start: 0,
          end: 1,
          text: 'A',
        ),
      );
      expect(saved.id, isNotEmpty);
    });

    test('unknown material or section throws', () {
      final throwsRepo = throwsA(isA<RepositoryException>());
      expect(repo.fetchSections('nope'), throwsRepo);
      expect(repo.fetchHighlights('nope'), throwsRepo);
      expect(repo.fetchMindMap('nope'), throwsRepo);
      expect(repo.fetchTranscript('nope'), throwsRepo);
      expect(
        repo.addHighlight(
          const Highlight(
            id: 'x',
            materialId: 'week-1',
            sectionId: 'nope',
            start: 0,
            end: 1,
            text: 'A',
          ),
        ),
        throwsRepo,
      );
    });
  });

  group('empty', () {
    test('lists are empty', () async {
      final r = FakeReaderRepository(_empty);
      expect(await r.fetchSections('week-1'), isEmpty);
      expect(await r.fetchHighlights('week-1'), isEmpty);
      expect((await r.fetchSummary('week-1')).points, isEmpty);
      expect(await r.fetchWorkedExample('week-1'), isNull);
      expect((await r.fetchVisualSummary('week-1')).ideas, isEmpty);
    });
  });

  group('error', () {
    test('every method throws RepositoryException', () {
      final r = FakeReaderRepository(_error);
      final throwsRepo = throwsA(isA<RepositoryException>());
      expect(r.fetchSections('week-1'), throwsRepo);
      expect(r.fetchHighlights('week-1'), throwsRepo);
      expect(r.fetchMindMap('week-1'), throwsRepo);
      expect(r.fetchTranscript('week-1'), throwsRepo);
      expect(r.fetchSummary('week-1'), throwsRepo);
      expect(r.fetchWorkedExample('week-1'), throwsRepo);
      expect(r.fetchVisualSummary('week-1'), throwsRepo);
      expect(
        r.addHighlight(
          const Highlight(
            id: 'x',
            materialId: 'week-1',
            sectionId: 'week-1-1-1',
            start: 0,
            end: 1,
            text: 'A',
          ),
        ),
        throwsRepo,
      );
    });
  });

  group('notes (GAP-30)', () {
    SavedNote note(String sentence, {String id = ''}) => SavedNote(
      id: id,
      materialId: 'week-1',
      sentence: sentence,
      text: 'Plain words.',
      savedAt: DateTime(2026, 12, 22),
    );

    test('keeps notes per reviewer, newest first, once each', () async {
      final repo = FakeReaderRepository(FakeConfig.instant);
      final a = await repo.saveNote(note('A'));
      final b = await repo.saveNote(note('B'));
      expect(await repo.saveNote(note('A')), same(a));
      expect(a.id, isNotEmpty);
      expect((await repo.fetchNotes('week-1')).map((n) => n.id), [b.id, a.id]);
      expect(await repo.fetchNotes('week-2'), isEmpty);
      await repo.deleteNote(a.id);
      expect((await repo.fetchNotes('week-1')).map((n) => n.id), [b.id]);
    });

    test('the error scenario fails', () {
      expect(
        FakeReaderRepository(
          const FakeConfig(
            scenario: FakeScenario.error,
            latency: Duration.zero,
          ),
        ).saveNote(note('A')),
        throwsA(isA<RepositoryException>()),
      );
    });
  });
}
