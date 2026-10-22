import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:landadoc_common/landadoc_common.dart';

import 'appointment.dart';

// The patient's appointments, upcoming first. The last list is saved on the phone, so it still
// opens (read-only) without a connection.
class AppointmentsScreen extends StatefulWidget {
  const AppointmentsScreen({super.key});

  @override
  State<AppointmentsScreen> createState() => AppointmentsScreenState();
}

class AppointmentsScreenState extends State<AppointmentsScreen> {
  List<Appointment>? _items;
  bool _offline = false;
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    reload();
  }

  Future<void> reload() async {
    if (_loading) return;
    final session = context.read<Session>();
    final l = context.read<L10n>();
    setState(() {
      _loading = true;
      _error = null;
    });
    final prefs = await SharedPreferences.getInstance();
    try {
      final json = await session.api.myAppointmentsRaw();
      await prefs.setString(session.appointmentsCacheKey, json);
      if (mounted) {
        setState(() {
          _items = Api.parseAppointments(json);
          _offline = false;
        });
      }
    } on ApiException catch (e) {
      final saved = prefs.getString(session.appointmentsCacheKey);
      if (!mounted) return;
      if (e.offline && saved != null) {
        setState(() {
          _items = Api.parseAppointments(saved);
          _offline = true;
        });
      } else {
        setState(() => _error = e.offline ? l.t('networkError') : (e.message ?? l.t('networkError')));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.watch<L10n>();
    final items = _items;
    final now = DateTime.now();
    final upcoming = (items ?? []).where((a) => !a.slotStart.isBefore(DateTime(now.year, now.month, now.day))).toList()
      ..sort((a, b) => a.slotStart.compareTo(b.slotStart));
    final past = (items ?? []).where((a) => a.slotStart.isBefore(DateTime(now.year, now.month, now.day))).toList()
      ..sort((a, b) => b.slotStart.compareTo(a.slotStart));

    return Scaffold(
      appBar: AppBar(title: Text(l.t('myAppointments'))),
      body: _error != null && items == null
          ? RetryPanel(_error!, reload)
          : items == null
              ? const Center(child: CircularProgressIndicator())
              : RefreshIndicator(
                  onRefresh: reload,
                  child: ListView(padding: const EdgeInsets.fromLTRB(20, 0, 20, 16), children: [
                    if (_offline) ...[InfoBanner(l.t('offlineCopy'), icon: Icons.cloud_off), const SizedBox(height: 12)],
                    if (items.isEmpty) Padding(padding: const EdgeInsets.only(top: 48), child: Center(child: Text(l.t('noAppointments')))),
                    if (upcoming.isNotEmpty) _Section(l.t('upcoming'), upcoming, onChanged: reload),
                    if (past.isNotEmpty) _Section(l.t('past'), past, onChanged: reload),
                  ]),
                ),
    );
  }
}

class _Section extends StatelessWidget {
  final String title;
  final List<Appointment> items;
  final VoidCallback onChanged;
  const _Section(this.title, this.items, {required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final l = context.watch<L10n>();
    final format = DateFormat('EEE d MMM', l.language);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SectionHeader(title),
      for (final a in items)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Card(
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () async {
                await Navigator.of(context).push(MaterialPageRoute(builder: (_) => AppointmentScreen(a.id)));
                onChanged();
              },
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    PersonAvatar(initials: PersonAvatar.initialsOf(a.doctorName), photoUrl: Api.photoUrl(a.doctorId), size: 46),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(a.doctorName ?? '—', style: const TextStyle(color: brandText, fontWeight: FontWeight.w600, fontSize: 15), maxLines: 1, overflow: TextOverflow.ellipsis),
                        if (a.specialty != null) Text(l.specialty(a.specialty!), style: const TextStyle(color: brandMuted, fontSize: 13), maxLines: 1, overflow: TextOverflow.ellipsis),
                      ]),
                    ),
                    const SizedBox(width: 8),
                    AppointmentStatusChip(a.status, l.t(a.statusKey)),
                  ]),
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(color: brandBackground, borderRadius: BorderRadius.circular(14)),
                    child: Wrap(spacing: 16, runSpacing: 6, children: [
                      _Fact(Icons.calendar_today_outlined, format.format(a.slotStart)),
                      _Fact(Icons.schedule, hhmm(a.slotStart)),
                      if (a.clinicName != null) _Fact(Icons.location_on_outlined, a.clinicName!),
                    ]),
                  ),
                ]),
              ),
            ),
          ),
        ),
    ]);
  }
}

class _Fact extends StatelessWidget {
  final IconData icon;
  final String text;
  const _Fact(this.icon, this.text);

  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 16, color: brandBlue),
        const SizedBox(width: 6),
        Flexible(child: Text(text, style: const TextStyle(color: brandText, fontSize: 13), maxLines: 1, overflow: TextOverflow.ellipsis)),
      ]);
}
