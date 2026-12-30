import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import 'api.dart';
import 'clock.dart';
import 'config.dart';
import 'l10n.dart';
import 'models.dart';
import 'theme.dart';

// The website's logo (cross + "LandaDoc — doctor on time!"), at the top of login and register
class BrandHeader extends StatelessWidget {
  final double width;
  const BrandHeader({this.width = 240, super.key});

  @override
  Widget build(BuildContext context) => Center(
        child: Image.asset(
          'assets/landadoc-logo.png',
          package: 'landadoc_common',
          width: width,
          filterQuality: FilterQuality.high,
          semanticLabel: 'LandaDoc',
        ),
      );
}

class ErrorBanner extends StatelessWidget {
  final String message;
  const ErrorBanner(this.message, {super.key});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: const Color(0xFFFEF2F2), borderRadius: BorderRadius.circular(14)),
        child: Row(children: [
          const Icon(Icons.error_outline, color: Color(0xFFDC2626), size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text(message, style: const TextStyle(color: Color(0xFF991B1B)))),
        ]),
      );
}

class InfoBanner extends StatelessWidget {
  final String message;
  final IconData icon;
  const InfoBanner(this.message, {this.icon = Icons.info_outline, super.key});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: const Color(0xFFEEF4FF), borderRadius: BorderRadius.circular(14)),
        child: Row(children: [
          Icon(icon, color: Theme.of(context).colorScheme.primary, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text(message)),
        ]),
      );
}

// A note about what's done on the website, with the website's address to tap (opens the browser)
class WebsiteNotice extends StatelessWidget {
  final String message;
  final String url;
  const WebsiteNotice(this.message, this.url, {super.key});

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: brandSoft, borderRadius: BorderRadius.circular(14)),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(Icons.info_outline, color: primary, size: 20),
        const SizedBox(width: 8),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(message),
            const SizedBox(height: 6),
            InkWell(
              onTap: () => launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Flexible(
                  child: Text(Uri.parse(url).host,
                      style: TextStyle(color: primary, fontWeight: FontWeight.w600, decoration: TextDecoration.underline, decorationColor: primary)),
                ),
                const SizedBox(width: 4),
                Icon(Icons.open_in_new, size: 16, color: primary),
              ]),
            ),
          ]),
        ),
      ]),
    );
  }
}

// Opens a WhatsApp chat with the support team, a greeting already typed in the app's language
Future<void> contactSupport(BuildContext context) async {
  final l = context.read<L10n>();
  final messenger = ScaffoldMessenger.of(context);
  final url = Uri.parse('https://wa.me/${ApiConfig.supportWhatsApp}?text=${Uri.encodeComponent(l.t('supportWhatsAppMessage'))}');
  final opened = await launchUrl(url, mode: LaunchMode.externalApplication).catchError((_) => false);
  if (!opened) messenger.showSnackBar(SnackBar(content: Text(l.t('whatsAppUnavailable'))));
}

// The round green "Contact support" button, next to Help at the top of the home tabs
class SupportButton extends StatelessWidget {
  const SupportButton({super.key});

  @override
  Widget build(BuildContext context) => CircleIconButton(
        Icons.support_agent,
        tooltip: context.watch<L10n>().t('contactSupport'),
        onPressed: () => contactSupport(context),
        background: const Color(0xFF25D366),
        foreground: Colors.white,
      );
}

class ButtonSpinner extends StatelessWidget {
  const ButtonSpinner({super.key});

  @override
  Widget build(BuildContext context) => const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white));
}

// The doctor's photo, downloaded once and kept on the phone; their initials until then or without one
class DoctorAvatar extends StatelessWidget {
  final Doctor doctor;
  final double size;
  final double? radius;   // null: a circle
  const DoctorAvatar(this.doctor, {this.size = 48, this.radius, super.key});

  @override
  Widget build(BuildContext context) =>
      PersonAvatar(initials: doctor.initials, photoUrl: doctor.hasPhoto ? Api.photoUrl(doctor.id) : null, size: size, radius: radius);
}

// A photo (cached) or initials, round by default
class PersonAvatar extends StatelessWidget {
  final String initials;
  final String? photoUrl;
  final double size;
  final double? radius;
  const PersonAvatar({required this.initials, this.photoUrl, this.size = 48, this.radius, super.key});

  static String initialsOf(String? name) {
    final words = (name ?? '').split(' ').where((w) => w.isNotEmpty && !w.toLowerCase().startsWith('dr')).toList();
    return words.take(2).map((w) => w[0].toUpperCase()).join();
  }

  @override
  Widget build(BuildContext context) {
    final shape = BorderRadius.circular(radius ?? size / 2);
    final fallback = Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: brandSoft, borderRadius: shape),
      child: Text(initials, style: TextStyle(color: brandBlue, fontWeight: FontWeight.w700, fontSize: size / 3)),
    );
    if (photoUrl == null) return fallback;
    return ClipRRect(
      borderRadius: shape,
      child: CachedNetworkImage(
        imageUrl: photoUrl!,
        width: size,
        height: size,
        fit: BoxFit.cover,
        memCacheWidth: (size * 3).round(),   // decode small: saves memory on low-end phones
        placeholder: (_, _) => fallback,
        errorWidget: (_, _, _) => fallback,
      ),
    );
  }
}

// The signed-in user at the top of the Account tab: initials, name and a line or two under it
class ProfileCard extends StatelessWidget {
  final String title;
  final List<String> lines;
  const ProfileCard({required this.title, this.lines = const [], super.key});

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(children: [
            PersonAvatar(initials: PersonAvatar.initialsOf(title), size: 56),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: const TextStyle(color: brandText, fontSize: 18, fontWeight: FontWeight.w700)),
                for (final line in lines) Text(line, style: const TextStyle(color: brandMuted, fontSize: 13)),
              ]),
            ),
          ]),
        ),
      );
}

// "Good morning!" over the user's name, with a round button on the right (top of the home tabs)
class GreetingHeader extends StatelessWidget {
  final String name;
  final Widget? trailing;
  const GreetingHeader(this.name, {this.trailing, super.key});

  @override
  Widget build(BuildContext context) {
    final l = context.watch<L10n>();
    final hour = DateTime.now().hour;
    final greeting = l.t(hour < 12 ? 'goodMorning' : hour < 18 ? 'goodAfternoon' : 'goodEvening');
    return Row(children: [
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(greeting, style: const TextStyle(color: brandMuted, fontSize: 14)),
          const SizedBox(height: 2),
          Text(name.isEmpty ? l.t('appName') : l.f('helloName', [name]),
              style: const TextStyle(color: brandText, fontSize: 22, fontWeight: FontWeight.w700), maxLines: 1, overflow: TextOverflow.ellipsis),
        ]),
      ),
      ?trailing,
    ]);
  }
}

class CircleIconButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final Color background, foreground;
  final double size;
  const CircleIconButton(this.icon,
      {required this.tooltip, this.onPressed, this.background = Colors.white, this.foreground = brandText, this.size = 46, super.key});

  @override
  Widget build(BuildContext context) => Tooltip(
        message: tooltip,
        child: Material(
          color: background,
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onPressed,
            child: SizedBox(width: size, height: size, child: Icon(icon, color: foreground, size: size * 0.48)),
          ),
        ),
      );
}

// A section title with an optional "See all" on the right
class SectionHeader extends StatelessWidget {
  final String title;
  final String? action;
  final VoidCallback? onAction;
  const SectionHeader(this.title, {this.action, this.onAction, super.key});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 20, bottom: 10),
        child: Row(children: [
          Expanded(child: Text(title, style: const TextStyle(color: brandText, fontSize: 18, fontWeight: FontWeight.w600))),
          if (action != null)
            InkWell(
              onTap: onAction,
              borderRadius: BorderRadius.circular(8),
              child: Padding(padding: const EdgeInsets.all(4), child: Text(action!, style: const TextStyle(color: brandMuted, fontSize: 14))),
            ),
        ]),
      );
}

// The big blue card for the next appointment: who, date and time, and two pill buttons
class NextAppointmentCard extends StatelessWidget {
  final Widget avatar;
  final String title;
  final String? subtitle;
  final DateTime start;
  final String? note;            // e.g. the status, under the header
  final String primaryLabel;     // white button
  final VoidCallback onPrimary;
  final String? secondaryLabel;  // translucent button
  final VoidCallback? onSecondary;
  const NextAppointmentCard({
    required this.avatar,
    required this.title,
    this.subtitle,
    required this.start,
    this.note,
    required this.primaryLabel,
    required this.onPrimary,
    this.secondaryLabel,
    this.onSecondary,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final l = context.watch<L10n>();
    final day = DateUtils.isSameDay(start, DateTime.now()) ? l.t('today') : DateFormat('d MMM, EEEE', l.language).format(start);
    return Material(
      color: brandCard,
      borderRadius: BorderRadius.circular(28),
      child: InkWell(
        borderRadius: BorderRadius.circular(28),
        onTap: onPrimary,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              Container(
                padding: const EdgeInsets.all(2),
                decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                child: avatar,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(title, style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w600), maxLines: 1, overflow: TextOverflow.ellipsis),
                  if (subtitle != null)
                    Text(subtitle!, style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: 14), maxLines: 1, overflow: TextOverflow.ellipsis),
                ]),
              ),
              CircleIconButton(Icons.arrow_outward_rounded, tooltip: primaryLabel, onPressed: onPrimary, foreground: brandCard, size: 44),
            ]),
            Padding(padding: const EdgeInsets.symmetric(vertical: 14), child: Divider(height: 1, color: Colors.white.withValues(alpha: 0.3))),
            Row(children: [
              Expanded(child: _Fact(Icons.calendar_today_outlined, l.t('date'), day)),
              const SizedBox(width: 8),
              Expanded(child: _Fact(Icons.alarm, l.t('time'), hhmm(start))),
            ]),
            if (note != null) ...[
              const SizedBox(height: 10),
              Text(note!, style: TextStyle(color: Colors.white.withValues(alpha: 0.9), fontSize: 13)),
            ],
            const SizedBox(height: 16),
            Row(children: [
              Expanded(
                child: FilledButton(
                  onPressed: onPrimary,
                  style: FilledButton.styleFrom(backgroundColor: Colors.white, foregroundColor: brandBlue, minimumSize: const Size(0, 46)),
                  child: Text(primaryLabel, maxLines: 1, overflow: TextOverflow.ellipsis),
                ),
              ),
              if (secondaryLabel != null) ...[
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton(
                    onPressed: onSecondary,
                    style: FilledButton.styleFrom(backgroundColor: Colors.white.withValues(alpha: 0.22), foregroundColor: Colors.white, minimumSize: const Size(0, 46)),
                    child: Text(secondaryLabel!, maxLines: 1, overflow: TextOverflow.ellipsis),
                  ),
                ),
              ],
            ]),
          ]),
        ),
      ),
    );
  }
}

class _Fact extends StatelessWidget {
  final IconData icon;
  final String label, value;
  const _Fact(this.icon, this.label, this.value);

  @override
  Widget build(BuildContext context) => Row(children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.18), shape: BoxShape.circle),
          child: Icon(icon, color: Colors.white, size: 18),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label, style: TextStyle(color: Colors.white.withValues(alpha: 0.75), fontSize: 12)),
            Text(value, style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w500), maxLines: 1, overflow: TextOverflow.ellipsis),
          ]),
        ),
      ]);
}

// A choice pill (specialty filter, time slot): white with dark text, blue with white text when
// picked. Colours are set here rather than through the chip theme so the text always shows.
class PillChoice extends StatelessWidget {
  final String label;
  final String? caption;   // a smaller second line, e.g. "10:30 chez vous"
  final bool selected;
  final VoidCallback onTap;
  const PillChoice(this.label, {this.caption, required this.selected, required this.onTap, super.key});

  @override
  Widget build(BuildContext context) {
    final fg = selected ? Colors.white : brandText;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? brandBlue : Colors.white,
        shape: StadiumBorder(side: BorderSide(color: selected ? brandBlue : const Color(0xFFDDE3EC))),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 18, vertical: caption == null ? 10 : 7),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text(label, style: TextStyle(color: fg, fontSize: 14, fontWeight: FontWeight.w600)),
              if (caption != null) Text(caption!, style: TextStyle(color: selected ? Colors.white70 : brandMuted, fontSize: 11)),
            ]),
          ),
        ),
      ),
    );
  }
}

// A white tile with a figure over its label ("4.8" / "Rating")
class StatTile extends StatelessWidget {
  final String value, label;
  const StatTile(this.value, this.label, {super.key});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: const [BoxShadow(color: Color(0x0F1E293B), blurRadius: 16, offset: Offset(0, 6))],
        ),
        child: Column(children: [
          Text(value, style: const TextStyle(color: brandText, fontSize: 18, fontWeight: FontWeight.w700), maxLines: 1),
          const SizedBox(height: 4),
          Text(label, style: const TextStyle(color: brandMuted, fontSize: 12), maxLines: 1, overflow: TextOverflow.ellipsis),
        ]),
      );
}

// The floating bottom bar: icons in a white pill; the open tab is a blue pill with its name
class PillNavBar extends StatelessWidget {
  final int selected;
  final ValueChanged<int> onSelected;
  final List<(IconData, IconData, String)> items;   // icon, selected icon, label
  // Numbers on the icons, one pair per item: red (to act on) and amber (waiting on someone else)
  final List<(int, int)>? badges;
  const PillNavBar({required this.selected, required this.onSelected, required this.items, this.badges, super.key});

  @override
  Widget build(BuildContext context) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
          child: Container(
            height: 66,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(40),
              boxShadow: const [BoxShadow(color: Color(0x1A1E293B), blurRadius: 24, offset: Offset(0, 8))],
            ),
            child: Row(children: [
              for (var i = 0; i < items.length; i++)
                Expanded(
                  flex: i == selected ? 2 : 1,
                  child: _NavItem(items[i],
                      selected: i == selected,
                      badges: badges != null && i < badges!.length ? badges![i] : (0, 0),
                      onTap: () => onSelected(i)),
                ),
            ]),
          ),
        ),
      );
}

class _NavItem extends StatelessWidget {
  final (IconData, IconData, String) item;
  final bool selected;
  final (int, int) badges;
  final VoidCallback onTap;
  const _NavItem(this.item, {required this.selected, required this.badges, required this.onTap});

  // The icon with its numbers: red at the top right, amber at the top left
  Widget _icon(IconData icon, Color color) {
    final (red, amber) = badges;
    Widget result = Icon(icon, color: color, size: 24);
    if (amber > 0) {
      result = Badge(
        label: Text('$amber'),
        backgroundColor: const Color(0xFFF59E0B),
        alignment: AlignmentDirectional.topStart,
        offset: const Offset(-10, -6),
        child: result,
      );
    }
    if (red > 0) result = Badge(label: Text('$red'), backgroundColor: const Color(0xFFDC2626), child: result);
    return result;
  }

  @override
  Widget build(BuildContext context) {
    final (icon, selectedIcon, label) = item;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: Tooltip(
        message: label,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(30),
          child: Center(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              height: 48,
              padding: EdgeInsets.symmetric(horizontal: selected ? 14 : 0),
              decoration: BoxDecoration(color: selected ? brandBlue : Colors.transparent, borderRadius: BorderRadius.circular(30)),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                _icon(selected ? selectedIcon : icon, selected ? Colors.white : brandMuted),
                if (selected) ...[
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(label,
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13), maxLines: 1, overflow: TextOverflow.ellipsis),
                  ),
                ],
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

class LanguageSwitch extends StatelessWidget {
  const LanguageSwitch({super.key});

  @override
  Widget build(BuildContext context) {
    final l = context.watch<L10n>();
    return Center(
      child: SegmentedButton<String>(
        segments: const [ButtonSegment(value: 'fr', label: Text('FR')), ButtonSegment(value: 'en', label: Text('EN'))],
        selected: {l.language},
        onSelectionChanged: (s) => l.setLanguage(s.first),
        showSelectedIcon: false,
      ),
    );
  }
}

// "Something went wrong" with a retry button, for lists that failed to load
class RetryPanel extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const RetryPanel(this.message, this.onRetry, {super.key});

  @override
  Widget build(BuildContext context) {
    final l = context.watch<L10n>();
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.wifi_off_rounded, size: 40, color: Colors.grey[500]),
          const SizedBox(height: 12),
          Text(message, textAlign: TextAlign.center),
          const SizedBox(height: 12),
          OutlinedButton(onPressed: onRetry, child: Text(l.t('retry'))),
        ]),
      ),
    );
  }
}

String money(double amount) => '\$${amount.toStringAsFixed(amount == amount.roundToDouble() ? 0 : 2)}';

// An appointment's status as a coloured pill (amber pending, green confirmed, indigo completed, red cancelled)
class AppointmentStatusChip extends StatelessWidget {
  final AppointmentStatus status;
  final String label;
  const AppointmentStatusChip(this.status, this.label, {super.key});

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (status) {
      AppointmentStatus.confirmed => (const Color(0xFFDCFCE7), const Color(0xFF166534)),
      AppointmentStatus.completed => (const Color(0xFFE0E7FF), const Color(0xFF3730A3)),
      AppointmentStatus.cancelled => (const Color(0xFFFEE2E2), const Color(0xFF991B1B)),
      AppointmentStatus.noShow => (const Color(0xFFFFEDD5), const Color(0xFF9A3412)),
      _ => (const Color(0xFFFEF3C7), const Color(0xFF92400E)),
    };
    return Pill(label, bg, fg);
  }
}

class Pill extends StatelessWidget {
  final String label;
  final Color background, foreground;
  const Pill(this.label, this.background, this.foreground, {super.key});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(20)),
        child: Text(label, style: TextStyle(color: foreground, fontSize: 12, fontWeight: FontWeight.w600)),
      );
}

// Where an appointment is: the establishment's name in bold on amber, and its address
class PlaceBanner extends StatelessWidget {
  final Clinic clinic;
  const PlaceBanner(this.clinic, {super.key});

  @override
  Widget build(BuildContext context) {
    final where = [clinic.address, clinic.city].whereType<String>().where((s) => s.isNotEmpty).join(', ');
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 6),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFFEF3C7),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFF59E0B), width: 1.5),
      ),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Icon(Icons.local_hospital_rounded, size: 20, color: Color(0xFF92400E)),
        const SizedBox(width: 8),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(clinic.name, style: const TextStyle(color: Color(0xFF92400E), fontWeight: FontWeight.w800, fontSize: 15)),
            if (where.isNotEmpty) Text(where, style: const TextStyle(color: Color(0xFF78350F), fontSize: 13)),
          ]),
        ),
      ]),
    );
  }
}
