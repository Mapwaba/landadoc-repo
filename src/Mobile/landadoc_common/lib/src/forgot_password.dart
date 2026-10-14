import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'api.dart';
import 'l10n.dart';
import 'session.dart';
import 'widgets.dart';

// "Have you forgotten your password?", opened from the login screen: the email first, then the
// 6-digit code Identity sent by email and SMS, with the new password. Pops with the email once the
// password is changed, so the login screen can fill it in. Same steps as the websites'
// ForgotPasswordView. strictPassword (Doctor app): the new password follows the doctors' rules,
// which the server checks too.
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({this.initialEmail = '', this.strictPassword = false, super.key});

  final String initialEmail;
  final bool strictPassword;

  static Route<String> route({String initialEmail = '', bool strictPassword = false}) => MaterialPageRoute(
      builder: (_) => ForgotPasswordScreen(initialEmail: initialEmail, strictPassword: strictPassword));

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _form = GlobalKey<FormState>();
  late final _email = TextEditingController(text: widget.initialEmail.trim());
  final _code = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _codeSent = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _code.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  String _messageFor(ApiException e, L10n l) {
    if (e.offline) return l.t('networkError');
    if (e.status == 429) return l.t('tooManyAttempts');
    if (e.code == 'invalid_code') return l.t('invalidResetCode');
    if (e.status == 422) return l.t('weakPassword');
    return l.t('somethingWentWrong');
  }

  Future<void> _sendCode() async {
    final l = context.read<L10n>();
    final messenger = ScaffoldMessenger.of(context);
    if (_busy) return;
    final email = _email.text.trim();
    if (!email.contains('@') || email.startsWith('@') || email.endsWith('@')) {
      setState(() => _error = l.t('invalidEmail'));
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await context.read<Session>().api.forgotPassword(email);
      if (_codeSent) messenger.showSnackBar(SnackBar(content: Text(l.t('newCodeOnItsWay'))));
      setState(() => _codeSent = true);
    } on ApiException catch (e) {
      setState(() => _error = _messageFor(e, l));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _reset() async {
    final l = context.read<L10n>();
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    if (_busy || !_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final email = _email.text.trim();
      await context.read<Session>().api.resetPassword(email, _code.text.trim(), _password.text);
      messenger.showSnackBar(SnackBar(content: Text(l.t('passwordResetDone'))));
      navigator.pop(email);
    } on ApiException catch (e) {
      setState(() => _error = _messageFor(e, l));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _changeEmail() => setState(() {
        _codeSent = false;
        _error = null;
        _code.clear();
        _password.clear();
        _confirm.clear();
      });

  @override
  Widget build(BuildContext context) {
    final l = context.watch<L10n>();
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(title: Text(l.t('forgottenPasswordTitle')), backgroundColor: Colors.white),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (!_codeSent) ...[
                  Text(l.t('forgotPasswordIntro')),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    autofillHints: const [AutofillHints.email],
                    textInputAction: TextInputAction.done,
                    onFieldSubmitted: (_) => _sendCode(),
                    decoration: InputDecoration(labelText: l.t('email')),
                  ),
                ] else ...[
                  InfoBanner(l.f('resetCodeSent', [_email.text.trim()]), icon: Icons.mark_email_read_outlined),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _code,
                    keyboardType: TextInputType.number,
                    autofillHints: const [AutofillHints.oneTimeCode],
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)],
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(labelText: l.t('sixDigitCode')),
                    validator: (v) => (v ?? '').trim().length != 6 ? l.t('enterSixDigitCode') : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _password,
                    obscureText: true,
                    autofillHints: const [AutofillHints.newPassword],
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(
                      labelText: l.t('newPassword'),
                      helperText: widget.strictPassword ? l.t('strictPasswordRules') : l.t('passwordTooShort'),
                      helperMaxLines: 4,
                    ),
                    validator: (v) => (v ?? '').length < 8 ? l.t('passwordTooShort') : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _confirm,
                    obscureText: true,
                    autofillHints: const [AutofillHints.newPassword],
                    textInputAction: TextInputAction.done,
                    onFieldSubmitted: (_) => _reset(),
                    decoration: InputDecoration(labelText: l.t('confirmPassword')),
                    validator: (v) => v != _password.text ? l.t('passwordsDiffer') : null,
                  ),
                ],
                if (_error != null) ...[const SizedBox(height: 12), ErrorBanner(_error!)],
                const SizedBox(height: 20),
                if (!_codeSent)
                  FilledButton(onPressed: _busy ? null : _sendCode, child: _busy ? const ButtonSpinner() : Text(l.t('sendMeACode')))
                else ...[
                  FilledButton(onPressed: _busy ? null : _reset, child: _busy ? const ButtonSpinner() : Text(l.t('changeMyPassword'))),
                  const SizedBox(height: 8),
                  TextButton(onPressed: _busy ? null : _sendCode, child: Text(l.t('sendNewCode'))),
                  TextButton(onPressed: _busy ? null : _changeEmail, child: Text(l.t('useAnotherEmail'))),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
