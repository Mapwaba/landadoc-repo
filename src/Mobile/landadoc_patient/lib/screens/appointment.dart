import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:landadoc_common/landadoc_common.dart';


// One appointment and its payment. Mobile Money: the patient gets a prompt on their phone; this
// screen checks every few seconds until the payment is recorded (or fails). Card (outside the
// DRC only) opens the secure card page in the browser. Insurance stays on the website for now.
class AppointmentScreen extends StatefulWidget {
  final String appointmentId;
  const AppointmentScreen(this.appointmentId, {super.key});

  @override
  State<AppointmentScreen> createState() => _AppointmentScreenState();
}

enum _Operator { airtel, orange, mpesa, africell }

class _AppointmentScreenState extends State<AppointmentScreen> {
  Appointment? _appointment;
  Payment? _payment;
  Refund? _refund;   // once cancelled: what goes back
  String? _loadError;
  Timer? _poll;

  final _name = TextEditingController();
  final _phone = TextEditingController();
  _Operator _operator = _Operator.mpesa;
  Clinic? _place;
  bool _paying = false;
  bool _waiting = false;   // the prompt is on the patient's phone
  // What the phone asks for when the gateway adds its fee on top: [total, price, LandaDoc fee,
  // Makuta fee] (+ cash at the clinic when only the deposit was asked for)
  List<num>? _toApprove;
  bool _cashAtClinic = false;   // pay only the deposit now, the rest in cash to the doctor
  bool _cashAccepted = false;   // the doctor lets patients pay the rest in cash (asked while there's something to pay)
  bool _waitingCard = false;   // waiting for a Visa card payment made on Makuta's page
  String? _payError;
  // Someone else pays: the booking's payment link ({token, url, expiresAt}), once made
  Map<String, dynamic>? _link;
  bool _makingLink = false;
  String? _linkError;

  @override
  void initState() {
    super.initState();
    final user = context.read<Session>().user;
    _name.text = user?.fullName ?? '';
    _phone.text = user?.phone ?? '';
    _load();
  }

  @override
  void dispose() {
    _poll?.cancel();
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final api = context.read<Session>().api;
    final l = context.read<L10n>();
    try {
      final results = await Future.wait([api.appointment(widget.appointmentId), api.paymentFor(widget.appointmentId)]);
      final appointment = results[0] as Appointment;
      final refund = appointment.status == AppointmentStatus.cancelled ? await api.refundFor(widget.appointmentId) : null;
      // A payment link made before (only while there's something to pay)
      Map<String, dynamic>? link;
      var cashAccepted = _cashAccepted;
      if (appointment.status == AppointmentStatus.pending) {
        try {
          link = await api.paymentLinkFor(widget.appointmentId);
        } on ApiException {
          link = null;
        }
        try {
          cashAccepted = await api.doctorAcceptsCash(appointment.doctorId);
        } on ApiException {
          cashAccepted = false;   // offline: the choice can't be offered safely
        }
      }
      // Where to go: the establishment chosen when booking, named from the doctor's list
      Clinic? place = _place;
      if (place == null && appointment.clinicId != null) {
        try {
          place = (await api.doctor(appointment.doctorId)).clinics.where((c) => c.id == appointment.clinicId).firstOrNull;
        } on ApiException {
          place = null;   // the rest of the page doesn't need it
        }
      }
      if (!mounted) return;
      setState(() {
        _place = place;
        _appointment = appointment;
        _payment = results[1] as Payment?;
        _refund = refund;
        _link = link ?? _link;
        _cashAccepted = cashAccepted;
        if (!cashAccepted) _cashAtClinic = false;
        _loadError = null;
      });
    } on ApiException catch (e) {
      if (mounted) setState(() => _loadError = e.offline ? l.t('networkError') : (e.message ?? l.t('networkError')));
    }
  }

  Future<void> _payMobileMoney() async {
    final payment = _payment;
    if (payment == null || _paying) return;
    final l = context.read<L10n>();
    if (_name.text.trim().isEmpty || _phone.text.trim().isEmpty) {
      setState(() => _payError = l.t('required'));
      return;
    }
    if (!PhoneNumbers.isDrcNumber(_phone.text)) {
      setState(() => _payError = l.t('mobileNumberInvalid'));
      return;
    }
    setState(() {
      _paying = true;
      _payError = null;
    });
    try {
      final operatorName = switch (_operator) {
        _Operator.airtel => 'Airtel',
        _Operator.orange => 'Orange',
        _Operator.mpesa => 'Mpesa',
        _Operator.africell => 'Africell',
      };
      final answer = await context.read<Session>().api.pay(payment.id, {
        'provider': 'Makuta',
        'phoneNumber': PhoneNumbers.normalize(_phone.text, country: PhoneNumbers.defaultCountry),
        'operator': operatorName,
        'patientFullName': _name.text.trim(),
        'cashAtClinic': _cashAtClinic,
      });
      // Some operators confirm on a Makuta page instead of a prompt on the phone
      final url = answer['checkoutUrl'] as String?;
      if (url != null) await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
      if (!mounted) return;
      final total = answer['total'] as num?, fee = answer['fee'] as num?, cash = answer['cashDue'] as num?;
      setState(() {
        _waitingCard = false;
        _toApprove = total != null && fee != null
            ? [total, (answer['price'] as num?) ?? payment.gross, (answer['landaDocFee'] as num?) ?? 0, fee, ?cash]
            : null;
        _waiting = true;
      });
      _startPolling();
    } on ApiException catch (e) {
      setState(() => _payError = e.offline ? l.t('networkError') : '${l.t('payFailed')}${e.message != null ? ' (${e.message})' : ''}');
    } finally {
      if (mounted) setState(() => _paying = false);
    }
  }

  // Card (Visa / Mastercard) through Makuta, for every payer. Makuta wants the payer's phone number (not
  // the card's); the card is typed on Makuta's page, opened in the browser, then the payment is polled
  Future<void> _payByVisaCard() async {
    final payment = _payment;
    if (payment == null || _paying) return;
    final l = context.read<L10n>();
    if (_name.text.trim().isEmpty || _phone.text.trim().isEmpty) {
      setState(() => _payError = l.t('required'));
      return;
    }
    // A card payer may live anywhere: any valid number, read in their country unless typed with its + code
    final country = context.read<Session>().country;
    final phoneCountry = (country == null || country.isEmpty) ? PhoneNumbers.defaultCountry : country;
    final phone = PhoneNumbers.normalize(_phone.text, country: phoneCountry);
    if (phone == null) {
      setState(() => _payError = l.t('cardPhoneInvalid'));
      return;
    }
    setState(() {
      _paying = true;
      _payError = null;
    });
    try {
      final answer = await context.read<Session>().api.pay(payment.id, {
        'provider': 'MakutaCard',
        'phoneNumber': phone,
        'patientFullName': _name.text.trim(),
        'cashAtClinic': _cashAtClinic,
      });
      final url = answer['checkoutUrl'] as String?;
      if (url != null) await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
      if (!mounted) return;
      setState(() {
        _toApprove = null;
        _waitingCard = true;
        _waiting = true;
      });
      _startPolling();
    } on ApiException catch (e) {
      setState(() => _payError = e.offline ? l.t('networkError') : '${l.t('payFailed')}${e.message != null ? ' (${e.message})' : ''}');
    } finally {
      if (mounted) setState(() => _paying = false);
    }
  }

  Future<void> _createLink() async {
    final payment = _payment;
    final a = _appointment;
    if (payment == null || a == null || _makingLink) return;
    final session = context.read<Session>();
    final l = context.read<L10n>();
    setState(() {
      _makingLink = true;
      _linkError = null;
    });
    try {
      // Whom it's for, shown shortened on the link's page ("Ruth M.")
      final patientName = a.patientId == session.userId ? session.user?.fullName : a.patientName;
      final link = await session.api.createPaymentLink(payment.id, patientName);
      if (mounted) setState(() => _link = link);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _linkError = e.code == 'link_expired'
          ? l.t('payLinkExpired')
          : e.offline
              ? l.t('networkError')
              : l.t('payLinkFailed'));
      if (e.code == 'booking_closed') await _load();
    } finally {
      if (mounted) setState(() => _makingLink = false);
    }
  }

  // The link on the LandaDoc website the app points to
  String _linkUrl(Map<String, dynamic> link) => '${ApiConfig.patientWebsite}/pay/${link['token']}';

  Future<void> _shareOnWhatsApp(Map<String, dynamic> link, L10n l) async {
    final a = _appointment;
    final text = l.f('payLinkWhatsAppText', [
      a?.doctorName ?? '',
      a == null ? '' : DateFormat('dd/MM/yyyy HH:mm', l.language).format(a.slotStart),
      _linkUrl(link),
    ]);
    await launchUrl(Uri.parse('https://wa.me/?text=${Uri.encodeComponent(text)}'), mode: LaunchMode.externalApplication);
  }

  List<Widget> _someoneElsePays(L10n l) {
    final link = _link;
    final expiresAt = link == null ? null : DateTime.tryParse(link['expiresAt'] as String? ?? '')?.toLocal();
    return [
      const Divider(height: 32),
      Text(l.t('someoneElsePays'), style: const TextStyle(fontWeight: FontWeight.w600)),
      const SizedBox(height: 6),
      if (_linkError != null) ...[ErrorBanner(_linkError!), const SizedBox(height: 8)],
      if (link == null) ...[
        Text(l.t('payLinkIntro'), style: TextStyle(color: Colors.grey[700], fontSize: 13)),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: _makingLink ? null : _createLink,
          icon: _makingLink ? const ButtonSpinner() : const Icon(Icons.link),
          label: Text(l.t('createPayLink')),
        ),
      ] else if (expiresAt != null && expiresAt.isAfter(DateTime.now())) ...[
        SelectableText(_linkUrl(link), style: const TextStyle(color: brandBlue)),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(
            child: OutlinedButton.icon(
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: _linkUrl(link)));
                if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l.t('linkCopied'))));
              },
              icon: const Icon(Icons.copy),
              label: Text(l.t('copyLink')),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: const Color(0xFF25D366)),
              onPressed: () => _shareOnWhatsApp(link, l),
              icon: const Icon(Icons.chat),
              label: Text(l.t('sendOnWhatsApp')),
            ),
          ),
        ]),
        const SizedBox(height: 6),
        Text(l.f('payLinkValidUntil', [DateFormat('dd/MM/yyyy HH:mm', l.language).format(expiresAt)]),
            style: TextStyle(color: Colors.grey[600], fontSize: 13)),
      ] else
        Text(l.t('payLinkExpired'), style: TextStyle(color: Colors.grey[700], fontSize: 13)),
    ];
  }

  // Every 4 s for up to 3 min, until this attempt's outcome arrives: a new row after the one shown
  // before paying (a retry after a failed attempt starts from that Failed row)
  void _startPolling() {
    _poll?.cancel();
    final rowBefore = _payment?.id;
    var ticks = 0;
    _poll = Timer.periodic(const Duration(seconds: 4), (timer) async {
      ticks++;
      try {
        final payment = await context.read<Session>().api.paymentFor(widget.appointmentId);
        if (!mounted) return;
        if (payment != null && payment.id != rowBefore && payment.status != PaymentStatus.pending) {
          timer.cancel();
          await _load();
          if (!mounted) return;
          setState(() {
            _waiting = false;
            if (payment.status == PaymentStatus.failed) _payError = context.read<L10n>().t('paymentFailedRetry');
          });
        }
      } catch (_) {
        // a missed check is fine; the next one tries again
      }
      if (ticks >= 45) {
        timer.cancel();
        if (mounted) setState(() => _waiting = false);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = context.watch<L10n>();
    final a = _appointment;
    final p = _payment;
    final session = context.watch<Session>();
    final inDrc = (session.country ?? '').toUpperCase() == 'CD';
    final format = DateFormat('EEEE d MMMM y · HH:mm', l.language);

    return Scaffold(
      appBar: AppBar(title: Text(a == null ? l.t('appointment') : l.f('ref', [a.refNumber]))),
      body: _loadError != null && a == null
          ? RetryPanel(_loadError!, _load)
          : a == null
              ? const Center(child: CircularProgressIndicator())
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 32), children: [
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(18),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Row(children: [
                            PersonAvatar(initials: PersonAvatar.initialsOf(a.doctorName), photoUrl: Api.photoUrl(a.doctorId), size: 52),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Text(a.doctorName ?? '—', style: const TextStyle(color: brandText, fontSize: 18, fontWeight: FontWeight.w700)),
                                if (a.specialty != null) Text(l.specialty(a.specialty!), style: const TextStyle(color: brandMuted)),
                              ]),
                            ),
                          ]),
                          const SizedBox(height: 12),
                          AppointmentStatusChip(a.status, l.t(a.statusKey)),
                          const Divider(height: 28),
                          _line(Icons.event, format.format(a.slotStart)),
                          if (_place != null)
                            PlaceBanner(_place!)
                          else if (a.clinicName != null)
                            _line(Icons.location_on_outlined, a.clinicName!),
                          if (a.patientId != session.userId && a.patientName != null) _line(Icons.person_outline, l.f('for', [a.patientName!])),
                          if ((a.motif ?? '').isNotEmpty) _line(Icons.notes, a.motif!),
                        ]),
                      ),
                    ),
                    if (a.status == AppointmentStatus.cancelled && a.cancelledBy != null) ...[
                      const SizedBox(height: 16),
                      CancellationNote(a, refund: _refund, paidByInsurance: _paidByInsurance),
                    ],
                    if (a.status == AppointmentStatus.noShow) ...[
                      const SizedBox(height: 16),
                      ErrorBanner(l.t('noShowNote')),
                    ],
                    if (p != null && a.status != AppointmentStatus.cancelled) ...[
                      const SizedBox(height: 16),
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(18),
                          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                            Row(children: [
                              Text(l.t('payment'), style: const TextStyle(color: brandText, fontSize: 17, fontWeight: FontWeight.w600)),
                              const Spacer(),
                              Text('${money(p.gross)} · ${l.t(p.statusKey)}', style: const TextStyle(color: brandBlue, fontWeight: FontWeight.w700)),
                            ]),
                            const SizedBox(height: 12),
                            // Cash at the clinic: the deposit is paid, the rest goes to the doctor in cash
                            if (p.status == PaymentStatus.completed && (p.cashDue ?? 0) > 0) ...[
                              if (p.cashCollectedAt != null)
                                InfoBanner(
                                    l.f('cashPaidOn', [p.cashDue!.toStringAsFixed(2), DateFormat('dd/MM/yyyy', l.language).format(p.cashCollectedAt!)]),
                                    icon: Icons.task_alt)
                              else if (a.status != AppointmentStatus.noShow) ...[
                                InfoBanner(l.f('cashDueAtClinic', [p.cashDue!.toStringAsFixed(2)]), icon: Icons.payments_outlined),
                                // The code the patient reads to the doctor when handing over the cash
                                if (p.cashCode case final code? when code.length == 6) ...[
                                  const SizedBox(height: 10),
                                  Text(l.f('cashCodeForDoctor', ['${code.substring(0, 3)} ${code.substring(3)}']),
                                      style: const TextStyle(color: brandText)),
                                  const SizedBox(height: 6),
                                  Center(
                                    child: SelectableText('${code.substring(0, 3)} ${code.substring(3)}',
                                        style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w700, letterSpacing: 4, color: brandBlue)),
                                  ),
                                ],
                              ],
                            ],
                            // Also after a failed attempt: the booking is kept until the time to pay runs out
                            if ((p.status == PaymentStatus.pending || p.status == PaymentStatus.failed) && a.status == AppointmentStatus.pending) ...[
                              if (p.status == PaymentStatus.failed && !_waiting && _payError == null) ...[
                                ErrorBanner(l.t('paymentFailedRetry')),
                                const SizedBox(height: 12),
                              ],
                              ..._payForm(l, inDrc),
                            ],
                          ]),
                        ),
                      ),
                    ],
                    if (a.canBeCancelled && !_waiting) ...[
                      const SizedBox(height: 20),
                      OutlinedButton.icon(
                        onPressed: _cancel,
                        icon: const Icon(Icons.event_busy, color: Color(0xFFDC2626)),
                        label: Text(l.t('cancelAppointment'), style: const TextStyle(color: Color(0xFFDC2626))),
                        style: OutlinedButton.styleFrom(side: const BorderSide(color: Color(0xFFFCA5A5))),
                      ),
                    ],
                  ]),
                ),
    );
  }

  bool get _paidByInsurance => _payment?.provider == 'Insurance';

  Future<void> _cancel() async {
    final cancelled = await showCancelSheet(context, widget.appointmentId, paidByInsurance: _paidByInsurance);
    if (cancelled == null || !mounted) return;
    _poll?.cancel();
    setState(() => _appointment = cancelled);
    // Payment works on the refund a moment later
    await Future<void>.delayed(const Duration(milliseconds: 1500));
    if (mounted) await _load();
  }

  Widget _line(IconData icon, String text) => Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, size: 18, color: brandBlue),
          const SizedBox(width: 10),
          Expanded(child: Text(text)),
        ]),
      );

  List<Widget> _payForm(L10n l, bool inDrc) {
    if (_waiting) {
      return [
        InfoBanner(
            _waitingCard
                ? l.t('visaCardInBrowser')
                : _toApprove != null
                    ? l.f(_toApprove!.length > 4 ? 'cashDepositApproveTotal' : 'mobileMoneyApproveTotal',
                        _toApprove!.map((v) => v.toStringAsFixed(2)).toList())
                    : l.t('checkPhone'),
            icon: _waitingCard ? Icons.credit_card : Icons.phone_android),
        const SizedBox(height: 12),
        const Center(child: CircularProgressIndicator()),
      ];
    }
    return [
      Text(l.t('mobileMoney'), style: const TextStyle(fontWeight: FontWeight.w600)),
      const SizedBox(height: 8),
      TextField(controller: _name, decoration: InputDecoration(labelText: l.t('fullName'))),
      const SizedBox(height: 10),
      TextField(controller: _phone, keyboardType: TextInputType.phone, decoration: InputDecoration(labelText: l.t('mobileNumber'), hintText: '081 000 0000')),
      const SizedBox(height: 10),
      DropdownButtonFormField<_Operator>(
        initialValue: _operator,
        decoration: InputDecoration(labelText: l.t('operator')),
        items: const [
          DropdownMenuItem(value: _Operator.mpesa, child: Text('M-Pesa (Vodacom)')),
          DropdownMenuItem(value: _Operator.orange, child: Text('Orange Money')),
          DropdownMenuItem(value: _Operator.airtel, child: Text('Airtel Money')),
          DropdownMenuItem(value: _Operator.africell, child: Text('Africell (Afrimoney)')),
        ],
        onChanged: (v) => setState(() => _operator = v ?? _Operator.mpesa),
      ),
      if (_operator == _Operator.airtel) ...[const SizedBox(height: 8), Text(l.t('airtelFee'), style: TextStyle(color: Colors.grey[700], fontSize: 13))],
      // Cash at the clinic: only a deposit now (by mobile money or card), the rest in cash to the doctor
      if (_cashAccepted) ...[
        const SizedBox(height: 4),
        CheckboxListTile(
          value: _cashAtClinic,
          onChanged: (v) => setState(() => _cashAtClinic = v ?? false),
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          title: Text(l.f('payCashAtClinic', ['${MobileMoneyFees.cashDepositPercent}'])),
        ),
      ],
      // Fees come on top of the doctor's price, who receives all of it
      if (_payment case final p?) ...[
        const SizedBox(height: 8),
        Builder(builder: (_) {
          if (_cashAtClinic) {
            final d = MobileMoneyFees.estimateDeposit(p.gross);
            return InfoBanner(
                l.f('cashDepositEstimate', [d.deposit, d.landaDocFee, d.makutaFee, d.total, d.cashDue].map((v) => v.toStringAsFixed(2)).toList()),
                icon: Icons.receipt_long);
          }
          final e = MobileMoneyFees.estimate(p.gross);
          return InfoBanner(
              l.f('mobileMoneyFeesEstimate', [p.gross, e.landaDocFee, e.makutaFee, e.total].map((v) => v.toStringAsFixed(2)).toList()),
              icon: Icons.receipt_long);
        }),
      ],
      if (_payError != null) ...[const SizedBox(height: 12), ErrorBanner(_payError!)],
      const SizedBox(height: 14),
      FilledButton(onPressed: _paying ? null : _payMobileMoney, child: _paying ? const ButtonSpinner() : Text(l.t('payNow'))),
      // Card (Visa / Mastercard) through Makuta for every payer (same name, number and fees as
      // Mobile Money); Stripe is no longer offered
      ...[
        const SizedBox(height: 10),
        OutlinedButton.icon(onPressed: _paying ? null : _payByVisaCard, icon: const Icon(Icons.credit_card), label: Text(l.t('payByVisaCard'))),
        const SizedBox(height: 6),
        Text(l.t('visaCardHint'), style: TextStyle(color: Colors.grey[600], fontSize: 13)),
      ],
      const SizedBox(height: 12),
      Text(l.t('insuranceOnWeb'), style: TextStyle(color: Colors.grey[600], fontSize: 13)),
      ..._someoneElsePays(l),
    ];
  }
}
