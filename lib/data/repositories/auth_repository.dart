import '../models/profile.dart';

/// Sign-up, log-in, log-out and password recovery (3.1, AP1–AP3). The fake
/// keeps the session in memory; a backend plugs in at
/// `lib/data/providers.dart` (D-18).
abstract interface class AuthRepository {
  /// The signed-in user, or null when signed out.
  Future<UserProfile?> currentUser();

  /// Sign-up asks Username, Email and Password (D-19); there is no full
  /// name.
  Future<UserProfile> signUp({
    required String username,
    required String email,
    required String password,
  });

  Future<UserProfile> logIn({required String email, required String password});

  /// Signs in with the school account on the school's own site ("Continue
  /// with Carsu", AH1): the profile of a student whose school is known and
  /// whose study profile is still to set up (AH2 → 96). Throws when the
  /// school sends no confirmation (AH3). The real SSO is task 11.5.
  Future<UserProfile> signInWithSchool();

  Future<void> logOut();

  /// Emails a 5-digit reset code to [email] (AP2); also "Resend email".
  Future<void> requestPasswordReset(String email);

  /// Checks the [code] sent to [email] (AP2): a token that allows
  /// [resetPassword], or null when the code is wrong.
  Future<String?> verifyResetCode({
    required String email,
    required String code,
  });

  /// Sets a new password with the token of [verifyResetCode] (AP3).
  Future<void> resetPassword({
    required String token,
    required String newPassword,
  });
}
