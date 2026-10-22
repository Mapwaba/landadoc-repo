import 'dart:async';

import 'package:flutter/material.dart';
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
  String? _payError;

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
      await context.read<Session>().api.pay(payment.id, {
        'provider': 'MokoAfrika',
        'phoneNumber': PhoneNumbers.normalize(_phone.text, country: PhoneNumbers.defaultCountry),
        'operator': operatorName,
        'patientFullName': _name.text.trim(),
      });
      setState(() => _waiting = true);
      _startPolling();
    } on ApiException catch (e) {
      setState(() => _payError = e.offline ? l.t('networkError') : '${l.t('payFailed')}${e.message != null ? ' (${e.message})' : ''}');
    } finally {
      if (mounted) setState(() => _paying = false);
    }
  }

  Future<void> _payByCard() async {
    final payment = _payment;
    if (payment == null || _paying) return;
    final l = context.read<L10n>();
    setState(() {
      _paying = true;
      _payError = null;
    });
    try {
      final answer = await context.read<Session>().api.pay(payment.id, {'provider': 'Stripe'});
      final url = answer['checkoutUrl'] as String?;
      if (url != null) {
        await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
        _startPolling();
      }
    } on ApiException catch (e) {
      setState(() => _payError = e.offline ? l.t('networkError') : '${l.t('payFailed')}${e.message != null ? ' (${e.message})' : ''}');
    } finally {
      if (mounted) setState(() => _paying = false);
    }
  }

  // Every 4 s for up to 3 min, until the payment is no longer pending
  void _startPolling() {
    _poll?.cancel();
    var ticks = 0;
    _poll = Timer.periodic(const Duration(seconds: 4), (timer) async {
      ticks++;
      try {
        final payment = await context.read<Session>().api.paymentFor(widget.appointmentId);
        if (!mounted) return;
        if (payment != null && payment.status != PaymentStatus.pending) {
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
                            if (p.status == PaymentStatus.pending && a.status == AppointmentStatus.pending) ..._payForm(l, inDrc),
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
        InfoBanner(l.t('checkPhone'), icon: Icons.phone_android),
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
      if (_payError != null) ...[const SizedBox(height: 12), ErrorBanner(_payError!)],
      const SizedBox(height: 14),
      FilledButton(onPressed: _paying ? null : _payMobileMoney, child: _paying ? const ButtonSpinner() : Text(l.t('payNow'))),
      if (!inDrc) ...[
        const SizedBox(height: 10),
        OutlinedButton.icon(onPressed: _paying ? null : _payByCard, icon: const Icon(Icons.credit_card), label: Text(l.t('card'))),
      ],
      const SizedBox(height: 12),
      Text(l.t('insuranceOnWeb'), style: TextStyle(color: Colors.grey[600], fontSize: 13)),
    ];
  }
}
