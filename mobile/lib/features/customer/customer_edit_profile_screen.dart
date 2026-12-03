import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme.dart';
import '../../data/models.dart';
import '../../data/session_controller.dart';
import '../../shared/ambient_background.dart';
import '../../shared/page.dart';
import '../../shared/ui.dart';

/// Full-page editor for the customer's own details.
///
/// Kept as a page rather than a bottom sheet so the software keyboard can
/// shrink the form instead of covering it: the focused field and the save
/// action always stay reachable.
class CustomerEditProfileScreen extends ConsumerStatefulWidget {
  const CustomerEditProfileScreen({super.key});

  @override
  ConsumerState<CustomerEditProfileScreen> createState() =>
      _CustomerEditProfileScreenState();
}

class _CustomerEditProfileScreenState
    extends ConsumerState<CustomerEditProfileScreen> {
  late final WashdayAccount _account = ref.read(currentAccountProvider);
  late final TextEditingController _nameController = TextEditingController(
    text: _account.fullName.isEmpty ? _account.name : _account.fullName,
  );
  late final TextEditingController _emailController = TextEditingController(
    text: _account.email,
  );
  late final TextEditingController _phoneController = TextEditingController(
    text: _account.phone,
  );
  final FocusNode _nameFocus = FocusNode();
  final FocusNode _emailFocus = FocusNode();
  final FocusNode _phoneFocus = FocusNode();
  String? _nameError;
  String? _emailError;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _nameFocus.dispose();
    _emailFocus.dispose();
    _phoneFocus.dispose();
    super.dispose();
  }

  void _back() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/customer/profile');
    }
  }

  void _save() {
    final name = _nameController.text.trim();
    final email = _emailController.text.trim();
    final emailLooksValid =
        email.isNotEmpty &&
        RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email);
    if (name.isEmpty || !emailLooksValid) {
      setState(() {
        _nameError = name.isEmpty ? 'Enter your name.' : null;
        _emailError = emailLooksValid ? null : 'Enter a valid email address.';
      });
      return;
    }

    // The seeded detail carries the old first name before the dot, so only
    // the trailing part is kept when the name changes.
    final detail = _account.detail.contains(' · ')
        ? _account.detail.split(' · ').last
        : _account.detail;
    ref
        .read(profileProvider.notifier)
        .save(
          _account.copyWith(
            name: name,
            email: email,
            detail: detail,
            phone: _phoneController.text.trim(),
            fullName: name,
            avatarInitial: name.substring(0, 1).toUpperCase(),
          ),
        );
    _back();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Stack(
        children: [
          const Positioned.fill(child: WashdayAmbientBackground()),
          SafeArea(
            bottom: false,
            child: WashdayPage(
              gap: 12,
              topPadding: 10,
              bottomClearance: 24,
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: WashdayBackLink(label: 'Profile', onTap: _back),
                ),
                const WashdayPageHeading(
                  kicker: 'Account',
                  title: 'Edit profile',
                  subtitle:
                      'Update the name, email and number the shop uses to reach you.',
                  dense: true,
                ),
                WashdayCard(
                  padding: const EdgeInsets.fromLTRB(16, 15, 16, 16),
                  shadow: false,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text('Your details', style: WashdayType.title(size: 18)),
                      const SizedBox(height: 12),
                      WashdayField(
                        label: 'Name',
                        controller: _nameController,
                        hint: 'Your full name',
                        focusNode: _nameFocus,
                        textInputAction: TextInputAction.next,
                        textFieldKey: const Key('profile-name-field'),
                        errorText: _nameError,
                        onChanged: (_) {
                          if (_nameError != null) {
                            setState(() => _nameError = null);
                          }
                        },
                        onSubmitted: (_) => _emailFocus.requestFocus(),
                      ),
                      const SizedBox(height: 12),
                      WashdayField(
                        label: 'Email',
                        controller: _emailController,
                        hint: 'you@example.com',
                        focusNode: _emailFocus,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        autofillHints: const [AutofillHints.email],
                        textFieldKey: const Key('profile-email-field'),
                        errorText: _emailError,
                        onChanged: (_) {
                          if (_emailError != null) {
                            setState(() => _emailError = null);
                          }
                        },
                        onSubmitted: (_) => _phoneFocus.requestFocus(),
                      ),
                      const SizedBox(height: 12),
                      WashdayField(
                        label: 'Phone (optional)',
                        controller: _phoneController,
                        hint: 'For pickup updates',
                        focusNode: _phoneFocus,
                        keyboardType: TextInputType.phone,
                        textInputAction: TextInputAction.done,
                        textFieldKey: const Key('profile-phone-field'),
                        onSubmitted: (_) => _save(),
                      ),
                    ],
                  ),
                ),
                WashdayButton(
                  label: 'Save changes',
                  key: const Key('profile-save'),
                  onPressed: _save,
                ),
                WashdayButton(
                  label: 'Cancel',
                  tone: WashdayButtonTone.secondary,
                  onPressed: _back,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
