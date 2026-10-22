import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'l10n.dart';
import 'theme.dart';

part 'phone_data.g.dart';

// Phone numbers checked against their country's numbering plan, the same rules as the websites
// and the services (LandaDoc.Shared.Contact.PhoneNumbers), generated from libphonenumber by
// tools/phones/generate.py. Numbers are sent as "+243991234567".
class PhoneCountry {
  final String code, nameEn, nameFr;
  final int callingCode;
  final String nationalPrefix, pattern, example;
  const PhoneCountry(this.code, this.nameEn, this.nameFr, this.callingCode, this.nationalPrefix, this.pattern, this.example);

  String name(String language) => language == 'fr' ? nameFr : nameEn;
}

class PhoneNumbers {
  static const defaultCountry = 'CD';
  static final Map<String, RegExp> _patterns = {};

  static List<PhoneCountry> get countries => _rules;

  static PhoneCountry? of(String? code) {
    if (code == null) return null;
    final upper = code.trim().toUpperCase();
    for (final r in _rules) {
      if (r.code == upper) return r;
    }
    return null;
  }

  // "+243991234567", or null when it isn't a valid number. A number starting with + or 00
  // carries its own country; any other is read as a number of [country], with or without its 0.
  static String? normalize(String? input, {String? country}) {
    if (input == null || input.trim().isEmpty) return null;
    final text = input.trim();
    if (RegExp(r'[^0-9+ .\-/() ]').hasMatch(text) || text.lastIndexOf('+') > 0) return null;
    var digits = text.replaceAll(RegExp(r'[^0-9]'), '');
    var international = text.startsWith('+');
    if (!international && digits.startsWith('00')) {
      international = true;
      digits = digits.substring(2);
    }
    if (digits.length < 4 || digits.length > 17) return null;

    if (international) {
      for (var length = 1; length <= 3 && length < digits.length; length++) {
        final code = int.parse(digits.substring(0, length));
        final candidates = _rules.where((r) => r.callingCode == code).toList();
        if (candidates.isEmpty) continue;
        candidates.sort((a, b) => (b.code == country ? 1 : 0) - (a.code == country ? 1 : 0));
        final national = digits.substring(length);
        for (final rule in candidates) {
          final valid = _national(rule, national);
          if (valid != null) return '+$code$valid';
        }
        return null;
      }
      return null;
    }
    final rule = of(country) ?? of(defaultCountry)!;
    final valid = _national(rule, digits);
    return valid == null ? null : '+${rule.callingCode}$valid';
  }

  static bool isValid(String? input, {String? country}) => normalize(input, country: country) != null;

  // A Congolese number, the only kind DRC mobile money (M-Pesa, Airtel, Orange, Africell) can charge
  static bool isDrcNumber(String? input) =>
      normalize(input, country: defaultCountry)?.startsWith('+${of(defaultCountry)!.callingCode}') ?? false;

  static String? _national(PhoneCountry rule, String digits) {
    final pattern = _patterns.putIfAbsent(rule.code, () => RegExp('^(?:${rule.pattern})\$'));
    if (pattern.hasMatch(digits)) return digits;
    final prefix = rule.nationalPrefix;
    if (prefix.isNotEmpty && digits.startsWith(prefix) && pattern.hasMatch(digits.substring(prefix.length))) {
      return digits.substring(prefix.length);
    }
    return null;
  }
}

// An address mail can reach: name@domain.tld with a real top-level domain (EmailAddresses on the web)
bool isValidEmail(String? email) {
  final text = (email ?? '').trim();
  final at = text.indexOf('@');
  if (text.isEmpty || text.length > 254 || at <= 0 || at > 64) return false;
  return RegExp(
    r"^[\p{L}\p{N}!#$%&'*+/=?^_`{|}~-]+(?:\.[\p{L}\p{N}!#$%&'*+/=?^_`{|}~-]+)*@(?:[\p{L}\p{N}](?:[\p{L}\p{N}-]{0,61}[\p{L}\p{N}])?\.)+\p{L}{2,63}$",
    unicode: true,
  ).hasMatch(text);
}

// Opens a searchable list of every country (by name, ISO code or "+243"); the DRC first.
// [withDialCode] shows the calling codes, for the phone field.
Future<PhoneCountry?> pickCountry(BuildContext context, {bool withDialCode = false}) {
  return showModalBottomSheet<PhoneCountry>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _CountrySheet(withDialCode: withDialCode),
  );
}

class _CountrySheet extends StatefulWidget {
  final bool withDialCode;
  const _CountrySheet({required this.withDialCode});

  @override
  State<_CountrySheet> createState() => _CountrySheetState();
}

class _CountrySheetState extends State<_CountrySheet> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final l = context.watch<L10n>();
    final lang = l.language;
    final q = _query.trim().toLowerCase();
    final digits = q.replaceAll('+', '');
    final list = PhoneNumbers.countries.where((c) {
      if (q.isEmpty) return true;
      return c.nameEn.toLowerCase().contains(q) ||
          c.nameFr.toLowerCase().contains(q) ||
          c.code.toLowerCase() == q ||
          (digits.isNotEmpty && int.tryParse(digits) != null && '${c.callingCode}'.startsWith(digits));
    }).toList()
      ..sort((a, b) {
        if (a.code == PhoneNumbers.defaultCountry) return -1;
        if (b.code == PhoneNumbers.defaultCountry) return 1;
        return a.name(lang).compareTo(b.name(lang));
      });
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.8,
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: TextField(
              autofocus: true,
              decoration: InputDecoration(prefixIcon: const Icon(Icons.search), hintText: l.t('searchCountry')),
              onChanged: (v) => setState(() => _query = v),
            ),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: list.length,
              itemBuilder: (_, i) {
                final c = list[i];
                return ListTile(
                  dense: true,
                  leading: widget.withDialCode
                      ? SizedBox(
                          width: 56,
                          child: Text('+${c.callingCode}', style: const TextStyle(color: brandBlue, fontWeight: FontWeight.w700)),
                        )
                      : null,
                  title: Text(c.name(lang)),
                  onTap: () => Navigator.of(context).pop(c),
                );
              },
            ),
          ),
        ]),
      ),
    );
  }
}
