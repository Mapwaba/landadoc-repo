import 'dart:async';

import 'package:flutter/material.dart';
import 'package:landadoc_common/landadoc_common.dart';
import 'package:provider/provider.dart';

import 'account.dart';
import 'agenda.dart';
import 'claims.dart';
import 'patients.dart';

// Four tabs: agenda, insurance claims, patients, account. A banner says when the profile still
// waits for LandaDoc's approval (the doctor can use the app, but patients can't book them yet).
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  int _tab = 0;
  String? _profileNotice;
  final _claimsKey = GlobalKey<ClaimsScreenState>();
  // Claims to review (red) and approved claims awaiting the insurer (amber), on the Claims tab
  ClaimCounts _counts = ClaimCounts.none;
  Timer? _countsTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _checkProfile();
    _loadCounts();
    _countsTimer = Timer.periodic(const Duration(minutes: 1), (_) => _loadCounts());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _countsTimer?.cancel();
    super.dispose();
  }

  // Back in the app: a claim may have come in meanwhile
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _loadCounts();
  }

  Future<void> _loadCounts() async {
    try {
      final counts = await context.read<Session>().api.claimCounts();
      if (mounted) setState(() => _counts = counts);
    } catch (_) {
      // offline or Payment asleep: keep the numbers shown
    }
  }

  Future<void> _checkProfile() async {
    final l = context.read<L10n>();
    try {
      final profile = await context.read<Session>().api.myDoctorProfile();
      if (!mounted) return;
      final status = profile?['status']?.toString();
      setState(() => _profileNotice = profile == null
          ? l.t('noProfile')
          : status == 'Pending' || status == '0'
              ? l.t('awaitingApproval')
              : null);
    } catch (_) {
      // not essential: without it there's simply no banner
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.watch<L10n>();
    return Scaffold(
      body: Column(children: [
        if (_profileNotice != null)
          SafeArea(bottom: false, child: Padding(padding: const EdgeInsets.fromLTRB(12, 8, 12, 0), child: InfoBanner(_profileNotice!, icon: Icons.hourglass_top))),
        Expanded(
          child: IndexedStack(index: _tab, children: [
            const AgendaScreen(),
            ClaimsScreen(key: _claimsKey, onLoaded: _loadCounts),
            const PatientsScreen(),
            const AccountScreen(),
          ]),
        ),
      ]),
      bottomNavigationBar: PillNavBar(
        selected: _tab,
        onSelected: (i) {
          setState(() => _tab = i);
          if (i == 1) _claimsKey.currentState?.reload();
          _loadCounts();
        },
        badges: [(0, 0), (_counts.toReview, _counts.awaitingInsurer)],
        items: [
          (Icons.calendar_month_outlined, Icons.calendar_month, l.t('agenda')),
          (Icons.health_and_safety_outlined, Icons.health_and_safety, l.t('claims')),
          (Icons.people_outline, Icons.people, l.t('patients')),
          (Icons.person_outline, Icons.person, l.t('account')),
        ],
      ),
    );
  }
}
