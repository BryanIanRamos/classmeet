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
import '../../../../core/widgets/buttons/app_button.dart';
import '../../../../core/widgets/display/app_badge.dart';
import '../../../../core/widgets/feedback/app_alert.dart';
import '../../../../core/widgets/feedback/app_loader.dart';
import '../../../../core/widgets/feedback/error_state.dart';
import '../../../../core/widgets/inputs/app_text_field.dart';
import '../../../../core/widgets/navigation/app_navbar_top.dart';
import '../../../../core/widgets/navigation/app_tabs.dart';
import '../../../../core/widgets/selection/app_chip.dart';
import '../../../../data/models/mascot.dart';
import '../../application/mascot_providers.dart';
import '../widgets/owl_copy.dart';
import '../widgets/owl_swatch.dart';
import '../widgets/owl_view.dart';

/// "My owl" (D-44, `/profile/owl`, no design): the student dresses their
/// owl mascot and says a little about how they study.
///
/// The owl stands at the top in its draft look. Tabs pick colours (feathers
/// and accent swatches), a hat, glasses or neckwear; a piece not earned yet
/// is greyed with what earns it (study points, a streak or a badge, never
/// Talons). Below: up to three study vibes, a motto, a favourite subject
/// from the student's classes, and the traits the app gives from activity.
/// Save stores it and goes back; a failed save keeps the draft and shows an
/// alert. Loading shows an [AppLoader], a failed load an [ErrorState].
class MascotEditorScreen extends ConsumerStatefulWidget {
  const MascotEditorScreen({super.key});

  static const title = 'My owl';
  static const owlLabel = 'Your owl';
  static const tabs = ['Colours', 'Hat', 'Glasses', 'Neck'];
  static const feathersTitle = 'Feathers';
  static const accentTitle = 'Accent';
  static const accentLine = 'Tie, bow tie, scarf, ribbon and beanie';
  static const unlockNote =
      'More pieces unlock with study points, streaks and badges.';
  static const vibesTitle = 'Your study vibe';
  static const mottoTitle = 'Motto';
  static const mottoPlaceholder = 'A line about how you study';
  static const subjectTitle = 'Favourite subject';
  static const noSubject = 'None';
  static const traitsTitle = 'From how you study';
  static const traitsLine = 'ClassMeet gives these from your activity.';
  static const noTraits =
      'Keep a streak, share reviewers and help classmates to earn traits.';
  static const saveLabel = 'Save';

  static const saveKey = Key('mascot-save');
  static const mottoKey = Key('mascot-motto');

  /// The owl's square at the top.
  static const owlSize = 180.0;

  static Key pieceKeyOf(OwlPiece piece) =>
      Key('mascot-piece-${piece.runtimeType}-${(piece as Enum).name}');
  static Key vibeKeyOf(StudyVibe vibe) => Key('mascot-vibe-${vibe.name}');
  static Key subjectKeyOf(String? subject) =>
      Key('mascot-subject-${subject ?? 'none'}');

  /// "Pick up to 3 · 2 picked".
  static String vibesLineOf(int picked) =>
      'Pick up to ${Mascot.maxVibes} · $picked picked';

  /// "23/60".
  static String mottoCountOf(String motto) =>
      '${motto.length}/${Mascot.maxMottoLength}';

  /// A piece's chip label: its name, and what earns it while locked.
  static String chipLabelOf(OwlPiece piece, {required bool owned}) => owned
      ? OwlCopy.pieceOf(piece)
      : '${OwlCopy.pieceOf(piece)} · ${OwlCopy.unlockOf(piece.unlock)}';

  @override
  ConsumerState<MascotEditorScreen> createState() => _MascotEditorScreenState();
}

class _MascotEditorScreenState extends ConsumerState<MascotEditorScreen> {
  final _motto = TextEditingController();
  var _tab = 0;
  var _filled = false;

  @override
  void dispose() {
    _motto.dispose();
    super.dispose();
  }

  void _back() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.profile);
    }
  }

  Future<void> _save() async {
    final ok = await ref.read(mascotEditorProvider.notifier).save();
    if (ok && mounted) _back();
  }

  @override
  Widget build(BuildContext context) {
    final view = ref.watch(mascotEditorProvider);
    final page = view.value;
    if (page != null && !_filled) {
      _filled = true;
      _motto.text = page.draft.motto;
    }

    final Widget body;
    if (page != null) {
      body = _content(context, page);
    } else if (view.hasError && !view.isLoading) {
      body = Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: ErrorState(
            onRetry: () => ref.invalidate(mascotEditorProvider),
          ),
        ),
      );
    } else {
      body = const Center(child: AppLoader());
    }

    return Scaffold(
      backgroundColor: context.colors.surfaceWhite,
      body: SafeArea(
        child: Column(
          children: [
            AppNavbarTop(title: MascotEditorScreen.title, onBack: _back),
            Expanded(child: body),
            if (page != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.xs,
                  AppSpacing.lg,
                  AppSpacing.md,
                ),
                child: AppButton(
                  key: MascotEditorScreen.saveKey,
                  label: MascotEditorScreen.saveLabel,
                  expand: true,
                  onPressed: page.changed && !page.saving ? _save : null,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _content(BuildContext context, MascotEditorState page) {
    final colors = context.colors;
    final editor = ref.read(mascotEditorProvider.notifier);
    final draft = page.draft;
    Widget title(String text) => Semantics(
      header: true,
      child: Text(
        text,
        style: AppTypography.s2.copyWith(color: colors.textPrimary),
      ),
    );
    Widget caption(String text) => Text(
      text,
      style: AppTypography.c1.copyWith(color: colors.textSecondary),
    );
    Widget chips(List<OwlPiece> pieces, OwlPiece worn) => Wrap(
      spacing: AppSpacing.xs,
      runSpacing: AppSpacing.xs,
      children: [
        for (final piece in pieces)
          AppChip.choice(
            key: MascotEditorScreen.pieceKeyOf(piece),
            label: MascotEditorScreen.chipLabelOf(
              piece,
              owned: page.owns(piece),
            ),
            selected: piece == worn,
            leadingIcon: page.owns(piece) ? null : AppIcons.lockKeyhole,
            onSelected: page.owns(piece) ? (_) => editor.wear(piece) : null,
          ),
      ],
    );

    final look = draft.look;
    final tab = switch (_tab) {
      0 => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          title(MascotEditorScreen.feathersTitle),
          const SizedBox(height: AppSpacing.xs),
          _Swatches(
            pieces: OwlFeathers.values,
            worn: look.feathers,
            page: page,
            onWear: editor.wear,
          ),
          const SizedBox(height: AppSpacing.md),
          title(MascotEditorScreen.accentTitle),
          caption(MascotEditorScreen.accentLine),
          const SizedBox(height: AppSpacing.xs),
          _Swatches(
            pieces: OwlAccent.values,
            worn: look.accent,
            page: page,
            onWear: editor.wear,
          ),
        ],
      ),
      1 => chips(OwlHat.values, look.hat),
      2 => chips(OwlGlasses.values, look.glasses),
      _ => chips(OwlNeckwear.values, look.neckwear),
    };

    final full = draft.vibes.length >= Mascot.maxVibes;
    final blocks = <Widget>[
      Container(
        decoration: BoxDecoration(
          color: AppColors.sage50,
          borderRadius: BorderRadius.circular(AppRadii.lg),
        ),
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
        child: OwlView(
          look: look,
          size: MascotEditorScreen.owlSize,
          semanticLabel: MascotEditorScreen.owlLabel,
        ),
      ),
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppTabs(
            tabs: [
              for (final label in MascotEditorScreen.tabs)
                AppTabItem(label: label),
            ],
            selectedIndex: _tab,
            onChanged: (i) => setState(() => _tab = i),
            // Pills hug their labels, so they stay whole at 360.
            style: AppTabsStyle.pill,
            scrollable: true,
          ),
          const SizedBox(height: AppSpacing.md),
          tab,
          const SizedBox(height: AppSpacing.sm),
          caption(MascotEditorScreen.unlockNote),
        ],
      ),
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          title(MascotEditorScreen.vibesTitle),
          caption(MascotEditorScreen.vibesLineOf(draft.vibes.length)),
          const SizedBox(height: AppSpacing.xs),
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              for (final vibe in StudyVibe.values)
                AppChip.multiSelect(
                  key: MascotEditorScreen.vibeKeyOf(vibe),
                  label: OwlCopy.vibeOf(vibe),
                  selected: draft.vibes.contains(vibe),
                  onSelected: full && !draft.vibes.contains(vibe)
                      ? null
                      : (_) => editor.toggleVibe(vibe),
                ),
            ],
          ),
        ],
      ),
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          title(MascotEditorScreen.mottoTitle),
          const SizedBox(height: AppSpacing.xs),
          AppTextField(
            key: MascotEditorScreen.mottoKey,
            controller: _motto,
            placeholder: MascotEditorScreen.mottoPlaceholder,
            helperText: MascotEditorScreen.mottoCountOf(draft.motto),
            textCapitalization: TextCapitalization.sentences,
            inputFormatters: [
              LengthLimitingTextInputFormatter(Mascot.maxMottoLength),
            ],
            onChanged: editor.setMotto,
          ),
        ],
      ),
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          title(MascotEditorScreen.subjectTitle),
          const SizedBox(height: AppSpacing.xs),
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              for (final subject in [...page.subjects, null])
                AppChip.choice(
                  key: MascotEditorScreen.subjectKeyOf(subject),
                  label: subject ?? MascotEditorScreen.noSubject,
                  selected: draft.favouriteSubject == subject,
                  onSelected: (_) => editor.setSubject(subject),
                ),
            ],
          ),
        ],
      ),
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          title(MascotEditorScreen.traitsTitle),
          caption(
            draft.traits.isEmpty
                ? MascotEditorScreen.noTraits
                : MascotEditorScreen.traitsLine,
          ),
          if (draft.traits.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xs),
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: [
                for (final trait in draft.traits)
                  AppBadge(
                    label: OwlCopy.traitOf(trait),
                    size: AppBadgeSize.small,
                    tone: AppBadgeTone.success,
                    leadingIcon: AppIcons.sparkles,
                  ),
              ],
            ),
          ],
        ],
      ),
      if (page.failure case final failure?)
        AppAlert(
          title: failure,
          tone: AppAlertTone.error,
          onClose: editor.dismissFailure,
        ),
    ];

    return ListView.separated(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      itemCount: blocks.length,
      separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.xl),
      itemBuilder: (_, i) => blocks[i],
    );
  }
}

/// A row of colour swatches; a locked one says what earns it underneath.
class _Swatches extends StatelessWidget {
  const _Swatches({
    required this.pieces,
    required this.worn,
    required this.page,
    required this.onWear,
  });

  final List<OwlPiece> pieces;
  final OwlPiece worn;
  final MascotEditorState page;
  final ValueChanged<OwlPiece> onWear;

  @override
  Widget build(BuildContext context) {
    final locked = [
      for (final piece in pieces)
        if (!page.owns(piece)) piece,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: AppSpacing.xs,
          runSpacing: AppSpacing.xs,
          children: [
            for (final piece in pieces)
              OwlSwatch(
                key: MascotEditorScreen.pieceKeyOf(piece),
                piece: piece,
                selected: piece == worn,
                locked: !page.owns(piece),
                onTap: () => onWear(piece),
              ),
          ],
        ),
        if (locked.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            [
              for (final piece in locked)
                MascotEditorScreen.chipLabelOf(piece, owned: false),
            ].join(', '),
            style: AppTypography.c1.copyWith(
              color: context.colors.textSecondary,
            ),
          ),
        ],
      ],
    );
  }
}
