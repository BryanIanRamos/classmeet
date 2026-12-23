import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/routes.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/buttons/app_button.dart';
import '../../../../core/widgets/feedback/app_alert.dart';
import '../../../../core/widgets/feedback/app_loader.dart';
import '../../../../core/widgets/feedback/error_state.dart';
import '../../../../core/widgets/inputs/app_dropdown.dart';
import '../../../../core/widgets/inputs/app_text_field.dart';
import '../../../../core/widgets/navigation/app_navbar_top.dart';
import '../../../../core/widgets/selection/app_chip.dart';
import '../../../../data/device/note_picker.dart';
import '../../../../data/models/onboarding_prefs.dart';
import '../../../../data/models/profile.dart';
import '../../../../data/providers.dart';
import '../../application/edit_profile_controller.dart';
import '../widgets/profile_photo.dart';
import '../widgets/profile_photo_sheet.dart';

/// Edit profile (GAP-72, `/profile/edit`, no frame): from PP1's "Edit
/// profile" and Settings → Account.
///
/// The picture on top with "Change photo" (take one, choose one from the
/// gallery, or remove it), then the username, the email (shown, not
/// editable here), the school, the program and section ("BSIT 2A"), and
/// the year level, in the onboarding form's fields and chips. Save is on
/// once something changed; a field with an error keeps the draft and says
/// what is wrong, a failed save shows an alert. A saved profile goes back
/// and the greeting, Profile and Settings show it. Loading shows an
/// [AppLoader], a failed load an [ErrorState].
class EditProfileScreen extends ConsumerStatefulWidget {
  const EditProfileScreen({super.key});

  static const title = 'Edit profile';
  static const changePhotoLabel = 'Change photo';
  static const photoFailed = "Couldn't open that photo. Try another one.";
  static const usernameLabel = 'Username';
  static const usernameHelper = 'Shown on Home, in comments and in rankings';
  static const emailLabel = 'Email';
  static const emailHelper = "Your sign-in email can't be changed here.";
  static const schoolLabel = 'School';
  static const schoolPlaceholder = 'Select School';
  static const programLabel = 'Program and section';
  static const programPlaceholder = 'e.g. BSIT 2A';
  static const yearTitle = 'Year level';
  static const saveLabel = 'Save';

  static const usernameKey = Key('edit-profile-username');
  static const programKey = Key('edit-profile-program');
  static const photoKey = Key('edit-profile-photo');
  static const saveKey = Key('edit-profile-save');
  static Key yearKeyOf(YearLevel level) => Key('edit-profile-year-$level');

  /// The picture's diameter.
  static const photoSize = 96.0;

  @override
  ConsumerState<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends ConsumerState<EditProfileScreen> {
  final _username = TextEditingController();
  final _program = TextEditingController();
  final _email = TextEditingController();
  var _filled = false;
  var _photoFailed = false;

  @override
  void dispose() {
    _username.dispose();
    _program.dispose();
    _email.dispose();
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
    FocusScope.of(context).unfocus();
    final ok = await ref.read(editProfileProvider.notifier).save();
    if (ok && mounted) _back();
  }

  Future<void> _changePhoto(EditProfileState page) async {
    FocusScope.of(context).unfocus();
    final action = await showProfilePhotoActions(
      context,
      canRemove: page.draft.avatarAsset != null,
    );
    if (!mounted || action == null) return;
    final editor = ref.read(editProfileProvider.notifier);
    if (action == ProfilePhotoAction.remove) {
      setState(() => _photoFailed = false);
      editor.setPhoto(null);
      return;
    }
    final picker = ref.read(notePickerProvider);
    PickedNote? picked;
    try {
      picked = action == ProfilePhotoAction.camera
          ? await picker.takePhoto()
          : await picker.choosePhoto();
    } on Object {
      if (mounted) setState(() => _photoFailed = true);
      return;
    }
    if (!mounted || picked == null) return;
    final path = picked.path;
    setState(() => _photoFailed = path == null);
    if (path != null) editor.setPhoto(path);
  }

  @override
  Widget build(BuildContext context) {
    final view = ref.watch(editProfileProvider);
    final page = view.value;
    if (page != null && !_filled) {
      _filled = true;
      _username.text = page.draft.username;
      _program.text = page.draft.programLabel;
      _email.text = page.draft.email;
    }

    final Widget body;
    if (page != null) {
      body = _content(context, page);
    } else if (view.hasError && !view.isLoading) {
      body = Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: ErrorState(onRetry: () => ref.invalidate(editProfileProvider)),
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
            AppNavbarTop(title: EditProfileScreen.title, onBack: _back),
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
                  key: EditProfileScreen.saveKey,
                  label: EditProfileScreen.saveLabel,
                  expand: true,
                  onPressed: page.changed && !page.saving ? _save : null,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _content(BuildContext context, EditProfileState page) {
    final colors = context.colors;
    final editor = ref.read(editProfileProvider.notifier);
    final draft = page.draft;
    final school = page.school;
    final failure = page.failure;
    final children = <Widget>[
      Center(
        child: ProfilePhoto(
          path: draft.avatarAsset,
          size: EditProfileScreen.photoSize,
        ),
      ),
      Center(
        child: AppButton(
          key: EditProfileScreen.photoKey,
          label: EditProfileScreen.changePhotoLabel,
          style: AppButtonStyle.clear,
          size: AppButtonSize.small,
          onPressed: page.saving ? null : () => _changePhoto(page),
        ),
      ),
      if (_photoFailed)
        AppAlert(
          title: EditProfileScreen.photoFailed,
          tone: AppAlertTone.error,
          onClose: () => setState(() => _photoFailed = false),
        ),
      AppTextField(
        key: EditProfileScreen.usernameKey,
        controller: _username,
        label: EditProfileScreen.usernameLabel,
        helperText: EditProfileScreen.usernameHelper,
        errorText: page.showErrors ? page.usernameError : null,
        enabled: !page.saving,
        keyboardType: TextInputType.name,
        textInputAction: TextInputAction.next,
        inputFormatters: [
          LengthLimitingTextInputFormatter(UserProfile.maxUsernameLength),
        ],
        onChanged: editor.setUsername,
      ),
      AppTextField(
        controller: _email,
        label: EditProfileScreen.emailLabel,
        helperText: EditProfileScreen.emailHelper,
        enabled: false,
      ),
      AppDropdown<String>(
        label: EditProfileScreen.schoolLabel,
        placeholder: EditProfileScreen.schoolPlaceholder,
        items: [
          for (final s in page.schools)
            AppDropdownItem(value: s.id, label: s.name),
        ],
        value: school?.id,
        onChanged: page.schools.isEmpty || page.saving
            ? null
            : (id) =>
                  editor.setSchool(page.schools.firstWhere((s) => s.id == id)),
        confirmSelection: true,
      ),
      AppTextField(
        key: EditProfileScreen.programKey,
        controller: _program,
        label: EditProfileScreen.programLabel,
        placeholder: EditProfileScreen.programPlaceholder,
        errorText: page.showErrors ? page.programError : null,
        enabled: !page.saving,
        textCapitalization: TextCapitalization.characters,
        textInputAction: TextInputAction.done,
        inputFormatters: [
          LengthLimitingTextInputFormatter(UserProfile.maxProgramLength),
        ],
        onChanged: editor.setProgram,
      ),
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            EditProfileScreen.yearTitle,
            style: AppTypography.b4.copyWith(color: colors.textPrimary),
          ),
          const SizedBox(height: AppSpacing.xs),
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              for (final level in YearLevel.values)
                AppChip.choice(
                  key: EditProfileScreen.yearKeyOf(level),
                  label: level.label,
                  selected: draft.yearLevel == level,
                  onSelected: page.saving
                      ? null
                      : (_) => editor.setYearLevel(level),
                  style: AppChipStyle.neutral,
                ),
            ],
          ),
        ],
      ),
      if (failure != null)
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
      itemCount: children.length,
      separatorBuilder: (_, i) => SizedBox(
        // The button sits close under the picture.
        height: i == 0 ? AppSpacing.xxs : AppSpacing.md,
      ),
      itemBuilder: (_, i) => children[i],
    );
  }
}
