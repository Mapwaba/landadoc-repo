import 'package:flutter/material.dart';
import 'package:landadoc_common/landadoc_common.dart';
import 'package:provider/provider.dart';

class AccountScreen extends StatelessWidget {
  const AccountScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = context.watch<L10n>();
    final session = context.watch<Session>();
    final user = session.user;
    return Scaffold(
      appBar: AppBar(title: Text(l.t('account'))),
      body: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 24), children: [
        if (user != null) ...[
          ProfileCard(title: '${l.t('dr')} ${user.fullName}', lines: [l.f('signedInAs', [user.email])]),
          const SizedBox(height: 16),
        ],
        Card(
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 12, 8),
              child: Row(children: [
                const Icon(Icons.translate, color: brandMuted),
                const SizedBox(width: 16),
                Expanded(child: Text(l.t('language'), style: const TextStyle(fontSize: 16))),
                const LanguageSwitch(),
              ]),
            ),
            const Divider(height: 1, indent: 16, endIndent: 16),
            ListTile(
              leading: const Icon(Icons.help_outline),
              title: Text(l.t('help')),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(HelpScreen.route(doctorHelp, ApiConfig.doctorWebsite)),
            ),
            const Divider(height: 1, indent: 16, endIndent: 16),
            ListTile(
              leading: const Icon(Icons.support_agent),
              title: Text(l.t('contactSupport')),
              trailing: const Icon(Icons.open_in_new),
              onTap: () => contactSupport(context),
            ),
          ]),
        ),
        const SizedBox(height: 16),
        WebsiteNotice(l.t('webForDoctor'), ApiConfig.doctorWebsite),
        const SizedBox(height: 24),
        OutlinedButton.icon(
          onPressed: () => session.logout(),
          icon: const Icon(Icons.logout, color: Color(0xFFDC2626)),
          label: Text(l.t('logOut'), style: const TextStyle(color: Color(0xFFDC2626))),
        ),
      ]),
    );
  }
}
