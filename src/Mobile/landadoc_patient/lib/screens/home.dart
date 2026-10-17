import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:landadoc_common/landadoc_common.dart';

import 'account.dart';
import 'appointments.dart';
import 'search.dart';

// Three tabs: home (find a doctor), my appointments, account. Tabs keep their state when switching.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  int _tab = 0;
  final _searchKey = GlobalKey<SearchScreenState>();
  final _appointmentsKey = GlobalKey<AppointmentsScreenState>();
  // Insurance claims still waiting for the doctor's answer, in amber on My appointments
  int _claimsWaiting = 0;
  Timer? _countsTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadCounts();
    _countsTimer = Timer.periodic(const Duration(minutes: 1), (_) => _loadCounts());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _countsTimer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _loadCounts();
  }

  Future<void> _loadCounts() async {
    try {
      final counts = await context.read<Session>().api.claimCounts();
      if (mounted) setState(() => _claimsWaiting = counts.waiting);
    } catch (_) {
      // offline: keep the number shown
    }
  }

  void _select(int tab) {
    setState(() => _tab = tab);
    if (tab == 0) _searchKey.currentState?.reloadNext();
    if (tab == 1) _appointmentsKey.currentState?.reload();
    _loadCounts();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.watch<L10n>();
    return Scaffold(
      body: IndexedStack(index: _tab, children: [
        SearchScreen(key: _searchKey, onBooked: () => _select(1), onSeeAppointments: () => _select(1)),
        AppointmentsScreen(key: _appointmentsKey),
        const AccountScreen(),
      ]),
      bottomNavigationBar: PillNavBar(
        selected: _tab,
        onSelected: _select,
        badges: [(0, 0), (0, _claimsWaiting), (0, 0)],
        items: [
          (Icons.home_outlined, Icons.home_rounded, l.t('home')),
          (Icons.event_note_outlined, Icons.event_note, l.t('myAppointments')),
          (Icons.person_outline, Icons.person, l.t('account')),
        ],
      ),
    );
  }
}
