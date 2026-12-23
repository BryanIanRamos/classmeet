import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/display/app_info_row.dart';
import '../../../../core/widgets/display/section_header.dart';
import '../../../../core/widgets/layout/app_sheet.dart';
import '../../../../core/widgets/navigation/app_navbar_top.dart';
import '../../../../data/repositories/repository_exception.dart';
import '../../../friends/presentation/widgets/text_entry_sheet.dart';
import '../../application/add_reviewer_controller.dart';
import '../widgets/add_reviewer_footer.dart';
import '../widgets/add_reviewer_interrupted.dart';
import '../widgets/add_reviewer_more_ways.dart';
import '../widgets/add_reviewer_recap_card.dart';
import '../widgets/add_reviewer_save_to.dart';
import '../widgets/add_reviewer_source_tiles.dart';
import '../widgets/add_reviewer_uploads_section.dart';

/// Add reviewer (frame 86, `/study/add`): bring notes in, choose the class to
/// save them to and the recap options, then Continue.
///
/// "Bring in your notes" has three source tiles. Take photo opens the camera
/// and Upload file the file chooser (task 10.3), and what is picked starts
/// uploading; Paste text opens the reviewer editor (D-41), where typed or
/// pasted notes are kept.
/// "More ways to import" opens "Import from a link" under it (GAP-13): a
/// sheet takes the link, which then comes in under "Uploads" like a file. Every file gets a row
/// under "Uploads" with its progress, a ✕ to cancel it, and a trash once it is
/// done; the tile used last shows selected.
///
/// "Save to" lists the student's classes, the first one by default; with none,
/// it says to join a class first (and links to it), and a failed load is shown
/// inline with "Try again" so uploading still works. "Just had class?" and the
/// review timing are only remembered (GAP-31: nothing acts on them before the
/// AI phases).
///
/// Continue is pinned under the page. It waits for one finished file, no file
/// still going up and a class, with "Select or import notes to continue" under
/// it until the files are done. It creates the reviewer from the finished files
/// and replaces this screen with the reader on it; a failure shows an error
/// notice above the button and Continue works again. The page scrolls above
/// the pinned footer; the keyboard of the paste sheet does not squeeze it.
///
/// When an upload breaks off, "Couldn't import the file" (v2 CS12,
/// [AddReviewerInterrupted]) covers the page: Try again uploads the failed
/// files again, and Back (the bar's or the system's) returns to the page,
/// where the failed rows keep their Retry and ✕.
class AddReviewerScreen extends ConsumerStatefulWidget {
  const AddReviewerScreen({super.key});

  static const title = 'Add reviewer';
  static const heading = 'Bring in your notes';
  static const subheading = 'Choose where your study material comes from.';

  /// "More ways to import" (GAP-13): a link to a doc, deck or page.
  static const linkTitle = 'Import from a link';
  static const linkCaption = 'Google Docs, Slides or a web page';
  static const linkLabel = 'Link';
  static const linkPlaceholder = 'https://…';
  static const linkAction = 'Import';
  static const linkInvalid = 'Enter a link that starts with https://';
  static const linkSampleLabel = 'Use a sample link';
  static const linkSample =
      'https://docs.google.com/document/d/ite13-week-3-notes';
  static const linkKey = Key('add-reviewer-link');

  @override
  ConsumerState<AddReviewerScreen> createState() => _AddReviewerScreenState();
}

class _AddReviewerScreenState extends ConsumerState<AddReviewerScreen> {
  AddReviewerController get _controller =>
      ref.read(addReviewerControllerProvider.notifier);

  void _selectSource(AddReviewerSource source) {
    switch (source) {
      case AddReviewerSource.takePhoto:
        unawaited(_controller.takePhoto());
      case AddReviewerSource.uploadFile:
        unawaited(_controller.chooseFile());
      case AddReviewerSource.pasteText:
        unawaited(_pasteText());
    }
  }

  /// Typed or pasted notes are written in the reviewer editor (D-41).
  Future<void> _pasteText() => context.push<void>(Routes.writeReviewer);

  /// "More ways to import" is open.
  bool _moreOpen = false;

  /// "Import from a link": a sheet takes the link, which then comes in
  /// like a file.
  Future<void> _importLink() async {
    final link = await showAppSheet<String>(
      context,
      builder: (_) => TextEntrySheet<String>(
        title: AddReviewerScreen.linkTitle,
        label: AddReviewerScreen.linkLabel,
        placeholder: AddReviewerScreen.linkPlaceholder,
        actionLabel: AddReviewerScreen.linkAction,
        failedText: AddReviewerScreen.linkInvalid,
        sampleLabel: AddReviewerScreen.linkSampleLabel,
        sampleValue: AddReviewerScreen.linkSample,
        capitalization: TextCapitalization.none,
        submit: (text) async {
          if (!AddReviewerController.isLink(text)) {
            throw const RepositoryException('Not a link');
          }
          return text.trim();
        },
      ),
    );
    if (link == null || !mounted) return;
    _controller.importLink(link);
  }

  Future<void> _continue() async {
    final material = await _controller.create();
    if (material == null || !mounted) return;
    // The form is done: Back from the reader goes to where this was opened.
    context.pushReplacement(Routes.reader(material.id));
  }

  Future<void> _joinClass() async {
    await context.push(Routes.joinClass);
    if (!mounted) return;
    _controller.reloadClasses();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(addReviewerControllerProvider);
    final interrupted = state.showsInterruption;
    return PopScope(
      canPop: !interrupted,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _controller.dismissInterruption();
      },
      child: interrupted
          ? AddReviewerInterrupted(
              fileNames: [for (final u in state.failedUploads) u.fileName],
              onTryAgain: _controller.retryFailed,
              onBack: _controller.dismissInterruption,
            )
          : _page(state),
    );
  }

  Widget _page(AddReviewerState state) {
    return Scaffold(
      backgroundColor: context.colors.surfaceWhite,
      // The page has no field.
      resizeToAvoidBottomInset: false,
      body: Column(
        children: [
          SafeArea(
            bottom: false,
            child: AppNavbarTop(
              title: AddReviewerScreen.title,
              onBack: () => Navigator.maybePop(context),
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              // The page's 16; the sections add the rest of their own.
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SectionHeader(
                    title: AddReviewerScreen.heading,
                    subtitle: AddReviewerScreen.subheading,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AddReviewerSourceTiles(
                    selected: state.source,
                    onSelect: _selectSource,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  AddReviewerMoreWays(
                    expanded: _moreOpen,
                    onTap: () => setState(() => _moreOpen = !_moreOpen),
                  ),
                  if (_moreOpen) ...[
                    const SizedBox(height: AppSpacing.xs),
                    AppInfoRow(
                      key: AddReviewerScreen.linkKey,
                      title: AddReviewerScreen.linkTitle,
                      caption: AddReviewerScreen.linkCaption,
                      onTap: _importLink,
                    ),
                  ],
                  const SizedBox(height: AppSpacing.sm),
                  if (state.uploads.isNotEmpty) ...[
                    AddReviewerUploadsSection(
                      uploads: state.uploads,
                      onRemove: _controller.remove,
                      onRetry: _controller.retry,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                  ],
                  AddReviewerSaveTo(
                    status: state.classesStatus,
                    classes: state.classes,
                    selectedId: state.selectedClass?.id,
                    onSelected: _controller.selectClass,
                    onRetry: _controller.reloadClasses,
                    onJoin: _joinClass,
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  AddReviewerRecapCard(
                    recapQuiz: state.recapQuiz,
                    timing: state.timing,
                    onRecapChanged: _controller.setRecapQuiz,
                    onTimingChanged: _controller.setTiming,
                  ),
                ],
              ),
            ),
          ),
          AddReviewerFooter(
            onContinue: state.canContinue ? _continue : null,
            showHint: state.waitingForNotes,
            failed: state.createFailed,
          ),
        ],
      ),
    );
  }
}
