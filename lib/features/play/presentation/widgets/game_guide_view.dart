import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_shadows.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/buttons/app_button.dart';
import '../../application/game_guides.dart';
import 'power_card.dart';
import 'power_card_art.dart';

/// A game's how-to-play guide (D-47; no Figma frame, INC-119), over the
/// game: a card-like picture, a title and a few lines per page, swiped or
/// stepped with Next, and Skip. [onDone] runs on Skip and on the last
/// page's button. The game's clock waits meanwhile.
class GameGuideView extends StatefulWidget {
  const GameGuideView({super.key, required this.guide, required this.onDone});

  final GameGuide guide;
  final VoidCallback onDone;

  static const skipLabel = 'Skip';
  static const nextLabel = 'Next';
  static const doneLabel = "Let's play";

  static const skipKey = ValueKey('game-guide-skip');
  static const nextKey = ValueKey('game-guide-next');

  static const dotSize = 8.0;
  static const activeDotWidth = 24.0;

  /// The picture's largest side, so it leaves room for the words.
  static const maxArt = 280.0;

  static String headingOf(GameGuide guide) => 'How to play · ${guide.label}';

  /// "Page 2 of 4", for screen readers.
  static String pageOf(int page, int pages) => 'Page $page of $pages';

  @override
  State<GameGuideView> createState() => _GameGuideViewState();
}

class _GameGuideViewState extends State<GameGuideView> {
  final _pages = PageController();
  var _page = 0;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _next() {
    final last = widget.guide.pages.length - 1;
    if (_page >= last) {
      widget.onDone();
      return;
    }
    if (MediaQuery.disableAnimationsOf(context)) {
      _pages.jumpToPage(_page + 1);
    } else {
      _pages.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final pages = widget.guide.pages;
    final last = _page == pages.length - 1;
    return Material(
      color: AppColors.white,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.xs,
                AppSpacing.xs,
                0,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        GameGuideView.headingOf(widget.guide),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.c1Bold.copyWith(
                          color: AppColors.grey600,
                        ),
                      ),
                    ),
                  ),
                  AppButton(
                    key: GameGuideView.skipKey,
                    label: GameGuideView.skipLabel,
                    style: AppButtonStyle.clear,
                    size: AppButtonSize.small,
                    onPressed: widget.onDone,
                  ),
                ],
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _pages,
                itemCount: pages.length,
                onPageChanged: (page) => setState(() => _page = page),
                itemBuilder: (context, i) => _Page(page: pages[i]),
              ),
            ),
            Semantics(
              label: GameGuideView.pageOf(_page + 1, pages.length),
              excludeSemantics: true,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < pages.length; i++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      margin: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.xxs,
                      ),
                      width: i == _page
                          ? GameGuideView.activeDotWidth
                          : GameGuideView.dotSize,
                      height: GameGuideView.dotSize,
                      decoration: BoxDecoration(
                        color: i == _page
                            ? AppColors.sage500
                            : AppColors.grey300,
                        borderRadius: BorderRadius.circular(AppRadii.xs),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: AppButton(
                key: GameGuideView.nextKey,
                label: last ? GameGuideView.doneLabel : GameGuideView.nextLabel,
                expand: true,
                onPressed: _next,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Page extends StatelessWidget {
  const _Page({required this.page});

  final GuidePage page;

  @override
  Widget build(BuildContext context) {
    final tone = page.art.tone;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
      child: Column(
        children: [
          const SizedBox(height: AppSpacing.md),
          Flexible(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: GameGuideView.maxArt,
                maxHeight: GameGuideView.maxArt,
              ),
              child: AspectRatio(
                aspectRatio: 1,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: tone.fill,
                    borderRadius: BorderRadius.circular(AppRadii.xl),
                    border: Border.all(
                      color: AppColors.white,
                      width: PowerCardSize.large.border,
                    ),
                    boxShadow: AppShadows.s300,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: PowerCardArt(art: page.art, tone: tone),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          Text(
            page.title,
            textAlign: TextAlign.center,
            style: AppTypography.h5.copyWith(color: AppColors.grey900),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            page.body,
            textAlign: TextAlign.center,
            style: AppTypography.b2.copyWith(color: AppColors.grey600),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
      ),
    );
  }
}
