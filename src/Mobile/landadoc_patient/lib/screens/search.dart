import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:landadoc_common/landadoc_common.dart';

import '../location.dart';
import 'appointment.dart';
import 'doctor.dart';

// The home tab: a greeting, the doctor search, the next appointment, and doctors matching a name,
// specialty or city. The list is loaded once and both the search and the specialty chips filter
// it on the phone (no request per letter); photos come separately and are cached.
class SearchScreen extends StatefulWidget {
  final VoidCallback onBooked;
  final VoidCallback onSeeAppointments;
  const SearchScreen({required this.onBooked, required this.onSeeAppointments, super.key});

  @override
  State<SearchScreen> createState() => SearchScreenState();
}

class SearchScreenState extends State<SearchScreen> {
  final _query = TextEditingController();
  List<Doctor>? _doctors;
  List<String> _specialties = [];
  String? _specialty;               // null: all
  Appointment? _next;
  String? _error;
  bool _loading = false;
  // Where the patient is, while doctors are sorted by distance. It stays on the phone: the
  // distances are worked out here.
  GeoPoint? _here;
  bool _locating = false;

  @override
  void initState() {
    super.initState();
    _load();
    reloadNext();
  }

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final l = context.read<L10n>();
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final doctors = await context.read<Session>().api.allDoctors();
      if (!mounted) return;
      setState(() {
        _doctors = doctors;
        _specialties = {for (final d in doctors) if (d.specialty.isNotEmpty) d.specialty}.toList()
          ..sort((a, b) => l.specialty(a).compareTo(l.specialty(b)));
        if (_specialty != null && !_specialties.contains(_specialty)) _specialty = null;
      });
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.offline ? l.t('networkError') : (e.message ?? l.t('networkError')));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  // The soonest appointment still to come (awaiting payment or confirmed); the saved list when offline
  Future<void> reloadNext() async {
    final session = context.read<Session>();
    final prefs = await SharedPreferences.getInstance();
    String? json;
    try {
      json = await session.api.myAppointmentsRaw();
      await prefs.setString(session.appointmentsCacheKey, json);
    } on ApiException {
      json = prefs.getString(session.appointmentsCacheKey);
    }
    if (!mounted || json == null) return;
    final now = DateTime.now();
    final upcoming = Api.parseAppointments(json)
        .where((a) =>
            (a.status == AppointmentStatus.pending || a.status == AppointmentStatus.confirmed) &&
            !a.slotStart.isBefore(DateTime(now.year, now.month, now.day)))
        .toList()
      ..sort((a, b) => a.slotStart.compareTo(b.slotStart));
    setState(() => _next = upcoming.isEmpty ? null : upcoming.first);
  }

  Future<void> _refresh() => Future.wait([_load(), reloadNext()]);

  // Pressed once: ask where the patient is and sort by distance. Pressed again: stop.
  Future<void> _toggleNearMe() async {
    if (_here != null) {
      setState(() => _here = null);
      return;
    }
    final l = context.read<L10n>();
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _locating = true);
    try {
      final here = await currentPosition();
      if (mounted) setState(() => _here = here);
    } on LocationProblem catch (problem) {
      messenger.showSnackBar(SnackBar(content: Text(l.t(problem.key))));
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  // The establishment to open on: the one the search matched, else the closest
  String? _placeFor(Doctor doctor) {
    final matched = doctor.clinics.where((c) => clinicMatches(c, _query.text)).firstOrNull;
    final here = _here;
    return matched?.id ?? (here == null || doctor.clinics.isEmpty ? null : clinicsByDistance(here, doctor.clinics).first.id);
  }

  // clinicId: open on that establishment (the one the search matched)
  Future<void> _openDoctor(Doctor doctor, {String? clinicId}) async {
    final booked = await Navigator.of(context).push<bool>(MaterialPageRoute(builder: (_) => DoctorScreen(doctor, clinicId: clinicId)));
    if (booked == true) widget.onBooked();
    reloadNext();
  }

  Future<void> _openAppointment(Appointment a) async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => AppointmentScreen(a.id)));
    reloadNext();
  }

  Future<void> _openDoctorOf(Appointment a) async {
    final l = context.read<L10n>();
    final messenger = ScaffoldMessenger.of(context);
    final known = _doctors?.where((d) => d.id == a.doctorId).firstOrNull;
    try {
      final doctor = known ?? await context.read<Session>().api.doctor(a.doctorId);
      if (mounted) await _openDoctor(doctor);
    } on ApiException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.offline ? l.t('networkError') : (e.message ?? l.t('networkError')))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.watch<L10n>();
    final user = context.watch<Session>().user;
    final searching = _query.text.trim().isNotEmpty;
    final here = _here;
    final matching = _doctors
        ?.where((d) => (_specialty == null || d.specialty == _specialty) && doctorMatches(l, d, _query.text))
        .toList();
    final doctors = here == null || matching == null ? matching : doctorsByDistance(here, matching);
    final next = _next;
    final textScale = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.6);

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: _refresh,
          child: CustomScrollView(slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
              sliver: SliverList.list(children: [
                GreetingHeader(
                  user?.firstName ?? '',
                  trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                    const SupportButton(),
                    const SizedBox(width: 8),
                    CircleIconButton(
                      Icons.help_outline,
                      tooltip: l.t('help'),
                      onPressed: () => Navigator.of(context).push(HelpScreen.route(patientHelp, ApiConfig.patientWebsite)),
                    ),
                  ]),
                ),
                const SizedBox(height: 18),
                TextField(
                  controller: _query,
                  onChanged: (_) => setState(() {}),   // filters the list; shows/hides the clear button and the appointment card
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.search, color: brandMuted),
                    hintText: l.t('searchHint'),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(30), borderSide: BorderSide.none),
                    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(30), borderSide: BorderSide.none),
                    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(30), borderSide: const BorderSide(color: brandBlue)),
                    suffixIcon: searching
                        ? IconButton(
                            icon: const Icon(Icons.close),
                            tooltip: l.t('cancel'),
                            onPressed: () {
                              _query.clear();
                              setState(() {});
                            },
                          )
                        : null,
                  ),
                ),
                const SizedBox(height: 10),
                Align(
                  alignment: Alignment.centerLeft,
                  child: OutlinedButton.icon(
                    onPressed: _locating ? null : _toggleNearMe,
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 42),
                      backgroundColor: here == null ? null : const Color(0xFFE8F5E9),
                    ),
                    icon: Icon(here == null ? Icons.my_location : Icons.close, size: 18),
                    label: Text(_locating ? l.t('findingPosition') : here == null ? l.t('nearMe') : l.t('closestFirst')),
                  ),
                ),
                if (next != null && !searching) ...[
                  SectionHeader(l.t('nextAppointment'), action: l.t('seeAll'), onAction: widget.onSeeAppointments),
                  NextAppointmentCard(
                    avatar: PersonAvatar(initials: PersonAvatar.initialsOf(next.doctorName), photoUrl: Api.photoUrl(next.doctorId), size: 48),
                    title: next.doctorName ?? '—',
                    subtitle: next.specialty == null ? null : l.specialty(next.specialty!),
                    start: next.slotStart,
                    note: next.status == AppointmentStatus.pending ? l.t('status.Pending') : null,
                    primaryLabel: next.status == AppointmentStatus.pending ? l.t('payNowShort') : l.t('details'),
                    onPrimary: () => _openAppointment(next),
                    secondaryLabel: l.t('viewProfile'),
                    onSecondary: () => _openDoctorOf(next),
                  ),
                ],
                SectionHeader(l.t('doctors')),
                if (_specialties.length > 1)
                  SizedBox(
                    height: 44,
                    child: ListView(scrollDirection: Axis.horizontal, children: [
                      for (final s in [null, ..._specialties])
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: Center(
                            child: PillChoice(
                              s == null ? l.t('allSpecialties') : l.specialty(s),
                              selected: _specialty == s,
                              onTap: () => setState(() => _specialty = s),
                            ),
                          ),
                        ),
                    ]),
                  ),
                const SizedBox(height: 12),
                if (_loading) const LinearProgressIndicator(minHeight: 2),
              ]),
            ),
            if (_error != null && doctors == null)
              SliverFillRemaining(hasScrollBody: false, child: RetryPanel(_error!, _load))
            else if (doctors == null)
              const SliverToBoxAdapter(child: SizedBox.shrink())
            else if (doctors.isEmpty)
              SliverToBoxAdapter(
                child: Padding(padding: const EdgeInsets.all(32), child: Center(child: Text(l.t('noDoctors'), textAlign: TextAlign.center))),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                sliver: SliverGrid.builder(
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    mainAxisExtent: 122 + (here == null ? 92 : 112) * textScale,
                  ),
                  itemCount: doctors.length,
                  itemBuilder: (_, i) => _DoctorCard(doctors[i],
                      query: _query.text,
                      here: here,
                      onTap: () => _openDoctor(doctors[i], clinicId: _placeFor(doctors[i]))),
                ),
              ),
          ]),
        ),
      ),
    );
  }
}

class _DoctorCard extends StatelessWidget {
  final Doctor doctor;
  final String query;
  final GeoPoint? here;
  final VoidCallback onTap;
  const _DoctorCard(this.doctor, {required this.query, required this.here, required this.onTap});

  bool _matches(Clinic c) => clinicMatches(c, query);

  @override
  Widget build(BuildContext context) {
    final l = context.watch<L10n>();
    // The establishment the search matches, else the closest (or the first); the others are counted
    final point = here;
    final byDistance = point == null ? doctor.clinics : clinicsByDistance(point, doctor.clinics);
    final clinic = byDistance.isEmpty ? null : byDistance.firstWhere(_matches, orElse: () => byDistance.first);
    final others = doctor.clinics.length - 1;
    final distance = point == null || clinic == null ? null : distanceToClinic(point, clinic);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              DoctorAvatar(doctor, size: 56),
              const Spacer(),
              if (doctor.ratingCount > 0)
                Row(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.star_rounded, size: 18, color: Color(0xFFF59E0B)),
                  Text(doctor.rating.toStringAsFixed(1), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                ]),
            ]),
            const Spacer(),
            Text('${l.t('dr')} ${doctor.firstName} ${doctor.lastName}',
                style: const TextStyle(color: brandText, fontWeight: FontWeight.w600, fontSize: 15), maxLines: 2, overflow: TextOverflow.ellipsis),
            const SizedBox(height: 2),
            Text(l.specialty(doctor.specialty), style: const TextStyle(color: brandMuted, fontSize: 13), maxLines: 1, overflow: TextOverflow.ellipsis),
            if (clinic != null) ...[
              const SizedBox(height: 4),
              _ClinicBadge(clinic, others: others, matched: _matches(clinic)),
            ],
            if (distance != null) ...[
              const SizedBox(height: 4),
              Row(children: [
                const Icon(Icons.location_on_outlined, size: 14, color: Color(0xFF166534)),
                const SizedBox(width: 2),
                Expanded(
                  child: Text(_distanceLabel(l, distance),
                      style: const TextStyle(color: Color(0xFF166534), fontSize: 12, fontWeight: FontWeight.w600), maxLines: 1, overflow: TextOverflow.ellipsis),
                ),
              ]),
            ],
            const SizedBox(height: 6),
            Text.rich(TextSpan(children: [
              TextSpan(text: money(doctor.fee), style: const TextStyle(color: brandBlue, fontWeight: FontWeight.w700, fontSize: 15)),
              TextSpan(text: l.t('perConsultation'), style: const TextStyle(color: brandMuted, fontSize: 12)),
            ]), maxLines: 1, overflow: TextOverflow.ellipsis),
          ]),
        ),
      ),
    );
  }
}

String _distanceLabel(L10n l, ClinicDistance distance) {
  if (distance.inSameTown) return l.t('inYourTown');
  final km = distance.km.round().toString();
  if (!distance.exact) return l.f('distanceAboutKm', [km]);
  return distance.km < 1 ? l.t('lessThan1Km') : l.f('distanceKm', [km]);
}

// Where the doctor works, bold and coloured; amber when the search words match it
class _ClinicBadge extends StatelessWidget {
  final Clinic clinic;
  final int others;
  final bool matched;
  const _ClinicBadge(this.clinic, {required this.others, required this.matched});

  @override
  Widget build(BuildContext context) {
    final fg = matched ? const Color(0xFF92400E) : const Color(0xFF1E40AF);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      decoration: BoxDecoration(
        color: matched ? const Color(0xFFFDE68A) : const Color(0xFFE8F0FE),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: matched ? const Color(0xFFF59E0B) : const Color(0xFFC7D7FB)),
      ),
      child: Row(children: [
        Icon(Icons.local_hospital_rounded, size: 14, color: fg),
        const SizedBox(width: 4),
        Expanded(
          child: Text(clinic.name,
              style: TextStyle(color: fg, fontWeight: FontWeight.w800, fontSize: 12), maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
        if (others > 0) Text(' +$others', style: TextStyle(color: fg, fontWeight: FontWeight.w700, fontSize: 11)),
      ]),
    );
  }
}
