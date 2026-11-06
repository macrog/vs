import 'package:flutter/material.dart';

import '../../data/account.dart';
import '../../l10n/strings.dart';

/// Shown before the main tabs when nobody is signed in.
class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key, this.error});

  final String? error;

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

enum _Action { google, signIn, create, reset }

class _SignInScreenState extends State<SignInScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _showPassword = false;

  /// Forgot password only needs the email.
  bool _checkPassword = true;

  _Action? _busy;
  late String? _error = widget.error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  /// [task] returns true when sign-in succeeded; the app then replaces this screen
  /// once the account's data has loaded, so the button keeps its spinner.
  Future<void> _run(_Action action, Future<bool> Function() task) async {
    setState(() {
      _busy = action;
      _error = null;
    });
    try {
      if (await task()) return;
    } catch (e) {
      debugPrint('Sign-in failed: $e');
      _error = Account.messageFor(e);
    }
    if (mounted) setState(() => _busy = null);
  }

  void _withEmail(_Action action, Future<void> Function(String email, String password) task) {
    if (!_form.currentState!.validate()) return;
    _run(action, () async {
      await task(_email.text.trim(), _password.text);
      return true;
    });
  }

  void _resetPassword() {
    _checkPassword = false;
    final valid = _form.currentState!.validate();
    _checkPassword = true;
    if (!valid) return;
    final email = _email.text.trim();
    final messenger = ScaffoldMessenger.of(context);
    _run(_Action.reset, () async {
      await Account.sendPasswordReset(email);
      messenger.showSnackBar(SnackBar(content: Text(S.resetSent(email))));
      return false;
    });
  }

  Widget _icon(_Action action, IconData icon) => _busy == action
      ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2))
      : Icon(icon);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final idle = _busy == null;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(24),
                      child: Image.asset('assets/branding/icon.png', width: 112, height: 112),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    S.appTitle,
                    style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  Text(S.signInHint, style: theme.textTheme.bodyMedium, textAlign: TextAlign.center),
                  const SizedBox(height: 32),
                  SizedBox(
                    height: 56,
                    child: FilledButton.icon(
                      onPressed: idle ? () => _run(_Action.google, Account.signIn) : null,
                      icon: _icon(_Action.google, Icons.login),
                      label: Text(S.continueWithGoogle),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      const Expanded(child: Divider()),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Text(S.or, style: theme.textTheme.bodyMedium),
                      ),
                      const Expanded(child: Divider()),
                    ],
                  ),
                  const SizedBox(height: 20),
                  AutofillGroup(
                    child: Form(
                      key: _form,
                      child: Column(
                        children: [
                          TextFormField(
                            controller: _email,
                            enabled: idle,
                            keyboardType: TextInputType.emailAddress,
                            autocorrect: false,
                            textInputAction: TextInputAction.next,
                            autofillHints: const [AutofillHints.email],
                            decoration: InputDecoration(
                              labelText: S.email,
                              border: const OutlineInputBorder(),
                            ),
                            validator: (v) {
                              final email = v?.trim() ?? '';
                              return email.contains('@') && email.contains('.')
                                  ? null
                                  : S.emailInvalid;
                            },
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _password,
                            enabled: idle,
                            obscureText: !_showPassword,
                            autocorrect: false,
                            enableSuggestions: false,
                            textInputAction: TextInputAction.done,
                            autofillHints: const [AutofillHints.password],
                            onFieldSubmitted: (_) =>
                                _withEmail(_Action.signIn, Account.signInWithEmail),
                            decoration: InputDecoration(
                              labelText: S.password,
                              border: const OutlineInputBorder(),
                              suffixIcon: IconButton(
                                tooltip: _showPassword ? S.hidePassword : S.showPassword,
                                icon: Icon(
                                    _showPassword ? Icons.visibility_off : Icons.visibility),
                                onPressed: () =>
                                    setState(() => _showPassword = !_showPassword),
                              ),
                            ),
                            validator: (v) =>
                                _checkPassword && (v == null || v.isEmpty) ? S.passwordRequired : null,
                          ),
                        ],
                      ),
                    ),
                  ),
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: TextButton(
                      onPressed: idle ? _resetPassword : null,
                      child: _busy == _Action.reset
                          ? const SizedBox.square(
                              dimension: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(S.forgotPassword),
                    ),
                  ),
                  const SizedBox(height: 4),
                  SizedBox(
                    height: 52,
                    child: FilledButton.tonalIcon(
                      onPressed: idle
                          ? () => _withEmail(_Action.signIn, Account.signInWithEmail)
                          : null,
                      icon: _icon(_Action.signIn, Icons.mail_outline),
                      label: Text(S.signIn),
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 52,
                    child: OutlinedButton.icon(
                      onPressed: idle
                          ? () => _withEmail(_Action.create, Account.createAccount)
                          : null,
                      icon: _icon(_Action.create, Icons.person_add_alt),
                      label: Text(S.createAccount),
                    ),
                  ),
                  if (_error case final error?) ...[
                    const SizedBox(height: 16),
                    Text(
                      error,
                      style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.error),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
