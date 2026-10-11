import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'api.dart';
import 'l10n.dart';
import 'models.dart';
import 'session.dart';
import 'theme.dart';
import 'widgets.dart';

// "Cancel this appointment" for both apps: a sheet that says what cancelling now means for the
// money (worked out by the server, same rules as the websites), takes an optional reason and
// cancels. Returns the cancelled appointment, or null when the user kept it.
Future<Appointment?> showCancelSheet(BuildContext context, String appointmentId, {bool asDoctor = false, bool paidByInsurance = false}) =>
    showModalBottomSheet<Appointment>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _CancelSheet(appointmentId, asDoctor: asDoctor, paidByInsurance: paidByInsurance),
    );

class _CancelSheet extends StatefulWidget {
  final String appointmentId;
  final bool asDoctor, paidByInsurance;
  const _CancelSheet(this.appointmentId, {required this.asDoctor, required this.paidByInsurance});

  @override
  State<_CancelSheet> createState() => _CancelSheetState();
}

class _CancelSheetState extends State<_CancelSheet> {
  final _reason = TextEditingController();
  CancellationPreview? _preview;
  String? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final l = context.read<L10n>();
    try {
      final preview = await context.read<Session>().api.cancellationPreview(widget.appointmentId);
      if (mounted) setState(() => _preview = preview);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.offline ? l.t('networkError') : l.t('cancelFailed'));
    }
  }

  Future<void> _confirm() async {
    final l = context.read<L10n>();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final reason = _reason.text.trim();
      final cancelled = await context.read<Session>().api.cancel(widget.appointmentId, reason.isEmpty ? null : reason);
      if (mounted) Navigator.of(context).pop(cancelled);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = e.offline ? l.t('networkError') : e.status == 409 ? l.t('cancelNotPossible') : l.t('cancelFailed');
      });
      await _load();   // a deadline may just have passed
    }
  }

  String _explanation(L10n l, CancellationPreview p) {
    if (!p.canCancel) return l.t(p.reason == 'too_late' ? 'cancelTooLate' : 'cancelNotPossible');
    if (!p.isPaid) return l.t('cancelUnpaid');
    if (widget.paidByInsurance) return l.t('cancelInsurance');
    if (widget.asDoctor) return l.t('cancelDoctor');
    if (p.refundPercent >= 100) return l.t('cancelFull');
    if (p.refundPercent > 0) return l.f('cancelHalf', [p.refundPercent]);
    return l.t('cancelNone');
  }

  @override
  Widget build(BuildContext context) {
    final l = context.watch<L10n>();
    final p = _preview;
    final warn = p != null && p.canCancel && p.isPaid && !widget.paidByInsurance && !widget.asDoctor && p.refundPercent < 100;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(l.t('cancelAppointment'), style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 12),
          if (p == null && _error == null)
            const Padding(padding: EdgeInsets.all(16), child: Center(child: CircularProgressIndicator()))
          else if (p != null) ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: warn ? const Color(0xFFFEF3C7) : brandSoft, borderRadius: BorderRadius.circular(14)),
              child: Text(_explanation(l, p), style: TextStyle(color: warn ? const Color(0xFF92400E) : brandText)),
            ),
            if (!widget.asDoctor && p.canCancel) ...[
              const SizedBox(height: 8),
              Text(l.t('cancelPolicy'), style: const TextStyle(color: brandMuted, fontSize: 12)),
            ],
            if (p.canCancel) ...[
              const SizedBox(height: 14),
              TextField(controller: _reason, maxLength: 300, maxLines: 2, decoration: InputDecoration(labelText: l.t('cancelReason'))),
            ],
          ],
          if (_error != null) ...[const SizedBox(height: 8), ErrorBanner(_error!)],
          const SizedBox(height: 12),
          if (p?.canCancel == true)
            FilledButton(
              onPressed: _busy ? null : _confirm,
              style: FilledButton.styleFrom(backgroundColor: const Color(0xFFDC2626)),
              child: _busy ? const ButtonSpinner() : Text(l.t('confirmCancel')),
            ),
          const SizedBox(height: 8),
          OutlinedButton(onPressed: _busy ? null : () => Navigator.of(context).pop(), child: Text(l.t('keepAppointment'))),
        ]),
      ),
    );
  }
}

// On a cancelled appointment: who cancelled, their reason, and what happened to the money
class CancellationNote extends StatelessWidget {
  final Appointment appointment;
  final Refund? refund;
  final bool paidByInsurance, asDoctor;
  const CancellationNote(this.appointment, {this.refund, this.paidByInsurance = false, this.asDoctor = false, super.key});

  @override
  Widget build(BuildContext context) {
    final l = context.watch<L10n>();
    final a = appointment;
    final by = a.cancelledBy;
    if (by == null) return const SizedBox.shrink();
    final who = by == CancelledBy.doctor
        ? (asDoctor ? l.t('cancelledByYou') : l.t('cancelledByDoctor'))
        : (asDoctor ? l.t('cancelledByPatient') : l.t('cancelledByYou'));
    final r = refund;
    final moneyLine = a.refundPercent == null
        ? null
        : paidByInsurance
            ? l.t('insurerNotBilled')
            : r != null
                ? l.f(r.statusKey, [money(r.amount), r.percent])
                : a.refundPercent == 0
                    ? l.t('noRefund')
                    : l.t('refundPreparing');
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: const Color(0xFFFEF3C7), borderRadius: BorderRadius.circular(14)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(who, style: const TextStyle(color: Color(0xFF92400E), fontWeight: FontWeight.w600)),
        if ((a.cancellationReason ?? '').isNotEmpty)
          Padding(padding: const EdgeInsets.only(top: 4), child: Text(a.cancellationReason!, style: const TextStyle(color: Color(0xFF92400E), fontStyle: FontStyle.italic))),
        if (moneyLine != null) Padding(padding: const EdgeInsets.only(top: 4), child: Text(moneyLine, style: const TextStyle(color: Color(0xFF92400E)))),
      ]),
    );
  }
}
