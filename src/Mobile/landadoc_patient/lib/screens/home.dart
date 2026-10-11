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

class _HomeScreenState extends State<HomeScreen> {
  int _tab = 0;
  final _searchKey = GlobalKey<SearchScreenState>();
  final _appointmentsKey = GlobalKey<AppointmentsScreenState>();

  void _select(int tab) {
    setState(() => _tab = tab);
    if (tab == 0) _searchKey.currentState?.reloadNext();
    if (tab == 1) _appointmentsKey.currentState?.reload();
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
        items: [
          (Icons.home_outlined, Icons.home_rounded, l.t('home')),
          (Icons.event_note_outlined, Icons.event_note, l.t('myAppointments')),
          (Icons.person_outline, Icons.person, l.t('account')),
        ],
      ),
    );
  }
}
