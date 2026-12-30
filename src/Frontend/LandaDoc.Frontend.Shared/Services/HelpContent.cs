namespace LandaDoc.Frontend.Shared.Services;

// The "Help" pages of the three web apps (HelpView): one list of topics per kind of user, each a
// title and a few short steps, in English and French. Kept here rather than in Translations.Map
// because they're long texts read only on that page. The mobile apps have their own, shorter copy
// (landadoc_common/lib/src/help.dart) — change both when a behaviour changes.
public record HelpText(string En, string Fr)
{
    public string In(string language) => language == "fr" ? Fr : En;
}

public record HelpTopic(string Icon, HelpText Title, IReadOnlyList<HelpText> Steps);

public static class HelpContent
{
    private static HelpText T(string en, string fr) => new(en, fr);

    // Shared by every kind of account. Patients and doctors also read how to get a code when they
    // forget their password; the Admin website has no "forgotten password".
    private static readonly HelpText[] SecuritySteps =
    [
        T("Your email is your login. Keep your password to yourself: LandaDoc will never ask for it.",
          "Votre adresse e-mail est votre identifiant. Gardez votre mot de passe pour vous : LandaDoc ne vous le demandera jamais."),
        T("For your security you're logged out when you close the browser tab, and after 5 minutes without activity (you're asked first, and have 60 seconds to continue).",
          "Pour votre sécurité, vous êtes déconnecté quand vous fermez l'onglet du navigateur, et après 5 minutes sans activité (on vous le demande d'abord, et vous avez 60 secondes pour continuer)."),
        T("Change your password on your account page. Doing so signs you out on your other devices.",
          "Changez votre mot de passe sur la page de votre compte. Cela vous déconnecte de vos autres appareils."),
        T("Switch between English and French with the EN / FR buttons at the top of every page.",
          "Passez du français à l'anglais avec les boutons FR / EN en haut de chaque page."),
    ];

    private static readonly HelpText ForgottenPasswordStep =
        T("Forgot your password? Click \"Have you forgotten your password?\" under the login form: we send a 6-digit code by email and SMS, valid for 15 minutes. Enter it with your new password, then log in.",
          "Mot de passe oublié ? Cliquez sur « Avez-vous oublié votre mot de passe ? » sous le formulaire de connexion : nous envoyons un code à 6 chiffres par e-mail et par SMS, valable 15 minutes. Saisissez-le avec votre nouveau mot de passe, puis connectez-vous.");

    private static readonly HelpText SecurityTitle = T("Your account and security", "Votre compte et la sécurité");
    private static readonly HelpTopic Security = new(MudBlazor.Icons.Material.Outlined.Lock, SecurityTitle, SecuritySteps);
    private static readonly HelpTopic SecurityWithForgottenPassword =
        new(MudBlazor.Icons.Material.Outlined.Lock, SecurityTitle, [.. SecuritySteps, ForgottenPasswordStep]);

    public static readonly IReadOnlyList<HelpTopic> Patient =
    [
        new(MudBlazor.Icons.Material.Outlined.PersonAdd, T("Create your account", "Créer votre compte"),
        [
            T("Click Register, then enter your name, email, phone number, country of residence and a password.",
              "Cliquez sur S'inscrire, puis saisissez votre nom, votre e-mail, votre téléphone, votre pays de résidence et un mot de passe."),
            T("Then we email you a 6-digit code: enter it to create your account. It's valid for 15 minutes; if it doesn't arrive, look in your spam folder or send a new one.",
              "Nous vous envoyons ensuite un code à 6 chiffres par e-mail : saisissez-le pour créer votre compte. Il est valable 15 minutes ; s'il n'arrive pas, regardez dans vos courriers indésirables ou demandez-en un nouveau."),
            T("Pick your phone's country code (+243 for the DRC), then type the number as you dial it at home. It's checked for that country; the email must be a real address like name@example.com.",
              "Choisissez l'indicatif de votre téléphone (+243 pour la RDC), puis saisissez le numéro comme vous le composez chez vous. Il est vérifié pour ce pays ; l'e-mail doit être une vraie adresse comme nom@exemple.com."),
            T("You can pay by Mobile Money (Congolese numbers), by card (Visa or Mastercard, wherever you live) or through your insurer.",
              "Vous pouvez payer par Mobile Money (numéros congolais), par carte (Visa ou Mastercard, où que vous viviez) ou par votre assureur."),
            T("A profile photo is optional; only your doctors see it.",
              "La photo de profil est facultative ; seuls vos médecins la voient."),
        ]),
        new(MudBlazor.Icons.Material.Outlined.Search, T("Find a doctor", "Trouver un médecin"),
        [
            T("On Find a Doctor, search by name, specialty or city.",
              "Dans Trouver un médecin, cherchez par nom, spécialité ou ville."),
            T("Press Doctors near me to list doctors from the closest to the farthest; you can also type a specialty. Your browser asks your permission first, and your position stays on your device.",
              "Appuyez sur Médecins près de moi pour classer les médecins du plus proche au plus loin ; vous pouvez aussi saisir une spécialité. Votre navigateur vous demande d'abord l'autorisation, et votre position reste sur votre appareil."),
            T("Open a doctor's profile to see their photo, specialty, clinics, consultation fee, reviews and free times.",
              "Ouvrez le profil d'un médecin pour voir sa photo, sa spécialité, ses cliniques, le prix de la consultation, les avis et les heures libres."),
            T("The establishments where each doctor works are shown in bold; those matching your search (a hospital's name, a town) are lit up.",
              "Les établissements où exerce chaque médecin sont en gras ; ceux qui correspondent à votre recherche (nom d'un hôpital, ville) sont mis en évidence."),
            T("You can look without an account; you need one to book.",
              "Vous pouvez consulter sans compte ; il en faut un pour réserver."),
        ]),
        new(MudBlazor.Icons.Material.Outlined.EventAvailable, T("Book an appointment", "Prendre rendez-vous"),
        [
            T("A doctor who works at several establishments has different hours at each. First choose the place that suits you best — each shows its next free time.",
              "Un médecin qui exerce dans plusieurs établissements y a des horaires différents. Choisissez d'abord le lieu qui vous convient — chacun indique son prochain créneau libre."),
            T("On the doctor's profile, choose a day, then click a free time.",
              "Sur le profil du médecin, choisissez un jour, puis cliquez sur une heure libre."),
            T("Times are shown in the doctor's local time. If you live in another time zone, your own time is shown next to each.",
              "Les heures sont celles du lieu où exerce le médecin. Si vous êtes dans un autre fuseau horaire, votre heure est indiquée à côté."),
            T("Choose who the appointment is for (you or a family member) and, if you like, the reason for the visit.",
              "Choisissez pour qui est le rendez-vous (vous ou un proche) et, si vous le souhaitez, le motif de la visite."),
            T("Then pay. The time is held for 24 hours (until the appointment starts if that's sooner); if it isn't paid by then, it's given back to other patients.",
              "Payez ensuite. L'heure vous est réservée 24 heures (jusqu'au début du rendez-vous s'il est plus proche) ; sans paiement d'ici là, elle est rendue aux autres patients."),
        ]),
        new(MudBlazor.Icons.Material.Outlined.Payments, T("Pay for an appointment", "Payer un rendez-vous"),
        [
            T("Mobile Money (Airtel Money, Orange Money, M-Pesa, Afrimoney): choose your operator and enter your number. A request appears on your phone: confirm it with your PIN. LandaDoc's fee (1%) and Makuta's fee (3%) are added to the price and shown before you pay, so your doctor receives the whole price.",
              "Mobile Money (Airtel Money, Orange Money, M-Pesa, Afrimoney) : choisissez votre opérateur et saisissez votre numéro. Une demande s'affiche sur votre téléphone : confirmez-la avec votre code PIN. Les frais LandaDoc (1 %) et Makuta (3 %) s'ajoutent au prix et sont indiqués avant de payer : votre médecin reçoit tout le prix."),
            T("Insurance: choose your insurer and enter your member number. The doctor checks your cover with the insurer and approves it within 24 hours (at the latest 2 hours before the appointment). If it's declined, you can pay another way.",
              "Assurance : choisissez votre assureur et saisissez votre numéro d'adhérent. Le médecin vérifie votre couverture auprès de l'assureur et l'approuve sous 24 heures (au plus tard 2 heures avant le rendez-vous). En cas de refus, vous pouvez payer autrement."),
            T("Card (Visa / Mastercard), wherever you live: enter your phone number (with its + code if it isn't Congolese), then after Pay now type your card on Makuta's secure page (same fees as Mobile Money). If the appointment is cancelled, the refund goes back to the card.",
              "Carte (Visa / Mastercard), où que vous viviez : saisissez votre numéro de téléphone (avec son indicatif + s'il n'est pas congolais), puis après « Payer maintenant » saisissez votre carte sur la page sécurisée de Makuta (mêmes frais que le Mobile Money). En cas d'annulation, le remboursement revient sur la carte."),
            T("Cash at the clinic: tick \"Pay a 40% deposit now and the rest in cash at the clinic\" and pay the deposit by Mobile Money or card (plus LandaDoc's 1% of the consultation and Makuta's fee). The deposit confirms your appointment; you give the doctor the other 60% in cash on the day. The deposit follows the cancellation rules: if you cancel less than 24 hours before, or don't come, it isn't refunded.",
              "Espèces au cabinet : cochez « Payer un acompte de 40 % maintenant et le reste en espèces au cabinet » et payez l'acompte par Mobile Money ou carte (plus les frais LandaDoc de 1 % de la consultation et ceux de Makuta). L'acompte confirme votre rendez-vous ; vous remettez les 60 % restants en espèces au médecin le jour même. L'acompte suit les règles d'annulation : si vous annulez moins de 24 heures avant, ou ne venez pas, il n'est pas remboursé."),
            T("Someone else can pay, in the DRC or abroad: on the appointment, Create a payment link and send it (Copy link or Send on WhatsApp). They open it and pay by card or Mobile Money without a LandaDoc account. The link works for 24 hours (never past the appointment) and your appointment is kept that long, and your page shows when it's paid. A refund goes back to whoever paid.",
              "Quelqu'un d'autre peut payer, en RDC ou à l'étranger : sur le rendez-vous, Créez un lien de paiement et envoyez-le (Copier le lien ou Envoyer sur WhatsApp). La personne l'ouvre et paie par carte ou Mobile Money sans compte LandaDoc. Le lien fonctionne 24 heures (jamais au-delà du rendez-vous) et votre rendez-vous est gardé jusque-là ; votre page indique quand c'est payé. Un remboursement revient à celui qui a payé."),
            T("Once paid, the appointment shows as Confirmed and you get a notification.",
              "Une fois payé, le rendez-vous passe à Confirmé et vous recevez une notification."),
            T("If a payment fails (wrong PIN, not enough money, card declined), your appointment is kept until the time to pay runs out: try again, with another number, operator or card if needed.",
              "Si un paiement échoue (mauvais code PIN, solde insuffisant, carte refusée), votre rendez-vous est gardé jusqu'à la fin du délai de paiement : réessayez, avec un autre numéro, opérateur ou carte si besoin."),
        ]),
        new(MudBlazor.Icons.Material.Outlined.CalendarMonth, T("Your appointments", "Vos rendez-vous"),
        [
            T("My Appointments lists all your appointments and those you booked for your family.",
              "Mes rendez-vous liste tous vos rendez-vous et ceux que vous avez pris pour vos proches."),
            T("The red number next to My Appointments counts appointments still pending; the amber one, your insurance claims still waiting for the doctor's answer.",
              "Le chiffre rouge à côté de Mes rendez-vous compte les rendez-vous en attente ; le chiffre orange, vos demandes de prise en charge qui attendent la réponse du médecin."),
            T("Pending: waiting for payment or for the insurer's answer. Confirmed: paid. Completed: the doctor saw you.",
              "En attente : paiement ou réponse de l'assureur attendu. Confirmé : payé. Terminé : le médecin vous a reçu."),
            T("Open an appointment to see where it is (the establishment you chose), its reference number, finish a payment, or move it to another free time at the same place (Reschedule).",
              "Ouvrez un rendez-vous pour voir son numéro de référence, terminer un paiement ou le déplacer à une autre heure libre (Reprogrammer)."),
            T("You get reminders the day before and shortly before each appointment.",
              "Vous recevez des rappels la veille et peu avant chaque rendez-vous."),
        ]),
        new(MudBlazor.Icons.Material.Outlined.EventBusy, T("Cancel an appointment", "Annuler un rendez-vous"),
        [
            T("Open the appointment and choose Cancel this appointment. Before you confirm, it tells you how much you'll get back; you can add a reason for the doctor.",
              "Ouvrez le rendez-vous et choisissez Annuler ce rendez-vous. Avant de confirmer, il vous indique combien vous sera remboursé ; vous pouvez ajouter un motif pour le médecin."),
            T("Refunds cover the consultation fee only: in full 48 hours or more before the appointment, half between 48 and 24 hours, nothing under 24 hours. You can cancel until the appointment starts.",
              "Le remboursement porte sur le prix de la consultation seulement : intégral 48 h ou plus avant le rendez-vous, la moitié entre 48 h et 24 h, rien à moins de 24 h. Vous pouvez annuler jusqu'au début du rendez-vous."),
            T("If the doctor cancels, you always get the full consultation fee back. A refund covers the consultation fee only: the LandaDoc (1%) and Makuta payment fees aren't refunded. Card payments go back to your card (a few days, depending on your bank); Mobile Money goes back to the number that paid.",
              "Si le médecin annule, vous récupérez toujours la totalité du prix de la consultation. Un remboursement porte sur le prix de la consultation seulement : les frais de paiement LandaDoc (1 %) et Makuta ne sont pas remboursés. Un paiement par carte revient sur votre carte (quelques jours selon votre banque) ; le Mobile Money revient sur le numéro qui a payé."),
            T("Paid through your insurer: the insurer is simply not billed. Not paid yet: nothing to refund.",
              "Payé par votre assureur : l'assureur n'est tout simplement pas facturé. Pas encore payé : rien à rembourser."),
        ]),
        new(MudBlazor.Icons.Material.Outlined.Groups, T("Your family", "Votre famille"),
        [
            T("Invite a relative who has a LandaDoc account with their email (parent / child or brother / sister). They accept the invitation from their own Family page.",
              "Invitez un proche qui a un compte LandaDoc avec son e-mail (parent / enfant ou frère / sœur). Il accepte l'invitation depuis sa propre page Famille."),
            T("Add a dependent (for example a young child without an account) with their name and date of birth.",
              "Ajoutez une personne à charge (par exemple un jeune enfant sans compte) avec son nom et sa date de naissance."),
            T("When booking, choose them under \"Booking for\". Their appointments appear in your list with their name.",
              "Lors de la réservation, choisissez-les dans « Rendez-vous pour ». Leurs rendez-vous apparaissent dans votre liste avec leur nom."),
        ]),
        new(MudBlazor.Icons.Material.Outlined.Description, T("Medical documents", "Documents médicaux"),
        [
            T("On Documents, upload your test results, prescriptions or reports (up to 25 MB each) and choose their category.",
              "Dans Documents, ajoutez vos résultats d'analyses, ordonnances ou comptes rendus (25 Mo maximum chacun) et choisissez leur catégorie."),
            T("Your doctors can read them, and the documents they add after a visit appear here too.",
              "Vos médecins peuvent les consulter, et les documents qu'ils ajoutent après une visite apparaissent aussi ici."),
        ]),
        new(MudBlazor.Icons.Material.Outlined.StarOutline, T("Review a doctor", "Donner votre avis"),
        [
            T("Once the doctor has marked the appointment as completed, open it and leave a rating and a comment.",
              "Quand le médecin a marqué le rendez-vous comme terminé, ouvrez-le et laissez une note et un commentaire."),
            T("Only the patient, or the family member who booked, can review an appointment.",
              "Seul le patient, ou le proche qui a pris le rendez-vous, peut donner son avis."),
        ]),
        new(MudBlazor.Icons.Material.Outlined.Notifications, T("Notifications", "Notifications"),
        [
            T("The bell at the top shows a dot when something new happens: a confirmed payment, a reply from the insurer, a reminder.",
              "La cloche en haut affiche un point quand il y a du nouveau : un paiement confirmé, une réponse de l'assureur, un rappel."),
            T("Open Notifications to read them all.", "Ouvrez Notifications pour tout lire."),
        ]),
        new(MudBlazor.Icons.Material.Outlined.Assessment, T("Your reports", "Vos rapports"),
        [
            T("Reports shows, day by day, week by week or month by month, what you paid and got back, your appointments, your insurance claims and the figures for each family member you booked for.",
              "Rapports affiche, par jour, par semaine ou par mois, ce que vous avez payé et récupéré, vos rendez-vous, vos demandes d'assurance et les chiffres de chaque membre de la famille pour qui vous avez réservé."),
            T("Choose Daily, Weekly or Monthly, then change the From and To dates if you need another span.",
              "Choisissez Journalier, Hebdomadaire ou Mensuel, puis changez les dates Du et Au si vous voulez une autre période."),
            T("Print it, or download it as a PDF or a CSV file (for Excel), for example to claim back from an employer or an insurer.",
              "Imprimez-le, ou téléchargez-le en PDF ou en fichier CSV (pour Excel), par exemple pour vous faire rembourser par un employeur ou une assurance."),
        ]),
        SecurityWithForgottenPassword,
    ];

    public static readonly IReadOnlyList<HelpTopic> Doctor =
    [
        new(MudBlazor.Icons.Material.Outlined.HowToReg, T("Register and get approved", "S'inscrire et être approuvé"),
        [
            T("Click Register and give your details, a photo of yourself, your licence number (5 digits), specialty, clinics and your ID documents. The Register button turns on once your ID card or passport and your membership card are attached.",
              "Cliquez sur S'inscrire et donnez vos informations, une photo de vous, votre numéro d'ordre (5 chiffres), votre spécialité, vos cliniques et vos pièces d'identité. Le bouton S'inscrire s'active dès que votre carte d'identité ou passeport et votre carte de l'Ordre sont joints."),
            T("Then we email you a 6-digit code: enter it to create your account. It's valid for 15 minutes; if it doesn't arrive, look in your spam folder or send a new one.",
              "Nous vous envoyons ensuite un code à 6 chiffres par e-mail : saisissez-le pour créer votre compte. Il est valable 15 minutes ; s'il n'arrive pas, regardez dans vos courriers indésirables ou demandez-en un nouveau."),
            T("The LandaDoc team checks your documents and approves your profile. Until then, only your Profile is open; you can complete it while you wait.",
              "L'équipe LandaDoc vérifie vos documents et approuve votre profil. En attendant, seul votre Profil est accessible ; vous pouvez le compléter."),
            T("Once approved, patients find you in the search and can book you.",
              "Une fois approuvé, les patients vous trouvent dans la recherche et peuvent réserver."),
        ]),
        new(MudBlazor.Icons.Material.Outlined.Badge, T("Your profile", "Votre profil"),
        [
            T("On Profile, keep your photo, presentation, specialty, consultation fee and clinics up to date. Changes show to patients straight away.",
              "Dans Profil, tenez à jour votre photo, votre présentation, votre spécialité, le prix de la consultation et vos cliniques. Les patients voient les changements immédiatement."),
            T("Services & rates lists the acts you offer with their prices; My workplace shows your establishment's details and logo.",
              "Services & actes liste les actes proposés avec leurs prix ; Mon établissement présente les coordonnées et le logo de votre établissement."),
            T("On My workplace, set your establishment's position on the map (press the button while you're there, or paste its coordinates from Google Maps). Patients looking for doctors near them then see how far you are and can get directions.",
              "Dans Mon établissement, indiquez la position de votre établissement sur la carte (appuyez sur le bouton lorsque vous y êtes, ou collez ses coordonnées depuis Google Maps). Les patients qui cherchent un médecin près de chez eux voient alors la distance et peuvent obtenir l'itinéraire."),
        ]),
        new(MudBlazor.Icons.Material.Outlined.Schedule, T("Set your weekly schedule", "Définir votre horaire hebdomadaire"),
        [
            T("On Schedule, tick the days you work, set the opening and closing hours and the length of a consultation, then Save.",
              "Dans Horaire, cochez les jours où vous travaillez, indiquez les heures d'ouverture et de fermeture et la durée d'une consultation, puis Enregistrez."),
            T("Working at several establishments? Each has its own tab and its own hours (e.g. mornings at one, afternoons at another). Hours at two places can't overlap on the same day, and a booking at one place takes that time everywhere.",
              "Vous exercez dans plusieurs établissements ? Chacun a son onglet et ses horaires (par ex. le matin dans l'un, l'après-midi dans l'autre). Les horaires de deux lieux ne peuvent pas se chevaucher le même jour, et une réservation dans un lieu prend ce créneau partout."),
            T("Appointments can be filtered by establishment; each appointment shows where it is.",
              "Les rendez-vous peuvent être filtrés par établissement ; chaque rendez-vous indique où il a lieu."),
            T("Patients can book every free slot of that template. Times follow the time zone of the device you save from — save once from where you work.",
              "Les patients peuvent réserver chaque créneau libre de ce modèle. Les heures suivent le fuseau horaire de l'appareil depuis lequel vous enregistrez — enregistrez une fois depuis votre lieu de travail."),
            T("To take a single slot or a whole day off, use the LandaDoc Médecin app (Agenda): tap a free slot to block it, a blocked one to open it again.",
              "Pour fermer un seul créneau ou une journée entière, utilisez l'application LandaDoc Médecin (Agenda) : touchez un créneau libre pour le bloquer, un créneau bloqué pour le rouvrir."),
        ]),
        new(MudBlazor.Icons.Material.Outlined.CalendarMonth, T("Your appointments", "Vos rendez-vous"),
        [
            T("Appointments shows your agenda by month; the number in the menu counts bookings still waiting for payment or an insurer.",
              "Rendez-vous affiche votre agenda par mois ; le nombre dans le menu compte les réservations en attente de paiement ou d'assureur."),
            T("Open an appointment to see the patient and the reason, add documents (prescription, results) to their file, and Mark as completed after the consultation.",
              "Ouvrez un rendez-vous pour voir le patient et le motif, ajouter des documents (ordonnance, résultats) à son dossier, et Marquer comme terminé après la consultation."),
            T("Patients is the list of everyone you've seen, with their contact details, appointments and documents.",
              "Patients est la liste de tous ceux que vous avez reçus, avec leurs coordonnées, rendez-vous et documents."),
        ]),
        new(MudBlazor.Icons.Material.Outlined.EventBusy, T("Cancellations", "Annulations"),
        [
            T("To cancel, open the appointment and choose Cancel this appointment; add a reason for the patient. The patient is always refunded in full and the slot opens again.",
              "Pour annuler, ouvrez le rendez-vous et choisissez Annuler ce rendez-vous ; ajoutez un motif pour le patient. Le patient est toujours remboursé intégralement et le créneau se libère."),
            T("When a patient cancels you're told, and the slot opens again. They get the whole consultation fee back 48 hours or more before, half between 48 and 24 hours, nothing under 24 hours — you keep your share of what isn't refunded.",
              "Quand un patient annule, vous êtes prévenu et le créneau se libère. Il récupère tout le prix de la consultation 48 h ou plus avant, de moitié entre 48 h et 24 h, et pas du tout à moins de 24 h — vous gardez votre part de ce qui n'est pas remboursé."),
            T("Cash at the clinic: a patient may pay a 40% deposit online and the rest in cash to you. The appointment shows \"Cash to collect\" with the amount. The deposit counts in your earnings like any payment; if the patient cancels less than 24 hours before or doesn't come, you keep it.",
              "Espèces au cabinet : un patient peut payer un acompte de 40 % en ligne et le reste en espèces chez vous. Le rendez-vous affiche « Espèces à encaisser » avec le montant. L'acompte compte dans vos revenus comme tout paiement ; si le patient annule moins de 24 heures avant ou ne vient pas, vous le gardez."),
            T("An insurance claim on a cancelled appointment is cancelled: the insurer isn't billed.",
              "La prise en charge d'un rendez-vous annulé est annulée : l'assureur n'est pas facturé."),
        ]),
        new(MudBlazor.Icons.Material.Outlined.HealthAndSafety, T("Insurance claims", "Prises en charge par l'assurance"),
        [
            T("When a patient pays through their insurer, the claim appears under Payments (and in the app's Claims tab).",
              "Quand un patient paie par son assureur, la demande apparaît dans Paiements (et dans l'onglet Prises en charge de l'application)."),
            T("Next to Payments, the red number counts claims you still have to review; the amber one, approved claims the insurer hasn't paid yet.",
              "À côté de Paiements, le chiffre rouge compte les demandes que vous devez encore vérifier ; le chiffre orange, les demandes acceptées que l'assureur n'a pas encore payées."),
            T("Check the cover with the insurer, then Approve and enter the reference they gave you (authorisation number or agent's name) — or Decline.",
              "Vérifiez la couverture auprès de l'assureur, puis Approuvez en saisissant la référence donnée (n° d'autorisation ou nom de l'agent) — ou Refusez."),
            T("You have 24 hours to answer, at the latest 2 hours before the appointment; a claim left unanswered expires.",
              "Vous avez 24 heures pour répondre, au plus tard 2 heures avant le rendez-vous ; une demande sans réponse expire."),
            T("When the insurer pays you, mark the claim Paid by insurer (or Rejected). Under Insurers I accept, choose which insurers patients may use with you.",
              "Quand l'assureur vous paie, marquez la demande Payée par l'assureur (ou Rejetée). Dans Assureurs que j'accepte, choisissez les assureurs que vos patients peuvent utiliser."),
        ]),
        new(MudBlazor.Icons.Material.Outlined.AttachMoney, T("Payments and payouts", "Paiements et versements"),
        [
            T("Payments shows what you've earned and every transaction; search the history and export it as CSV or PDF.",
              "Paiements affiche vos gains et chaque transaction ; recherchez dans l'historique et exportez-le en CSV ou PDF."),
            T("Add your payout account (Mobile Money number or bank account). LandaDoc checks it, sends you your earnings and records each payout here.",
              "Ajoutez votre compte de versement (numéro Mobile Money ou compte bancaire). LandaDoc le vérifie, vous verse vos gains et enregistre chaque versement ici."),
            T("The Earnings report on Payments shows what came in each day, week or month: payments, refunds, LandaDoc's fees, your net share, and how it was paid (Mobile Money, card, insurance). Pick Daily, Weekly or Monthly and the dates; Export downloads it as CSV, and it's in the PDF too.",
              "Le Rapport des revenus dans Paiements montre ce qui est entré chaque jour, semaine ou mois : paiements, remboursements, frais LandaDoc, votre part nette, et le moyen de paiement (Mobile Money, carte, assurance). Choisissez Journalier, Hebdomadaire ou Mensuel et les dates ; Exporter le télécharge en CSV, et il figure aussi dans le PDF."),
        ]),
        new(MudBlazor.Icons.Material.Outlined.SupervisorAccount, T("Assistants", "Assistants"),
        [
            T("On My assistants, add the person who works for you (secretary, receptionist) with their name, email and a first password you give them.",
              "Dans Mes assistants, ajoutez la personne qui travaille pour vous (secrétaire, réceptionniste) avec son nom, son e-mail et un premier mot de passe que vous lui donnez."),
            T("They sign in on this site and see only your appointments, schedule and payments. They can change your weekly schedule, but not complete appointments, see patient files, answer insurance claims or change your payout account.",
              "Il se connecte sur ce site et ne voit que vos rendez-vous, votre horaire et vos paiements. Il peut modifier votre horaire hebdomadaire, mais pas terminer un rendez-vous, voir les dossiers patients, répondre aux prises en charge ni changer votre compte de versement."),
            T("With several establishments, tick where each assistant works: they then see and change only those places' hours and appointments. Nothing ticked: all of them. Change it at any time with Change.",
              "Avec plusieurs établissements, cochez où travaille chaque assistant : il ne voit et ne modifie alors que les horaires et rendez-vous de ces lieux. Rien de coché : tous. Modifiez-le à tout moment avec Modifier."),
            T("Remove an assistant at any time: their account is deleted.",
              "Retirez un assistant à tout moment : son compte est supprimé."),
        ]),
        new(MudBlazor.Icons.Material.Outlined.StarOutline, T("Reviews and notifications", "Avis et notifications"),
        [
            T("Reviews shows your patients' ratings and comments and your average rating.",
              "Avis affiche les notes et commentaires de vos patients et votre note moyenne."),
            T("The bell tells you about new bookings, payments and claims to review.",
              "La cloche vous signale les nouvelles réservations, les paiements et les demandes de prise en charge à vérifier."),
        ]),
        SecurityWithForgottenPassword,
    ];

    public static readonly IReadOnlyList<HelpTopic> Assistant =
    [
        new(MudBlazor.Icons.Material.Outlined.SupervisorAccount, T("Your role", "Votre rôle"),
        [
            T("You work for one doctor, who created your account. You see their appointments, their schedule and their payments — nothing else.",
              "Vous travaillez pour un médecin, qui a créé votre compte. Vous voyez ses rendez-vous, son horaire et ses paiements — rien d'autre."),
            T("Completing or cancelling a consultation, patient files and documents, insurance claims and the payout account stay with the doctor.",
              "Terminer ou annuler une consultation, les dossiers et documents des patients, les prises en charge et le compte de versement restent au médecin."),
        ]),
        new(MudBlazor.Icons.Material.Outlined.CalendarMonth, T("The doctor's appointments", "Les rendez-vous du médecin"),
        [
            T("Appointments shows the doctor's agenda by month. Open an appointment to see the patient, the reason and its status.",
              "Rendez-vous affiche l'agenda du médecin par mois. Ouvrez un rendez-vous pour voir le patient, le motif et son statut."),
        ]),
        new(MudBlazor.Icons.Material.Outlined.Schedule, T("The weekly schedule", "L'horaire hebdomadaire"),
        [
            T("On Schedule, tick the working days, set the hours and the length of a consultation, then Save. Patients can book every free slot.",
              "Dans Horaire, cochez les jours travaillés, indiquez les heures et la durée d'une consultation, puis Enregistrez. Les patients peuvent réserver chaque créneau libre."),
            T("The doctor's time zone stays as it is, wherever you save from.",
              "Le fuseau horaire du médecin reste le même, quel que soit l'endroit d'où vous enregistrez."),
            T("If the doctor gave you some establishments only, you see and change just their hours and appointments.",
              "Si le médecin ne vous a confié que certains établissements, vous ne voyez et ne modifiez que leurs horaires et rendez-vous."),
        ]),
        new(MudBlazor.Icons.Material.Outlined.AttachMoney, T("Payments", "Paiements"),
        [
            T("Payments shows the doctor's earnings, transactions, insurance claims and payouts. You can search and export the history (CSV, PDF), but not change anything.",
              "Paiements affiche les gains du médecin, les transactions, les prises en charge et les versements. Vous pouvez chercher et exporter l'historique (CSV, PDF), sans rien modifier."),
            T("The Earnings report there gives the figures by day, week or month.",
              "Le Rapport des revenus y donne les chiffres par jour, par semaine ou par mois."),
        ]),
        new(MudBlazor.Icons.Material.Outlined.Lock, T("Your account and security", "Votre compte et la sécurité"),
        [
            T("The doctor gave you a first password: change it on My account.",
              "Le médecin vous a donné un premier mot de passe : changez-le dans Mon compte."),
            T("You're logged out when you close the browser tab, and after 5 minutes without activity (you're asked first, and have 60 seconds to continue).",
              "Vous êtes déconnecté quand vous fermez l'onglet du navigateur, et après 5 minutes sans activité (on vous le demande d'abord, et vous avez 60 secondes pour continuer)."),
        ]),
    ];

    public static readonly IReadOnlyList<HelpTopic> Admin =
    [
        new(MudBlazor.Icons.Material.Outlined.Dashboard, T("Overview", "Aperçu"),
        [
            T("Overview shows the number of patients and doctors and the activity by doctor.",
              "Aperçu affiche le nombre de patients et de médecins et l'activité par médecin."),
        ]),
        new(MudBlazor.Icons.Material.Outlined.MedicalServices, T("Approve doctors", "Approuver les médecins"),
        [
            T("Doctors lists every doctor; filter by status to find those waiting for approval.",
              "Médecins liste tous les médecins ; filtrez par statut pour trouver ceux en attente d'approbation."),
            T("The bell at the top shows how many doctors are waiting; click it to see who and open one. When a doctor registers while you're signed in, the bell rings and a message appears.",
              "La cloche en haut indique combien de médecins attendent ; cliquez dessus pour voir lesquels et en ouvrir un. Quand un médecin s'inscrit pendant que vous êtes connecté, la cloche sonne et un message s'affiche."),
            T("Open a doctor to check their licence number, details and verification documents (ID, licence), then Approve — or Suspend a doctor who shouldn't be bookable.",
              "Ouvrez un médecin pour vérifier son numéro d'ordre, ses informations et ses pièces justificatives (identité, licence), puis Approuvez — ou Suspendez un médecin qui ne doit pas être réservable."),
            T("You can correct a doctor's name and phone; their email is their login and can't be changed.",
              "Vous pouvez corriger le nom et le téléphone d'un médecin ; son e-mail est son identifiant et ne peut pas être modifié."),
        ]),
        new(MudBlazor.Icons.Material.Outlined.LocalHospital, T("Clinics", "Cliniques"),
        [
            T("Add the clinics, hospitals and labs doctors can choose as their workplace.",
              "Ajoutez les cliniques, hôpitaux et laboratoires que les médecins peuvent choisir comme lieu de travail."),
            T("Deleting a clinic where doctors work switches it off instead; an unused one is deleted.",
              "Supprimer une clinique où travaillent des médecins la désactive ; une clinique inutilisée est supprimée."),
        ]),
        new(MudBlazor.Icons.Material.Outlined.HealthAndSafety, T("Insurers", "Assureurs"),
        [
            T("Add the insurers and medical aids patients can choose at checkout; switch one off to stop offering it.",
              "Ajoutez les assureurs et mutuelles que les patients peuvent choisir au paiement ; désactivez-en un pour ne plus le proposer."),
            T("Deleting an insurer that already has claims switches it off instead.",
              "Supprimer un assureur qui a déjà des demandes le désactive."),
        ]),
        new(MudBlazor.Icons.Material.Outlined.Payments, T("Doctor payouts", "Versements aux médecins"),
        [
            T("Payouts shows what LandaDoc owes each doctor and what has been paid out.",
              "Versements affiche ce que LandaDoc doit à chaque médecin et ce qui a déjà été versé."),
            T("Check each new payout account (Mark as checked) before sending money to it.",
              "Vérifiez chaque nouveau compte de versement (Marquer comme vérifié) avant d'y envoyer de l'argent."),
            T("Send the money outside the app (Mobile Money or bank transfer), then Record a payout with its transaction reference; the doctor sees it on their Payments page.",
              "Envoyez l'argent en dehors de l'application (Mobile Money ou virement), puis Enregistrez le versement avec sa référence de transaction ; le médecin le voit sur sa page Paiements."),
        ]),
        new(MudBlazor.Icons.Material.Outlined.CurrencyExchange, T("Patient refunds", "Remboursements des patients"),
        [
            T("When an appointment is cancelled, the patient's refund goes out on its own: back to the card through Stripe, or back to the paying number through Makuta.",
              "Quand un rendez-vous est annulé, le remboursement du patient part tout seul : sur sa carte via Stripe, ou sur le numéro qui a payé via Makuta."),
            T("Refunds lists them all. Those that couldn't go automatically (Makuta refused or didn't answer, the number isn't known, Stripe refused) show To send by hand with the reason.",
              "Remboursements les liste tous. Ceux qui n'ont pas pu partir automatiquement (Makuta a refusé ou n'a pas répondu, numéro inconnu, Stripe a refusé) apparaissent À envoyer avec la raison."),
            T("Try again automatically (for example after topping up LandaDoc's Makuta balance), or send the money through Makuta or the Stripe dashboard and Mark as sent with the reference. If Makuta didn't answer, check the transaction with Makuta first so the patient isn't paid twice.",
              "Réessayez automatiquement (par exemple après avoir approvisionné le solde Makuta de LandaDoc), ou envoyez l'argent via Makuta ou le tableau de bord Stripe et Marquez comme envoyé avec la référence. Si Makuta n'a pas répondu, vérifiez d'abord la transaction auprès de Makuta pour ne pas payer le patient deux fois."),
        ]),
        new(MudBlazor.Icons.Material.Outlined.Assessment, T("Reports", "Rapports"),
        [
            T("Reports has four tabs: Revenue & payments (taken, refunded, LandaDoc's fees, by operator and by doctor), Appointments (by doctor, specialty and city), Payouts & refunds, and Sign-ups.",
              "Rapports a quatre onglets : Revenus et paiements (encaissé, remboursé, frais LandaDoc, par opérateur et par médecin), Rendez-vous (par médecin, spécialité et ville), Versements et remboursements, et Inscriptions."),
            T("Choose Daily, Weekly or Monthly and the dates. Print, PDF and Export (CSV) cover the open tab.",
              "Choisissez Journalier, Hebdomadaire ou Mensuel et les dates. Imprimer, PDF et Exporter (CSV) portent sur l'onglet ouvert."),
        ]),
        Security,
    ];
}
