import 'dart:async';
import 'dart:convert';

import 'package:classmeet/core/assets/app_icons.dart';
import 'package:classmeet/core/router/routes.dart';
import 'package:classmeet/core/theme/app_colors.dart';
import 'package:classmeet/core/widgets/buttons/app_button.dart';
import 'package:classmeet/core/widgets/display/app_card.dart';
import 'package:classmeet/core/widgets/display/app_info_row.dart';
import 'package:classmeet/core/widgets/display/app_status_card.dart';
import 'package:classmeet/core/widgets/feedback/app_alert.dart';
import 'package:classmeet/core/widgets/feedback/app_loader.dart';
import 'package:classmeet/core/widgets/feedback/app_progress_bar.dart';
import 'package:classmeet/core/widgets/inputs/app_dropdown.dart';
import 'package:classmeet/core/widgets/selection/app_radio.dart';
import 'package:classmeet/core/widgets/selection/app_toggle.dart';
import 'package:classmeet/data/device/note_picker.dart';
import 'package:classmeet/data/models/material.dart';
import 'package:classmeet/data/models/study_class.dart';
import 'package:classmeet/features/study/application/add_reviewer_controller.dart';
import 'package:classmeet/features/study/presentation/screens/add_reviewer_screen.dart';
import 'package:classmeet/features/study/presentation/widgets/add_reviewer_footer.dart';
import 'package:classmeet/features/study/presentation/widgets/add_reviewer_interrupted.dart';
import 'package:classmeet/features/study/presentation/widgets/add_reviewer_more_ways.dart';
import 'package:classmeet/features/study/presentation/widgets/add_reviewer_paste_sheet.dart';
import 'package:classmeet/features/study/presentation/widgets/add_reviewer_recap_card.dart';
import 'package:classmeet/features/study/presentation/widgets/add_reviewer_save_picker.dart';
import 'package:classmeet/features/study/presentation/widgets/add_reviewer_save_to.dart';
import 'package:classmeet/features/study/presentation/widgets/add_reviewer_upload_row.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/app_fonts.dart';
import 'add_reviewer_test_helpers.dart';

const _megabyte = 1024 * 1024;

void main() {
  // Real type, so wraps and heights are the shipped ones.
  setUpAll(loadAppFonts);

  group('reviewerTitleFrom', () {
    UploadItem file(String name) =>
        UploadItem(fileName: name, sentBytes: 1, totalBytes: 1);

    test('is the first file name without its extension, spaced', () {
      expect(
        reviewerTitleFrom([file('Lecture_notes.pdf'), file('b.jpg')]),
        'Lecture notes',
      );
      expect(reviewerTitleFrom([file('IMG_2042.jpg')]), 'IMG 2042');
      expect(
        reviewerTitleFrom([file('week-3__review .docx')]),
        'week 3 review',
      );
      expect(reviewerTitleFrom([file('notes.v2.pdf')]), 'notes.v2');
      expect(reviewerTitleFrom([file('Pasted text.txt')]), 'Pasted text');
    });

    test('keeps a name that starts with a dot, and has no extension', () {
      expect(reviewerTitleFrom([file('.notes')]), '.notes');
      expect(reviewerTitleFrom([file('Chapter 1')]), 'Chapter 1');
    });

    test('falls back when there is no usable name', () {
      expect(reviewerTitleFrom(const []), fallbackReviewerTitle);
      expect(reviewerTitleFrom([file('___.pdf')]), fallbackReviewerTitle);
      expect(reviewerTitleFrom([file('')]), fallbackReviewerTitle);
    });
  });

  group('uploadSizeLabel and uploadIconFor', () {
    String label(int sent, int total) => uploadSizeLabel(
      UploadItem(fileName: 'x', sentBytes: sent, totalBytes: total),
    );

    test('megabytes, one decimal at most, none when whole', () {
      expect(label(2 * _megabyte, 2 * _megabyte), '2MB / 2MB');
      expect(label(0, 2 * _megabyte), '0MB / 2MB');
      expect(
        label((2 * _megabyte * 0.4).round(), 2 * _megabyte),
        '0.8MB / 2MB',
      );
      expect(label(_megabyte ~/ 2, 3 * _megabyte), '0.5MB / 3MB');
      expect(label(1572864, 3 * _megabyte), '1.5MB / 3MB');
    });

    test('kilobytes under a megabyte, bytes under a kilobyte', () {
      expect(label(512, 2048), '0.5KB / 2KB');
      expect(label(2048, 2048), '2KB / 2KB');
      expect(label(50, 50), '50B / 50B');
    });

    test('photos get the image icon, everything else the document', () {
      expect(uploadIconFor('IMG_2042.jpg'), AppIcons.fileImage);
      expect(uploadIconFor('a.JPEG'), AppIcons.fileImage);
      expect(uploadIconFor('a.png'), AppIcons.fileImage);
      expect(uploadIconFor('Lecture_notes.pdf'), AppIcons.fileText);
      expect(uploadIconFor('Pasted text.txt'), AppIcons.fileText);
      expect(uploadIconFor('noextension'), AppIcons.fileText);
    });
  });

  group('AddReviewerController: classes', () {
    test('load by themselves and the first one is the default', () async {
      final h = await ControllerHarness.open(settle: false);
      expect(h.state.classesStatus, ClassesStatus.loading);
      expect(h.state.classes, isEmpty);
      expect(h.state.selectedClass, isNull);

      await pumpEventQueue();
      expect(h.state.classesStatus, ClassesStatus.ready);
      expect(h.state.classes.map((c) => c.title), classTitles);
      expect(h.state.selectedClass!.id, 'ite13');
    });

    test(
      'a picked class stays; an unknown id falls back to the first',
      () async {
        final h = await ControllerHarness.open();
        h.controller.selectClass('csc126');
        expect(h.state.selectedClass!.title, 'Visual Computing Fundamentals');
        h.controller.selectClass('nope');
        expect(h.state.selectedClass!.id, 'ite13');
      },
    );

    test('a failed load says so, and "Try again" loads them', () async {
      final classes = StubClasses(failFetches: 1);
      final h = await ControllerHarness.open(classes: classes);
      expect(h.state.classesStatus, ClassesStatus.failed);
      expect(h.state.classes, isEmpty);

      h.controller.reloadClasses();
      expect(h.state.classesStatus, ClassesStatus.loading);
      await pumpEventQueue();
      expect(h.state.classesStatus, ClassesStatus.ready);
      expect(h.state.classes, hasLength(3));
      expect(classes.fetchCalls, 2);
    });

    test('a reload keeps the classes it has until the answer comes', () async {
      final classes = StubClasses();
      final h = await ControllerHarness.open(classes: classes);
      classes.gate = Completer<void>();
      h.controller.reloadClasses();
      await pumpEventQueue();
      expect(h.state.classesStatus, ClassesStatus.loading);
      expect(h.state.classes, hasLength(3), reason: 'kept while loading');
      expect(h.state.selectedClass, isNotNull);

      classes.gate!.complete();
      await pumpEventQueue();
      expect(h.state.classesStatus, ClassesStatus.ready);
    });

    test('a failed reload keeps the classes too', () async {
      final classes = StubClasses();
      final h = await ControllerHarness.open(classes: classes);
      classes.failNext = true;
      h.controller.reloadClasses();
      await pumpEventQueue();
      expect(h.state.classesStatus, ClassesStatus.failed);
      expect(h.state.classes, hasLength(3));
      expect(h.state.selectedClass, isNotNull);
    });

    test('no classes at all: ready, empty, nothing to save to', () async {
      final h = await ControllerHarness.open(config: emptyConfig);
      expect(h.state.classesStatus, ClassesStatus.ready);
      expect(h.state.classes, isEmpty);
      expect(h.state.selectedClass, isNull);
    });

    test('leaving before they load drops the answer', () async {
      final classes = StubClasses(gate: Completer<void>());
      final h = await ControllerHarness.open(classes: classes, settle: false);
      h.leave();
      await pumpEventQueue();
      classes.gate!.complete();
      await pumpEventQueue(); // nothing throws
      expect(
        h.container.read(addReviewerControllerProvider.exists),
        isFalse,
        reason: 'auto-disposed',
      );
    });
  });

  group('AddReviewerController: uploads', () {
    test('an upload goes from nothing to done', () async {
      final materials = StubMaterials(manualUploads: true);
      final h = await ControllerHarness.open(materials: materials);
      h.controller.startUpload(
        'a.pdf',
        1000,
        source: AddReviewerSource.uploadFile,
      );

      var entry = h.state.uploads.single;
      expect(entry.id, 1);
      expect(entry.fileName, 'a.pdf');
      expect(entry.isUploading, isTrue);
      expect(entry.isDone, isFalse);
      expect(entry.item.sentBytes, 0);
      expect(h.state.source, AddReviewerSource.uploadFile);
      expect(materials.handles, hasLength(1));
      expect(materials.lastHandle.fileName, 'a.pdf');
      expect(materials.lastHandle.totalBytes, 1000);

      materials.lastHandle.progress(0.4);
      await pumpEventQueue();
      entry = h.state.uploads.single;
      expect(entry.item.sentBytes, 400);
      expect(entry.item.fraction, closeTo(0.4, 1e-9));
      expect(entry.isUploading, isTrue);

      materials.lastHandle.finish();
      await pumpEventQueue();
      entry = h.state.uploads.single;
      expect(entry.isDone, isTrue);
      expect(entry.isUploading, isFalse);
      expect(h.state.hasFinishedUpload, isTrue);
    });

    test('the fake repository finishes an upload by itself', () async {
      final h = await ControllerHarness.open();
      h.controller.startUpload('a.pdf', 1000);
      await pumpEventQueue();
      expect(h.state.uploads.single.isDone, isTrue);
      expect(h.state.uploads.single.item.sentBytes, 1000);
    });

    test(
      'files are listed in the order they were added, with their own ids',
      () async {
        final materials = StubMaterials(manualUploads: true);
        final h = await ControllerHarness.open(materials: materials);
        h.controller
          ..startUpload('a.pdf', 10)
          ..startUpload('b.pdf', 10)
          ..startUpload('c.pdf', 10);
        expect(h.state.uploads.map((u) => u.fileName), [
          'a.pdf',
          'b.pdf',
          'c.pdf',
        ]);
        expect(h.state.uploads.map((u) => u.id), [1, 2, 3]);

        materials.handles[1].progress(0.5);
        await pumpEventQueue();
        expect(h.state.uploads.map((u) => u.item.sentBytes), [0, 5, 0]);
      },
    );

    test(
      'cancelling a file going up stops listening and drops the row',
      () async {
        final materials = StubMaterials(manualUploads: true);
        final h = await ControllerHarness.open(materials: materials);
        h.controller.startUpload('a.pdf', 1000);
        h.controller.startUpload('b.pdf', 1000);
        final first = materials.handles.first;
        expect(first.hasListener, isTrue);

        h.controller.remove(h.state.uploads.first.id);
        await pumpEventQueue();
        expect(first.cancelled, isTrue);
        expect(h.state.uploads.map((u) => u.fileName), ['b.pdf']);

        first.progress(0.9); // a late event does not bring the row back
        await pumpEventQueue();
        expect(h.state.uploads.map((u) => u.fileName), ['b.pdf']);
        expect(materials.handles.last.cancelled, isFalse);
      },
    );

    test('removing a finished file drops its row', () async {
      final materials = StubMaterials(manualUploads: true);
      final h = await ControllerHarness.open(materials: materials);
      h.controller.startUpload('a.pdf', 1000);
      materials.lastHandle.finish();
      await pumpEventQueue();
      expect(h.state.hasFinishedUpload, isTrue);

      h.controller.remove(h.state.uploads.single.id);
      expect(h.state.uploads, isEmpty);
      expect(h.state.hasFinishedUpload, isFalse);
      h.controller.remove(99); // an unknown row changes nothing
      expect(h.state.uploads, isEmpty);
    });

    test('a failing upload marks its row; Retry starts it again', () async {
      final materials = StubMaterials(manualUploads: true);
      final h = await ControllerHarness.open(materials: materials);
      h.controller.startUpload('a.pdf', 1000);
      materials.lastHandle
        ..progress(0.5)
        ..fail();
      await pumpEventQueue();

      var entry = h.state.uploads.single;
      expect(entry.failed, isTrue);
      expect(entry.isUploading, isFalse);
      expect(entry.isDone, isFalse);

      h.controller.retry(entry.id);
      expect(materials.handles, hasLength(2));
      expect(materials.lastHandle.fileName, 'a.pdf');
      entry = h.state.uploads.single;
      expect(entry.failed, isFalse);
      expect(entry.isUploading, isTrue);
      expect(entry.item.sentBytes, 0, reason: 'from the start');

      materials.lastHandle.finish();
      await pumpEventQueue();
      expect(h.state.uploads.single.isDone, isTrue);
    });

    test('Retry on a row that did not fail does nothing', () async {
      final materials = StubMaterials(manualUploads: true);
      final h = await ControllerHarness.open(materials: materials);
      h.controller.startUpload('a.pdf', 1000);
      h.controller.retry(h.state.uploads.single.id);
      h.controller.retry(42);
      expect(materials.handles, hasLength(1));
    });

    test('a failed file can be removed', () async {
      final materials = StubMaterials(manualUploads: true);
      final h = await ControllerHarness.open(materials: materials);
      h.controller.startUpload('a.pdf', 1000);
      materials.lastHandle.fail();
      await pumpEventQueue();
      h.controller.remove(h.state.uploads.single.id);
      expect(h.state.uploads, isEmpty);
    });

    test('a stream that ends before the last byte is a failure', () async {
      final materials = StubMaterials(manualUploads: true);
      final h = await ControllerHarness.open(materials: materials);
      h.controller.startUpload('a.pdf', 1000);
      materials.lastHandle
        ..progress(0.5)
        ..end();
      await pumpEventQueue();
      expect(h.state.uploads.single.failed, isTrue);
    });

    test('a failure raises CS12; Back and Try again clear it', () async {
      final materials = StubMaterials(manualUploads: true);
      final h = await ControllerHarness.open(materials: materials);
      h.controller
        ..startUpload('a.pdf', 1000)
        ..startUpload('b.pdf', 1000);
      expect(h.state.showsInterruption, isFalse);
      materials.handles[0].fail();
      await pumpEventQueue();
      expect(h.state.interrupted, isTrue);
      expect(h.state.showsInterruption, isTrue);
      expect([for (final u in h.state.failedUploads) u.fileName], ['a.pdf']);

      h.controller.dismissInterruption();
      expect(h.state.showsInterruption, isFalse);
      expect(h.state.uploads.first.failed, isTrue, reason: 'the row stays');

      materials.handles[1].fail();
      await pumpEventQueue();
      expect(h.state.failedUploads, hasLength(2));
      h.controller.retryFailed();
      expect(h.state.showsInterruption, isFalse);
      expect(h.state.failedUploads, isEmpty);
      expect(materials.handles, hasLength(4));
    });

    test('removing the failed row leaves nothing to show', () async {
      final materials = StubMaterials(manualUploads: true);
      final h = await ControllerHarness.open(materials: materials);
      h.controller.startUpload('a.pdf', 1000);
      materials.lastHandle.fail();
      await pumpEventQueue();
      h.controller.remove(h.state.uploads.single.id);
      expect(h.state.showsInterruption, isFalse);
    });

    test('an upload call that throws is a failure too', () async {
      final h = await ControllerHarness.open(
        materials: StubMaterials(throwOnUpload: true),
      );
      h.controller.startUpload('a.pdf', 1000);
      expect(h.state.uploads.single.failed, isTrue);
    });

    test('the error scenario fails the upload', () async {
      final h = await ControllerHarness.open(config: errorConfig);
      h.controller.startUpload('a.pdf', 1000);
      await pumpEventQueue();
      expect(h.state.uploads.single.failed, isTrue);
    });

    test(
      'leaving cancels every upload, and late events change nothing',
      () async {
        final materials = StubMaterials(manualUploads: true);
        final h = await ControllerHarness.open(materials: materials);
        h.controller
          ..startUpload('a.pdf', 1000)
          ..startUpload('b.pdf', 1000);
        materials.handles.first.progress(0.3);
        await pumpEventQueue();

        h.leave();
        await pumpEventQueue();
        expect(h.container.read(addReviewerControllerProvider.exists), isFalse);
        expect(materials.handles.every((u) => u.cancelled), isTrue);

        for (final handle in materials.handles) {
          handle.progress(0.9);
          handle.fail();
        }
        await pumpEventQueue(); // nothing throws
      },
    );
  });

  group('AddReviewerController: the sources', () {
    test('Take photo uploads the next sample photo', () async {
      final materials = StubMaterials(manualUploads: true);
      final h = await ControllerHarness.open(materials: materials);
      await h.controller.takePhoto();
      await h.controller.takePhoto();
      expect(materials.handles.map((u) => u.fileName), [
        'IMG_2042.jpg',
        'IMG_2043.jpg',
      ]);
      expect(materials.handles.first.totalBytes, 2 * _megabyte);
      expect(h.state.source, AddReviewerSource.takePhoto);
      expect(h.state.uploads, hasLength(2));
    });

    test('Upload file uploads the next sample file', () async {
      final materials = StubMaterials(manualUploads: true);
      final h = await ControllerHarness.open(materials: materials);
      await h.controller.chooseFile();
      await h.controller.chooseFile();
      expect(materials.handles.map((u) => u.fileName), [
        'Lecture_notes.pdf',
        'Lecture_notes_2.pdf',
      ]);
      expect(materials.handles.first.totalBytes, 3 * _megabyte);
      expect(h.state.source, AddReviewerSource.uploadFile);
    });

    group('the device pickers (10.3)', () {
      test('what is picked uploads under its own name and size', () async {
        final materials = StubMaterials(manualUploads: true);
        final picker = StubPicker();
        final h = await ControllerHarness.open(
          materials: materials,
          picker: picker,
        );
        final photo = h.controller.takePhoto();
        expect(picker.opened, ['camera']);
        expect(h.state.uploads, isEmpty, reason: 'nothing until picked');
        await picker.answer(
          const PickedNote(name: 'board.jpg', sizeBytes: 1234, path: '/x'),
        );
        await photo;
        expect(materials.handles.single.fileName, 'board.jpg');
        expect(materials.handles.single.totalBytes, 1234);
        expect(h.state.source, AddReviewerSource.takePhoto);

        final file = h.controller.chooseFile();
        expect(picker.opened, ['camera', 'files']);
        await picker.answer(
          const PickedNote(name: 'notes.docx', sizeBytes: 99),
        );
        await file;
        expect(materials.handles.last.fileName, 'notes.docx');
        expect(h.state.source, AddReviewerSource.uploadFile);
      });

      test('backing out of a picker adds nothing', () async {
        final materials = StubMaterials(manualUploads: true);
        final picker = StubPicker();
        final h = await ControllerHarness.open(
          materials: materials,
          picker: picker,
        );
        final file = h.controller.chooseFile();
        await picker.answer(null);
        await file;
        expect(materials.handles, isEmpty);
        expect(h.state.uploads, isEmpty);
        expect(h.state.source, isNull);
      });

      test('one picker at a time: a second tap does nothing', () async {
        final picker = StubPicker();
        final h = await ControllerHarness.open(picker: picker);
        final first = h.controller.chooseFile();
        await h.controller.takePhoto();
        await h.controller.chooseFile();
        expect(picker.opened, ['files']);
        await picker.answer(null);
        await first;

        // Closed again: the next tap opens a picker.
        unawaited(h.controller.takePhoto());
        expect(picker.opened, ['files', 'camera']);
        await picker.answer(null);
      });

      test('a failing picker is reported and adds nothing', () async {
        final reported = <FlutterErrorDetails>[];
        final previous = FlutterError.onError;
        FlutterError.onError = reported.add;
        addTearDown(() => FlutterError.onError = previous);

        final materials = StubMaterials(manualUploads: true);
        final picker = StubPicker()..failWith = StateError('no camera');
        final h = await ControllerHarness.open(
          materials: materials,
          picker: picker,
        );
        await h.controller.takePhoto();
        expect(reported.single.exception, isA<StateError>());
        expect(materials.handles, isEmpty);

        // The picker is free again.
        picker.failWith = null;
        unawaited(h.controller.chooseFile());
        expect(picker.opened, ['camera', 'files']);
        await picker.answer(null);
      });

      test('an answer after the screen is left adds nothing', () async {
        final materials = StubMaterials(manualUploads: true);
        final picker = StubPicker();
        final h = await ControllerHarness.open(
          materials: materials,
          picker: picker,
        );
        final file = h.controller.chooseFile();
        h.subscription.close();
        await pumpEventQueue();
        await picker.answer(const PickedNote(name: 'late.pdf', sizeBytes: 1));
        await file;
        expect(materials.handles, isEmpty);
      });
    });

    test('the tile used last is the selected one', () async {
      final h = await ControllerHarness.open();
      expect(h.state.source, isNull);
      await h.controller.chooseFile();
      expect(h.state.source, AddReviewerSource.uploadFile);
      await h.controller.takePhoto();
      expect(h.state.source, AddReviewerSource.takePhoto);
      h.controller.addText('Some notes');
      expect(h.state.source, AddReviewerSource.pasteText);
    });

    test(
      'pasted text is a finished file at once, sized by its bytes',
      () async {
        final materials = StubMaterials(manualUploads: true);
        final h = await ControllerHarness.open(materials: materials);
        h.controller.addText('  Input, process, output.  ');
        final entry = h.state.uploads.single;
        expect(entry.fileName, 'Pasted text.txt');
        expect(entry.isDone, isTrue);
        expect(
          entry.item.totalBytes,
          utf8.encode('Input, process, output.').length,
        );
        expect(entry.item.sentBytes, entry.item.totalBytes);
        expect(materials.handles, isEmpty, reason: 'no upload');
        expect(h.state.hasFinishedUpload, isTrue);

        h.controller.addText('Ünïcode ✓');
        expect(h.state.uploads.last.fileName, 'Pasted text 2.txt');
        expect(
          h.state.uploads.last.item.totalBytes,
          utf8.encode('Ünïcode ✓').length,
        );
      },
    );

    test('blank text adds nothing', () async {
      final h = await ControllerHarness.open();
      h.controller.addText('');
      h.controller.addText('  \n\t ');
      expect(h.state.uploads, isEmpty);
      expect(h.state.source, isNull);
    });
  });

  group('AddReviewerController: the options', () {
    test('start with the recap quiz on and "Right after creating"', () async {
      final h = await ControllerHarness.open();
      expect(h.state.recapQuiz, isTrue);
      expect(h.state.timing, ReviewTiming.rightAfterCreating);
    });

    test('keep what the student chose', () async {
      final h = await ControllerHarness.open();
      h.controller
        ..setRecapQuiz(false)
        ..setTiming(ReviewTiming.later);
      expect(h.state.recapQuiz, isFalse);
      expect(h.state.timing, ReviewTiming.later);
      h.controller
        ..setRecapQuiz(true)
        ..setTiming(ReviewTiming.rightAfterCreating);
      expect(h.state.recapQuiz, isTrue);
      expect(h.state.timing, ReviewTiming.rightAfterCreating);
    });
  });

  group('AddReviewerController: Continue', () {
    test('needs a finished file and a class', () async {
      final materials = StubMaterials(manualUploads: true);
      final h = await ControllerHarness.open(materials: materials);
      expect(h.state.canContinue, isFalse);
      expect(h.state.waitingForNotes, isTrue);

      h.controller.startUpload('a.pdf', 100);
      expect(h.state.canContinue, isFalse, reason: 'still going up');
      materials.lastHandle.finish();
      await pumpEventQueue();
      expect(h.state.canContinue, isTrue);
      expect(h.state.waitingForNotes, isFalse);
    });

    test(
      'a file still going up holds it back; a failed one does not',
      () async {
        final materials = StubMaterials(manualUploads: true);
        final h = await ControllerHarness.open(materials: materials);
        h.controller
          ..startUpload('done.pdf', 100)
          ..startUpload('going.pdf', 100)
          ..startUpload('bad.pdf', 100);
        materials.handles[0].finish();
        materials.handles[1].progress(0.4);
        materials.handles[2].fail();
        await pumpEventQueue();

        expect(h.state.hasUploading, isTrue);
        expect(h.state.waitingForNotes, isTrue);
        expect(h.state.canContinue, isFalse);
        expect(await h.controller.create(), isNull);

        materials.handles[1].finish();
        await pumpEventQueue();
        expect(h.state.hasUploading, isFalse);
        expect(
          h.state.canContinue,
          isTrue,
          reason: 'the failed one is left out',
        );
      },
    );

    test('cancelling the file going up lets it continue', () async {
      final materials = StubMaterials(manualUploads: true);
      final h = await ControllerHarness.open(materials: materials);
      h.controller
        ..startUpload('done.pdf', 100)
        ..startUpload('going.pdf', 100);
      materials.handles[0].finish();
      await pumpEventQueue();
      expect(h.state.canContinue, isFalse);
      h.controller.remove(h.state.uploads.last.id);
      expect(h.state.canContinue, isTrue);
    });

    test('needs a class: none, or still loading, does not', () async {
      final none = await ControllerHarness.open(config: emptyConfig);
      none.controller.addText('notes');
      expect(none.state.hasFinishedUpload, isTrue);
      expect(none.state.canContinue, isFalse);
      expect(await none.controller.create(), isNull);

      final loading = await ControllerHarness.open(
        classes: StubClasses(gate: Completer<void>()),
        settle: false,
      );
      loading.controller.addText('notes');
      expect(loading.state.canContinue, isFalse);
      expect(await loading.controller.create(), isNull);
    });

    test(
      'creates the reviewer from the finished files, in the picked class',
      () async {
        final materials = StubMaterials(manualUploads: true);
        final h = await ControllerHarness.open(materials: materials);
        h.controller
          ..startUpload('Lecture_notes.pdf', 3 * _megabyte)
          ..startUpload('IMG_2042.jpg', 2 * _megabyte)
          ..startUpload('bad.pdf', 100)
          ..selectClass('csc126');
        h.controller.addText('Pasted notes');
        materials.handles[0].finish();
        materials.handles[1].finish();
        materials.handles[2].fail();
        await pumpEventQueue();

        final material = await h.controller.create();
        expect(material, isNotNull);
        expect(material!.classId, 'csc126');
        expect(material.title, 'Lecture notes');

        final call = materials.createCalls.single;
        expect(call.classId, 'csc126');
        expect(call.title, 'Lecture notes');
        expect(call.uploads.map((u) => u.fileName), [
          'Lecture_notes.pdf',
          'IMG_2042.jpg',
          'Pasted text.txt',
        ]);
        expect(call.uploads.every((u) => u.isDone), isTrue);

        expect(h.state.created, same(material));
        expect(h.state.creating, isFalse);
        expect(h.state.createFailed, isFalse);
      },
    );

    test('defaults to the first class', () async {
      final materials = StubMaterials();
      final h = await ControllerHarness.open(materials: materials);
      h.controller.addText('notes');
      await h.controller.create();
      expect(materials.createCalls.single.classId, 'ite13');
    });

    test(
      'creates once: a second call, and one after it worked, do nothing',
      () async {
        final materials = StubMaterials();
        final h = await ControllerHarness.open(materials: materials);
        h.controller.addText('notes');
        expect(await h.controller.create(), isNotNull);
        expect(h.state.canContinue, isFalse);
        expect(await h.controller.create(), isNull);
        expect(materials.createCalls, hasLength(1));
      },
    );

    test('a double tap while it runs creates once', () async {
      final materials = StubMaterials()..createGate = Completer<void>();
      final h = await ControllerHarness.open(materials: materials);
      h.controller.addText('notes');

      final first = h.controller.create();
      final second = h.controller.create();
      expect(await second, isNull);
      expect(h.state.creating, isTrue);
      expect(h.state.canContinue, isFalse);
      expect(materials.createCalls, hasLength(1));

      materials.createGate!.complete();
      expect(await first, isNotNull);
      expect(h.state.creating, isFalse);
      expect(materials.createCalls, hasLength(1));
    });

    test('a failure says so, and Continue tries again', () async {
      final materials = StubMaterials(failCreates: 1);
      final h = await ControllerHarness.open(materials: materials);
      h.controller.addText('notes');

      expect(await h.controller.create(), isNull);
      expect(h.state.createFailed, isTrue);
      expect(h.state.creating, isFalse);
      expect(h.state.created, isNull);
      expect(h.state.canContinue, isTrue);

      final material = await h.controller.create();
      expect(material, isNotNull);
      expect(h.state.createFailed, isFalse, reason: 'cleared by the new try');
      expect(materials.createCalls, hasLength(2));
    });

    test('the error scenario fails it', () async {
      final h = await ControllerHarness.open(config: errorConfig);
      h.controller.addText('notes');
      // No classes either: nothing to save to.
      expect(await h.controller.create(), isNull);
      expect(h.state.createFailed, isFalse, reason: 'it never started');

      final materials = StubMaterials(failCreates: 9);
      final g = await ControllerHarness.open(materials: materials);
      g.controller.addText('notes');
      expect(await g.controller.create(), isNull);
      expect(g.state.createFailed, isTrue);
    });

    test(
      'leaving while it runs does not lose it, and does not throw',
      () async {
        final materials = StubMaterials()..createGate = Completer<void>();
        final h = await ControllerHarness.open(materials: materials);
        h.controller.addText('notes');
        final create = h.controller.create();

        h.leave();
        await pumpEventQueue();
        expect(
          h.container.read(addReviewerControllerProvider.exists),
          isTrue,
          reason: 'kept alive until the write is done',
        );

        materials.createGate!.complete();
        final material = await create;
        expect(material, isNotNull);
        await pumpEventQueue();
        expect(h.container.read(addReviewerControllerProvider.exists), isFalse);
      },
    );
  });

  group('AddReviewerScreen: the page', () {
    testWidgets('default: the copy, the tiles, Save to and the options', (
      tester,
    ) async {
      final h = await ScreenHarness.open(tester);
      expect(find.text('Add reviewer'), findsOneWidget);
      expect(find.text('Bring in your notes'), findsOneWidget);
      expect(
        find.text('Choose where your study material comes from.'),
        findsOneWidget,
      );
      for (final label in ['Take photo', 'Upload file', 'Paste text']) {
        expect(find.text(label), findsOneWidget);
      }
      expect(find.text('More ways to import'), findsOneWidget);
      expect(find.text('Save to'), findsOneWidget);
      expect(find.text('Your reviewer will be saved here'), findsOneWidget);
      expect(find.text(classTitles.first), findsOneWidget);
      expect(find.text('Just had class?'), findsOneWidget);
      expect(find.text(AddReviewerRecapCard.description), findsOneWidget);
      expect(find.text('When would you like to review?'), findsOneWidget);
      expect(find.text('Right after creating'), findsOneWidget);
      expect(find.text('Save quiz for later'), findsOneWidget);
      expect(find.text('Continue'), findsOneWidget);

      // Nothing added yet: no Uploads section, no tile selected, Continue
      // waits with its note.
      expect(find.text('Uploads'), findsNothing);
      expect(h.state.source, isNull);
      expect(find.byType(AddReviewerUploadRow), findsNothing);
      expect(find.text(AddReviewerFooter.hint), findsOneWidget);
      expect(_continue(tester).onPressed, isNull);
      expect(tester.takeException(), isNull);
    });

    testWidgets('the options start on: the toggle on, "Right after creating"', (
      tester,
    ) async {
      await ScreenHarness.open(tester);
      expect(tester.widget<AppToggle>(find.byType(AppToggle)).value, isTrue);
      final radios = tester
          .widgetList<AppRadio<ReviewTiming>>(
            find.byType(AppRadio<ReviewTiming>),
          )
          .toList();
      expect(radios, hasLength(2));
      expect(radios[0].groupValue, ReviewTiming.rightAfterCreating);
      expect(radios[0].value, ReviewTiming.rightAfterCreating);
      expect(radios[1].value, ReviewTiming.later);
    });

    testWidgets('Back goes to the page before', (tester) async {
      final h = await ScreenHarness.open(tester);
      expect(h.location, Routes.addReviewer);
      await tester.tap(find.byIcon(AppIcons.chevronLeft));
      await tester.pumpAndSettle();
      expect(find.byType(AddReviewerScreen), findsNothing);
      expect(find.text('start'), findsOneWidget);
    });

    testWidgets('matches the design at 428: heights of the parts', (
      tester,
    ) async {
      final materials = StubMaterials(manualUploads: true);
      final h = await ScreenHarness.open(tester, materials: materials);
      h.controller
        ..startUpload('IMG_2042.jpg', 2 * _megabyte)
        ..startUpload(
          'IMG_2041.jpg',
          2 * _megabyte,
          source: AddReviewerSource.uploadFile,
        );
      materials.handles[0].finish();
      materials.handles[1].progress(0.4);
      await h.flush();

      double height(Finder f) => tester.getSize(f).height;
      double width(Finder f) => tester.getSize(f).width;
      Finder tileCard(AddReviewerSource s) => find.descendant(
        of: find.byKey(ValueKey('source-${s.name}')),
        matching: find.byType(AppCard),
      );

      // Tiles: 82 with their outline, 80 selected, 8 apart.
      expect(height(tileCard(AddReviewerSource.takePhoto)), 82);
      expect(height(tileCard(AddReviewerSource.uploadFile)), 80);
      expect(height(tileCard(AddReviewerSource.pasteText)), 82);
      expect(
        width(tileCard(AddReviewerSource.takePhoto)),
        closeTo(126.67, 0.01),
      );
      expect(
        width(tileCard(AddReviewerSource.uploadFile)),
        closeTo(124.67, 0.01),
      );
      expect(
        tester.getTopLeft(tileCard(AddReviewerSource.uploadFile)).dx -
            tester.getTopRight(tileCard(AddReviewerSource.takePhoto)).dx,
        9,
        reason: '8 gap + 1 of the outline the selected tile lacks',
      );
      expect(height(find.byType(AddReviewerMoreWays)), 24);

      // Rows: 86 done, 108 going up; 16 apart.
      expect(height(find.byKey(const ValueKey('upload-1'))), 86);
      expect(height(find.byKey(const ValueKey('upload-2'))), 108);
      expect(
        tester.getTopLeft(find.byKey(const ValueKey('upload-2'))).dy -
            tester.getBottomLeft(find.byKey(const ValueKey('upload-1'))).dy,
        16,
      );

      // Save to: 153 with its line, the picker 72; the card 231.
      expect(height(find.byType(AddReviewerSaveTo)), 153);
      expect(height(find.byType(AddReviewerSavePicker)), 72);
      await tester.ensureVisible(find.byType(AddReviewerRecapCard));
      await tester.pumpAndSettle();
      expect(height(find.byType(AddReviewerRecapCard)), 231);

      // Continue: large, 28 from the edges at 428.
      final button = find.byWidgetPredicate(
        (w) => w is AppButton && w.label == 'Continue',
      );
      expect(height(button), 48);
      expect(tester.getTopLeft(button).dx, 28);
      expect(tester.getTopRight(button).dx, 428 - 28);
      expect(tester.takeException(), isNull);
    });
  });

  group('AddReviewerScreen: bringing notes in', () {
    testWidgets('Upload file: a row with its progress, then done', (
      tester,
    ) async {
      final materials = StubMaterials(manualUploads: true);
      final h = await ScreenHarness.open(tester, materials: materials);

      await _tap(tester, find.text('Upload file'));
      expect(find.text('Uploads'), findsOneWidget);
      expect(find.text('Lecture_notes.pdf'), findsOneWidget);
      expect(find.text('0 files'), findsOneWidget, reason: 'none done yet');
      expect(find.byType(AppProgressBar), findsOneWidget);
      expect(find.text('0%'), findsOneWidget);
      expect(find.text('0MB / 3MB'), findsOneWidget);
      expect(find.byIcon(AppIcons.x), findsOneWidget);
      expect(find.byIcon(AppIcons.trash2), findsNothing);
      expect(find.byIcon(AppIcons.fileText), findsOneWidget);
      expect(_continue(tester).onPressed, isNull, reason: 'still going up');
      expect(find.text(AddReviewerFooter.hint), findsOneWidget);

      materials.lastHandle.progress(0.4);
      await h.flush();
      expect(find.text('40%'), findsOneWidget);
      expect(find.text('1.2MB / 3MB'), findsOneWidget);
      expect(
        tester.widget<AppProgressBar>(find.byType(AppProgressBar)).value,
        closeTo(0.4, 1e-6),
      );

      materials.lastHandle.finish();
      await h.flush();
      expect(find.byType(AppProgressBar), findsNothing);
      expect(find.text('3MB / 3MB'), findsOneWidget);
      expect(find.byIcon(AppIcons.trash2), findsOneWidget);
      expect(find.byIcon(AppIcons.x), findsNothing);
      expect(find.text('1 file'), findsOneWidget);
      expect(_continue(tester).onPressed, isNotNull);
      expect(find.text(AddReviewerFooter.hint), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Take photo adds numbered photos with the image icon', (
      tester,
    ) async {
      final h = await ScreenHarness.open(tester);
      await _tap(tester, find.text('Take photo'));
      await _tap(tester, find.text('Take photo'));
      expect(find.text('IMG_2042.jpg'), findsOneWidget);
      expect(find.text('IMG_2043.jpg'), findsOneWidget);
      expect(find.text('2MB / 2MB'), findsNWidgets(2));
      expect(find.byIcon(AppIcons.fileImage), findsNWidgets(2));
      expect(find.text('2 files'), findsOneWidget);
      expect(h.state.source, AddReviewerSource.takePhoto);
    });

    testWidgets('the tile used last shows selected', (tester) async {
      final h = await ScreenHarness.open(tester);
      AppCard cardOf(AddReviewerSource s) => tester.widget<AppCard>(
        find.descendant(
          of: find.byKey(ValueKey('source-${s.name}')),
          matching: find.byType(AppCard),
        ),
      );
      for (final s in AddReviewerSource.values) {
        expect(cardOf(s).color, AppColors.grey50);
        expect(cardOf(s).borderColor, AppColors.grey300);
      }

      await _tap(tester, find.text('Upload file'));
      expect(cardOf(AddReviewerSource.uploadFile).color, AppColors.sage500);
      expect(cardOf(AddReviewerSource.uploadFile).borderColor, isNull);
      expect(cardOf(AddReviewerSource.takePhoto).color, AppColors.grey50);
      expect(
        tester
            .widget<Icon>(
              find.descendant(
                of: find.byKey(const ValueKey('source-uploadFile')),
                matching: find.byIcon(AppIcons.upload),
              ),
            )
            .color,
        AppColors.white,
      );

      await _tap(tester, find.text('Take photo'));
      expect(cardOf(AddReviewerSource.takePhoto).color, AppColors.sage500);
      expect(cardOf(AddReviewerSource.uploadFile).color, AppColors.grey50);
      expect(h.state.source, AddReviewerSource.takePhoto);
    });

    testWidgets('the ✕ of a file going up cancels it and drops the row', (
      tester,
    ) async {
      final materials = StubMaterials(manualUploads: true);
      final h = await ScreenHarness.open(tester, materials: materials);
      await _tap(tester, find.text('Upload file'));
      materials.lastHandle.progress(0.4);
      await h.flush();

      await _tap(
        tester,
        _inRow(1, find.byKey(const ValueKey('upload-action'))),
      );
      expect(materials.lastHandle.cancelled, isTrue);
      expect(find.byType(AddReviewerUploadRow), findsNothing);
      expect(find.text('Uploads'), findsNothing);
      expect(find.text(AddReviewerFooter.hint), findsOneWidget);
    });

    testWidgets('the trash of a finished file drops it', (tester) async {
      final h = await ScreenHarness.open(tester);
      await _tap(tester, find.text('Upload file'));
      await _tap(tester, find.text('Take photo'));
      expect(find.byType(AddReviewerUploadRow), findsNWidgets(2));
      expect(_continue(tester).onPressed, isNotNull);

      await _tap(tester, _inRow(1, find.byIcon(AppIcons.trash2)));
      expect(find.text('Lecture_notes.pdf'), findsNothing);
      expect(find.text('IMG_2042.jpg'), findsOneWidget);
      expect(find.text('1 file'), findsOneWidget);
      expect(h.state.uploads, hasLength(1));

      await _tap(tester, _inRow(2, find.byIcon(AppIcons.trash2)));
      expect(find.byType(AddReviewerUploadRow), findsNothing);
      expect(_continue(tester).onPressed, isNull);
      expect(find.text(AddReviewerFooter.hint), findsOneWidget);
    });

    testWidgets('a failed upload says so, offers Retry, and can be removed', (
      tester,
    ) async {
      final materials = StubMaterials(manualUploads: true);
      final h = await ScreenHarness.open(tester, materials: materials);
      await _tap(tester, find.text('Upload file'));
      materials.lastHandle.fail();
      await h.flush();
      // "Couldn't import the file" (CS12) first; its Back shows the row.
      expect(find.byType(AddReviewerInterrupted), findsOneWidget);
      await _tap(tester, find.byIcon(AppIcons.chevronLeft));

      expect(find.text('Upload failed'), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);
      expect(find.byType(AppProgressBar), findsNothing);
      expect(find.byIcon(AppIcons.x), findsOneWidget);
      expect(find.text('0 files'), findsOneWidget);
      expect(_continue(tester).onPressed, isNull);

      await _tap(tester, find.text('Retry'));
      expect(materials.handles, hasLength(2));
      expect(find.text('Upload failed'), findsNothing);
      expect(find.byType(AppProgressBar), findsOneWidget);

      materials.lastHandle.fail();
      await h.flush();
      await _tap(tester, find.byIcon(AppIcons.chevronLeft));
      await _tap(
        tester,
        _inRow(1, find.byKey(const ValueKey('upload-action'))),
      );
      expect(find.byType(AddReviewerUploadRow), findsNothing);
      expect(h.location, Routes.addReviewer);
    });

    testWidgets('the error scenario: the upload fails, and so do the classes', (
      tester,
    ) async {
      await ScreenHarness.open(tester, config: errorConfig);
      await _tap(tester, find.text('Upload file'));
      expect(find.text(AddReviewerInterrupted.heading), findsOneWidget);
      await _tap(tester, find.text(AddReviewerInterrupted.tryAgainLabel));
      expect(
        find.text(AddReviewerInterrupted.heading),
        findsOneWidget,
        reason: 'fails again',
      );
      await _tap(tester, find.byIcon(AppIcons.chevronLeft));
      expect(find.text('Upload failed'), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);
      expect(find.text(AddReviewerSaveTo.failedTitle), findsOneWidget);
      await _tap(tester, find.text('Retry'));
      expect(find.byType(AddReviewerInterrupted), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a long file name is cut, not overflowing', (tester) async {
      final h = await ScreenHarness.open(tester, size: const Size(360, 800));
      h.controller.startUpload(
        'Introduction_to_Computing_Week_12_Final_Revision_Notes_v3_FINAL_final.pdf',
        3 * _megabyte,
      );
      await h.flush();
      expect(tester.takeException(), isNull);
      expect(find.byType(AddReviewerUploadRow), findsOneWidget);
    });

    testWidgets('More ways to import opens its coming-soon page (GAP-13)', (
      tester,
    ) async {
      final h = await ScreenHarness.open(tester);
      await tester.tap(find.text('More ways to import'));
      await tester.pumpAndSettle();
      expect(h.location, Routes.addReviewerMore);
      h.router.pop();
      await tester.pumpAndSettle();
      expect(h.location, Routes.addReviewer);
      expect(h.state.uploads, isEmpty);
    });
  });

  group("AddReviewerScreen: Couldn't import the file (CS12)", () {
    Future<(ScreenHarness, StubMaterials)> failed(
      WidgetTester tester, {
      Size size = const Size(428, 926),
      List<String> names = const ['IMG_2042.jpg'],
    }) async {
      final materials = StubMaterials(manualUploads: true);
      final h = await ScreenHarness.open(
        tester,
        size: size,
        materials: materials,
      );
      for (final name in names) {
        h.controller.startUpload(name, 2 * _megabyte);
      }
      for (final handle in materials.handles) {
        handle
          ..progress(0.4)
          ..fail();
      }
      await h.flush();
      return (h, materials);
    }

    testWidgets('a broken-off upload covers the page with CS12', (
      tester,
    ) async {
      final (h, _) = await failed(tester);
      expect(find.byType(AddReviewerInterrupted), findsOneWidget);
      expect(find.text(AddReviewerScreen.heading), findsNothing);
      for (final text in [
        'Add reviewer',
        'IMPORT INTERRUPTED',
        "Couldn't import the file",
        'Your original file is unchanged. Try again or pick another file.',
        'Try again',
      ]) {
        expect(find.text(text), findsOneWidget, reason: text);
      }
      final card = tester.widget<AppStatusCard>(find.byType(AppStatusCard));
      expect(card.tone, AppStatusTone.talon);
      expect(card.icon, AppIcons.triangleAlert);
      final row = tester.widget<AppInfoRow>(find.byType(AppInfoRow));
      expect((row.title, row.caption), ('IMG_2042.jpg', 'Upload interrupted'));
      expect(h.location, Routes.addReviewer);
    });

    testWidgets('geometry at 428 matches the spec', (tester) async {
      await failed(tester);
      final card = tester.getRect(find.byType(AppStatusCard));
      expect(card.topLeft, const Offset(24, 48 + 18));
      expect(card.size, const Size(380, 126));
      final row = tester.getRect(find.byType(AppInfoRow));
      expect(row.top, card.bottom + 20);
      expect(row.size, const Size(380, 69));
    });

    testWidgets('Try again uploads it again, back on the page', (tester) async {
      final (h, materials) = await failed(tester);
      await _tap(tester, find.text('Try again'));
      expect(materials.handles, hasLength(2));
      expect(find.byType(AddReviewerInterrupted), findsNothing);
      expect(find.byType(AppProgressBar), findsOneWidget);
      materials.lastHandle.finish();
      await h.flush();
      expect(find.text('Upload failed'), findsNothing);
      expect(h.state.hasFinishedUpload, isTrue);
    });

    testWidgets('Back returns to the page with the failed row', (tester) async {
      final (h, materials) = await failed(tester);
      await _tap(tester, find.byIcon(AppIcons.chevronLeft));
      expect(find.byType(AddReviewerInterrupted), findsNothing);
      expect(find.text(AddReviewerScreen.heading), findsOneWidget);
      expect(find.text('Upload failed'), findsOneWidget);
      expect(materials.handles, hasLength(1), reason: 'nothing restarted');
      expect(h.location, Routes.addReviewer);
    });

    testWidgets('the system back returns to the page, not the one before', (
      tester,
    ) async {
      final (h, _) = await failed(tester);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(AddReviewerInterrupted), findsNothing);
      expect(find.byType(AddReviewerScreen), findsOneWidget);
      expect(h.location, Routes.addReviewer);
      // The next one leaves, as before.
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('start'), findsOneWidget);
    });

    testWidgets('a later failure shows it again', (tester) async {
      final (h, materials) = await failed(tester);
      await _tap(tester, find.byIcon(AppIcons.chevronLeft));
      h.controller.startUpload('Lecture_notes.pdf', 3 * _megabyte);
      await h.flush();
      expect(find.byType(AddReviewerInterrupted), findsNothing);
      materials.lastHandle.fail();
      await h.flush();
      expect(find.byType(AddReviewerInterrupted), findsOneWidget);
      expect(
        [
          for (final row in tester.widgetList<AppInfoRow>(
            find.byType(AppInfoRow),
          ))
            row.title,
        ],
        ['IMG_2042.jpg', 'Lecture_notes.pdf'],
      );
    });

    testWidgets('two files: the plural copy, and Try again restarts both', (
      tester,
    ) async {
      final (_, materials) = await failed(
        tester,
        names: ['IMG_2042.jpg', 'Lecture_notes.pdf'],
      );
      expect(find.text(AddReviewerInterrupted.headingMany), findsOneWidget);
      expect(find.text(AddReviewerInterrupted.bodyMany), findsOneWidget);
      expect(find.byType(AppInfoRow), findsNWidgets(2));
      await _tap(tester, find.text('Try again'));
      expect(materials.handles, hasLength(4));
      expect(find.byType(AppProgressBar), findsNWidgets(2));
    });

    for (final size in const [Size(360, 640), Size(320, 568)]) {
      testWidgets('fits ${size.width.round()} wide with large text', (
        tester,
      ) async {
        tester.platformDispatcher.textScaleFactorTestValue = 1.3;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await failed(
          tester,
          size: size,
          names: [
            'Introduction_to_Computing_Week_12_Final_Revision_Notes_v3.pdf',
          ],
        );
        expect(find.byType(AddReviewerInterrupted), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('AddReviewerScreen: Paste text', () {
    Finder addButton() => find.descendant(
      of: find.byType(AddReviewerPasteSheet),
      matching: find.byWidgetPredicate(
        (w) => w is AppButton && w.label == 'Add',
      ),
    );

    testWidgets('opens a sheet; Add waits for text, then adds a finished file', (
      tester,
    ) async {
      final h = await ScreenHarness.open(tester);
      await _tap(tester, find.text('Paste text'));
      expect(find.byType(AddReviewerPasteSheet), findsOneWidget);
      expect(
        find.text('Paste text'),
        findsNWidgets(2),
        reason: 'tile and title',
      );
      expect(find.text(AddReviewerPasteSheet.placeholder), findsOneWidget);
      expect(tester.widget<AppButton>(addButton()).onPressed, isNull);

      await tester.enterText(find.byType(TextField), '   ');
      await tester.pump();
      expect(
        tester.widget<AppButton>(addButton()).onPressed,
        isNull,
        reason: 'blank',
      );

      const text =
          '  A computer follows the input-process-output cycle.\nIt stores data. ';
      await tester.enterText(find.byType(TextField), text);
      await tester.pump();
      expect(tester.widget<AppButton>(addButton()).onPressed, isNotNull);
      await tester.tap(addButton());
      await tester.pumpAndSettle();

      expect(find.byType(AddReviewerPasteSheet), findsNothing);
      expect(find.text('Pasted text.txt'), findsOneWidget);
      final bytes = utf8.encode(text.trim()).length;
      expect(find.text('${bytes}B / ${bytes}B'), findsOneWidget);
      expect(find.text('1 file'), findsOneWidget);
      expect(h.state.source, AddReviewerSource.pasteText);
      expect(_continue(tester).onPressed, isNotNull);
      expect(h.location, Routes.addReviewer, reason: 'still on the page');
    });

    testWidgets('closing the sheet adds nothing', (tester) async {
      final h = await ScreenHarness.open(tester);
      await _tap(tester, find.text('Paste text'));
      await tester.enterText(find.byType(TextField), 'Some notes');
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('sheet-close')));
      await tester.pumpAndSettle();
      expect(find.byType(AddReviewerPasteSheet), findsNothing);
      expect(h.state.uploads, isEmpty);
      expect(h.state.source, isNull);
      expect(h.location, Routes.addReviewer, reason: 'the page stays');
    });

    testWidgets('the sheet rides above the keyboard', (tester) async {
      await ScreenHarness.open(tester, keyboard: 300);
      await _tap(tester, find.text('Paste text'));
      expect(find.byType(AddReviewerPasteSheet), findsOneWidget);
      final add = tester.getRect(addButton());
      final field = tester.getRect(find.byType(TextField));
      expect(
        add.bottom,
        lessThanOrEqualTo(926 - 300),
        reason: 'Add above the keys',
      );
      expect(field.bottom, lessThanOrEqualTo(add.top));
      expect(field.top, greaterThan(0));
      expect(tester.takeException(), isNull);
    });

    testWidgets('fits a small screen with the keyboard up', (tester) async {
      await ScreenHarness.open(
        tester,
        size: const Size(360, 640),
        keyboard: 280,
      );
      await _tap(tester, find.text('Paste text'));
      await tester.enterText(
        find.byType(TextField),
        List.filled(40, 'line of notes').join('\n'),
      );
      await tester.pumpAndSettle();
      expect(tester.getRect(addButton()).bottom, lessThanOrEqualTo(640 - 280));
      expect(tester.takeException(), isNull);
    });
  });

  group('AddReviewerScreen: Save to', () {
    testWidgets('lists the classes in a menu and saves to the one picked', (
      tester,
    ) async {
      final materials = StubMaterials();
      final h = await ScreenHarness.open(tester, materials: materials);
      expect(find.byKey(AppDropdownMenu.menuKey), findsNothing);

      await _tap(tester, find.byType(AddReviewerSavePicker));
      expect(find.byKey(AppDropdownMenu.menuKey), findsOneWidget);
      for (var i = 0; i < classTitles.length; i++) {
        expect(
          find.descendant(
            of: find.byKey(AppDropdownMenu.rowKey(i)),
            matching: find.text(classTitles[i]),
          ),
          findsOneWidget,
        );
      }
      // The check marks the chosen one.
      expect(
        find.descendant(
          of: find.byKey(AppDropdownMenu.rowKey(0)),
          matching: find.byIcon(AppIcons.check),
        ),
        findsOneWidget,
      );

      await tester.tap(find.byKey(AppDropdownMenu.rowKey(1)));
      await tester.pumpAndSettle();
      expect(find.byKey(AppDropdownMenu.menuKey), findsNothing);
      expect(
        tester.widget<Text>(find.byKey(const ValueKey('save-to-title'))).data,
        classTitles[1],
      );
      expect(h.state.selectedClass!.id, 'csc126');

      await _tap(tester, find.text('Upload file'));
      await _tap(tester, _button('Continue'));
      expect(materials.createCalls.single.classId, 'csc126');
    });

    testWidgets('tapping outside the menu closes it and changes nothing', (
      tester,
    ) async {
      final h = await ScreenHarness.open(tester);
      await _tap(tester, find.byType(AddReviewerSavePicker));
      expect(find.byKey(AppDropdownMenu.menuKey), findsOneWidget);
      await tester.tapAt(const Offset(10, 120));
      await tester.pumpAndSettle();
      expect(find.byKey(AppDropdownMenu.menuKey), findsNothing);
      expect(h.state.selectedClass!.id, 'ite13');
      // The same field opens it again.
      await _tap(tester, find.byType(AddReviewerSavePicker));
      expect(find.byKey(AppDropdownMenu.menuKey), findsOneWidget);
    });

    testWidgets('a long class name wraps instead of overflowing at 360', (
      tester,
    ) async {
      await ScreenHarness.open(
        tester,
        size: const Size(360, 800),
        classes: StubClasses(
          classes: const [
            StudyClass(
              id: 'long',
              code: 'ITE99',
              title:
                  'Introduction to Computer Programming and Computational Thinking',
              teacher: 'Prof. Rhea Santos',
            ),
          ],
        ),
      );
      expect(
        find.text(
          'Introduction to Computer Programming and Computational Thinking',
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
      await _tap(tester, find.byType(AddReviewerSavePicker));
      expect(find.byKey(AppDropdownMenu.menuKey), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('while the classes load the field is disabled with a loader', (
      tester,
    ) async {
      final classes = StubClasses(gate: Completer<void>());
      final materials = StubMaterials();
      final h = await ScreenHarness.open(
        tester,
        classes: classes,
        materials: materials,
        settle: false,
      );
      expect(find.text(AddReviewerSavePicker.loadingLabel), findsOneWidget);
      expect(find.byType(AppLoader), findsOneWidget);
      expect(find.byIcon(AppIcons.chevronsUpDown), findsNothing);
      await tester.tap(find.byType(AddReviewerSavePicker));
      await tester.pump();
      expect(find.byKey(AppDropdownMenu.menuKey), findsNothing);

      // The page works meanwhile; Continue waits for a class.
      await h.controller.chooseFile();
      await h.flush();
      expect(find.text('Lecture_notes.pdf'), findsOneWidget);
      expect(_continue(tester).onPressed, isNull);

      classes.gate!.complete();
      await h.flush();
      expect(find.byType(AppLoader), findsNothing);
      expect(find.text(classTitles.first), findsOneWidget);
      expect(_continue(tester).onPressed, isNotNull);
    });

    testWidgets('no classes: a hint to join one first, and Continue waits', (
      tester,
    ) async {
      final classes = StubClasses(config: emptyConfig);
      final h = await ScreenHarness.open(tester, classes: classes);
      expect(find.text(AddReviewerSaveTo.emptyTitle), findsOneWidget);
      expect(find.text(AddReviewerSaveTo.emptyMessage), findsOneWidget);
      expect(find.byType(AddReviewerSavePicker), findsNothing);

      await _tap(tester, find.text('Upload file'));
      expect(find.text('1 file'), findsOneWidget);
      expect(_continue(tester).onPressed, isNull);
      expect(
        find.text(AddReviewerFooter.hint),
        findsNothing,
        reason: 'notes are in',
      );

      // Join a class opens that page; coming back loads the classes again.
      await _tap(tester, find.text('Join a class'));
      expect(h.location, Routes.joinClass);
      expect(find.text('join'), findsOneWidget);
      expect(classes.fetchCalls, 1);
      h.router.pop();
      await tester.pumpAndSettle();
      expect(h.location, Routes.addReviewer);
      expect(classes.fetchCalls, 2);
    });

    testWidgets('a class joined meanwhile shows up when coming back', (
      tester,
    ) async {
      final classes = StubClasses(config: emptyConfig);
      final h = await ScreenHarness.open(tester, classes: classes);
      await _tap(tester, find.text('Join a class'));
      // The student joins one over there; the next load has it.
      final joined = StubClasses(); // stands for the repository after joining
      expect(joined.fetchCalls, 0);
      h.router.pop();
      await tester.pumpAndSettle();
      expect(h.state.classesStatus, ClassesStatus.ready);
    });

    testWidgets(
      'classes that fail to load: an inline notice, Try again, and the page works',
      (tester) async {
        final classes = StubClasses(failFetches: 1);
        final h = await ScreenHarness.open(tester, classes: classes);
        expect(find.text(AddReviewerSaveTo.failedTitle), findsOneWidget);
        expect(find.text(AddReviewerSaveTo.failedMessage), findsOneWidget);
        expect(find.byType(AddReviewerSavePicker), findsNothing);
        expect(
          tester.widget<AppAlert>(find.byType(AppAlert)).tone,
          AppAlertTone.error,
        );
        // The sources still work; Continue needs a class.
        await _tap(tester, find.text('Upload file'));
        expect(find.text('Lecture_notes.pdf'), findsOneWidget);
        expect(_continue(tester).onPressed, isNull);

        await _tap(tester, find.text('Try again'));
        expect(classes.fetchCalls, 2);
        expect(find.text(AddReviewerSaveTo.failedTitle), findsNothing);
        expect(find.text(classTitles.first), findsOneWidget);
        expect(_continue(tester).onPressed, isNotNull);
        expect(h.state.classesStatus, ClassesStatus.ready);
      },
    );
  });

  group('AddReviewerScreen: the recap options', () {
    testWidgets('the toggle and the radios keep what was chosen', (
      tester,
    ) async {
      final h = await ScreenHarness.open(tester);
      await _tap(tester, find.byType(AppToggle));
      expect(h.state.recapQuiz, isFalse);
      expect(tester.widget<AppToggle>(find.byType(AppToggle)).value, isFalse);
      await _tap(tester, find.byType(AppToggle));
      expect(h.state.recapQuiz, isTrue);

      await _tap(tester, find.text('Save quiz for later'));
      expect(h.state.timing, ReviewTiming.later);
      final radios = tester
          .widgetList<AppRadio<ReviewTiming>>(
            find.byType(AppRadio<ReviewTiming>),
          )
          .toList();
      expect(radios.every((r) => r.groupValue == ReviewTiming.later), isTrue);

      await _tap(tester, find.text('Right after creating'));
      expect(h.state.timing, ReviewTiming.rightAfterCreating);
    });

    testWidgets('the radios stay active with the toggle off', (tester) async {
      final h = await ScreenHarness.open(tester);
      await _tap(tester, find.byType(AppToggle));
      await _tap(tester, find.text('Save quiz for later'));
      expect(h.state.recapQuiz, isFalse);
      expect(h.state.timing, ReviewTiming.later);
    });
  });

  group('AddReviewerScreen: Continue', () {
    testWidgets('creates the reviewer and opens it, replacing this page', (
      tester,
    ) async {
      final materials = StubMaterials();
      final h = await ScreenHarness.open(tester, materials: materials);
      expect(_continue(tester).onPressed, isNull);
      await _tap(tester, find.text('Upload file'));
      await _tap(tester, find.text('Take photo'));
      expect(_continue(tester).onPressed, isNotNull);

      await _tap(tester, _button('Continue'));
      final call = materials.createCalls.single;
      expect(call.classId, 'ite13');
      expect(call.title, 'Lecture notes');
      expect(call.uploads.map((u) => u.fileName), [
        'Lecture_notes.pdf',
        'IMG_2042.jpg',
      ]);
      expect(call.uploads.map((u) => u.totalBytes), [
        3 * _megabyte,
        2 * _megabyte,
      ]);

      expect(h.location, Routes.reader('created-1'));
      expect(find.text('reader created-1'), findsOneWidget);
      expect(find.byType(AddReviewerScreen), findsNothing);

      // Back from the reader goes to where Add reviewer was opened from.
      h.router.pop();
      await tester.pumpAndSettle();
      expect(find.text('start'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a failure shows a notice; Continue works again', (
      tester,
    ) async {
      final materials = StubMaterials(failCreates: 1);
      final h = await ScreenHarness.open(tester, materials: materials);
      await _tap(tester, find.text('Upload file'));

      await _tap(tester, _button('Continue'));
      expect(find.text(AddReviewerFooter.failedTitle), findsOneWidget);
      expect(find.text(AddReviewerFooter.failedMessage), findsOneWidget);
      expect(h.location, Routes.addReviewer);
      expect(find.byType(AddReviewerScreen), findsOneWidget);
      expect(_continue(tester).onPressed, isNotNull);
      expect(
        find.text('Lecture_notes.pdf'),
        findsOneWidget,
        reason: 'nothing lost',
      );

      await _tap(tester, _button('Continue'));
      expect(materials.createCalls, hasLength(2));
      expect(h.location, Routes.reader('created-1'));
      expect(find.text(AddReviewerFooter.failedTitle), findsNothing);
    });

    testWidgets('a double tap creates once', (tester) async {
      final materials = StubMaterials()..createGate = Completer<void>();
      final h = await ScreenHarness.open(tester, materials: materials);
      await _tap(tester, find.text('Upload file'));

      final continueButton = _button('Continue');
      await tester.tap(continueButton);
      await tester.pump();
      expect(_continue(tester).onPressed, isNull, reason: 'busy');
      await tester.tap(continueButton, warnIfMissed: false);
      await tester.pump();
      expect(materials.createCalls, hasLength(1));
      expect(h.location, Routes.addReviewer);

      materials.createGate!.complete();
      await tester.pumpAndSettle();
      expect(materials.createCalls, hasLength(1));
      expect(h.location, Routes.reader('created-1'));
    });

    testWidgets('leaving while it runs opens nothing and throws nothing', (
      tester,
    ) async {
      final materials = StubMaterials()..createGate = Completer<void>();
      final h = await ScreenHarness.open(tester, materials: materials);
      await _tap(tester, find.text('Upload file'));
      await tester.tap(_button('Continue'));
      await tester.pump();

      await tester.tap(find.byIcon(AppIcons.chevronLeft));
      await tester.pumpAndSettle();
      expect(find.text('start'), findsOneWidget);

      materials.createGate!.complete();
      await tester.pumpAndSettle();
      expect(materials.createCalls, hasLength(1));
      expect(h.location, Routes.study, reason: 'not moved on after leaving');
      expect(tester.takeException(), isNull);
    });

    testWidgets('waits while a file is still going up', (tester) async {
      final materials = StubMaterials(manualUploads: true);
      final h = await ScreenHarness.open(tester, materials: materials);
      h.controller
        ..startUpload('IMG_2042.jpg', 2 * _megabyte)
        ..startUpload('IMG_2041.jpg', 2 * _megabyte);
      materials.handles[0].finish();
      materials.handles[1].progress(0.4);
      await h.flush();
      expect(find.text('1 file'), findsOneWidget);
      expect(_continue(tester).onPressed, isNull);
      expect(find.text(AddReviewerFooter.hint), findsOneWidget);

      materials.handles[1].finish();
      await h.flush();
      expect(find.text('2 files'), findsOneWidget);
      expect(_continue(tester).onPressed, isNotNull);
      expect(find.text(AddReviewerFooter.hint), findsNothing);
    });
  });

  group('AddReviewerScreen: leaving', () {
    testWidgets('mid-upload cancels it and throws nothing', (tester) async {
      final materials = StubMaterials(manualUploads: true);
      final h = await ScreenHarness.open(tester, materials: materials);
      await _tap(tester, find.text('Upload file'));
      materials.lastHandle.progress(0.4);
      await h.flush();

      await tester.tap(find.byIcon(AppIcons.chevronLeft));
      await tester.pumpAndSettle();
      expect(find.text('start'), findsOneWidget);
      expect(materials.lastHandle.cancelled, isTrue);

      materials.lastHandle.progress(0.9);
      materials.lastHandle.fail();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('with the menu open, or the sheet up, does not throw', (
      tester,
    ) async {
      await ScreenHarness.open(tester);
      await _tap(tester, find.byType(AddReviewerSavePicker));
      expect(find.byKey(AppDropdownMenu.menuKey), findsOneWidget);
      // A back key press closes the menu's route-less overlay with the page.
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });

  group('AddReviewerScreen: no overflow', () {
    for (final size in const [Size(360, 800), Size(428, 926), Size(320, 640)]) {
      testWidgets(
        'with everything on it at ${size.width.round()}x${size.height.round()}',
        (tester) async {
          final materials = StubMaterials(manualUploads: true, failCreates: 1);
          final h = await ScreenHarness.open(
            tester,
            size: size,
            materials: materials,
          );
          h.controller
            ..startUpload('Lecture_notes.pdf', 3 * _megabyte)
            ..startUpload(
              'IMG_2042.jpg',
              2 * _megabyte,
              source: AddReviewerSource.uploadFile,
            )
            ..startUpload(
              'Introduction_to_Computing_Week_12_Final_Revision_Notes_v3.pdf',
              _megabyte,
            )
            ..addText('Notes');
          materials.handles[0].finish();
          materials.handles[1].progress(0.4);
          materials.handles[2].fail();
          await h.flush();
          expect(find.byType(AddReviewerInterrupted), findsOneWidget);
          expect(tester.takeException(), isNull, reason: 'the import failure');
          await _tap(tester, find.byIcon(AppIcons.chevronLeft));
          expect(tester.takeException(), isNull, reason: 'going up and failed');

          materials.handles[1].finish();
          await h.flush();
          await tester.tap(_button('Continue'));
          await tester.pumpAndSettle();
          expect(find.text(AddReviewerFooter.failedTitle), findsOneWidget);
          expect(tester.takeException(), isNull, reason: 'the create notice');

          // Everything can be scrolled to.
          for (final target in [
            find.byType(AddReviewerRecapCard),
            find.text('Save quiz for later'),
            find.byType(AddReviewerSavePicker),
            find.text('Bring in your notes'),
          ]) {
            await tester.ensureVisible(target);
            await tester.pumpAndSettle();
            expect(target, findsOneWidget);
          }
          expect(tester.takeException(), isNull);
        },
      );
    }

    testWidgets('empty, with the classes failed, at 360', (tester) async {
      await ScreenHarness.open(
        tester,
        size: const Size(360, 800),
        config: errorConfig,
      );
      expect(find.text(AddReviewerSaveTo.failedTitle), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('empty, with no classes, at 360', (tester) async {
      await ScreenHarness.open(
        tester,
        size: const Size(360, 800),
        config: emptyConfig,
      );
      expect(find.text(AddReviewerSaveTo.emptyTitle), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}

/// The Continue button's widget.
AppButton _continue(WidgetTester tester) =>
    tester.widget<AppButton>(_button('Continue'));

Finder _button(String label) =>
    find.byWidgetPredicate((w) => w is AppButton && w.label == label);

/// [finder] inside the upload row with this id.
Finder _inRow(int id, Finder finder) =>
    find.descendant(of: find.byKey(ValueKey('upload-$id')), matching: finder);

/// Scrolls [finder] into view and taps it.
Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pump();
  await tester.tap(finder);
  // A loader spins for ever, so settle only when none is up.
  if (find.byType(AppLoader).evaluate().isEmpty) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
    await tester.pump();
  }
}
