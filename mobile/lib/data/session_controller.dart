import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'models.dart';
import 'seed.dart';

enum SignInFailure {
  missingEmail,
  missingPassword,
  unknownEmail,
  wrongPassword,
}

class SignInResult {
  const SignInResult.success(this.account) : failure = null;
  const SignInResult.failure(this.failure) : account = null;

  final WashdayAccount? account;
  final SignInFailure? failure;

  bool get ok => account != null;

  String? get message => switch (failure) {
    SignInFailure.missingEmail => 'Enter your email address.',
    SignInFailure.missingPassword => 'Enter your password.',
    SignInFailure.unknownEmail =>
      'We couldn’t find an account with that email.',
    SignInFailure.wrongPassword => 'Check your password and try again.',
    null => null,
  };
}

class SessionController extends Notifier<WashdayAccount?> {
  @override
  WashdayAccount? build() => null;

  SignInResult signIn(String email, String password) {
    if (email.trim().isEmpty) {
      return const SignInResult.failure(SignInFailure.missingEmail);
    }
    if (password.isEmpty) {
      return const SignInResult.failure(SignInFailure.missingPassword);
    }
    final account = accountByEmail(email);
    if (account == null) {
      return const SignInResult.failure(SignInFailure.unknownEmail);
    }
    if (account.password != password) {
      return const SignInResult.failure(SignInFailure.wrongPassword);
    }
    state = account;
    return SignInResult.success(account);
  }

  void signOut() => state = null;
}

final sessionProvider = NotifierProvider<SessionController, WashdayAccount?>(
  SessionController.new,
);

/// Profile edits made in this session, keyed by account id.
///
/// The edits are kept separately from the seeded accounts so they survive a
/// route that is opened without signing in, and so signing out and back in
/// as another account does not mix them up.
class ProfileController extends Notifier<Map<String, WashdayAccount>> {
  @override
  Map<String, WashdayAccount> build() => const {};

  void save(WashdayAccount account) {
    state = {...state, account.id: account};
  }
}

final profileProvider =
    NotifierProvider<ProfileController, Map<String, WashdayAccount>>(
      ProfileController.new,
    );

/// The signed-in account, or Customer A when a route is opened directly.
final currentAccountProvider = Provider<WashdayAccount>((ref) {
  final base = ref.watch(sessionProvider) ?? washdayAccounts.first;
  final edited = ref.watch(profileProvider)[base.id];
  return edited ?? base;
});
