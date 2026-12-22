import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../application/appearance/appearance_cubit.dart';
import '../../../application/authentication/authentication_cubit.dart';
import '../../../application/links/links_cubit.dart';
import '../../../application/profile/profile_cubit.dart';
import '../../../domain/appearance/entities.dart';
import '../../design_system/components.dart';
import '../../foundation/feedback/toast.dart';
import '../../foundation/navigation/app_navigator.dart';
import '../../foundation/platform/external_links.dart';
import '../../foundation/platform/image_picking.dart';
import '../../foundation/platform/picked_image.dart';

/// Subject of the help email (support inbox filter).
const kHelpEmailSubject = 'WPA_BE_APP_Help_Request';

/// Profile tab. Expects a [ProfileCubit] above it, plus the app-scope
/// [AuthenticationCubit], [LinksCubit] and [AppearanceCubit].
///
/// Phone: the profile card above the settings groups. Tablet: the card on
/// the left, the groups on the right.
class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key, required this.appVersion});

  final String appVersion;

  @override
  Widget build(BuildContext context) {
    return BlocListener<ProfileCubit, ProfileState>(
      listenWhen: (a, b) => a.errorId != b.errorId && b.errorMessage != null,
      listener: (context, s) => AppToast.error(context, s.errorMessage!),
      child: Scaffold(
        body: PageScrollView(
          children: [
            const PageHeading(
              'Profile',
              padding: EdgeInsets.only(top: 12, bottom: 20),
            ),
            TwoColumn(
              breakpoint: 600,
              startFlex: 9,
              endFlex: 11,
              start: const _ProfileCard(),
              stackedGap: 0,
              end: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const LabeledDivider('Bible'),
                  RowGroup(
                    children: [
                      SettingsRow(
                        label: 'My Notes & Saved Verses',
                        subtitle: 'Saved verses and private notes',
                        leadingIcon: Icons.bookmarks_outlined,
                        onTap: () => context.navigator.openBibleNotes(),
                      ),
                    ],
                  ),
                  const LabeledDivider('Settings'),
                  RowGroup(
                    children: [
                      SettingsRow(
                        label: 'Notification Settings',
                        subtitle: 'Choose what you are notified about',
                        leadingIcon: Icons.notifications_none_rounded,
                        onTap: () =>
                            context.navigator.openNotificationSettings(),
                      ),
                      SettingsRow(
                        key: const Key('change-email-row'),
                        label: 'Change Email',
                        subtitle: 'The email you sign in with',
                        leadingIcon: Icons.alternate_email_rounded,
                        onTap: () => context.navigator.openChangeEmail(),
                      ),
                      const AppearanceRow(),
                    ],
                  ),
                  const _OtherSection(),
                  const SizedBox(height: AppSpacing.xl),
                  Text(
                    'Version $appVersion',
                    textAlign: TextAlign.center,
                    style: context.text.bodySmall,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Sage card: photo (tap EDIT to change it), name, email and Logout.
class _ProfileCard extends StatelessWidget {
  const _ProfileCard();

  @override
  Widget build(BuildContext context) {
    final user = context.select((ProfileCubit c) => c.state.user);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const LabeledDivider('Your account'),
        HeroCard(
          flat: true,
          padding: const EdgeInsets.fromLTRB(20, 28, 20, 20),
          child: Column(
            children: [
              const _Photo(),
              if (user != null) ...[
                const SizedBox(height: 14),
                Text(
                  user.fullName,
                  textAlign: TextAlign.center,
                  style: context.text.headlineSmall?.copyWith(
                    color: Colors.white,
                  ),
                ),
                if (user.email.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    user.email,
                    textAlign: TextAlign.center,
                    style: context.text.bodySmall?.copyWith(
                      color: Colors.white.withValues(alpha: 0.72),
                    ),
                  ),
                ],
              ],
              const SizedBox(height: 20),
              Divider(color: Colors.white.withValues(alpha: 0.18)),
              const SizedBox(height: 12),
              const _LogoutButton(),
            ],
          ),
        ),
      ],
    );
  }
}

class _Photo extends StatelessWidget {
  const _Photo();

  static const _diameter = AppSizes.profilePhoto;

  Future<void> _pick(BuildContext context) async {
    final cubit = context.read<ProfileCubit>();
    final image = await pickImageFromGallery();
    if (image != null) await cubit.uploadPhoto(image);
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<ProfileCubit>().state;
    final user = state.user;
    if (user == null) return const SizedBox.shrink();

    final Widget photo;
    if (state.isUploading) {
      photo = Image.asset(AppAssets.profilePlaceholder, fit: BoxFit.cover);
    } else if (state.uploadedImage != null) {
      photo = PickedImageView(image: state.uploadedImage!, fit: BoxFit.cover);
    } else {
      photo = AppAvatar(
        imageUrl: user.thumbnailUrl,
        previewUrl: user.profilePhotoUrl,
        name: user.fullName,
        size: _diameter,
      );
    }

    final label = state.isUploading ? '${state.uploadPercent}%' : 'EDIT';
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.5),
          width: 2,
        ),
      ),
      child: ClipOval(
        child: Stack(
          alignment: AlignmentDirectional.bottomCenter,
          children: [
            SizedBox.square(dimension: _diameter, child: photo),
            Semantics(
              button: !state.isUploading,
              label: state.isUploading ? null : 'Edit profile photo',
              child: GestureDetector(
                onTap: state.isUploading ? null : () => _pick(context),
                child: Container(
                  color: context.colors.sageDark.withValues(alpha: 0.72),
                  width: _diameter,
                  height: 28,
                  alignment: Alignment.center,
                  child: Text(
                    label,
                    textScaler: TextScaler.noScaling,
                    style: context.textStyles.eyebrow.copyWith(
                      color: Colors.white,
                      fontSize: 10,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LogoutButton extends StatelessWidget {
  const _LogoutButton();

  @override
  Widget build(BuildContext context) {
    return TextButton.icon(
      onPressed: () => context.read<AuthenticationCubit>().signOut(),
      style: TextButton.styleFrom(
        foregroundColor: Colors.white,
        backgroundColor: Colors.white.withValues(alpha: 0.14),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
      ),
      icon: const Icon(Icons.logout_rounded, size: 18),
      label: Text(
        'Logout',
        style: context.text.labelLarge?.copyWith(color: Colors.white),
      ),
    );
  }
}

/// Light / dark / system theme choice.
class AppearanceRow extends StatelessWidget {
  const AppearanceRow({super.key});

  @override
  Widget build(BuildContext context) {
    final mode = context.select((AppearanceCubit c) => c.state.mode);
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const IconTile(icon: Icons.contrast_rounded, size: 40),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Appearance', style: context.text.titleSmall),
                    const SizedBox(height: 2),
                    Text(
                      'Light, dark, or match your device',
                      style: context.text.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          SegmentedTabs<AppearanceMode>(
            selected: mode,
            onChanged: context.read<AppearanceCubit>().setMode,
            options: const [
              SegmentOption(
                value: AppearanceMode.system,
                label: 'System',
                icon: Icons.brightness_auto_outlined,
              ),
              SegmentOption(
                value: AppearanceMode.light,
                label: 'Light',
                icon: Icons.light_mode_outlined,
              ),
              SegmentOption(
                value: AppearanceMode.dark,
                label: 'Dark',
                icon: Icons.dark_mode_outlined,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _OtherSection extends StatelessWidget {
  const _OtherSection();

  Future<void> _confirmDelete(BuildContext context) async {
    final auth = context.read<AuthenticationCubit>();
    final confirmed = await showConfirmDialog(
      context,
      title: 'Delete my Account',
      message: 'This account will be permanently disabled and all data '
          'associated with this account will be deleted. Would you like to '
          'proceed?',
      destructive: true,
    );
    if (!confirmed) return;
    final errorIdBefore = auth.state.errorId;
    await auth.initiateDelete();
    final error = auth.state.errorMessage;
    if (context.mounted &&
        auth.state.errorId != errorIdBefore &&
        error != null) {
      AppToast.error(context, error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final links = context.select((LinksCubit c) => c.state.links);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const LabeledDivider('Other'),
        RowGroup(
          children: [
            SettingsRow(
              label: 'Privacy Policy',
              leadingIcon: Icons.privacy_tip_outlined,
              icon: Icons.open_in_new_rounded,
              onTap: () => openExternal(
                context,
                tryParseUri(links.privacyPolicyLink),
              ),
            ),
            SettingsRow(
              label: 'Terms of Use',
              leadingIcon: Icons.description_outlined,
              icon: Icons.open_in_new_rounded,
              onTap: () => openExternal(
                context,
                tryParseUri(links.termsOfUseLink),
              ),
            ),
            SettingsRow(
              label: 'Help',
              leadingIcon: Icons.help_outline_rounded,
              icon: Icons.mail_outline_rounded,
              onTap: () => openExternal(
                context,
                mailtoUri(links.helpEmail, kHelpEmailSubject),
              ),
            ),
            SettingsRow(
              label: 'Report a Problem',
              leadingIcon: Icons.flag_outlined,
              onTap: () => context.navigator.openReportProblem(),
            ),
            SettingsRow(
              label: 'Delete my Account',
              leadingIcon: Icons.person_remove_outlined,
              icon: Icons.delete,
              destructive: true,
              onTap: () => _confirmDelete(context),
            ),
          ],
        ),
      ],
    );
  }
}
