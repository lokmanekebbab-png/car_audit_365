import 'package:caraudit/constants/app_theme.dart';
import 'package:caraudit/report/car_report.dart';
import 'package:flutter/material.dart';

/// Logo CarAudit365 pour les barres de titre.
class CaLogoTitle extends StatelessWidget {
  final double height;
  const CaLogoTitle({super.key, this.height = 30});

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Image.asset('assets/images/logo_emblem.png', height: height),
          const SizedBox(width: 8),
          Text.rich(
              TextSpan(children: [
                TextSpan(
                    text: 'CAR',
                    style: TextStyle(
                        color: context.isDark ? CaTheme.yellow : CaTheme.ink,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 2.5)),
                TextSpan(
                    text: 'AUDIT365',
                    style: TextStyle(
                        color: context.cs.onSurface,
                        fontWeight: FontWeight.w500,
                        letterSpacing: 2.5)),
              ]),
              style: TextStyle(fontSize: height * .62)),
        ],
      );
}

/// Pastille « crédits de rapports ».
class CreditsChip extends StatelessWidget {
  final int credits;
  const CreditsChip({super.key, required this.credits});

  @override
  Widget build(BuildContext context) {
    final c = context.isDark ? CaTheme.yellow : CaTheme.ink;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: context.isDark ? Colors.transparent : CaTheme.yellow,
        border: Border.all(
            color: context.isDark
                ? CaTheme.yellow.withOpacity(.45)
                : CaTheme.yellow),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(Icons.radar, size: 16, color: c),
        const SizedBox(width: 6),
        Text('$credits',
            style: CaTheme.mono(size: 14, weight: FontWeight.w700, color: c)),
      ]),
    );
  }
}

/// Bouton jaune compact (« Acheter des rapports »).
class PillButton extends StatelessWidget {
  final String label;
  final VoidCallback onPressed;
  const PillButton({super.key, required this.label, required this.onPressed});

  @override
  Widget build(BuildContext context) => Material(
        color: CaTheme.yellow,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: InkWell(
          customBorder:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          onTap: onPressed,
          // Zone tactile d'au moins 48 dp (recommandation Android / iOS).
          child: Container(
            constraints: const BoxConstraints(minHeight: 48),
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 11),
            child: Text(label,
                style: const TextStyle(
                    color: CaTheme.ink,
                    fontWeight: FontWeight.w700,
                    fontSize: 14)),
          ),
        ),
      );
}

/// Pastille d'état : « Aucun problème détecté », « Attention »…
class StatusBadge extends StatelessWidget {
  final ReportLevel level;
  final String? text;
  const StatusBadge({super.key, required this.level, this.text});

  @override
  Widget build(BuildContext context) {
    final (Color c, IconData icon, String label) = switch (level) {
      ReportLevel.ok => (
          CaTheme.success,
          Icons.check_circle_outline,
          'Aucun problème détecté'
        ),
      ReportLevel.warning => (
          CaTheme.warning,
          Icons.warning_amber_rounded,
          'Attention'
        ),
      ReportLevel.unknown => (
          context.muted,
          Icons.help_outline,
          'Aucune donnée trouvée'
        ),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: c.withOpacity(.15),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 15, color: c),
        const SizedBox(width: 5),
        Text(text ?? label,
            style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
                color: context.isDark || level != ReportLevel.warning
                    ? c
                    : const Color(0xFF8A6100))),
      ]),
    );
  }
}

/// Encadré coloré (vert : OK, jaune : attention, gris : info).
class Callout extends StatelessWidget {
  final ReportLevel level;
  final String title;
  final String? body;
  const Callout(
      {super.key, required this.level, required this.title, this.body});

  @override
  Widget build(BuildContext context) {
    final (Color c, IconData icon) = switch (level) {
      ReportLevel.ok => (CaTheme.success, Icons.check_circle),
      ReportLevel.warning => (CaTheme.warning, Icons.warning_rounded),
      ReportLevel.unknown => (context.muted, Icons.info),
    };
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: c.withOpacity(context.isDark ? .16 : .13),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, color: c, size: 22),
        const SizedBox(width: 10),
        Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
            if (body != null) ...[
              const SizedBox(height: 4),
              Text(body!, style: const TextStyle(height: 1.35)),
            ],
          ]),
        ),
      ]),
    );
  }
}

/// Carte blanche arrondie.
class CaCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  const CaCard(
      {super.key,
      required this.child,
      this.padding = const EdgeInsets.all(16),
      this.onTap});

  @override
  Widget build(BuildContext context) => Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
            onTap: onTap, child: Padding(padding: padding, child: child)),
      );
}

/// Ligne « libellé / valeur ».
class InfoRow extends StatelessWidget {
  final String label;
  final String value;
  const InfoRow(this.label, this.value, {super.key});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: TextStyle(color: context.muted, fontSize: 13)),
          const SizedBox(height: 2),
          Text(value,
              style:
                  const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
        ]),
      );
}

/// Image réseau ou asset (rapport d'exemple).
class SmartImage extends StatelessWidget {
  final String src;
  final BoxFit fit;
  const SmartImage(this.src, {super.key, this.fit = BoxFit.cover});

  @override
  Widget build(BuildContext context) {
    Widget fallback(_, __, ___) => Container(
        color: context.surfaceAlt,
        child: Icon(Icons.directions_car, color: context.muted, size: 40));
    return src.startsWith('assets/')
        ? Image.asset(src, fit: fit, errorBuilder: fallback)
        : Image.network(src,
            fit: fit,
            errorBuilder: fallback,
            webHtmlElementStrategy: WebHtmlElementStrategy.fallback);
  }
}

/// Logo de la marque (PNG) depuis le jeu de données libre
/// github.com/filippofilip95/car-logos-dataset. Icône voiture si absent.
class BrandLogo extends StatelessWidget {
  final String? make;
  final double size;
  const BrandLogo(this.make, {super.key, this.size = 56});

  static const _base =
      'https://raw.githubusercontent.com/filippofilip95/car-logos-dataset/master/logos/optimized/';

  /// Pour les captures d'écran hors ligne (tests) uniquement.
  static ImageProvider Function(String slug)? debugProvider;

  static const _aliases = {
    'mercedes': 'mercedes-benz',
    'vw': 'volkswagen',
    'citroën': 'citroen',
    'škoda': 'skoda',
    'land rover': 'land-rover',
    'alfa romeo': 'alfa-romeo',
    'aston martin': 'aston-martin',
    'rolls royce': 'rolls-royce',
    'great wall': 'great-wall',
    'mini': 'mini',
    'ds': 'ds',
  };

  static String? slugFor(String? make) {
    if (make == null || make.trim().isEmpty) return null;
    final m = make.trim().toLowerCase();
    final alias = _aliases[m];
    if (alias != null) return alias;
    return m
        .replaceAll(RegExp('[éèê]'), 'e')
        .replaceAll('ë', 'e')
        .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'^-|-$'), '');
  }

  @override
  Widget build(BuildContext context) {
    final slug = slugFor(make);
    final fallback = Icon(Icons.directions_car, size: size * .55);
    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(size * .14),
      decoration: BoxDecoration(
        // Fond blanc même en mode sombre : les logos sont faits pour.
        color: Colors.white,
        borderRadius: BorderRadius.circular(size * .22),
        border: Border.all(color: context.cs.outline),
      ),
      child: slug == null
          ? fallback
          : Image(
              image:
                  debugProvider?.call(slug) ?? NetworkImage('$_base$slug.png',
                      webHtmlElementStrategy: WebHtmlElementStrategy.fallback),
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) => Icon(Icons.directions_car,
                  size: size * .55, color: CaTheme.ink),
            ),
    );
  }
}

/// Fond « Radar » : couleur du thème + grille de points discrète.
class RadarBackdrop extends StatelessWidget {
  final Widget child;
  const RadarBackdrop({super.key, required this.child});

  @override
  Widget build(BuildContext context) => CustomPaint(
        painter: _DotGrid(context.isDark
            ? Colors.white.withOpacity(.07)
            : Colors.black.withOpacity(.07)),
        child: child,
      );
}

class _DotGrid extends CustomPainter {
  final Color color;
  _DotGrid(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = color;
    const step = 22.0;
    for (var y = step / 2; y < size.height; y += step) {
      for (var x = step / 2; x < size.width; x += step) {
        canvas.drawCircle(Offset(x, y), .9, p);
      }
    }
  }

  @override
  bool shouldRepaint(_DotGrid old) => old.color != color;
}

/// Étiquette « instrument » : petites capitales espacées en police mono.
class RadarLabel extends StatelessWidget {
  final String text;
  final Color? color;
  const RadarLabel(this.text, {super.key, this.color});

  @override
  Widget build(BuildContext context) => Text(text.toUpperCase(),
      style: CaTheme.mono(
          size: 11,
          // Pas d'espacement en arabe/chinois : il casserait les lettres.
          letterSpacing:
              RegExp(r'^[\x00-\u024F ·/]*$').hasMatch(text) ? 1.8 : 0,
          color: color ?? context.muted,
          weight: FontWeight.w500));
}

/// Point lumineux d'état (vert / orange / gris).
class GlowDot extends StatelessWidget {
  final Color color;
  final double size;
  const GlowDot(this.color, {super.key, this.size = 8});

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(color: color.withOpacity(.7), blurRadius: size)
          ],
        ),
      );
}

/// Couleur d'un niveau de rapport.
Color levelColor(BuildContext context, ReportLevel l) => switch (l) {
      ReportLevel.ok => CaTheme.success,
      ReportLevel.warning => CaTheme.warning,
      ReportLevel.unknown => context.muted,
    };

/// Petite étiquette mono encadrée : « OK », « ! », « 3 »…
class ScanTag extends StatelessWidget {
  final String text;
  final Color color;
  const ScanTag(this.text, {super.key, required this.color});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: color.withOpacity(.10),
          border: Border.all(color: color.withOpacity(.35)),
          borderRadius: BorderRadius.circular(7),
        ),
        child: Text(text,
            style: CaTheme.mono(
                size: 11,
                weight: FontWeight.w700,
                color: context.isDark || color != CaTheme.warning
                    ? color
                    : const Color(0xFF8A5A00))),
      );
}
