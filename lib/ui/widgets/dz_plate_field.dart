import 'package:caraudit/constants/app_theme.dart';
import 'package:caraudit/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Saisie d'une plaque algérienne en 3 cases : (XXXXX)-(XXX)-(XX).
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

  static const sizes = [5, 3, 2];

  /// « 01250-115-25 », « 01250 115 25 » ou « 0125011525 » → 3 morceaux.
  static List<String> split(String? v) {
    final s = (v ?? '').trim();
    final parts =
        s.split(RegExp(r'[\s-]+')).where((p) => p.isNotEmpty).toList();
    if (parts.length == 3) return parts;
    final d = s.replaceAll(RegExp(r'\D'), '');
    if (d.length == 10)
      return [d.substring(0, 5), d.substring(5, 8), d.substring(8)];
    return [d.length > 5 ? d.substring(0, 5) : d, '', ''];
  }

  /// Plaque complète (5-3-2 chiffres), vide, ou incomplète (null).
  static bool isComplete(String v) =>
      RegExp(r'^\d{5}-\d{3}-\d{2}$').hasMatch(v);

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
  }

  @override
  void dispose() {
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
        child: Row(children: [box(0, 5), dash, box(1, 3), dash, box(2, 2)]),
      ),
      if (partial || widget.helper != null) ...[
        const SizedBox(height: 4),
        Text(
            partial
                ? context.tr('Plaque incomplète : 5 chiffres, puis 3, puis 2.')
                : context.tr(widget.helper!),
            style: TextStyle(
                color: partial ? CaTheme.danger : context.muted, fontSize: 12)),
      ],
    ]);
  }
}
