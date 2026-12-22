import 'package:equatable/equatable.dart';

/// The signed-in user, as stored in `users/{uid}`.
class LocalUser extends Equatable {
  const LocalUser({
    required this.id,
    required this.firstName,
    required this.lastName,
    required this.email,
    required this.reports,
    required this.thumbnailUrl,
    required this.thumbnail,
    this.profilePhotoUrl,
    this.profilePhoto,
    required this.isAdmin,
    required this.isVerified,
  });

  final String id;
  final String firstName;
  final String lastName;
  final String email;
  final int reports;

  /// Download URL of the 200x200 thumbnail, if any.
  final String? thumbnailUrl;

  /// `gs://` location of the thumbnail, if any.
  final String? thumbnail;

  /// Download URL of the full profile photo, if any.
  final String? profilePhotoUrl;

  /// `gs://` location of the full profile photo, if any.
  final String? profilePhoto;
  final bool isAdmin;
  final bool isVerified;

  String get fullName => '$firstName $lastName';

  @override
  List<Object?> get props => [
        id,
        firstName,
        lastName,
        email,
        reports,
        thumbnailUrl,
        thumbnail,
        profilePhotoUrl,
        profilePhoto,
        isAdmin,
        isVerified,
      ];
}

/// Someone who has signed up and is waiting for an admin (a pastor) to
/// approve them: `users/{uid}` with `is_verified` false.
class PendingAccount extends Equatable {
  const PendingAccount({
    required this.id,
    required this.firstName,
    required this.lastName,
    required this.email,
  });

  final String id;
  final String firstName;
  final String lastName;
  final String email;

  @override
  List<Object?> get props => [id, firstName, lastName, email];
}

/// Where the signed-in account stands. Only [Approved] accounts use the app;
/// the others see the sign-in or waiting screens.
sealed class AccountStatus extends Equatable {
  const AccountStatus();

  @override
  List<Object?> get props => [];
}

/// Nobody is signed in.
class SignedOut extends AccountStatus {
  const SignedOut();
}

/// Signed in, but there is no `users/{uid}` yet: a new account (or one whose
/// sign-up an admin rejected, which deletes the profile).
class ProfileMissing extends AccountStatus {
  const ProfileMissing({required this.id, required this.email});

  final String id;
  final String email;

  @override
  List<Object?> get props => [id, email];
}

/// Signed up and waiting for approval.
class AwaitingApproval extends AccountStatus {
  const AwaitingApproval(this.account);

  final PendingAccount account;

  @override
  List<Object?> get props => [account];
}

/// Approved by an admin; the session holds [user].
class Approved extends AccountStatus {
  const Approved(this.user);

  final LocalUser user;

  @override
  List<Object?> get props => [user];
}
