import '../models/profile.dart';
import '../repositories/auth_repository.dart';
import '../repositories/repository_exception.dart';
import 'fake_config.dart';
import 'samples/profile_samples.dart';

/// In-memory [AuthRepository]. Starts signed out; [signUp] and [logIn] sign
/// in, [logOut] signs out. The session routing lives in the app, not here.
/// No email is sent: any 5-digit reset code is right (the user cannot see
/// one), and [resetPassword] takes any token [verifyResetCode] gave.
class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository(this._config, {DateTime Function()? clock});

  final FakeConfig _config;
  UserProfile? _user;

  @override
  Future<UserProfile?> currentUser() =>
      _config.answer('currentUser', () => _user, empty: () => _user);

  @override
  Future<UserProfile> signUp({
    required String username,
    required String email,
    required String password,
  }) => _config.answer('signUp', () {
    if (username.trim().isEmpty || email.trim().isEmpty || password.isEmpty) {
      throw const RepositoryException('Name, email and password are required');
    }
    // A new student has no program or school yet (onboarding sets them).
    return _user = sampleUser.copyWith(
      username: username.trim(),
      email: email.trim(),
      programLabel: '',
      schoolShort: '',
    );
  });

  @override
  Future<UserProfile> logIn({
    required String email,
    required String password,
  }) => _config.answer('logIn', () {
    if (email.trim().isEmpty || password.isEmpty) {
      throw const RepositoryException('Email and password are required');
    }
    return _user = sampleUser.copyWith(email: email.trim());
  });

  @override
  Future<UserProfile> signInWithSchool() => _config.answer(
    'signInWithSchool',
    // The school is known (CSU); onboarding sets the program.
    () => _user = sampleUser.copyWith(programLabel: ''),
  );

  @override
  Future<void> logOut() => _config.answer('logOut', () => _user = null);

  /// The prefix of the fake's reset tokens.
  static const tokenPrefix = 'reset-';

  static final _code = RegExp(r'^\d{5}$');

  @override
  Future<void> requestPasswordReset(String email) =>
      _config.answer('requestPasswordReset', () {
        if (email.trim().isEmpty) {
          throw const RepositoryException('Email is required');
        }
      });

  @override
  Future<String?> verifyResetCode({
    required String email,
    required String code,
  }) => _config.answer('verifyResetCode', () {
    if (email.trim().isEmpty) {
      throw const RepositoryException('Email is required');
    }
    return _code.hasMatch(code) ? '$tokenPrefix$code' : null;
  });

  @override
  Future<void> resetPassword({
    required String token,
    required String newPassword,
  }) => _config.answer('resetPassword', () {
    if (!token.startsWith(tokenPrefix) || newPassword.isEmpty) {
      throw const RepositoryException('A valid token and password are needed');
    }
  });
}
