import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'doctor_search.dart';
import 'l10n.dart';
import 'widgets.dart';

// The apps' Help screen: topics of a few short steps, in French and English. The websites have a
// longer copy (LandaDoc.Frontend.Shared/Services/HelpContent.cs) — change both when a behaviour changes.
class HelpTopic {
  const HelpTopic(this.icon, this.title, this.steps);

  final IconData icon;
  final Map<String, String> title; // {'en': …, 'fr': …}
  final List<Map<String, String>> steps;
}

String _in(Map<String, String> text, String language) => text[language] ?? text['en']!;

const _security = HelpTopic(Icons.lock_outline, {'en': 'Your account and security', 'fr': 'Votre compte et la sécurité'}, [
  {
    'en': 'Your email is your login. Keep your password to yourself: LandaDoc will never ask for it.',
    'fr': 'Votre adresse e-mail est votre identifiant. Gardez votre mot de passe pour vous : LandaDoc ne vous le demandera jamais.',
  },
  {
    'en': "After 5 minutes without touching the app, you're asked whether you're still there; without an answer within 60 seconds you're logged out. Leaving the app for more than a few minutes also logs you out.",
    'fr': "Après 5 minutes sans toucher l'application, on vous demande si vous êtes toujours là ; sans réponse dans les 60 secondes, vous êtes déconnecté. Quitter l'application plus de quelques minutes vous déconnecte aussi.",
  },
  {
    'en': 'Forgot your password? Tap "Have you forgotten your password?" on the login screen: we send a 6-digit code by email and SMS, valid for 15 minutes. Enter it with your new password, then log in.',
    'fr': "Mot de passe oublié ? Touchez « Avez-vous oublié votre mot de passe ? » sur l'écran de connexion : nous envoyons un code à 6 chiffres par email et par SMS, valable 15 minutes. Saisissez-le avec votre nouveau mot de passe, puis connectez-vous.",
  },
  {
    'en': 'Change the language (French / English) on the Account tab.',
    'fr': "Changez la langue (français / anglais) dans l'onglet Compte.",
  },
]);

const patientHelp = [
  HelpTopic(Icons.person_add_outlined, {'en': 'Create your account', 'fr': 'Créer votre compte'}, [
    {
      'en': 'Tap "Create an account" on the login screen and enter your name, email, phone, country and a password.',
      'fr': "Touchez « Créer un compte » sur l'écran de connexion et saisissez votre nom, votre e-mail, votre téléphone, votre pays et un mot de passe.",
    },
    {
      'en': "Then we email you a 6-digit code: enter it to create your account. It's valid for 15 minutes; if it doesn't arrive, look in your spam folder or send a new one.",
      'fr': "Nous vous envoyons ensuite un code à 6 chiffres par e-mail : saisissez-le pour créer votre compte. Il est valable 15 minutes ; s'il n'arrive pas, regardez dans vos courriers indésirables ou demandez-en un nouveau.",
    },
    {
      'en': "Pick your phone's country code (+243 for the DRC), then type the number as you dial it at home. It's checked for that country; the email must be a real address like name@example.com.",
      'fr': "Choisissez l'indicatif de votre téléphone (+243 pour la RDC), puis saisissez le numéro comme vous le composez chez vous. Il est vérifié pour ce pays ; l'e-mail doit être une vraie adresse comme nom@exemple.com.",
    },
    {
      'en': 'The same account works on the LandaDoc website.',
      'fr': 'Le même compte fonctionne sur le site LandaDoc.',
    },
  ]),
  HelpTopic(Icons.search, {'en': 'Find a doctor', 'fr': 'Trouver un médecin'}, [
    {
      'en': 'On "Find a doctor", search by name, specialty or city, then tap a doctor to see their profile, fee and free times.',
      'fr': 'Dans « Trouver un médecin », cherchez par nom, spécialité ou ville, puis touchez un médecin pour voir son profil, son tarif et ses heures libres.',
    },
    {
      'en': 'Tap "Doctors near me" to list doctors from the closest to the farthest. The app asks your permission first, and your position stays on your phone.',
      'fr': "Touchez « Médecins près de moi » pour classer les médecins du plus proche au plus loin. L'application vous demande d'abord l'autorisation, et votre position reste sur votre téléphone.",
    },
  ]),
  HelpTopic(Icons.event_available_outlined, {'en': 'Book an appointment', 'fr': 'Prendre rendez-vous'}, [
    {
      'en': 'A doctor who works at several establishments has different hours at each. First tap the place that suits you best — each shows its next free time.',
      'fr': "Un médecin qui exerce dans plusieurs établissements y a des horaires différents. Touchez d'abord le lieu qui vous convient — chacun indique son prochain créneau libre.",
    },
    {
      'en': "Choose a day, then tap a free time. Times are the doctor's local time.",
      'fr': "Choisissez un jour, puis touchez une heure libre. Les heures sont celles du lieu où exerce le médecin.",
    },
    {
      'en': 'Choose who it\'s for (you or a family member) and, if you like, the reason, then confirm.',
      'fr': 'Choisissez pour qui (vous ou un proche) et, si vous le souhaitez, le motif, puis confirmez.',
    },
    {
      'en': "Pay within 24 hours (before the appointment starts if that's sooner), or the time is given back to other patients.",
      'fr': "Payez dans les 24 heures (avant le début du rendez-vous s'il est plus proche), sinon l'heure est rendue aux autres patients.",
    },
  ]),
  HelpTopic(Icons.payments_outlined, {'en': 'Pay', 'fr': 'Payer'}, [
    {
      'en': 'Mobile Money: choose your operator and enter your number, then approve the request that appears on your phone with your PIN. LandaDoc\'s fee (1%) and Makuta\'s fee (3%) are added and shown before you pay, so your doctor receives the whole price.',
      'fr': "Mobile Money : choisissez votre opérateur et saisissez votre numéro, puis approuvez avec votre code PIN la demande qui s'affiche sur votre téléphone. Les frais LandaDoc (1 %) et Makuta (3 %) s'ajoutent et sont indiqués avant de payer : votre médecin reçoit tout le prix.",
    },
    {
      'en': 'Card (Visa / Mastercard), wherever you live: enter your phone number (with its + code if it isn\'t Congolese), then type your card on Makuta\'s secure page (same fees as Mobile Money, refunds go back to the card). To pay through your insurer, use the LandaDoc website.',
      'fr': "Carte (Visa / Mastercard), où que vous viviez : saisissez votre numéro (avec son indicatif + s'il n'est pas congolais), puis votre carte sur la page sécurisée de Makuta (mêmes frais que le Mobile Money, remboursements sur la carte). Pour passer par votre assureur, utilisez le site LandaDoc.",
    },
    {
      'en': 'Cash at the clinic: tick "Pay a 40% deposit now and the rest in cash at the clinic" and pay the deposit by Mobile Money or card (plus LandaDoc\'s 1% of the consultation and Makuta\'s fee). The deposit confirms your appointment; you give the doctor the other 60% in cash on the day. If you cancel less than 24 hours before, or don\'t come, the deposit isn\'t refunded.',
      'fr': "Espèces au cabinet : cochez « Payer un acompte de 40 % maintenant et le reste en espèces au cabinet » et payez l'acompte par Mobile Money ou carte (plus les frais LandaDoc de 1 % de la consultation et ceux de Makuta). L'acompte confirme votre rendez-vous ; vous remettez les 60 % restants en espèces au médecin le jour même. Si vous annulez moins de 24 heures avant, ou ne venez pas, l'acompte n'est pas remboursé.",
    },
    {
      'en': 'Someone else can pay, in the DRC or abroad: on the appointment, tap Create a payment link and send it (Copy link or Send on WhatsApp). They open it and pay by card or Mobile Money without a LandaDoc account. The link works for 24 hours (never past the appointment) and your appointment is kept that long. A refund goes back to whoever paid.',
      'fr': "Quelqu'un d'autre peut payer, en RDC ou à l'étranger : sur le rendez-vous, touchez Créer un lien de paiement et envoyez-le (Copier le lien ou Envoyer sur WhatsApp). La personne l'ouvre et paie par carte ou Mobile Money sans compte LandaDoc. Le lien fonctionne 24 heures (jamais au-delà du rendez-vous) et votre rendez-vous est gardé jusque-là. Un remboursement revient à celui qui a payé.",
    },
    {
      'en': 'If a payment fails (wrong PIN, not enough money, card declined), your appointment is kept until the time to pay runs out: try again, with another number, operator or card if needed.',
      'fr': "Si un paiement échoue (mauvais code PIN, solde insuffisant, carte refusée), votre rendez-vous est gardé jusqu'à la fin du délai de paiement : réessayez, avec un autre numéro, opérateur ou carte si besoin.",
    },
  ]),
  HelpTopic(Icons.event_note_outlined, {'en': 'Your appointments', 'fr': 'Vos rendez-vous'}, [
    {
      'en': '"My appointments" lists yours and those you booked for your family; it stays readable without internet.',
      'fr': '« Mes rendez-vous » liste les vôtres et ceux pris pour vos proches ; la liste reste lisible sans internet.',
    },
    {
      'en': "The amber number on \"My appointments\" counts your insurance claims still waiting for the doctor's answer.",
      'fr': "Le chiffre orange sur « Mes rendez-vous » compte vos demandes de prise en charge qui attendent la réponse du médecin.",
    },
    {
      'en': 'Pending: waiting for payment. Confirmed: paid. Completed: the doctor saw you. Open one to see its reference or finish the payment.',
      'fr': 'En attente : paiement attendu. Confirmé : payé. Terminé : le médecin vous a reçu. Ouvrez-en un pour voir sa référence ou terminer le paiement.',
    },
    {
      'en': 'To move an appointment, leave a review, or manage your family and documents, use the LandaDoc website.',
      'fr': 'Pour déplacer un rendez-vous, donner votre avis, ou gérer votre famille et vos documents, utilisez le site LandaDoc.',
    },
  ]),
  HelpTopic(Icons.event_busy, {'en': 'Cancel an appointment', 'fr': 'Annuler un rendez-vous'}, [
    {
      'en': 'Open the appointment and tap "Cancel this appointment". It tells you how much you get back before you confirm; you can add a reason for the doctor.',
      'fr': 'Ouvrez le rendez-vous et touchez « Annuler ce rendez-vous ». Il vous indique combien vous sera remboursé avant de confirmer ; vous pouvez ajouter un motif pour le médecin.',
    },
    {
      'en': 'Refunds cover the consultation fee only (the LandaDoc and Makuta payment fees aren\'t refunded): in full 48 hours or more before, half between 48 and 24 hours, nothing under 24 hours. You can cancel until the appointment starts. If the doctor cancels, you get the whole consultation fee back.',
      'fr': 'Le remboursement porte sur le prix de la consultation seulement (les frais de paiement LandaDoc et Makuta ne sont pas remboursés) : intégral 48 h ou plus avant, la moitié entre 48 h et 24 h, rien à moins de 24 h. Vous pouvez annuler jusqu\'au début du rendez-vous. Si le médecin annule, tout le prix de la consultation vous est remboursé.',
    },
    {
      'en': 'Mobile Money goes back to the number that paid; a card refund takes a few days depending on your bank. Paid by your insurer: it simply isn\'t billed.',
      'fr': 'Le Mobile Money revient sur le numéro qui a payé ; un remboursement par carte prend quelques jours selon votre banque. Payé par votre assureur : il n\'est simplement pas facturé.',
    },
  ]),
  _security,
];

const doctorHelp = [
  HelpTopic(Icons.calendar_month_outlined, {'en': 'Your agenda', 'fr': 'Votre agenda'}, [
    {
      'en': 'The Agenda tab shows your appointments day by day. Tap one to see the patient and the reason.',
      'fr': "L'onglet Agenda affiche vos rendez-vous jour par jour. Touchez-en un pour voir le patient et le motif.",
    },
    {
      'en': 'After the consultation, mark the appointment as completed.',
      'fr': 'Après la consultation, marquez le rendez-vous comme terminé.',
    },
    {
      'en': 'To cancel, tap the appointment, then "Cancel this appointment" and give the patient a reason. The patient is refunded in full (an insurer just isn\'t billed) and the slot opens again.',
      'fr': 'Pour annuler, touchez le rendez-vous, puis « Annuler ce rendez-vous » et donnez un motif au patient. Le patient est remboursé intégralement (un assureur n\'est simplement pas facturé) et le créneau se libère.',
    },
    {
      'en': 'When a patient cancels you\'re notified. They get everything back 48 h or more before, half between 48 h and 24 h, nothing under 24 h; you keep your share of what isn\'t refunded.',
      'fr': 'Quand un patient annule, vous êtes prévenu. Il est remboursé intégralement 48 h ou plus avant, de moitié entre 48 h et 24 h, et pas du tout à moins de 24 h ; vous gardez votre part de ce qui n\'est pas remboursé.',
    },
    {
      'en': 'Cash at the clinic: a patient may pay a 40% deposit online and the rest in cash to you. When you mark the visit as completed, the app reminds you of the cash to collect. You keep the deposit if the patient cancels less than 24 hours before or doesn\'t come.',
      'fr': "Espèces au cabinet : un patient peut payer un acompte de 40 % en ligne et le reste en espèces chez vous. Quand vous marquez la consultation comme terminée, l'application vous rappelle les espèces à encaisser. Vous gardez l'acompte si le patient annule moins de 24 heures avant ou ne vient pas.",
    },
  ]),
  HelpTopic(Icons.block, {'en': 'Take time off', 'fr': 'Fermer des créneaux'}, [
    {
      'en': 'In the Agenda, tap a free slot to block it and a blocked one to open it again, or block the whole day. A booked slot stays booked.',
      'fr': "Dans l'Agenda, touchez un créneau libre pour le bloquer et un créneau bloqué pour le rouvrir, ou bloquez toute la journée. Un créneau réservé le reste.",
    },
    {
      'en': 'Your weekly hours are set on the LandaDoc website (Schedule).',
      'fr': 'Vos heures de la semaine se règlent sur le site LandaDoc (Horaire).',
    },
  ]),
  HelpTopic(Icons.health_and_safety_outlined, {'en': 'Insurance claims', 'fr': 'Prises en charge'}, [
    {
      'en': 'When a patient pays through their insurer, the claim appears in the Claims tab.',
      'fr': "Quand un patient paie par son assureur, la demande apparaît dans l'onglet Prises en charge.",
    },
    {
      'en': "On the Claims tab, the red number counts claims you still have to review; the amber one, approved claims the insurer hasn't paid yet.",
      'fr': "Sur l'onglet Prises en charge, le chiffre rouge compte les demandes à vérifier ; le chiffre orange, les demandes acceptées que l'assureur n'a pas encore payées.",
    },
    {
      'en': 'Check the cover with the insurer, then Approve with the reference they gave you, or Decline. Answer within 24 hours, at the latest 2 hours before the appointment.',
      'fr': "Vérifiez la couverture auprès de l'assureur, puis Approuvez avec la référence donnée, ou Refusez. Répondez sous 24 heures, au plus tard 2 heures avant le rendez-vous.",
    },
  ]),
  HelpTopic(Icons.people_outline, {'en': 'Your patients', 'fr': 'Vos patients'}, [
    {
      'en': 'The Patients tab lists everyone you\'ve seen. Open a patient for their contact details, appointments and documents.',
      'fr': "L'onglet Patients liste tous ceux que vous avez reçus. Ouvrez un patient pour voir ses coordonnées, ses rendez-vous et ses documents.",
    },
  ]),
  HelpTopic(Icons.language, {'en': 'On the website', 'fr': 'Sur le site'}, [
    {
      'en': 'Registration, your profile, weekly schedule, payments and payouts, rates, workplace and assistants are managed on the LandaDoc website, which also has a full Help page.',
      'fr': "L'inscription, votre profil, l'horaire hebdomadaire, les paiements et versements, les tarifs, l'établissement et les assistants se gèrent sur le site LandaDoc, qui a aussi une page Aide complète.",
    },
  ]),
  _security,
];

class HelpScreen extends StatefulWidget {
  const HelpScreen({super.key, required this.topics, required this.website});

  final List<HelpTopic> topics;
  final String website; // the matching website, which has the full help

  static Route<void> route(List<HelpTopic> topics, String website) =>
      MaterialPageRoute(builder: (_) => HelpScreen(topics: topics, website: website));

  @override
  State<HelpScreen> createState() => _HelpScreenState();
}

class _HelpScreenState extends State<HelpScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final l = context.watch<L10n>();
    final language = l.language;
    final query = _plain(_query.trim());
    bool matches(Map<String, String> text) => _plain(_in(text, language)).contains(query);
    final shown = query.isEmpty
        ? widget.topics
        : widget.topics.where((t) => matches(t.title) || t.steps.any(matches)).toList();

    return Scaffold(
      appBar: AppBar(title: Text(l.t('help'))),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Text(l.t('helpIntro'), style: TextStyle(color: Colors.grey[700])),
        const SizedBox(height: 12),
        TextField(
          decoration: InputDecoration(prefixIcon: const Icon(Icons.search), hintText: l.t('searchHelp')),
          onChanged: (v) => setState(() => _query = v),
        ),
        const SizedBox(height: 12),
        if (shown.isEmpty)
          Padding(padding: const EdgeInsets.all(16), child: Text(l.t('helpNoMatch'), textAlign: TextAlign.center)),
        for (final topic in shown)
          Card(
            child: ExpansionTile(
              key: ValueKey('${topic.title['en']}-${query.isNotEmpty}'),
              initiallyExpanded: query.isNotEmpty,
              leading: Icon(topic.icon, color: Theme.of(context).colorScheme.primary),
              title: Text(_in(topic.title, language), style: const TextStyle(fontWeight: FontWeight.w600)),
              childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              expandedCrossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var i = 0; i < topic.steps.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      SizedBox(width: 22, child: Text('${i + 1}.', style: const TextStyle(fontWeight: FontWeight.w600))),
                      Expanded(child: Text(_in(topic.steps[i], language))),
                    ]),
                  ),
              ],
            ),
          ),
        const SizedBox(height: 16),
        WebsiteNotice(l.t('helpOnWebsite'), widget.website),
      ]),
    );
  }

  static String _plain(String text) => plainText(text);
}
