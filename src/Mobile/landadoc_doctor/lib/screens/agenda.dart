import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:landadoc_common/landadoc_common.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'patients.dart';

// The doctor's day: appointments (readable offline), and the day's time slots — open, booked or
// blocked — where a tap blocks an open slot or reopens a blocked one. Days run from 3 days ago
// (to complete recent visits) to 2 weeks ahead.
class AgendaScreen extends StatefulWidget {
  const AgendaScreen({super.key});

  @override
  State<AgendaScreen> createState() => _AgendaScreenState();
}

class _AgendaScreenState extends State<AgendaScreen> {
  static const _pastDays = 3, _aheadDays = 14;
  late final DateTime _today;
  late DateTime _selected;

  List<Appointment>? _appointments;
  bool _offline = false;
  String? _error;
  Map<int, List<ScheduleDay>> _schedule = {};   // weekday → hours (at one or more establishments)
  Map<String, String> _places = {};             // establishment id → name
  Map<DateTime, Set<String>> _open = {};       // day → open "HH:mm"
  Set<DateTime> _blocked = {};                  // blocked slot starts
  bool _slotsLoading = false;
  bool _changing = false;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _today = DateTime(now.year, now.month, now.day);
    _selected = _today;
    _load();
  }

  List<DateTime> get _days => [for (var i = -_pastDays; i < _aheadDays; i++) _today.add(Duration(days: i))];

  Future<void> _load() async {
    await Future.wait([_loadAppointments(), _loadSlots()]);
  }

  Future<void> _loadAppointments() async {
    final session = context.read<Session>();
    final l = context.read<L10n>();
    final prefs = await SharedPreferences.getInstance();
    try {
      final json = await session.api.doctorAgendaRaw();
      await prefs.setString(session.appointmentsCacheKey, json);
      if (mounted) {
        setState(() {
          _appointments = Api.parseAppointments(json);
          _offline = false;
          _error = null;
        });
      }
    } on ApiException catch (e) {
      final saved = prefs.getString(session.appointmentsCacheKey);
      if (!mounted) return;
      setState(() {
        if (e.offline && saved != null) {
          _appointments = Api.parseAppointments(saved);
          _offline = true;
        } else {
          _error = e.offline ? l.t('networkError') : (e.message ?? l.t('networkError'));
        }
      });
    }
  }

  // The weekly template, open slots and blocked slots from today on (the past can't change)
  Future<void> _loadSlots() async {
    final session = context.read<Session>();
    final doctorId = session.userId;
    if (doctorId == null) return;
    setState(() => _slotsLoading = true);
    try {
      final results = await Future.wait([
        session.api.mySchedule(),
        session.api.slots(doctorId, _today, _aheadDays),
        session.api.myBlocked(_today, _aheadDays),
        session.api.myWorkplaces().catchError((_) => <Clinic>[]),
      ]);
      if (!mounted) return;
      setState(() {
        _schedule = {};
        for (final d in results[0] as List<ScheduleDay>) {
          (_schedule[d.weekday] ??= []).add(d);
        }
        _places = {for (final c in results[3] as List<Clinic>) c.id: c.name};
        _open = {for (final d in (results[1] as SlotRange).days) DateUtils.dateOnly(d.date): d.slots.toSet()};
        _blocked = (results[2] as List<DateTime>).toSet();
      });
    } catch (_) {
      // the appointments still show; the slot section offers a retry
      if (mounted) setState(() => _open = {});
    } finally {
      if (mounted) setState(() => _slotsLoading = false);
    }
  }

  Future<void> _setBlocked(List<DateTime> slots, bool block) async {
    if (slots.isEmpty || _changing) return;
    final api = context.read<Session>().api;
    final l = context.read<L10n>();
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _changing = true);
    try {
      if (block) {
        await api.block(slots);
      } else {
        await api.unblock(slots);
      }
      await _loadSlots();
    } on ApiException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.offline ? l.t('networkError') : (e.message ?? l.t('actionFailed')))));
    } finally {
      if (mounted) setState(() => _changing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.watch<L10n>();
    final dayFormat = DateFormat('EEE', l.language);
    final titleFormat = DateFormat('EEEE d MMMM', l.language);
    final appointments = (_appointments ?? []).where((a) => DateUtils.isSameDay(a.slotStart, _selected)).toList()
      ..sort((a, b) => a.slotStart.compareTo(b.slotStart));

    final now = DateTime.now();
    final upcoming = (_appointments ?? [])
        .where((a) =>
            (a.status == AppointmentStatus.pending || a.status == AppointmentStatus.confirmed) &&
            a.slotStart.isAfter(now.subtract(const Duration(minutes: 30))))
        .toList()
      ..sort((a, b) => a.slotStart.compareTo(b.slotStart));
    final next = upcoming.isEmpty ? null : upcoming.first;
    final user = context.watch<Session>().user;

    return Scaffold(
      body: _error != null && _appointments == null
          ? RetryPanel(_error!, _load)
          : SafeArea(
              bottom: false,
              child: RefreshIndicator(
                onRefresh: _load,
                child: ListView(padding: const EdgeInsets.only(top: 16, bottom: 24), children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: GreetingHeader(
                      user == null ? '' : '${l.t('dr')} ${user.lastName}',
                      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                        const SupportButton(),
                        const SizedBox(width: 8),
                        CircleIconButton(
                          Icons.help_outline,
                          tooltip: l.t('help'),
                          onPressed: () => Navigator.of(context).push(HelpScreen.route(doctorHelp, ApiConfig.doctorWebsite)),
                        ),
                      ]),
                    ),
                  ),
                  if (next != null)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                        SectionHeader(l.t('nextPatient')),
                        NextAppointmentCard(
                          avatar: PersonAvatar(initials: PersonAvatar.initialsOf(next.patientName), size: 48),
                          title: next.patientName ?? l.t('patient'),
                          subtitle: (next.motif ?? '').isEmpty ? l.f('ref', [next.refNumber]) : next.motif,
                          start: next.slotStart,
                          note: next.status == AppointmentStatus.pending ? l.t('status.Pending') : null,
                          primaryLabel: l.t('openFile'),
                          onPrimary: () => Navigator.of(context)
                              .push(MaterialPageRoute(builder: (_) => PatientFileScreen(next.patientId, next.patientName))),
                          secondaryLabel: l.t('details'),
                          onSecondary: () => showAppointmentActions(context, next, _loadAppointments),
                        ),
                      ]),
                    ),
                  Padding(padding: const EdgeInsets.symmetric(horizontal: 20), child: SectionHeader(l.t('agenda'))),
                  SizedBox(
                    height: 72,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      itemCount: _days.length,
                      controller: ScrollController(initialScrollOffset: _pastDays * 74.0),
                      separatorBuilder: (_, _) => const SizedBox(width: 10),
                      itemBuilder: (_, i) {
                        final day = _days[i];
                        final count = (_appointments ?? [])
                            .where((a) => DateUtils.isSameDay(a.slotStart, day) && a.status != AppointmentStatus.cancelled)
                            .length;
                        final selected = DateUtils.isSameDay(day, _selected);
                        return Material(
                          color: selected ? brandBlue : Colors.white,
                          borderRadius: BorderRadius.circular(18),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(18),
                            onTap: () => setState(() => _selected = day),
                            child: SizedBox(
                              width: 64,
                              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                                Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 4),
                                  child: FittedBox(   // "Aujourd'hui" shrinks to fit instead of being cut
                                    fit: BoxFit.scaleDown,
                                    child: Text(DateUtils.isSameDay(day, _today) ? l.t('today') : dayFormat.format(day),
                                        style: TextStyle(color: selected ? Colors.white70 : brandMuted, fontSize: 12), maxLines: 1),
                                  ),
                                ),
                                Text('${day.day}', style: TextStyle(color: selected ? Colors.white : brandText, fontSize: 20, fontWeight: FontWeight.w700)),
                                Text(count == 0 ? '·' : '$count',
                                    style: TextStyle(color: selected ? Colors.white : count == 0 ? brandMuted : brandBlue, fontSize: 12, fontWeight: FontWeight.w600)),
                              ]),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  if (_offline) Padding(padding: const EdgeInsets.fromLTRB(20, 12, 20, 0), child: InfoBanner(l.t('offlineCopy'), icon: Icons.cloud_off)),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                    child: Text(titleFormat.format(_selected), style: const TextStyle(color: brandText, fontSize: 16, fontWeight: FontWeight.w600)),
                  ),
                  if (_appointments == null)
                    const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator()))
                  else if (appointments.isEmpty)
                    Padding(padding: const EdgeInsets.symmetric(horizontal: 20), child: Text(l.t('noAppointmentsDay'), style: const TextStyle(color: brandMuted)))
                  else
                    for (final a in appointments)
                      _AppointmentTile(a, place: _places.length > 1 ? _places[a.clinicId] : null, onChanged: _loadAppointments),
                  if (!_selected.isBefore(_today)) _slotSection(l),
                ]),
              ),
            ),
    );
  }

  Widget _slotSection(L10n l) {
    final schedule = _schedule[_selected.weekday];
    // Every establishment's times that day, in order
    final daySlots = {for (final h in schedule ?? <ScheduleDay>[]) ...h.slots()}.toList()..sort();
    final open = _open[_selected];
    final booked = {
      for (final a in _appointments ?? <Appointment>[])
        if (DateUtils.isSameDay(a.slotStart, _selected) && a.status != AppointmentStatus.cancelled) hhmm(a.slotStart),
    };
    final blocked = {for (final b in _blocked) if (DateUtils.isSameDay(b, _selected)) hhmm(b)};

    final children = <Widget>[
      const Divider(height: 32),
      Row(children: [
        Text(l.t('slots'), style: const TextStyle(color: brandText, fontSize: 16, fontWeight: FontWeight.w600)),
        const Spacer(),
        if (_slotsLoading || _changing) const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
      ]),
      const SizedBox(height: 8),
    ];

    if (schedule == null || schedule.isEmpty) {
      children.add(Text(l.t('notWorkingDay'), style: TextStyle(color: Colors.grey[600])));
    } else if (open == null) {
      children.add(Align(alignment: Alignment.centerLeft, child: OutlinedButton(onPressed: _loadSlots, child: Text(l.t('retry')))));
    } else {
      // Slots that have already started today are neither open nor blocked any more: hidden
      final slots = daySlots.where((s) => booked.contains(s) || blocked.contains(s) || open.contains(s)).toList();
      final openSlots = slots.where((s) => open.contains(s) && !booked.contains(s)).toList();
      final blockedSlots = slots.where((s) => blocked.contains(s)).toList();
      children.addAll([
        Text(l.t('slotsHint'), style: TextStyle(color: Colors.grey[700], fontSize: 13)),
        const SizedBox(height: 10),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final s in slots) _slotChip(l, s, booked.contains(s) ? 'booked' : blocked.contains(s) ? 'blocked' : 'open'),
        ]),
        const SizedBox(height: 14),
        Wrap(spacing: 8, runSpacing: 8, children: [
          if (openSlots.isNotEmpty)
            OutlinedButton.icon(
              onPressed: _changing ? null : () => _setBlocked([for (final s in openSlots) atSlot(_selected, s)], true),
              icon: const Icon(Icons.block, size: 18),
              label: Text(l.t('blockDay')),
            ),
          if (blockedSlots.isNotEmpty)
            OutlinedButton.icon(
              onPressed: _changing ? null : () => _setBlocked([for (final s in blockedSlots) atSlot(_selected, s)], false),
              icon: const Icon(Icons.lock_open, size: 18),
              label: Text(l.t('unblockDay')),
            ),
        ]),
      ]);
    }
    return Padding(padding: const EdgeInsets.symmetric(horizontal: 20), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children));
  }

  Widget _slotChip(L10n l, String slot, String state) {
    final (bg, fg, label) = switch (state) {
      'booked' => (const Color(0xFFDBEAFE), const Color(0xFF1E40AF), l.t('slotBooked')),
      'blocked' => (Colors.white, const Color(0xFF64748B), l.t('slotBlocked')),
      _ => (const Color(0xFFDCFCE7), const Color(0xFF166534), l.t('slotOpen')),
    };
    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: state == 'booked' || _changing ? null : () => _setBlocked([atSlot(_selected, slot)], state == 'open'),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(slot, style: TextStyle(fontWeight: FontWeight.w700, color: fg, decoration: state == 'blocked' ? TextDecoration.lineThrough : null)),
            Text(label, style: TextStyle(fontSize: 11, color: fg)),
          ]),
        ),
      ),
    );
  }
}

class _AppointmentTile extends StatelessWidget {
  final Appointment appointment;
  final String? place;   // the establishment's name, for a doctor working at several
  final Future<void> Function() onChanged;
  const _AppointmentTile(this.appointment, {this.place, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final l = context.watch<L10n>();
    final a = appointment;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => showAppointmentActions(context, a, onChanged),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(children: [
              Container(
                width: 60,
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(color: brandSoft, borderRadius: BorderRadius.circular(14)),
                child: Text(hhmm(a.slotStart), textAlign: TextAlign.center, style: const TextStyle(color: brandBlue, fontWeight: FontWeight.w700, fontSize: 15)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(a.patientName ?? l.t('patient'), style: const TextStyle(color: brandText, fontWeight: FontWeight.w600, fontSize: 15)),
                  if (place != null)
                    Row(children: [
                      const Icon(Icons.local_hospital_rounded, size: 13, color: Color(0xFF1E40AF)),
                      const SizedBox(width: 3),
                      Flexible(
                        child: Text(place!,
                            style: const TextStyle(color: Color(0xFF1E40AF), fontWeight: FontWeight.w700, fontSize: 12.5),
                            maxLines: 1, overflow: TextOverflow.ellipsis),
                      ),
                    ]),
                  if ((a.motif ?? '').isNotEmpty)
                    Text(a.motif!, style: const TextStyle(color: brandMuted, fontSize: 13), maxLines: 2, overflow: TextOverflow.ellipsis),
                ]),
              ),
              const SizedBox(width: 8),
              AppointmentStatusChip(a.status, l.t(a.statusKey)),
            ]),
          ),
        ),
      ),
    );
  }
}

// What the doctor can do with one appointment: open the patient's file, mark it completed
void showAppointmentActions(BuildContext context, Appointment a, Future<void> Function() onChanged) {
  final l = context.read<L10n>();
  final canComplete = a.status == AppointmentStatus.pending || a.status == AppointmentStatus.confirmed;
  showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (sheet) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(a.patientName ?? l.t('patient'), style: Theme.of(sheet).textTheme.titleLarge),
          Text('${DateFormat('EEEE d MMMM · HH:mm', l.language).format(a.slotStart)} · ${l.f('ref', [a.refNumber])}'),
          if ((a.motif ?? '').isNotEmpty) Padding(padding: const EdgeInsets.only(top: 8), child: Text(a.motif!)),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            icon: const Icon(Icons.folder_shared_outlined),
            label: Text(l.t('openFile')),
            onPressed: () {
              Navigator.of(sheet).pop();
              Navigator.of(context).push(MaterialPageRoute(builder: (_) => PatientFileScreen(a.patientId, a.patientName)));
            },
          ),
          if (canComplete) ...[
            const SizedBox(height: 8),
            FilledButton.icon(
              icon: const Icon(Icons.check),
              label: Text(l.t('markCompleted')),
              onPressed: () async {
                Navigator.of(sheet).pop();
                await _complete(context, a, onChanged);
              },
            ),
            // The patient is refunded in full; the slot opens again
            const SizedBox(height: 8),
            TextButton.icon(
              icon: const Icon(Icons.event_busy, color: Color(0xFFDC2626)),
              label: Text(l.t('cancelAppointment'), style: const TextStyle(color: Color(0xFFDC2626))),
              onPressed: () async {
                Navigator.of(sheet).pop();
                await _cancel(context, a, onChanged);
              },
            ),
          ],
          // The patient didn't come: only once the appointment has started; the payment or deposit stays with the doctor
          if (a.status == AppointmentStatus.confirmed && !a.slotStart.isAfter(DateTime.now())) ...[
            const SizedBox(height: 4),
            TextButton.icon(
              icon: const Icon(Icons.person_off_outlined, color: Color(0xFFC2410C)),
              label: Text(l.t('noShow'), style: const TextStyle(color: Color(0xFFC2410C))),
              onPressed: () async {
                Navigator.of(sheet).pop();
                await _noShow(context, a, onChanged);
              },
            ),
          ],
          if (a.status == AppointmentStatus.noShow) ...[
            const SizedBox(height: 12),
            InfoBanner(l.t('status.NoShow'), icon: Icons.person_off_outlined),
          ],
          // Cash at the clinic: what's left to collect, recorded with the patient's code
          if (a.status == AppointmentStatus.confirmed || a.status == AppointmentStatus.completed)
            FutureBuilder<Payment?>(
              future: context.read<Session>().api.paymentFor(a.id).catchError((_) => null),
              builder: (_, snap) {
                final p = snap.data;
                if (p == null || p.status != PaymentStatus.completed || (p.cashDue ?? 0) <= 0) return const SizedBox.shrink();
                final due = p.cashDue!.toStringAsFixed(2);
                if (p.cashCollectedAt != null) {
                  return Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: InfoBanner(l.f('cashCollectedOn', [due, DateFormat('dd/MM/yyyy', l.language).format(p.cashCollectedAt!)]),
                        icon: Icons.task_alt),
                  );
                }
                return Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    InfoBanner('${l.f('cashToCollect', [due, p.net.toStringAsFixed(2)])} ${l.t('cashCodeHint')}', icon: Icons.payments_outlined),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      icon: const Icon(Icons.payments_outlined),
                      label: Text(l.t('cashReceived')),
                      onPressed: () async {
                        Navigator.of(sheet).pop();
                        await _recordCash(context, a, onChanged);
                      },
                    ),
                  ]),
                );
              },
            ),
          if (a.status == AppointmentStatus.cancelled && a.cancelledBy != null) ...[
            const SizedBox(height: 12),
            CancellationNote(a, asDoctor: true),
          ],
        ]),
      ),
    ),
  );
}

Future<void> _noShow(BuildContext context, Appointment a, Future<void> Function() onChanged) async {
  final l = context.read<L10n>();
  final messenger = ScaffoldMessenger.of(context);
  final api = context.read<Session>().api;
  final ok = await showDialog<bool>(
    context: context,
    builder: (d) => AlertDialog(
      title: Text(l.t('noShow')),
      content: Text(l.t('noShowQuestion')),
      actions: [
        TextButton(onPressed: () => Navigator.of(d).pop(false), child: Text(l.t('cancel'))),
        FilledButton(onPressed: () => Navigator.of(d).pop(true), child: Text(l.t('confirm'))),
      ],
    ),
  );
  if (ok != true) return;
  try {
    await api.markNoShow(a.id);
    await onChanged();
  } on ApiException catch (e) {
    messenger.showSnackBar(SnackBar(content: Text(e.offline ? l.t('networkError') : l.t('noShowFailed'))));
  }
}

// The patient handed over the cash: their 6-digit code proves it
Future<void> _recordCash(BuildContext context, Appointment a, Future<void> Function() onChanged) async {
  final l = context.read<L10n>();
  final messenger = ScaffoldMessenger.of(context);
  final api = context.read<Session>().api;
  final recorded = await showDialog<bool>(
    context: context,
    builder: (_) => _CashCodeDialog(onSubmit: (code) => api.recordCash(a.id, code)),
  );
  if (recorded != true) return;
  messenger.showSnackBar(SnackBar(content: Text(l.t('cashReceived'))));
  await onChanged();
}

class _CashCodeDialog extends StatefulWidget {
  final Future<void> Function(String code) onSubmit;

  const _CashCodeDialog({required this.onSubmit});

  @override
  State<_CashCodeDialog> createState() => _CashCodeDialogState();
}

class _CashCodeDialogState extends State<_CashCodeDialog> {
  final _code = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final l = context.read<L10n>();
    final digits = _code.text.replaceAll(RegExp(r'\D'), '');
    if (digits.length != 6) {
      setState(() => _error = l.t('cashCodeInvalid'));
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.onSubmit(digits);
      if (mounted) Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = e.offline
            ? l.t('networkError')
            : e.code == 'code_invalid'
                ? l.t('cashCodeInvalid')
                : (e.message ?? l.t('cashRecordFailed'));
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.watch<L10n>();
    return AlertDialog(
      title: Text(l.t('cashReceived')),
      content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(l.t('cashCodeHint')),
        const SizedBox(height: 12),
        TextField(
          controller: _code,
          autofocus: true,
          keyboardType: TextInputType.number,
          maxLength: 7,
          decoration: InputDecoration(labelText: l.t('patientCode'), hintText: '123 456', errorText: _error),
          onSubmitted: (_) => _submit(),
        ),
      ]),
      actions: [
        TextButton(onPressed: _busy ? null : () => Navigator.of(context).pop(false), child: Text(l.t('cancel'))),
        FilledButton(onPressed: _busy ? null : _submit, child: Text(l.t('cashReceived'))),
      ],
    );
  }
}

Future<void> _cancel(BuildContext context, Appointment a, Future<void> Function() onChanged) async {
  final api = context.read<Session>().api;
  // Covered by insurance: the sheet says the insurer won't be billed instead of a refund
  Payment? payment;
  try {
    payment = await api.paymentFor(a.id);
  } catch (_) {
    // not essential for cancelling
  }
  if (!context.mounted) return;
  final cancelled = await showCancelSheet(context, a.id, asDoctor: true, paidByInsurance: payment?.provider == 'Insurance');
  if (cancelled != null) await onChanged();
}

Future<void> _complete(BuildContext context, Appointment a, Future<void> Function() onChanged) async {
  final l = context.read<L10n>();
  final messenger = ScaffoldMessenger.of(context);
  final api = context.read<Session>().api;
  // Cash at the clinic: remind the doctor of the cash to collect before closing the visit
  Payment? payment;
  try {
    payment = await api.paymentFor(a.id);
  } catch (_) {
    // not essential for completing
  }
  if (!context.mounted) return;
  final cash = payment != null && payment.status == PaymentStatus.completed && (payment.cashDue ?? 0) > 0
      ? l.f('cashToCollect', [payment.cashDue!.toStringAsFixed(2), payment.net.toStringAsFixed(2)])
      : null;
  final ok = await showDialog<bool>(
    context: context,
    builder: (d) => AlertDialog(
      content: Text(cash == null ? l.t('completeQuestion') : '$cash\n\n${l.t('completeQuestion')}'),
      actions: [
        TextButton(onPressed: () => Navigator.of(d).pop(false), child: Text(l.t('cancel'))),
        FilledButton(onPressed: () => Navigator.of(d).pop(true), child: Text(l.t('confirm'))),
      ],
    ),
  );
  if (ok != true) return;
  try {
    await api.completeAppointment(a.id);
    await onChanged();
  } on ApiException catch (e) {
    messenger.showSnackBar(SnackBar(content: Text(e.offline ? l.t('networkError') : (e.message ?? l.t('actionFailed')))));
  }
}