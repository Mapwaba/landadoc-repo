import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'api.dart';
import 'l10n.dart';
import 'session.dart';
import 'widgets.dart';

// Last step of registering in the app, like the websites' EmailCodePanel: Identity emails a
// 6-digit code to the address on the form (asked for as soon as the screen opens), and register
// creates the account with it. Pops with true once the account exists; with the ApiException when
// registering was refused for another reason (a phone already used, say), for the form to show;
// with null when the person goes back. A wrong or expired code stays on this screen.
class EmailCodeScreen extends StatefulWidget {
  const EmailCodeScreen({required this.email, required this.register, this.firstName, super.key});

  final String email;
  final String? firstName;
  final Future<void> Function(String code) register;

  // As the Identity service's EmailCodes.ValidMinutes
  static const validMinutes = 15;

  static Route<Object?> route({required String email, String? firstName, required Future<void> Function(String code) register}) =>
      MaterialPageRoute(builder: (_) => EmailCodeScreen(email: email, firstName: firstName, register: register));

  @override
  State<EmailCodeScreen> createState() => _EmailCodeScreenState();
}

class _EmailCodeScreenState extends State<EmailCodeScreen> {
  final _code = TextEditingController();
  bool _sent = false;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _send());
  }

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final l = context.read<L10n>();
    final messenger = ScaffoldMessenger.of(context);
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await context.read<Session>().api.requestEmailCode(widget.email, firstName: widget.firstName, language: l.language);
      if (_sent) messenger.showSnackBar(SnackBar(content: Text(l.t('newCodeOnItsWay'))));
      setState(() {
        _sent = true;
        _code.clear();
      });
    } on ApiException catch (e) {
      setState(() => _error = e.offline
          ? l.t('networkError')
          : e.code == 'too_soon'
              ? l.t('emailCodeTooSoon')
              : e.status == 429
                  ? l.t('tooManyAttempts')
                  : switch (e.code) {
                      'email' => l.t('emailTaken'),
                      'email_invalid' => l.t('emailInvalid'),
                      _ => l.t('somethingWentWrong'),
                    });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _confirm() async {
    final l = context.read<L10n>();
    final navigator = Navigator.of(context);
    final code = _code.text.trim();
    if (_busy) return;
    if (!RegExp(r'^\d{6}$').hasMatch(code)) {
      setState(() => _error = l.t('enterSixDigitCode'));
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.register(code);
      navigator.pop(true);
    } on ApiException catch (e) {
      if (e.code == 'email_code_invalid') {
        setState(() => _error = l.t('invalidResetCode'));
      } else if (e.offline) {
        setState(() => _error = l.t('networkError'));
      } else {
        navigator.pop(e);   // something on the form to fix
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.watch<L10n>();
    return Scaffold(
      appBar: AppBar(title: Text(l.t('confirmYourEmail'))),
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.all(20), children: [
          if (!_sent && _busy)
            Row(children: [
              const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)),
              const SizedBox(width: 12),
              Text(l.t('sendingCode')),
            ]),
          if (_sent) ...[
            Text(l.t('emailCodeSent').replaceAll('{0}', widget.email).replaceAll('{1}', '${EmailCodeScreen.validMinutes}')),
            const SizedBox(height: 16),
            TextField(
              controller: _code,
              autofocus: true,
              keyboardType: TextInputType.number,
              maxLength: 6,
              autofillHints: const [AutofillHints.oneTimeCode],
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: InputDecoration(labelText: l.t('sixDigitCode')),
              onSubmitted: (_) => _confirm(),
            ),
            Text(l.t('emailCodeSpam'), style: TextStyle(color: Colors.grey[700], fontSize: 13)),
            const SizedBox(height: 16),
          ],
          if (_error != null) ...[ErrorBanner(_error!), const SizedBox(height: 12)],
          if (_sent)
            FilledButton(onPressed: _busy ? null : _confirm, child: _busy ? const ButtonSpinner() : Text(l.t('createMyAccount'))),
          const SizedBox(height: 8),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            TextButton(onPressed: _busy ? null : _send, child: Text(l.t('sendNewCode'))),
            TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(l.t('useAnotherEmail'))),
          ]),
        ]),
      ),
    );
  }
}
