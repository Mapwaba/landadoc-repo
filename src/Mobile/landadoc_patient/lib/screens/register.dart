import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:landadoc_common/landadoc_common.dart';


// The essentials of the web registration: name, email, phone, password, ID number and country
// (it decides which payment methods are offered). The email and the phone are checked like on the
// website — the phone against its country's numbering plan. Address details and a photo can be
// added later on the website.
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _form = GlobalKey<FormState>();
  final _first = TextEditingController();
  final _last = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _idNumber = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  String _country = PhoneNumbers.defaultCountry;   // country of residence
  String _dialCountry = PhoneNumbers.defaultCountry;  // whose calling code the phone uses
  bool _dialPicked = false;                          // until then it follows the country of residence
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    for (final c in [_first, _last, _email, _phone, _idNumber, _password, _confirm]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    final l = context.read<L10n>();
    if (_busy || !_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await context.read<Session>().register({
        'email': _email.text.trim(),
        'password': _password.text,
        'firstName': _first.text.trim(),
        'lastName': _last.text.trim(),
        'phone': PhoneNumbers.normalize(_phone.text, country: _dialCountry) ?? _phone.text.trim(),
        'country': _country,
        'idNumber': _idNumber.text.trim(),
      });
      if (mounted) Navigator.of(context).popUntil((r) => r.isFirst);
    } on ApiException catch (e) {
      setState(() => _error = e.offline
          ? l.t('networkError')
          : switch (e.code) {
              'email_invalid' => l.t('emailInvalid'),
              'phone_invalid' => l.t('phoneInvalidAnyCountry'),
              _ => e.message ?? l.t('registerFailed'),
            });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  // The calling code (tap to pick another country) next to the number, checked for that country
  Widget _phoneRow(L10n l) {
    final dial = PhoneNumbers.of(_dialCountry)!;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SizedBox(
          width: 104,
          child: InkWell(
            onTap: () async {
              final picked = await pickCountry(context, withDialCode: true);
              if (picked != null) {
                setState(() {
                  _dialCountry = picked.code;
                  _dialPicked = true;
                });
              }
            },
            child: InputDecorator(
              decoration: InputDecoration(labelText: l.t('countryCode')),
              child: Text('${dial.code} +${dial.callingCode}', style: const TextStyle(fontWeight: FontWeight.w600)),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: TextFormField(
            controller: _phone,
            keyboardType: TextInputType.phone,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(
              labelText: l.t('phone'),
              helperText: dial.example.isEmpty ? null : l.f('phoneExample', [dial.example]),
            ),
            validator: (v) {
              if ((v ?? '').trim().isEmpty) return l.t('required');
              if (PhoneNumbers.isValid(v, country: _dialCountry)) return null;
              return dial.example.isEmpty ? l.t('phoneInvalidAnyCountry') : l.f('phoneInvalid', [dial.name(l.language), dial.example]);
            },
          ),
        ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.watch<L10n>();
    String? required(String? v) => (v ?? '').trim().isEmpty ? l.t('required') : null;
    Widget field(TextEditingController c, String label, {TextInputType? type, bool obscure = false, String? Function(String?)? validator, bool last = false}) =>
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: TextFormField(
            controller: c,
            keyboardType: type,
            obscureText: obscure,
            textInputAction: last ? TextInputAction.done : TextInputAction.next,
            onFieldSubmitted: last ? (_) => _submit() : null,
            decoration: InputDecoration(labelText: label),
            validator: validator ?? required,
          ),
        );

    return Scaffold(
      backgroundColor: Colors.white,   // the logo has a white background
      appBar: AppBar(title: Text(l.t('register'))),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const BrandHeader(width: 200),
                const SizedBox(height: 24),
                field(_first, l.t('firstName')),
                field(_last, l.t('lastName')),
                field(_email, l.t('email'), type: TextInputType.emailAddress,
                    validator: (v) => (v ?? '').trim().isEmpty ? l.t('required') : (isValidEmail(v) ? null : l.t('emailInvalid'))),
                // Country of residence: every country, searchable
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: InkWell(
                    onTap: () async {
                      final picked = await pickCountry(context);
                      if (picked == null) return;
                      setState(() {
                        _country = picked.code;
                        if (!_dialPicked) _dialCountry = picked.code;
                      });
                    },
                    child: InputDecorator(
                      decoration: InputDecoration(labelText: l.t('country'), suffixIcon: const Icon(Icons.arrow_drop_down)),
                      child: Text(PhoneNumbers.of(_country)?.name(l.language) ?? _country),
                    ),
                  ),
                ),
                _phoneRow(l),
                field(_idNumber, l.t('idNumber')),
                field(_password, l.t('password'), obscure: true,
                    validator: (v) => (v ?? '').length < 8 ? l.t('passwordTooShort') : null),
                field(_confirm, l.t('confirmPassword'), obscure: true, last: true,
                    validator: (v) => v == _password.text ? null : l.t('passwordsDiffer')),
                if (_error != null) ...[ErrorBanner(_error!), const SizedBox(height: 12)],
                FilledButton(onPressed: _busy ? null : _submit, child: _busy ? const ButtonSpinner() : Text(l.t('register'))),
                TextButton(onPressed: () => Navigator.of(context).pop(), child: Text('${l.t('haveAccount')} ${l.t('logIn')}')),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
