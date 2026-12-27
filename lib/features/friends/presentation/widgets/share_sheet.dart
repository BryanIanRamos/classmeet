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

/// Opens "Share quiz" (v2 CF14) or "Share reviewer" (D-35) for the
/// student's quiz or reviewer [itemId].
Future<void> showShareSheet(BuildContext context, String itemId) =>
    showAppSheet<void>(
      context,
      builder: (context) => ShareSheet(itemId: itemId),
    );

/// "Share quiz" (v2 CF14), from the share action on the setup page of a
/// quiz the student made: the quiz card, "Who can access" (Private /
/// Anyone with link / Can copy / Can edit), "Show ranking for this quiz",
/// "Challenge mode: share my 17/20", the share targets and the note.
///
/// "Share reviewer" (D-35), from the share action on the reader of a
/// reviewer the student made, is the same sheet without the ranking and
/// challenge toggles (quizzes only): its link is "classmeet.app/r/…" and
/// Messenger copies "Read my reviewer …".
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
class ShareSheet extends ConsumerStatefulWidget {
  const ShareSheet({super.key, required this.itemId});

  /// The quiz or reviewer.
  final String itemId;

  /// "Share quiz", "Share reviewer".
  static String titleOf(SharedKind kind) => 'Share ${kind.label.toLowerCase()}';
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

  /// "Choose who can access the quiz to share its link."
  static String privateNoteOf(SharedKind kind) =>
      'Choose who can access the ${kind.label.toLowerCase()} to share its '
      'link.';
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

  /// The glyph of the card's tile.
  static IconData iconOf(SharedKind kind) => switch (kind) {
    SharedKind.quiz => AppIcons.notebookPen,
    SharedKind.reviewer => AppIcons.bookOpen,
    SharedKind.flashcards => AppIcons.layers,
  };

  @override
  ConsumerState<ShareSheet> createState() => _ShareSheetState();
}

class _ShareSheetState extends ConsumerState<ShareSheet> {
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
    final view = ref.watch(shareSettingsProvider(widget.itemId));
    final settings = _settings ?? view.value;
    final Widget body;
    if (settings != null) {
      body = _content(context, settings);
    } else if (view.hasError && !view.isLoading) {
      body = ErrorState(
        onRetry: () => ref.invalidate(shareSettingsProvider(widget.itemId)),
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
    final isQuiz = settings.kind == SharedKind.quiz;
    final best = settings.bestCorrect;
    final blocks = <Widget>[
      Semantics(
        header: true,
        child: Text(
          ShareSheet.titleOf(settings.kind),
          style: AppTypography.s1.copyWith(color: colors.textPrimary),
        ),
      ),
      AppCard(
        child: Row(
          children: [
            Container(
              width: ShareSheet.tileSize,
              height: ShareSheet.tileSize,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppColors.sage100,
                borderRadius: BorderRadius.circular(AppRadii.sm),
              ),
              child: Icon(
                ShareSheet.iconOf(settings.kind),
                size: ShareSheet._tileGlyphSize,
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
        ShareSheet.accessTitle,
        style: AppTypography.b3Bold.copyWith(color: colors.textPrimary),
      ),
      Wrap(
        spacing: AppSpacing.xs,
        runSpacing: AppSpacing.xs,
        children: [
          for (final access in ShareAccess.values)
            AppChip.choice(
              key: ShareSheet.accessKeyOf(access),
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
      if (isQuiz) ...[
        _ToggleLine(
          key: ShareSheet.rankingKey,
          label: ShareSheet.rankingLabel,
          value: settings.showRanking,
          onChanged: (v) => _save(settings.copyWith(showRanking: v)),
        ),
        _ToggleLine(
          key: ShareSheet.challengeKey,
          label: best == null
              ? ShareSheet.challengeOffLabel
              : ShareSheet.challengeLabelOf(best, settings.itemCount),
          note: best == null ? ShareSheet.challengeOffNote : null,
          value: best != null && settings.challengeMode,
          onChanged: best == null
              ? null
              : (v) => _save(settings.copyWith(challengeMode: v)),
        ),
      ],
      if (_failed)
        AppAlert(
          title: ShareSheet.saveFailed,
          message: ShareSheet.saveFailedMessage,
          tone: AppAlertTone.error,
          onClose: () => setState(() => _failed = false),
        ),
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _ShareTarget(
            key: ShareSheet.messengerKey,
            icon: AppIcons.messageCircle,
            label: ShareSheet.messengerLabel,
            strong: true,
            onTap: shared
                ? () => _copy(
                    shareMessageOf(settings),
                    ShareSheet.messageCopiedNote,
                  )
                : null,
          ),
          _ShareTarget(
            key: ShareSheet.copyLinkKey,
            icon: AppIcons.link,
            label: ShareSheet.copyLinkLabel,
            onTap: shared
                ? () => _copy(settings.link, ShareSheet.linkCopiedNote)
                : null,
          ),
          _ShareTarget(
            key: ShareSheet.qrKey,
            icon: AppIcons.qrCode,
            label: ShareSheet.qrLabel,
            onTap: shared
                ? () =>
                      setState(() => _note = ShareSheet.qrNoteOf(settings.link))
                : null,
          ),
          _ShareTarget(
            key: ShareSheet.pdfKey,
            icon: AppIcons.fileDown,
            label: ShareSheet.pdfLabel,
            onTap: () => setState(() => _note = ShareSheet.pdfNote),
          ),
        ],
      ),
      if (!shared || _note != null)
        Semantics(
          liveRegion: true,
          child: Text(
            shared ? _note! : ShareSheet.privateNoteOf(settings.kind),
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
                  ShareSheet.previewLabel,
                  style: AppTypography.b4.copyWith(
                    color: colors.textSecondaryAccent,
                  ),
                ),
              ),
            ),
          ),
        ),
      Text(
        ShareSheet.permissionNote,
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
      (true, true) => (AppColors.sage500, AppColors.onFill),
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
                width: ShareSheet.targetSize,
                height: ShareSheet.targetSize,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: fill, shape: BoxShape.circle),
                child: Icon(
                  icon,
                  size: ShareSheet._targetGlyphSize,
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
