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
          inserts: [ReviewerPhoto('a.jpg')],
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
        final s = section.withInsert(const ReviewerPhoto('a.jpg'), at: 5);
        expect([for (final n in s.notes) n.text], ['One.', 'Two.']);
        expect(s.notes[1].runs.single.start, 0);
        expect(s.notes[1].runs.single.end, 4);
        expect([for (final p in s.photos) p.path], ['a.jpg']);
        expect(s.paragraphs, ['One.', 'Two.']);
      });

      test('without a place it goes after the notes', () {
        final s = section
            .withInsert(const ReviewerPhoto('a.jpg'))
            .withInsert(const ReviewerPhoto('b.jpg'));
        expect([for (final n in s.notes) n.text], ['One.\n\nTwo.', '', '']);
        expect([for (final p in s.photos) p.path], ['a.jpg', 'b.jpg']);
      });

      test('removing a photo joins the notes around it', () {
        final s = section
            .withInsert(const ReviewerPhoto('a.jpg'), at: 5)
            .withoutInsert(0);
        expect([for (final n in s.notes) n.text], ['One.\n\nTwo.']);
        expect(s.notes.single.runs.single.start, 6);
        expect(s.photos, isEmpty);
        expect(identical(s.withoutInsert(3), s), isTrue);
      });

      test('a section holds up to ${ReviewerSectionDraft.maxPhotos}', () {
        var s = section;
        for (var i = 0; i < ReviewerSectionDraft.maxPhotos; i++) {
          expect(s.canAddPhoto, isTrue);
          s = s.withInsert(ReviewerPhoto('$i.jpg'));
        }
        expect(s.canAddPhoto, isFalse);
      });

      test('toSections places photos and styles; fromSection reads them', () {
        final draft = ReviewerDraft(
          title: 'T',
          classId: 'c',
          sections: [
            section
                .withInsert(const ReviewerPhoto('a.jpg'), at: 5)
                .withInsert(const ReviewerPhoto('b.jpg')),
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

    group('code (D-50)', () {
      const section = ReviewerSectionDraft(notes: [StyledText('One.\n\nTwo.')]);
      const code = ReviewerCode(code: 'print(1)', language: 'python');

      test('a code block cuts the block; it can be edited and removed', () {
        final s = section.withInsert(const ReviewerCode(), at: 5);
        expect([for (final n in s.notes) n.text], ['One.', 'Two.']);
        expect(s.codes.single.isBlank, isTrue);
        final typed = s.withInsertAt(0, code);
        expect(typed.codes.single.code, 'print(1)');
        expect(typed.photos, isEmpty);
        final gone = typed.withoutInsert(0);
        expect(gone.inserts, isEmpty);
        expect(gone.notes.single.text, 'One.\n\nTwo.');
        expect(identical(typed.withInsertAt(4, code), typed), isTrue);
      });

      test('only a blank code block leaves a section blank', () {
        const blank = ReviewerSectionDraft(inserts: [ReviewerCode()]);
        expect(blank.isBlank, isTrue);
        expect(const ReviewerSectionDraft(inserts: [code]).isBlank, isFalse);
      });

      test('a section holds up to ${ReviewerSectionDraft.maxCodes}', () {
        var s = section;
        for (var i = 0; i < ReviewerSectionDraft.maxCodes; i++) {
          expect(s.canAddCode, isTrue);
          s = s.withInsert(code);
        }
        expect(s.canAddCode, isFalse);
        expect(s.canAddPhoto, isTrue, reason: 'photos count apart');
      });

      test('toSections places code among photos and drops empty code; '
          'fromSection reads it back in order', () {
        final draft = ReviewerDraft(
          title: 'T',
          classId: 'c',
          sections: [
            section
                .withInsert(const ReviewerPhoto('a.jpg'), at: 5)
                .withInsert(code, block: 1, at: 0)
                .withInsert(const ReviewerCode()),
          ],
        );
        final read = draft.toSections('m').single;
        expect(read.paragraphs, ['One.', 'Two.']);
        expect(
          [for (final p in read.photos) (p.path, p.after)],
          [('a.jpg', 1)],
        );
        expect(
          [for (final c in read.codes) (c.code, c.language, c.after)],
          [('print(1)', 'python', 1)],
        );
        final back = ReviewerSectionDraft.fromSection(read);
        expect(
          [for (final i in back.inserts) i.runtimeType],
          [ReviewerPhoto, ReviewerCode],
        );
        expect([for (final n in back.notes) n.text], ['One.', '', 'Two.']);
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
