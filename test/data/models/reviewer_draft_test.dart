import 'package:classmeet/data/models/reader.dart';
import 'package:classmeet/data/models/reviewer_draft.dart';
import 'package:classmeet/data/models/styled_text.dart';
import 'package:flutter_test/flutter_test.dart';

const TextMarks bold = (
  bold: true,
  italic: false,
  tint: TextTint.plain,
  size: TextSize.normal,
);

void main() {
  group('ReviewerSectionDraft', () {
    test('blank lines split paragraphs; single breaks stay', () {
      const section = ReviewerSectionDraft(
        heading: 'Input',
        notes: [
          StyledText('  Keyboard\nand mouse.  \n\n \n\nThey send data in.\n\n'),
        ],
      );
      expect(section.paragraphs, [
        'Keyboard\nand mouse.',
        'They send data in.',
      ]);
      expect(const ReviewerSectionDraft().paragraphs, isEmpty);
    });

    test('blank until a heading or text is written', () {
      expect(
        const ReviewerSectionDraft(notes: [StyledText(' \n ')]).isBlank,
        isTrue,
      );
      expect(const ReviewerSectionDraft(heading: 'H').isBlank, isFalse);
      expect(
        const ReviewerSectionDraft(notes: [StyledText('x')]).isBlank,
        isFalse,
      );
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
      expect(draft.photos, isEmpty);
    });

    test('blank until a heading, text or photo is in it', () {
      expect(
        const ReviewerSectionDraft(
          notes: [StyledText(), StyledText()],
          photos: [ReviewerPhoto('a.jpg')],
        ).isBlank,
        isFalse,
      );
    });

    group('photos (D-42)', () {
      const section = ReviewerSectionDraft(
        notes: [
          StyledText('One.\n\nTwo.', [
            StyleRun(start: 6, end: 10, marks: bold),
          ]),
        ],
      );

      test('a photo cuts the block at the cursor', () {
        final s = section.withPhoto(const ReviewerPhoto('a.jpg'), at: 5);
        expect([for (final n in s.notes) n.text], ['One.', 'Two.']);
        expect(s.notes[1].runs.single.start, 0);
        expect(s.notes[1].runs.single.end, 4);
        expect([for (final p in s.photos) p.path], ['a.jpg']);
        expect(s.paragraphs, ['One.', 'Two.']);
      });

      test('without a place it goes after the notes', () {
        final s = section
            .withPhoto(const ReviewerPhoto('a.jpg'))
            .withPhoto(const ReviewerPhoto('b.jpg'));
        expect([for (final n in s.notes) n.text], ['One.\n\nTwo.', '', '']);
        expect([for (final p in s.photos) p.path], ['a.jpg', 'b.jpg']);
      });

      test('removing a photo joins the notes around it', () {
        final s = section
            .withPhoto(const ReviewerPhoto('a.jpg'), at: 5)
            .withoutPhoto(0);
        expect([for (final n in s.notes) n.text], ['One.\n\nTwo.']);
        expect(s.notes.single.runs.single.start, 6);
        expect(s.photos, isEmpty);
        expect(identical(s.withoutPhoto(3), s), isTrue);
      });

      test('a section holds up to ${ReviewerSectionDraft.maxPhotos}', () {
        var s = section;
        for (var i = 0; i < ReviewerSectionDraft.maxPhotos; i++) {
          expect(s.canAddPhoto, isTrue);
          s = s.withPhoto(ReviewerPhoto('$i.jpg'));
        }
        expect(s.canAddPhoto, isFalse);
      });

      test('toSections places photos and styles; fromSection reads them', () {
        final draft = ReviewerDraft(
          title: 'T',
          classId: 'c',
          sections: [
            section
                .withPhoto(const ReviewerPhoto('a.jpg'), at: 5)
                .withPhoto(const ReviewerPhoto('b.jpg')),
          ],
        );
        final read = draft.toSections('m').single;
        expect(read.paragraphs, ['One.', 'Two.']);
        expect(
          [for (final p in read.photos) (p.path, p.after)],
          [('a.jpg', 1), ('b.jpg', 2)],
        );
        expect(
          [for (final r in read.styles) (r.start, r.end, r.marks)],
          [(6, 10, bold)],
        );
        final back = ReviewerSectionDraft.fromSection(read);
        expect([for (final n in back.notes) n.text], ['One.', 'Two.', '']);
        expect([for (final p in back.photos) p.path], ['a.jpg', 'b.jpg']);
        expect(back.notes[1].runs.single.marks, bold);
      });
    });
  });

  group('ReviewerDraft', () {
    const draft = ReviewerDraft(
      title: ' Computer Basics ',
      classId: 'ite13',
      sections: [
        ReviewerSectionDraft(
          heading: ' Input ',
          notes: [StyledText('Keyboard.\n\nMouse.')],
        ),
        ReviewerSectionDraft(),
        ReviewerSectionDraft(notes: [StyledText('The CPU runs instructions.')]),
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
          sections: [
            ReviewerSectionDraft(notes: [StyledText('x')]),
          ],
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

    test('missing lists what is still needed, in page order', () {
      expect(const ReviewerDraft().missing, [
        ReviewerDraftField.title,
        ReviewerDraftField.classId,
        ReviewerDraftField.notes,
      ]);
      expect(draft.missing, isEmpty);
      expect(draft.copyWith(title: ' ').missing, [ReviewerDraftField.title]);
      expect(
        draft
            .copyWith(sections: [const ReviewerSectionDraft(heading: 'H')])
            .missing,
        [ReviewerDraftField.notes],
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
