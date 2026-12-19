import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:landadoc_common/landadoc_common.dart';
import 'package:url_launcher/url_launcher.dart';

import 'appointment.dart';

// A doctor's profile and the next 14 days of free times, one request per establishment the
// doctor works at (hours differ from place to place). The patient picks the place that suits
// them — each shows its next free time — then a time there, who it's for and a reason, and books
// it at that place; they then land on the appointment to pay.
class DoctorScreen extends StatefulWidget {
  final Doctor doctor;
  final String? clinicId;   // the establishment to open on, e.g. the one the search matched
  const DoctorScreen(this.doctor, {this.clinicId, super.key});

  @override
  State<DoctorScreen> createState() => _DoctorScreenState();
}

class _DoctorScreenState extends State<DoctorScreen> {
  static const _days = 14;
  // Each establishment's free times (key: its id; '' for a doctor without any), and the one shown
  final Map<String, SlotRange> _ranges = {};
  String? _clinicId;
  SlotRange? _range;
  String? _loadError;
  int _day = 0;
  String? _slot;
  List<FamilyPerson> _family = [];
  String? _forPatientId;   // null: for the signed-in patient
  final _motif = TextEditingController();
  bool _booking = false;
  String? _bookError;

  @override
  void initState() {
    super.initState();
    final clinics = widget.doctor.clinics;
    _clinicId = clinics.where((c) => c.id == widget.clinicId).firstOrNull?.id ?? clinics.firstOrNull?.id;
    _load();
  }

  @override
  void dispose() {
    _motif.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final api = context.read<Session>().api;
    final l = context.read<L10n>();
    setState(() => _loadError = null);
    try {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final places = widget.doctor.clinics.isEmpty ? <String?>[null] : widget.doctor.clinics.map((c) => c.id).toList();
      final results = await Future.wait([
        api.family().catchError((_) => <FamilyPerson>[]),
        for (final place in places) api.slots(widget.doctor.id, today, _days, clinicId: place),
      ]);
      if (!mounted) return;
      setState(() {
        _family = results[0] as List<FamilyPerson>;
        for (var i = 0; i < places.length; i++) {
          _ranges[places[i] ?? ''] = results[i + 1] as SlotRange;
        }
        _show(_clinicId);
      });
    } on ApiException catch (e) {
      if (mounted) setState(() => _loadError = e.offline ? l.t('networkError') : (e.message ?? l.t('networkError')));
    }
  }

  // Show a place's days, opening on its first day that still has a free time
  void _show(String? clinicId) {
    _clinicId = clinicId;
    _range = _ranges[clinicId ?? ''];
    final first = _range?.days.indexWhere((d) => d.slots.isNotEmpty) ?? -1;
    _day = first < 0 ? 0 : first;
    _slot = null;
  }

  // The first free time at a place in the days loaded, if any
  (DateTime, String)? _nextFree(String clinicId) {
    final day = _ranges[clinicId]?.days.where((d) => d.slots.isNotEmpty).firstOrNull;
    return day == null ? null : (day.date, day.slots.first);
  }

  Future<void> _book() async {
    final range = _range;
    final slot = _slot;
    if (range == null || slot == null || _booking) return;
    final l = context.read<L10n>();
    setState(() {
      _booking = true;
      _bookError = null;
    });
    try {
      final day = range.days[_day].date;
      final appointment = await context.read<Session>().api.book(
            widget.doctor.id, atSlot(day, slot), _motif.text.trim().isEmpty ? null : _motif.text.trim(), _forPatientId,
            clinicId: _clinicId);
      if (!mounted) return;
      await Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => AppointmentScreen(appointment.id)));
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _bookError = e.offline ? l.t('networkError') : e.status == 409 ? l.t('slotTaken') : (e.message ?? l.t('bookFailed')));
      if (e.status == 409) await _load();   // the taken (or past) time disappears
    } finally {
      if (mounted) setState(() => _booking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.watch<L10n>();
    final d = widget.doctor;
    final range = _range;
    final dayFormat = DateFormat('EEE d', l.language);
    return Scaffold(
      appBar: AppBar(title: Text(l.t('doctorDetails'))),
      body: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 32), children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              if (d.specialty.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
                  child: Text(l.specialty(d.specialty), style: const TextStyle(color: brandText, fontSize: 13)),
                ),
              const SizedBox(height: 14),
              Text('${l.t('dr')} ${d.firstName} ${d.lastName}',
                  style: const TextStyle(color: brandText, fontSize: 28, fontWeight: FontWeight.w700, height: 1.15)),
              const SizedBox(height: 10),
              Text.rich(TextSpan(children: [
                TextSpan(text: money(d.fee), style: const TextStyle(color: brandBlue, fontSize: 22, fontWeight: FontWeight.w700)),
                TextSpan(text: l.t('perConsultation'), style: const TextStyle(color: brandMuted, fontSize: 15)),
              ])),
            ]),
          ),
          const SizedBox(width: 12),
          DoctorAvatar(d, size: 128, radius: 28),
        ]),
        const SizedBox(height: 20),
        Row(children: [
          Expanded(child: StatTile(d.ratingCount > 0 ? d.rating.toStringAsFixed(1) : '—', l.t('rating'))),
          const SizedBox(width: 10),
          Expanded(child: StatTile('${d.ratingCount}', l.t('reviewsLabel'))),
          const SizedBox(width: 10),
          Expanded(child: StatTile('${d.clinics.length}', l.t('clinics'))),
        ]),
        // Where to see the doctor: one card per establishment, the chosen one lit up
        if (d.clinics.isNotEmpty) ...[
          SectionHeader(l.t(d.clinics.length > 1 ? 'choosePlace' : 'wherePlace')),
          for (final c in d.clinics)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _PlaceCard(
                clinic: c,
                chosen: c.id == _clinicId,
                loaded: _ranges.containsKey(c.id),
                next: _nextFree(c.id),
                onTap: () => setState(() => _show(c.id)),
              ),
            ),
        ],
        if ((d.bio ?? '').isNotEmpty) ...[
          SectionHeader(l.t('about')),
          Text(d.bio!, style: const TextStyle(color: brandMuted, height: 1.4)),
        ],
        SectionHeader(l.t('chooseDate')),
        if (_loadError != null)
          RetryPanel(_loadError!, _load)
        else if (range == null)
          const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator()))
        else ...[
          SizedBox(
            height: 84,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: range.days.length,
              separatorBuilder: (_, _) => const SizedBox(width: 10),
              itemBuilder: (_, i) => _DayCard(
                day: range.days[i],
                selected: i == _day,
                onTap: () => setState(() {
                  _day = i;
                  _slot = null;
                }),
              ),
            ),
          ),
          SectionHeader(l.t('chooseTime')),
          _SlotGrid(
            day: range.days[_day],
            zone: range.timeZone,
            selected: _slot,
            onSelected: (s) => setState(() => _slot = s),
          ),
          if (_slot != null) ...[
            const SizedBox(height: 20),
            if (_family.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: DropdownButtonFormField<String?>(
                  initialValue: _forPatientId,
                  decoration: InputDecoration(labelText: l.t('bookFor')),
                  items: [
                    DropdownMenuItem(value: null, child: Text(l.t('myself'))),
                    for (final p in _family) DropdownMenuItem(value: p.id, child: Text('${p.name} (${p.relation})')),
                  ],
                  onChanged: (v) => setState(() => _forPatientId = v),
                ),
              ),
            TextField(controller: _motif, maxLength: 200, decoration: InputDecoration(labelText: l.t('reason'))),
            if (_bookError != null) ...[ErrorBanner(_bookError!), const SizedBox(height: 12)],
            FilledButton(
              onPressed: _booking ? null : _book,
              child: _booking
                  ? const ButtonSpinner()
                  : Text('${l.t('book')} · ${dayFormat.format(range.days[_day].date)} ${_slot!}'
                      '${d.clinics.length > 1 ? ' · ${d.clinics.firstWhere((c) => c.id == _clinicId).name}' : ''}'),
            ),
          ],
        ],
      ]),
    );
  }
}

// One establishment to choose: its name in bold, where it is, and its next free time
class _PlaceCard extends StatelessWidget {
  final Clinic clinic;
  final bool chosen, loaded;
  final (DateTime, String)? next;
  final VoidCallback onTap;
  const _PlaceCard({required this.clinic, required this.chosen, required this.loaded, required this.next, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final l = context.watch<L10n>();
    final fg = chosen ? const Color(0xFF92400E) : const Color(0xFF1E40AF);
    final when = next == null
        ? null
        : DateUtils.isSameDay(next!.$1, DateTime.now())
            ? '${l.t('today')}, ${next!.$2}'
            : '${DateFormat('EEE d MMM', l.language).format(next!.$1)}, ${next!.$2}';
    return Material(
      color: chosen ? const Color(0xFFFEF3C7) : const Color(0xFFF5F8FF),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: chosen ? const Color(0xFFF59E0B) : const Color(0xFFC7D7FB), width: chosen ? 2 : 1.2),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Icon(Icons.local_hospital_rounded, size: 20, color: fg),
              const SizedBox(width: 8),
              Expanded(child: Text(clinic.name, style: TextStyle(color: fg, fontWeight: FontWeight.w800, fontSize: 16))),
              if (chosen) Icon(Icons.check_circle, size: 20, color: fg),
            ]),
            const SizedBox(height: 4),
            Text([clinic.address, clinic.city].whereType<String>().where((s) => s.isNotEmpty).join(' · '),
                style: const TextStyle(color: brandMuted, fontSize: 13)),
            if (validPosition(clinic.latitude, clinic.longitude))
              TextButton.icon(
                style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: const Size(0, 34), tapTargetSize: MaterialTapTargetSize.shrinkWrap),
                onPressed: () => launchUrl(
                    Uri.parse('https://www.google.com/maps/dir/?api=1&destination=${clinic.latitude},${clinic.longitude}'),
                    mode: LaunchMode.externalApplication),
                icon: const Icon(Icons.directions, size: 17),
                label: Text(l.t('directions')),
              ),
            const SizedBox(height: 6),
            if (!loaded)
              Text(l.t('lookingForTimes'), style: const TextStyle(color: brandMuted, fontSize: 12.5))
            else if (when == null)
              Text(l.t('noTimesTwoWeeks'), style: const TextStyle(color: brandMuted, fontSize: 12.5))
            else
              Row(children: [
                const Icon(Icons.event, size: 15, color: Color(0xFF166534)),
                const SizedBox(width: 4),
                Flexible(
                  child: Text.rich(TextSpan(children: [
                    TextSpan(text: '${l.t('nextFreeTime')} '),
                    TextSpan(text: when, style: const TextStyle(fontWeight: FontWeight.w700)),
                  ]), style: const TextStyle(color: Color(0xFF166534), fontSize: 13)),
                ),
              ]),
          ]),
        ),
      ),
    );
  }
}

// One day to pick: weekday, day of the month and how many times are free
class _DayCard extends StatelessWidget {
  final DaySlots day;
  final bool selected;
  final VoidCallback onTap;
  const _DayCard({required this.day, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final l = context.watch<L10n>();
    final open = day.slots.length;
    final fg = selected ? Colors.white : open == 0 ? const Color(0xFFADB5C2) : brandText;
    final isToday = DateUtils.isSameDay(day.date, DateTime.now());
    return Material(
      color: selected ? brandBlue : Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: SizedBox(
          width: 64,
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: FittedBox(   // "Aujourd'hui" shrinks to fit instead of being cut
                fit: BoxFit.scaleDown,
                child: Text(isToday ? l.t('today') : DateFormat('EEE', l.language).format(day.date),
                    style: TextStyle(color: selected ? Colors.white70 : brandMuted, fontSize: 12), maxLines: 1),
              ),
            ),
            const SizedBox(height: 2),
            Text('${day.date.day}', style: TextStyle(color: fg, fontSize: 20, fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: open == 0 ? Colors.transparent : selected ? Colors.white : const Color(0xFF22C55E),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

class _SlotGrid extends StatelessWidget {
  final DaySlots day;
  final String? zone;
  final String? selected;
  final ValueChanged<String> onSelected;
  const _SlotGrid({required this.day, required this.zone, required this.selected, required this.onSelected});

  @override
  Widget build(BuildContext context) {
    final l = context.watch<L10n>();
    if (day.slots.isEmpty) return Text(l.t('noSlotsDay'), style: TextStyle(color: Colors.grey[600]));
    final phoneTimes = {for (final s in day.slots) s: onPhoneClock(atSlot(day.date, s), zone)};
    final differs = phoneTimes.values.any((t) => t != null);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if (differs) Padding(padding: const EdgeInsets.only(bottom: 8), child: InfoBanner(l.f('zoneNote', [cityOf(zone)]), icon: Icons.schedule)),
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (final s in day.slots)
          PillChoice(
            s,
            caption: phoneTimes[s] == null ? null : l.f('yourTime', [hhmm(phoneTimes[s]!)]),
            selected: s == selected,
            onTap: () => onSelected(s),
          ),
      ]),
    ]);
  }
}
