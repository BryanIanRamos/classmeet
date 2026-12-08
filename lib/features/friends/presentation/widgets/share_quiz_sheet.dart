import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/assets/app_icons.dart';
import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/display/app_card.dart';
import '../../../../core/widgets/feedback/app_alert.dart';
import '../../../../core/widgets/feedback/app_loader.dart';
import '../../../../core/widgets/feedback/error_state.dart';
import '../../../../core/widgets/layout/app_sheet.dart';
import '../../../../core/widgets/layout/app_tap_target.dart';
import '../../../../core/widgets/selection/app_chip.dart';
import '../../../../core/widgets/selection/app_toggle.dart';
import '../../../../data/models/sharing.dart';
import '../../../../data/providers.dart';
import '../../../../data/repositories/repository_exception.dart';
import '../../application/sharing_providers.dart';

/// Opens "Share quiz" (v2 CF14) for the student's quiz [quizId].
Future<void> showShareQuizSheet(BuildContext context, String quizId) =>
    showAppSheet<void>(
      context,
      builder: (context) => ShareQuizSheet(quizId: quizId),
    );

/// "Share quiz" (v2 CF14), from the share action on the setup page of a
/// quiz the student made: the quiz card, "Who can access" (Private /
/// Anyone with link / Can copy / Can edit), "Show ranking for this quiz",
/// "Challenge mode: share my 17/20", the share targets and the note.
///
/// Every change saves at once and flips back under an error alert when the
/// save fails. Challenge mode waits for a first play. The targets (GAP-69):
/// "Messenger" copies a message with the link (no Messenger link yet),
/// "Copy link" copies the link, "QR code" shows the link's code under the
/// targets (no QR image yet), "Export PDF" says it comes later. A private
/// quiz has no link to share, so those three are off. "See what friends
/// see" opens the link's preview (CF15).
///
/// Lo-fi kit → tokens (INC-96): heading S1 (drawn 20/700), the quiz card a
/// Grey-50 AppCard with a 52 Sage-100 tile (r12, drawn 10), title S2,
/// caption C1 Grey-500; "Who can access" B3 bold (drawn 14/600); chips
/// `AppChip.choice`; toggle rows B2 (drawn 15/500) with an [AppToggle]
/// (44×24, drawn 46×26); targets 52 circles (Messenger Sage-500, the rest
/// Sage-100) over C1 medium labels; the note C1 Grey-500 centred.
class ShareQuizSheet extends ConsumerStatefulWidget {
  const ShareQuizSheet({super.key, required this.quizId});

  final String quizId;

  static const title = 'Share quiz';
  static const accessTitle = 'Who can access';
  static const rankingLabel = 'Show ranking for this quiz';
  static const challengeOffLabel = 'Challenge mode';
  static const challengeOffNote =
      'Play your quiz once to share a score to beat.';
  static const messengerLabel = 'Messenger';
  static const copyLinkLabel = 'Copy link';
  static const qrLabel = 'QR code';
  static const pdfLabel = 'Export PDF';
  static const previewLabel = 'See what friends see';
  static const permissionNote =
      'Only share materials you made or have permission to share.';
  static const privateNote =
      'Choose who can access the quiz to share its link.';
  static const messageCopiedNote =
      'Message copied. Paste it in Messenger or any chat.';
  static const linkCopiedNote = 'Link copied.';
  static const pdfNote = 'PDF export comes in a later update.';
  static const saveFailed = "Couldn't save the change";
  static const saveFailedMessage = 'Check your connection and try again.';

  /// Size of a share target's circle.
  static const targetSize = 52.0;

  /// Size of the quiz card's tile.
  static const tileSize = 52.0;

  static const _targetGlyphSize = 24.0;
  static const _tileGlyphSize = 26.0;

  /// "Challenge mode: share my 17/20".
  static String challengeLabelOf(int best, int total) =>
      'Challenge mode: share my $best/$total';

  /// "Friends open it with code 7HX2 at classmeet.app/q/7HX2".
  static String qrNoteOf(String link) =>
      'Friends open it with code ${shareCodeOf(link)} at $link';

  /// The key of an access chip.
  static Key accessKeyOf(ShareAccess access) =>
      ValueKey('share-access-${access.name}');

  static const rankingKey = ValueKey('share-ranking');
  static const challengeKey = ValueKey('share-challenge');
  static const messengerKey = ValueKey('share-messenger');
  static const copyLinkKey = ValueKey('share-copy-link');
  static const qrKey = ValueKey('share-qr');
  static const pdfKey = ValueKey('share-pdf');

  @override
  ConsumerState<ShareQuizSheet> createState() => _ShareQuizSheetState();
}

class _ShareQuizSheetState extends ConsumerState<ShareQuizSheet> {
  /// The settings as the student set them; null until they load.
  ShareSettings? _settings;
  String? _note;
  var _failed = false;

  Future<void> _save(ShareSettings next) async {
    final before = _settings;
    setState(() {
      _settings = next;
      _failed = false;
      _note = null;
    });
    try {
      await ref.read(sharingRepositoryProvider).saveShareSettings(next);
    } on RepositoryException {
      if (!mounted) return;
      setState(() {
        _settings = before;
        _failed = true;
      });
    }
  }

  Future<void> _copy(String text, String note) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (mounted) setState(() => _note = note);
  }

  @override
  Widget build(BuildContext context) {
    final view = ref.watch(shareSettingsProvider(widget.quizId));
    final settings = _settings ?? view.value;
    final Widget body;
    if (settings != null) {
      body = _content(context, settings);
    } else if (view.hasError && !view.isLoading) {
      body = ErrorState(
        onRetry: () => ref.invalidate(shareSettingsProvider(widget.quizId)),
      );
    } else {
      body = const Padding(
        padding: EdgeInsets.symmetric(vertical: AppSpacing.xl),
        child: Center(child: AppLoader()),
      );
    }
    return AppSheet(child: body);
  }

  Widget _content(BuildContext context, ShareSettings settings) {
    final colors = context.colors;
    final shared = settings.access != ShareAccess.private;
    final best = settings.bestCorrect;
    final blocks = <Widget>[
      Semantics(
        header: true,
        child: Text(
          ShareQuizSheet.title,
          style: AppTypography.s1.copyWith(color: colors.textPrimary),
        ),
      ),
      AppCard(
        child: Row(
          children: [
            Container(
              width: ShareQuizSheet.tileSize,
              height: ShareQuizSheet.tileSize,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppColors.sage100,
                borderRadius: BorderRadius.circular(AppRadii.sm),
              ),
              child: const Icon(
                AppIcons.notebookPen,
                size: ShareQuizSheet._tileGlyphSize,
                color: AppColors.plume500,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    settings.title,
                    style: AppTypography.s2.copyWith(color: colors.textPrimary),
                  ),
                  Text(
                    shareCaptionOf(settings),
                    style: AppTypography.c1.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      Text(
        ShareQuizSheet.accessTitle,
        style: AppTypography.b3Bold.copyWith(color: colors.textPrimary),
      ),
      Wrap(
        spacing: AppSpacing.xs,
        runSpacing: AppSpacing.xs,
        children: [
          for (final access in ShareAccess.values)
            AppChip.choice(
              key: ShareQuizSheet.accessKeyOf(access),
              label: access.label,
              selected: settings.access == access,
              onSelected: (_) {
                if (settings.access != access) {
                  _save(settings.copyWith(access: access));
                }
              },
            ),
        ],
      ),
      _ToggleLine(
        key: ShareQuizSheet.rankingKey,
        label: ShareQuizSheet.rankingLabel,
        value: settings.showRanking,
        onChanged: (v) => _save(settings.copyWith(showRanking: v)),
      ),
      _ToggleLine(
        key: ShareQuizSheet.challengeKey,
        label: best == null
            ? ShareQuizSheet.challengeOffLabel
            : ShareQuizSheet.challengeLabelOf(best, settings.questionCount),
        note: best == null ? ShareQuizSheet.challengeOffNote : null,
        value: best != null && settings.challengeMode,
        onChanged: best == null
            ? null
            : (v) => _save(settings.copyWith(challengeMode: v)),
      ),
      if (_failed)
        AppAlert(
          title: ShareQuizSheet.saveFailed,
          message: ShareQuizSheet.saveFailedMessage,
          tone: AppAlertTone.error,
          onClose: () => setState(() => _failed = false),
        ),
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _ShareTarget(
            key: ShareQuizSheet.messengerKey,
            icon: AppIcons.messageCircle,
            label: ShareQuizSheet.messengerLabel,
            strong: true,
            onTap: shared
                ? () => _copy(
                    shareMessageOf(settings),
                    ShareQuizSheet.messageCopiedNote,
                  )
                : null,
          ),
          _ShareTarget(
            key: ShareQuizSheet.copyLinkKey,
            icon: AppIcons.link,
            label: ShareQuizSheet.copyLinkLabel,
            onTap: shared
                ? () => _copy(settings.link, ShareQuizSheet.linkCopiedNote)
                : null,
          ),
          _ShareTarget(
            key: ShareQuizSheet.qrKey,
            icon: AppIcons.qrCode,
            label: ShareQuizSheet.qrLabel,
            onTap: shared
                ? () => setState(
                    () => _note = ShareQuizSheet.qrNoteOf(settings.link),
                  )
                : null,
          ),
          _ShareTarget(
            key: ShareQuizSheet.pdfKey,
            icon: AppIcons.fileDown,
            label: ShareQuizSheet.pdfLabel,
            onTap: () => setState(() => _note = ShareQuizSheet.pdfNote),
          ),
        ],
      ),
      if (!shared || _note != null)
        Semantics(
          liveRegion: true,
          child: Text(
            shared ? _note! : ShareQuizSheet.privateNote,
            textAlign: TextAlign.center,
            style: AppTypography.c1.copyWith(color: colors.textSecondary),
          ),
        ),
      if (shared)
        Center(
          child: Semantics(
            button: true,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                final router = GoRouter.of(context);
                Navigator.pop(context);
                router.push(Routes.sharedLink(shareCodeOf(settings.link)));
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.xxs),
                child: Text(
                  ShareQuizSheet.previewLabel,
                  style: AppTypography.b4.copyWith(
                    color: colors.textSecondaryAccent,
                  ),
                ),
              ),
            ),
          ),
        ),
      Text(
        ShareQuizSheet.permissionNote,
        textAlign: TextAlign.center,
        style: AppTypography.c1.copyWith(color: colors.textSecondary),
      ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, block) in blocks.indexed) ...[
          if (i > 0) const SizedBox(height: AppSpacing.md),
          block,
        ],
      ],
    );
  }
}

/// A setting line of CF14: the label and a toggle at the end, with an
/// optional note under the label.
class _ToggleLine extends StatelessWidget {
  const _ToggleLine({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.note,
  });

  final String label;
  final String? note;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    // One node with the toggle, at least 48 tall (13.3).
    return AppTapTarget(
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: AppTypography.b2.copyWith(color: colors.textPrimary),
                ),
                if (note case final note?)
                  Text(
                    note,
                    style: AppTypography.c1.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          AppToggle(value: value, onChanged: onChanged),
        ],
      ),
    );
  }
}

/// A share target of CF14: a 52 circle with a glyph over its label, in an
/// equal share of the row (the label wraps when it must). A null [onTap]
/// greys it out.
class _ShareTarget extends StatelessWidget {
  const _ShareTarget({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.strong = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  /// The first target is filled Sage-500 (CF14 "Messenger").
  final bool strong;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final enabled = onTap != null;
    final (Color fill, Color glyph) = switch ((enabled, strong)) {
      (false, _) => (AppColors.grey100, AppColors.grey400),
      (true, true) => (AppColors.sage500, AppColors.white),
      (true, false) => (AppColors.sage100, AppColors.plume500),
    };
    return Expanded(
      child: Semantics(
        button: true,
        enabled: enabled,
        label: label,
        excludeSemantics: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Column(
            children: [
              Container(
                width: ShareQuizSheet.targetSize,
                height: ShareQuizSheet.targetSize,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: fill, shape: BoxShape.circle),
                child: Icon(
                  icon,
                  size: ShareQuizSheet._targetGlyphSize,
                  color: glyph,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                label,
                textAlign: TextAlign.center,
                style: AppTypography.c1.copyWith(
                  color: enabled ? colors.textPrimary : colors.textSecondary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
