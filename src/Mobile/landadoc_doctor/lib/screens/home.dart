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

class _HomeScreenState extends State<HomeScreen> {
  int _tab = 0;
  String? _profileNotice;
  final _claimsKey = GlobalKey<ClaimsScreenState>();

  @override
  void initState() {
    super.initState();
    _checkProfile();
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
            ClaimsScreen(key: _claimsKey),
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
        },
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
