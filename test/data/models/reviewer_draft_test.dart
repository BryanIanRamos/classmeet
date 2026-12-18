import 'package:classmeet/data/models/reader.dart';
import 'package:classmeet/data/models/reviewer_draft.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ReviewerSectionDraft', () {
    test('blank lines split paragraphs; single breaks stay', () {
      const section = ReviewerSectionDraft(
        heading: 'Input',
        body: '  Keyboard\nand mouse.  \n\n \n\nThey send data in.\n\n',
      );
      expect(section.paragraphs, [
        'Keyboard\nand mouse.',
        'They send data in.',
      ]);
      expect(const ReviewerSectionDraft().paragraphs, isEmpty);
    });

    test('blank until a heading or text is written', () {
      expect(const ReviewerSectionDraft(body: ' \n ').isBlank, isTrue);
      expect(const ReviewerSectionDraft(heading: 'H').isBlank, isFalse);
      expect(const ReviewerSectionDraft(body: 'x').isBlank, isFalse);
    });

    test('fromSection joins the paragraphs back', () {
      const section = ReaderSection(
        id: 's',
        materialId: 'm',
        number: '1',
        title: 'Output',
        paragraphs: ['Monitors.', 'Speakers.'],
      );
      final draft = ReviewerSectionDraft.fromSection(section);
      expect(draft.heading, 'Output');
      expect(draft.body, 'Monitors.\n\nSpeakers.');
      expect(draft.paragraphs, section.paragraphs);
    });
  });

  group('ReviewerDraft', () {
    const draft = ReviewerDraft(
      title: ' Computer Basics ',
      classId: 'ite13',
      sections: [
        ReviewerSectionDraft(heading: ' Input ', body: 'Keyboard.\n\nMouse.'),
        ReviewerSectionDraft(),
        ReviewerSectionDraft(body: 'The CPU runs instructions.'),
      ],
    );

    test('starts with one empty section', () {
      expect(const ReviewerDraft().sections, hasLength(1));
      expect(const ReviewerDraft().isComplete, isFalse);
      expect(ReviewerDraft.maxSections, 30);
    });

    test('complete with a title, a class and some text', () {
      expect(draft.isComplete, isTrue);
      expect(draft.copyWith(title: ' ').isComplete, isFalse);
      expect(
        const ReviewerDraft(
          title: 'T',
          sections: [ReviewerSectionDraft(body: 'x')],
        ).isComplete,
        isFalse,
        reason: 'no class',
      );
      expect(
        draft
            .copyWith(
              sections: [const ReviewerSectionDraft(heading: 'Only a heading')],
            )
            .isComplete,
        isFalse,
      );
    });

    test('toSections numbers the kept sections and names the unnamed', () {
      final sections = draft.toSections('written-1');
      expect(
        [for (final s in sections) s.id],
        ['written-1-s1', 'written-1-s2'],
      );
      expect([for (final s in sections) s.number], ['1', '2']);
      expect([for (final s in sections) s.title], ['Input', 'Section 2']);
      expect(sections.first.paragraphs, ['Keyboard.', 'Mouse.']);
      expect(sections.every((s) => s.materialId == 'written-1'), isTrue);
    });

    test('copyWith keeps what it is not given', () {
      final c = draft.copyWith(title: 'X');
      expect((c.title, c.classId), ('X', 'ite13'));
      expect(c.sections, same(draft.sections));
    });
  });
}
