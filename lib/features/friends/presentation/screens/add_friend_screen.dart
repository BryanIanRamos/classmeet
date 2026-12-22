import 'package:flutter/material.dart';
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
import '../../../../core/widgets/display/app_card.dart';
import '../../../../core/widgets/display/section_header.dart';
import '../../../../core/widgets/feedback/app_alert.dart';
import '../../../../core/widgets/feedback/app_loader.dart';
import '../../../../core/widgets/feedback/empty_state.dart';
import '../../../../core/widgets/inputs/app_text_field.dart';
import '../../../../core/widgets/navigation/app_navbar_top.dart';
import '../../../../core/widgets/selection/app_toggle_row.dart';
import '../../../../data/models/friends.dart';
import '../../../../data/providers.dart';
import '../../../../data/repositories/repository_exception.dart';
import '../../application/friends_providers.dart';
import '../widgets/friend_code_sheet.dart';
import '../widgets/person_row.dart';

/// Add friend (v2 CF9, `/friends/add`), from the Friends header action.
///
/// The student's code card (a QR glyph on a Sage-100 square: no QR is
/// drawn yet, GAP-68), "Scan a friend's QR" (a friend-code sheet with the
/// camera on a phone, [showFriendCodeSheet]), "Search by username"
/// (results replace the class list while there is text), "From your class
/// (ITE 13)" with "Add" (→ "Requested", sticky), and "Allow friend requests
/// from anyone" with its note. A person found by code shows at the top. A
/// failed request keeps "Add" under an error alert; a failed setting flips
/// back.
///
/// Lo-fi kit → tokens (INC-95): code card a Grey-50 AppCard, the square 180
/// r12 Sage-100 with a QR glyph (drawn an image placeholder), the code S2;
/// Large outline button (48; drawn 53); search the DS search field;
/// section header S1; rows [PersonRow] with medium outline buttons; the
/// toggle an `AppToggleRow` (medium) whose caption is the note.
class AddFriendScreen extends ConsumerStatefulWidget {
  const AddFriendScreen({super.key});

  static const title = 'Add friend';
  static const scanLabel = "Scan a friend's QR";
  static const searchPlaceholder = 'Search by username';
  static const addLabel = 'Add';
  static const requestedLabel = 'Requested';
  static const foundTitle = 'Found by code';
  static const resultsTitle = 'Results';
  static const noResultsTitle = 'No one found';
  static const noResultsMessage = 'Check the username and try again.';
  static const openTitle = 'Allow friend requests from anyone';
  static const openNote =
      'Off by default for users under 18. Only classmates and people with '
      'your code can add you.';
  static const failedTitle = "Couldn't send the request";
  static const failedMessage = 'Check your connection and try again.';

  static const qrSize = 180.0;
  static const _qrGlyph = 64.0;
  static const _padding = EdgeInsets.symmetric(
    horizontal: AppSpacing.lg,
    vertical: AppSpacing.md,
  );
  static const _gap = 14.0;

  /// "Your code: @bryan".
  static String codeLineOf(String code) => 'Your code: $code';

  /// "From your class (ITE 13)".
  static String classTitleOf(String classTitle) =>
      'From your class ($classTitle)';

  /// The key of a person's row.
  static Key rowKeyOf(String personId) => ValueKey('person-$personId');

  @override
  ConsumerState<AddFriendScreen> createState() => _AddFriendScreenState();
}

class _AddFriendScreenState extends ConsumerState<AddFriendScreen> {
  final _search = TextEditingController();
  final _requested = <String>{};
  PersonSuggestion? _found;
  bool? _open;
  var _failed = false;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _back() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.friends);
    }
  }

  Future<void> _scan() async {
    final person = await showFriendCodeSheet(context);
    if (person != null && mounted) setState(() => _found = person);
  }

  Future<void> _add(PersonSuggestion person) async {
    setState(() {
      _requested.add(person.id);
      _failed = false;
    });
    try {
      await ref.read(friendsRepositoryProvider).sendRequest(person.id);
    } on RepositoryException {
      if (!mounted) return;
      setState(() {
        _requested.remove(person.id);
        _failed = true;
      });
    }
  }

  Future<void> _setOpen(bool open) async {
    setState(() => _open = open);
    try {
      await ref.read(friendsRepositoryProvider).setOpenRequests(open: open);
    } on RepositoryException {
      if (mounted) setState(() => _open = !open);
    }
  }

  Widget _row(PersonSuggestion person) {
    final requested = person.requested || _requested.contains(person.id);
    return PersonRow(
      key: AddFriendScreen.rowKeyOf(person.id),
      name: person.name,
      line: person.caption,
      personKey: PersonRow.tapKeyOf(person.id),
      onTap: () => context.push(Routes.person(person.id)),
      trailing: AppButton(
        label: requested
            ? AddFriendScreen.requestedLabel
            : AddFriendScreen.addLabel,
        size: AppButtonSize.medium,
        style: AppButtonStyle.outline,
        onPressed: requested ? null : () => _add(person),
      ),
    );
  }

  List<Widget> _people() {
    final query = _search.text.trim();
    if (query.isNotEmpty) {
      final results = ref.watch(peopleSearchProvider(query));
      final people = results.value;
      if (people == null) {
        return [
          if (results.hasError && !results.isLoading)
            const EmptyState(
              title: AddFriendScreen.noResultsTitle,
              message: AddFriendScreen.noResultsMessage,
            )
          else
            const Center(child: AppLoader()),
        ];
      }
      return [
        const SectionHeader(title: AddFriendScreen.resultsTitle),
        if (people.isEmpty)
          const EmptyState(
            title: AddFriendScreen.noResultsTitle,
            message: AddFriendScreen.noResultsMessage,
          ),
        for (final p in people) _row(p),
      ];
    }
    final suggestions = ref.watch(friendSuggestionsProvider).value;
    if (suggestions == null || suggestions.people.isEmpty) return const [];
    return [
      SectionHeader(
        title: AddFriendScreen.classTitleOf(suggestions.classTitle),
      ),
      for (final p in suggestions.people) _row(p),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final code = ref.watch(friendCodeProvider).value;
    final open = _open ?? ref.watch(openRequestsProvider).value ?? false;
    final found = _found;

    final blocks = <Widget>[
      AppCard(
        child: Column(
          children: [
            Semantics(
              label: code == null ? null : 'QR code for $code',
              child: Container(
                width: AddFriendScreen.qrSize,
                height: AddFriendScreen.qrSize,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.sage100,
                  borderRadius: BorderRadius.circular(AppRadii.sm),
                ),
                child: Icon(
                  AppIcons.qrCode,
                  size: AddFriendScreen._qrGlyph,
                  color: colors.iconAccent,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              code == null ? '' : AddFriendScreen.codeLineOf(code),
              style: AppTypography.s2.copyWith(color: colors.textPrimary),
            ),
          ],
        ),
      ),
      AppButton(
        label: AddFriendScreen.scanLabel,
        style: AppButtonStyle.outline,
        expand: true,
        onPressed: _scan,
      ),
      AppTextField.search(
        controller: _search,
        placeholder: AddFriendScreen.searchPlaceholder,
        onChanged: (_) => setState(() {}),
      ),
      if (_failed)
        AppAlert(
          title: AddFriendScreen.failedTitle,
          message: AddFriendScreen.failedMessage,
          tone: AppAlertTone.error,
          onClose: () => setState(() => _failed = false),
        ),
      if (found != null) ...[
        const SectionHeader(title: AddFriendScreen.foundTitle),
        _row(found),
      ],
      ..._people(),
      AppToggleRow(
        title: AddFriendScreen.openTitle,
        caption: AddFriendScreen.openNote,
        value: open,
        size: AppToggleRowSize.medium,
        onChanged: _setOpen,
      ),
    ];

    return Material(
      color: colors.surfaceWhite,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppNavbarTop(title: AddFriendScreen.title, onBack: _back),
            Expanded(
              child: ListView(
                padding: AddFriendScreen._padding,
                children: [
                  for (final (i, block) in blocks.indexed) ...[
                    if (i > 0) const SizedBox(height: AddFriendScreen._gap),
                    block,
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
