import 'package:caraudit/constants/app_theme.dart';
import 'package:caraudit/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Saisie d'une plaque algérienne en 3 cases : (XXXXXX)-(XXX)-(XX),
/// la 1re case accepte 3 à 6 chiffres.
/// Le curseur passe tout seul à la case suivante ; « effacer » dans une case
/// vide revient à la précédente. [controller] reçoit « 01250-115-25 ».
class DzPlateField extends StatefulWidget {
  final TextEditingController controller;
  final String label;
  final String? helper;
  const DzPlateField(
      {super.key,
      required this.controller,
      this.label = 'Immatriculation',
      this.helper});

  static const sizes = [6, 3, 2];

  /// « 01250-115-25 », « 01250 115 25 » ou « 0125011525 » → 3 morceaux.
  static List<String> split(String? v) {
    final s = (v ?? '').trim();
    final parts =
        s.split(RegExp(r'[\s-]+')).where((p) => p.isNotEmpty).toList();
    if (parts.length == 3) return parts;
    final d = s.replaceAll(RegExp(r'\D'), '');
    if (d.length >= 8 && d.length <= 11) {
      final n = d.length - 5;
      return [d.substring(0, n), d.substring(n, n + 3), d.substring(n + 3)];
    }
    return [d.length > 6 ? d.substring(0, 6) : d, '', ''];
  }

  /// Plaque complète (5-3-2 chiffres), vide, ou incomplète (null).
  static bool isComplete(String v) =>
      RegExp(r'^\d{3,6}-\d{3}-\d{2}$').hasMatch(v);

  @override
  State<DzPlateField> createState() => _DzPlateFieldState();
}

class _DzPlateFieldState extends State<DzPlateField> {
  late final List<TextEditingController> _c;
  late final List<FocusNode> _f;

  @override
  void initState() {
    super.initState();
    final p = DzPlateField.split(widget.controller.text);
    _c = [
      for (var i = 0; i < 3; i++)
        TextEditingController(text: i < p.length ? p[i] : '')
    ];
    _f = [
      for (var i = 0; i < 3; i++)
        FocusNode(onKeyEvent: (node, e) {
          if (e is KeyDownEvent &&
              e.logicalKey == LogicalKeyboardKey.backspace &&
              _c[i].text.isEmpty &&
              i > 0) {
            _f[i - 1].requestFocus();
            return KeyEventResult.handled;
          }
          return KeyEventResult.ignored;
        })
    ];
    widget.controller.addListener(_external);
  }

  /// Plaque remplie de l'extérieur (scan de la carte grise) : on redécoupe.
  void _external() {
    final v = widget.controller.text;
    final all = _c.map((c) => c.text).toList();
    final joined = all.every((x) => x.isEmpty) ? '' : all.join('-');
    if (v == joined || !mounted) return;
    final p = DzPlateField.split(v);
    for (var i = 0; i < 3; i++) {
      _c[i].text = i < p.length ? p[i] : '';
    }
    setState(() {});
  }

  @override
  void dispose() {
    widget.controller.removeListener(_external);
    for (final c in _c) {
      c.dispose();
    }
    for (final f in _f) {
      f.dispose();
    }
    super.dispose();
  }

  void _changed(int i, String v) {
    if (v.length >= DzPlateField.sizes[i] && i < 2) _f[i + 1].requestFocus();
    final all = _c.map((c) => c.text).toList();
    widget.controller.text = all.every((x) => x.isEmpty) ? '' : all.join('-');
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final v = widget.controller.text;
    final partial = v.isNotEmpty && !DzPlateField.isComplete(v);
    Widget box(int i, int flex) => Expanded(
          flex: flex,
          child: TextField(
            key: Key('plate-$i'),
            controller: _c[i],
            focusNode: _f[i],
            textAlign: TextAlign.center,
            keyboardType: TextInputType.number,
            maxLength: DzPlateField.sizes[i],
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            style: const TextStyle(
                fontSize: 20, fontWeight: FontWeight.w800, letterSpacing: 2),
            onChanged: (x) => _changed(i, x),
            decoration: InputDecoration(
              counterText: '',
              hintText: 'X' * DzPlateField.sizes[i],
              contentPadding:
                  const EdgeInsets.symmetric(vertical: 14, horizontal: 4),
            ),
          ),
        );
    const dash = Padding(
        padding: EdgeInsets.symmetric(horizontal: 6),
        child: Text('-',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)));
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Icon(Icons.lock_outline, size: 16, color: context.muted),
        const SizedBox(width: 6),
        Text(context.tr(widget.label),
            style:
                TextStyle(color: context.muted, fontWeight: FontWeight.w600)),
      ]),
      const SizedBox(height: 6),
      // Une plaque se lit toujours de gauche à droite, même en arabe.
      Directionality(
        textDirection: TextDirection.ltr,
        child: Row(children: [box(0, 6), dash, box(1, 3), dash, box(2, 2)]),
      ),
      if (partial || widget.helper != null) ...[
        const SizedBox(height: 4),
        Text(
            partial
                ? context
                    .tr('Plaque incomplète : 3 à 6 chiffres, puis 3, puis 2.')
                : context.tr(widget.helper!),
            style: TextStyle(
                color: partial ? CaTheme.danger : context.muted, fontSize: 12)),
      ],
    ]);
  }
}
