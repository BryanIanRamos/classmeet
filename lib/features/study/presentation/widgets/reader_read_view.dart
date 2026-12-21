import 'package:flutter/material.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/feedback/app_alert.dart';
import '../../../../core/widgets/feedback/empty_state.dart';
import '../../../../data/models/reader.dart';
import '../../application/reader_controller.dart';
import 'reader_paragraph.dart';
import 'reader_selection_toolbar.dart';
import 'reviewer_photo.dart';

/// A sentence the student picked in Read mode.
typedef ReaderPick = ({String sectionId, TextRange range, String text});

/// The reader's Read mode (frame 87): "Section 1 of 2", then the sections,
/// each a S1 title ("1.1 What is a computer?") over its B3 paragraphs.
///
/// "Section N of M" names the section at the top of the view and follows the
/// scroll. Tapping a sentence picks it: it moves onto a Plume-50 band with
/// the toolbar above it ([ReaderSelectionToolbar]); tapping it again, or
/// anywhere off the text, lets it go. A toolbar action also lets it go.
/// Highlighted text has a Plume-50 background (the band of frame 87); a
/// highlight that could not be saved shows a notice above the text.
///
/// A written reviewer's photos (D-42) sit between the paragraphs where the
/// student put them, 8 apart like paragraphs; a tap opens one full screen.
///
/// Sizes (spec 87): the line and the text are 12 in from the page's content
/// edge, 12 above and below "Section N of M", 12 between sections, 4 under a
/// section title and 8 between paragraphs.
class ReaderReadView extends StatefulWidget {
  const ReaderReadView({
    super.key,
    required this.state,
    required this.onAction,
    required this.onDismissError,
  });

  final ReaderState state;

  /// A toolbar button was tapped for [pick].
  final Future<void> Function(ExplainAction action, ReaderPick pick) onAction;

  /// Closes the "could not save" notice.
  final VoidCallback onDismissError;

  /// Inset of the line and the text from the page's content edge.
  static const inset = AppSpacing.sm;

  /// Space between two sections.
  static const sectionGap = AppSpacing.sm;

  /// Space under a section title.
  static const titleGap = AppSpacing.xxs;

  /// Space between two paragraphs.
  static const paragraphGap = AppSpacing.xs;

  /// "Photo 1 of section 2", read by screen readers.
  static String photoLabelOf(int photo, String section) =>
      'Photo $photo of section $section';

  static ValueKey<String> photoKeyOf(String sectionId, int photo) =>
      ValueKey('reader-photo-$sectionId-$photo');

  @override
  State<ReaderReadView> createState() => _ReaderReadViewState();
}

class _ReaderReadViewState extends State<ReaderReadView> {
  final _viewKey = GlobalKey();
  final _sectionKeys = <String, GlobalKey>{};
  ReaderPick? _pick;
  int _current = 0;

  GlobalKey _keyFor(String sectionId) =>
      _sectionKeys.putIfAbsent(sectionId, GlobalKey.new);

  void _onSentenceTap(ReaderSection section, TextRange range) {
    setState(() {
      final same = _pick?.sectionId == section.id && _pick?.range == range;
      _pick = same
          ? null
          : (
              sectionId: section.id,
              range: range,
              text: section.text.substring(range.start, range.end),
            );
    });
  }

  void _clearPick() {
    if (_pick != null) setState(() => _pick = null);
  }

  /// Explain keeps the pick and its toolbar under its sheet (91); the pick
  /// goes when the sheet closes. The other actions (Example opens a page,
  /// CS11) let it go at once.
  Future<void> _onAction(ExplainAction action) async {
    final pick = _pick;
    if (pick == null) return;
    final opensSheet = action == ExplainAction.explain;
    if (!opensSheet) _clearPick();
    await widget.onAction(action, pick);
    if (mounted && opensSheet && _pick == pick) _clearPick();
  }

  /// Finds the section at the top of the view.
  bool _onScroll(ScrollNotification notification) {
    final view = _viewKey.currentContext?.findRenderObject() as RenderBox?;
    if (view == null || !view.attached) return false;
    final top = view.localToGlobal(Offset.zero).dy;
    var current = 0;
    final sections = widget.state.sections;
    for (var i = 0; i < sections.length; i++) {
      final box =
          _sectionKeys[sections[i].id]?.currentContext?.findRenderObject()
              as RenderBox?;
      if (box == null || !box.attached) continue;
      if (box.localToGlobal(Offset.zero).dy <= top + 1) current = i;
    }
    if (current != _current) setState(() => _current = current);
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final sections = widget.state.sections;
    if (sections.isEmpty) {
      return const Center(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(AppSpacing.md),
          child: EmptyState(
            title: 'Nothing to read yet',
            message: 'This reviewer has no content yet.',
          ),
        ),
      );
    }
    final current = _current.clamp(0, sections.length - 1);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.all(ReaderReadView.inset),
          child: Text(
            'Section ${current + 1} of ${sections.length}',
            style: AppTypography.b3.copyWith(color: colors.textSecondary),
          ),
        ),
        if (widget.state.highlightFailed)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.xs),
            child: AppAlert(
              title: 'Could not save the highlight',
              message: 'Something went wrong. Please try again.',
              tone: AppAlertTone.error,
              icon: AppIcons.circleX,
              onClose: widget.onDismissError,
            ),
          ),
        Expanded(
          child: NotificationListener<ScrollNotification>(
            onNotification: _onScroll,
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onTap: _clearPick,
              // Clearing a pick is no action for a screen reader (13.3).
              excludeFromSemantics: true,
              child: SingleChildScrollView(
                key: _viewKey,
                padding: EdgeInsets.fromLTRB(
                  ReaderReadView.inset,
                  ReaderReadView.inset,
                  ReaderReadView.inset,
                  ReaderReadView.inset + MediaQuery.paddingOf(context).bottom,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = 0; i < sections.length; i++) ...[
                      if (i > 0)
                        const SizedBox(height: ReaderReadView.sectionGap),
                      _section(context, sections[i]),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _section(BuildContext context, ReaderSection section) {
    final colors = context.colors;
    final highlights = [
      for (final h in widget.state.highlightsIn(section.id))
        TextRange(start: h.start, end: h.end),
    ];
    final pick = _pick?.sectionId == section.id ? _pick : null;
    var offset = 0;
    final paragraphs = <Widget>[];
    var photo = 0;
    void addPhotos(int upTo) {
      while (photo < section.photos.length &&
          (section.photos[photo].after <= upTo ||
              upTo >= section.paragraphs.length)) {
        final path = section.photos[photo].path;
        if (paragraphs.isNotEmpty) {
          paragraphs.add(const SizedBox(height: ReaderReadView.paragraphGap));
        }
        paragraphs.add(
          ReviewerPhotoImage(
            key: ReaderReadView.photoKeyOf(section.id, photo),
            path: path,
            semanticLabel: ReaderReadView.photoLabelOf(
              photo + 1,
              section.number,
            ),
            onTap: () => showReviewerPhoto(context, path),
          ),
        );
        photo++;
      }
    }

    for (var i = 0; i < section.paragraphs.length; i++) {
      addPhotos(i);
      final text = section.paragraphs[i];
      if (paragraphs.isNotEmpty) {
        paragraphs.add(const SizedBox(height: ReaderReadView.paragraphGap));
      }
      paragraphs.add(
        ReaderParagraph(
          text: text,
          offset: offset,
          highlights: highlights,
          styles: section.styles,
          selected: pick?.range,
          toolbar: ReaderSelectionToolbar(onAction: _onAction),
          onSentenceTap: (range) => _onSentenceTap(section, range),
        ),
      );
      offset += text.length + ReaderSection.paragraphBreak.length;
    }
    addPhotos(section.paragraphs.length);
    return Column(
      key: _keyFor(section.id),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            '${section.number} ${section.title}',
            style: AppTypography.s1.copyWith(color: colors.textPrimary),
          ),
        ),
        const SizedBox(height: ReaderReadView.titleGap),
        ...paragraphs,
      ],
    );
  }
}
