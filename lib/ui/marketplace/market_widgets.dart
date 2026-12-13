import 'package:caraudit/constants/app_theme.dart';
import 'package:caraudit/l10n/l10n.dart';
import 'package:caraudit/marketplace/market_models.dart';
import 'package:caraudit/report/car_report.dart';
import 'package:caraudit/report/offers.dart';
import 'package:caraudit/safety/safety_service.dart';
import 'package:caraudit/ui/widgets/ca_widgets.dart';
import 'package:flutter/material.dart';

void marketPush(BuildContext c, Widget w) =>
    Navigator.of(c).push(MaterialPageRoute(builder: (_) => w));

/// Titre de section (« Explorer les deux univers »…).
class MarketSection extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? trailing;
  const MarketSection(this.title, {super.key, this.subtitle, this.trailing});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(2, 22, 2, 10),
        child: Row(children: [
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(context.tr(title),
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.w700)),
              if (subtitle != null) ...[
                const SizedBox(height: 3),
                Text(context.tr(subtitle!),
                    style: TextStyle(color: context.muted, fontSize: 13)),
              ],
            ]),
          ),
          if (trailing != null) trailing!,
        ]),
      );
}

/// Badge d'annonce : vérifié (vert), documents (bleu), réserves (orange).
class ListingBadgeChip extends StatelessWidget {
  final ListingBadge badge;
  final bool dense;
  const ListingBadgeChip(this.badge, {super.key, this.dense = true});

  static (Color, IconData) style(ListingBadge b) => switch (b) {
        ListingBadge.verified => (CaTheme.success, Icons.verified),
        ListingBadge.documents => (const Color(0xFF3B82F6), Icons.fact_check),
        ListingBadge.reserves => (CaTheme.warning, Icons.report_outlined),
      };

  @override
  Widget build(BuildContext context) {
    final (c, icon) = style(badge);
    final fg =
        !context.isDark && c == CaTheme.warning ? const Color(0xFF8A5A00) : c;
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 8, vertical: dense ? 3 : 6),
      decoration: BoxDecoration(
        color: c.withOpacity(.12),
        border: Border.all(color: c.withOpacity(.35)),
        borderRadius: BorderRadius.circular(7),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: dense ? 13 : 16, color: fg),
        const SizedBox(width: 4),
        Text(context.tr(badge.label),
            style: TextStyle(
                fontSize: dense ? 11 : 13,
                fontWeight: FontWeight.w700,
                color: fg)),
      ]),
    );
  }
}

/// Vignette « photo » d'un véhicule : logo de la marque sur fond radar.
class CarThumb extends StatelessWidget {
  final String make;
  final double height;
  final int? photos;
  const CarThumb(this.make, {super.key, this.height = 120, this.photos});

  @override
  Widget build(BuildContext context) => Container(
        height: height,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: context.isDark
                ? [const Color(0xFF1A1A1A), const Color(0xFF0E0E0E)]
                : [const Color(0xFFF4F1E6), const Color(0xFFE9E5D6)],
          ),
        ),
        child: Stack(children: [
          Positioned.fill(child: RadarBackdrop(child: const SizedBox())),
          Center(child: BrandLogo(make, size: height * .5)),
          if (photos != null)
            PositionedDirectional(
              end: 8,
              bottom: 8,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                    color: Colors.black.withOpacity(.55),
                    borderRadius: BorderRadius.circular(6)),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.photo_camera_outlined,
                      size: 12, color: Colors.white),
                  const SizedBox(width: 4),
                  Text('$photos',
                      style: CaTheme.mono(size: 11, color: Colors.white)),
                ]),
              ),
            ),
        ]),
      );
}

/// Carte d'une annonce automobile dans une liste.
class ListingCard extends StatelessWidget {
  final CarListing listing;
  final DateTime now;
  final VoidCallback onTap;
  final bool favorite;
  final VoidCallback? onFavorite;
  const ListingCard(
      {super.key,
      required this.listing,
      required this.now,
      required this.onTap,
      this.favorite = false,
      this.onFavorite});

  @override
  Widget build(BuildContext context) {
    final l = listing;
    return Card(
      clipBehavior: Clip.antiAlias,
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: onTap,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Stack(children: [
            CarThumb(l.make, height: 130, photos: l.photoCount),
            if (l.sponsored)
              PositionedDirectional(
                start: 10,
                top: 10,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                      color: CaTheme.yellow,
                      borderRadius: BorderRadius.circular(6)),
                  child: Text(context.tr('Sponsorisé'),
                      style: const TextStyle(
                          color: CaTheme.ink,
                          fontSize: 11,
                          fontWeight: FontWeight.w700)),
                ),
              ),
            if (onFavorite != null)
              PositionedDirectional(
                end: 4,
                top: 4,
                child: IconButton(
                  onPressed: onFavorite,
                  icon: Icon(favorite ? Icons.favorite : Icons.favorite_border,
                      color: favorite ? CaTheme.danger : context.muted),
                ),
              ),
          ]),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(
                  child: Text(l.title,
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w700)),
                ),
                Text(formatDa(l.price),
                    style: CaTheme.mono(size: 15, weight: FontWeight.w700)),
              ]),
              const SizedBox(height: 3),
              Text(
                  '${l.year} · ${l.isNew ? context.tr('Neuf') : formatKm(l.mileage)}'
                  ' · ${context.tr(l.fuel.label)} · ${context.tr(l.gearbox.label)}',
                  style: TextStyle(color: context.muted, fontSize: 13)),
              const SizedBox(height: 3),
              Row(children: [
                Icon(Icons.place_outlined, size: 14, color: context.muted),
                const SizedBox(width: 3),
                Expanded(
                  child: Text('${l.wilaya} · ${context.tr(l.sellerType.label)}',
                      style: TextStyle(color: context.muted, fontSize: 12)),
                ),
              ]),
              const SizedBox(height: 10),
              Wrap(spacing: 6, runSpacing: 6, children: [
                for (final b in l.badgesAt(now)) ListingBadgeChip(b),
              ]),
            ]),
          ),
        ]),
      ),
    );
  }
}

/// Grande tuile d'univers / de rubrique.
class UniverseTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String body;
  final String? tag;
  final VoidCallback onTap;
  final bool highlight;
  final Key? tileKey;
  const UniverseTile(
      {super.key,
      this.tileKey,
      required this.icon,
      required this.title,
      required this.body,
      this.tag,
      required this.onTap,
      this.highlight = false});

  @override
  Widget build(BuildContext context) {
    final bg = highlight
        ? (context.isDark ? const Color(0xFF1E1B0B) : CaTheme.yellow)
        : null;
    final fg = highlight && !context.isDark ? CaTheme.ink : null;
    return Card(
      key: tileKey,
      color: bg,
      clipBehavior: Clip.antiAlias,
      shape: highlight && context.isDark
          ? RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: CaTheme.yellow.withOpacity(.5)))
          : null,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: highlight
                    ? (context.isDark ? CaTheme.yellow : CaTheme.ink)
                    : CaTheme.yellow.withOpacity(.18),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon,
                  color: highlight
                      ? (context.isDark ? CaTheme.ink : CaTheme.yellow)
                      : (context.isDark ? CaTheme.yellow : CaTheme.ink)),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (tag != null) ...[
                      RadarLabel(context.tr(tag!), color: fg?.withOpacity(.7)),
                      const SizedBox(height: 3),
                    ],
                    Text(context.tr(title),
                        style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: fg)),
                    const SizedBox(height: 3),
                    Text(context.tr(body),
                        style: TextStyle(
                            fontSize: 13,
                            height: 1.3,
                            color: fg?.withOpacity(.75) ?? context.muted)),
                  ]),
            ),
            Icon(Icons.chevron_right, color: fg ?? context.muted),
          ]),
        ),
      ),
    );
  }
}

/// Ligne de rubrique simple (Mon espace, Espace professionnel…).
class MarketMenuRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String? trailing;
  final String? subtitle;
  final VoidCallback onTap;
  const MarketMenuRow(
      {super.key,
      required this.icon,
      required this.label,
      this.trailing,
      this.subtitle,
      required this.onTap});

  @override
  Widget build(BuildContext context) => ListTile(
        leading: Icon(icon),
        title: Text(context.tr(label)),
        subtitle: subtitle == null
            ? null
            : Text(context.tr(subtitle!),
                style: TextStyle(color: context.muted, fontSize: 12.5)),
        trailing: Row(mainAxisSize: MainAxisSize.min, children: [
          if (trailing != null)
            // Largeur bornée : un texte long ne doit jamais écraser le titre.
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 72),
              child: Text(trailing!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: CaTheme.mono(size: 13, color: context.muted)),
            ),
          const Icon(Icons.chevron_right),
        ]),
        onTap: onTap,
      );
}

/// Boutons de contact (téléphone, WhatsApp). Rien n'est envoyé sans que
/// l'utilisateur appuie lui-même sur Appeler / Envoyer.
class ContactButtons extends StatelessWidget {
  final String phone;
  final String? whatsapp;
  final String message;
  const ContactButtons(
      {super.key, required this.phone, this.whatsapp, required this.message});

  @override
  Widget build(BuildContext context) => Row(children: [
        Expanded(
          child: OutlinedButton.icon(
            onPressed: () => const SafetyService().dial(phone),
            icon: const Icon(Icons.call_outlined),
            label: Text(context.tr('Appeler')),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: FilledButton.icon(
            onPressed: () => openWhatsApp(whatsapp ?? phone, message),
            icon: const Icon(Icons.chat_outlined),
            label: Text(context.tr('WhatsApp')),
          ),
        ),
      ]);
}

/// Ouvre WhatsApp sur la conversation du numéro, message pré-rempli
/// (l'utilisateur appuie lui-même sur Envoyer).
Future<bool> openWhatsApp(String number, String message) {
  final digits = number.replaceAll(RegExp(r'\D'), '');
  return const SafetyService()
      .openUrl('https://wa.me/$digits?text=${Uri.encodeComponent(message)}');
}

/// Numéro WhatsApp du support CarAudit365 (signalements).
const String kSupportWhatsApp = '+213794578727';

/// Choix dans une liste (feuille du bas).
Future<T?> pickFrom<T>(BuildContext context, String title, List<T> values,
    String Function(T) label) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (c) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: .6,
      maxChildSize: .92,
      builder: (c, sc) => Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
          child: Text(context.tr(title),
              style:
                  const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
        ),
        Expanded(
          child: ListView(controller: sc, children: [
            for (final v in values)
              ListTile(
                  title: Text(label(v)), onTap: () => Navigator.of(c).pop(v)),
          ]),
        ),
      ]),
    ),
  );
}

/// Champ de filtre « choisir… » qui ouvre une liste.
class FilterPickField extends StatelessWidget {
  final String label;
  final String? value;
  final VoidCallback onTap;
  final VoidCallback? onClear;
  const FilterPickField(
      {super.key,
      required this.label,
      required this.value,
      required this.onTap,
      this.onClear});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: InputDecorator(
            decoration: InputDecoration(
              labelText: context.tr(label),
              suffixIcon: value != null && onClear != null
                  ? IconButton(
                      icon: const Icon(Icons.close), onPressed: onClear)
                  : const Icon(Icons.expand_more),
            ),
            child: Text(value ?? context.tr('Tous'),
                style: TextStyle(color: value == null ? context.muted : null)),
          ),
        ),
      );
}

/// Deux champs numériques « min / max ».
class RangeFields extends StatelessWidget {
  final String label;
  final int? min;
  final int? max;
  final void Function(int? min, int? max) onChanged;
  const RangeFields(
      {super.key,
      required this.label,
      required this.min,
      required this.max,
      required this.onChanged});

  @override
  Widget build(BuildContext context) {
    int? p(String s) => int.tryParse(s.replaceAll(RegExp(r'\D'), ''));
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(context.tr(label),
            style: const TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        Row(children: [
          Expanded(
            child: TextFormField(
              initialValue: min?.toString(),
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: context.tr('Minimum')),
              onChanged: (s) => onChanged(p(s), max),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: TextFormField(
              initialValue: max?.toString(),
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: context.tr('Maximum')),
              onChanged: (s) => onChanged(min, p(s)),
            ),
          ),
        ]),
      ]),
    );
  }
}

/// Encadré « Le badge ne signifie jamais… ».
class BadgeDisclaimer extends StatelessWidget {
  const BadgeDisclaimer({super.key});

  @override
  Widget build(BuildContext context) => Callout(
        level: ReportLevel.unknown,
        title: context.tr('Un badge ne garantit pas l\'absence de défauts'),
        body: context.tr(
            'Le rapport précise la date, le kilométrage et le périmètre des contrôles. Les réserves constatées sont toujours affichées.'),
      );
}
