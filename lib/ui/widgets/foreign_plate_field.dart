import 'package:caraudit/constants/app_theme.dart';
import 'package:caraudit/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Type de caractères d'une case : lettres, chiffres ou les deux.
enum PlateChars { letters, digits, mixed }

/// Une case de la plaque : [min] à [max] caractères, ou un texte fixe
/// (ex. « TU » des plaques tunisiennes) quand [fixed] est donné.
class PlateBox {
  final int min;
  final int max;
  final PlateChars chars;
  final String? fixed;
  const PlateBox(this.min, this.max, this.chars) : fixed = null;
  const PlateBox.fixed(String this.fixed)
      : min = 0,
        max = 0,
        chars = PlateChars.letters;

  String get hint =>
      fixed ??
      switch (chars) {
        PlateChars.letters => 'A' * max,
        PlateChars.digits => '1' * max,
        PlateChars.mixed => 'X' * max,
      };

  bool accepts(String v) {
    if (fixed != null) return true;
    if (v.length < min || v.length > max) return false;
    return switch (chars) {
      PlateChars.letters => RegExp(r'^[A-Z]*$').hasMatch(v),
      PlateChars.digits => RegExp(r'^[0-9]*$').hasMatch(v),
      PlateChars.mixed => RegExp(r'^[A-Z0-9]*$').hasMatch(v),
    };
  }
}

/// Format de plaque d'un pays : les cases et le séparateur affiché.
class PlateFormat {
  final List<PlateBox> boxes;
  final String sep;
  final String example;
  const PlateFormat(this.boxes, this.example, {this.sep = '-'});
}

const _l = PlateChars.letters, _d = PlateChars.digits, _m = PlateChars.mixed;

/// Formats courants par pays (code ISO). Les plaques personnalisées passent
/// par la saisie libre.
const Map<String, PlateFormat> kPlateFormats = {
  'FR': PlateFormat(
      [PlateBox(2, 2, _l), PlateBox(3, 3, _d), PlateBox(2, 2, _l)],
      'AB-123-CD'),
  'ES': PlateFormat([PlateBox(4, 4, _d), PlateBox(3, 3, _l)], '1234 BCD',
      sep: ' '),
  'IT': PlateFormat(
      [PlateBox(2, 2, _l), PlateBox(3, 3, _d), PlateBox(2, 2, _l)], 'AB 123 CD',
      sep: ' '),
  'PT': PlateFormat(
      [PlateBox(2, 2, _m), PlateBox(2, 2, _m), PlateBox(2, 2, _m)], 'AA-00-AA'),
  'DE': PlateFormat(
      [PlateBox(1, 3, _l), PlateBox(1, 2, _l), PlateBox(1, 4, _d)], 'B AB 1234',
      sep: ' '),
  'GB': PlateFormat(
      [PlateBox(2, 2, _l), PlateBox(2, 2, _d), PlateBox(3, 3, _l)], 'AB12 CDE',
      sep: ' '),
  'IE': PlateFormat(
      [PlateBox(2, 3, _d), PlateBox(1, 2, _l), PlateBox(1, 6, _d)],
      '191-D-12345'),
  'NL': PlateFormat(
      [PlateBox(1, 3, _m), PlateBox(1, 3, _m), PlateBox(1, 3, _m)], 'AB-123-C'),
  'CH': PlateFormat([PlateBox(2, 2, _l), PlateBox(1, 6, _d)], 'ZH 123456',
      sep: ' '),
  'SE': PlateFormat([PlateBox(3, 3, _l), PlateBox(3, 3, _m)], 'ABC 12D',
      sep: ' '),
  'NO': PlateFormat([PlateBox(2, 2, _l), PlateBox(4, 5, _d)], 'AB 12345',
      sep: ' '),
  'DK': PlateFormat(
      [PlateBox(2, 2, _l), PlateBox(2, 2, _d), PlateBox(3, 3, _d)], 'AB 12 345',
      sep: ' '),
  'FI': PlateFormat([PlateBox(2, 3, _l), PlateBox(1, 3, _d)], 'ABC-123'),
  'PL': PlateFormat([PlateBox(2, 3, _l), PlateBox(4, 5, _m)], 'WA 12345',
      sep: ' '),
  'GR': PlateFormat([PlateBox(3, 3, _l), PlateBox(4, 4, _d)], 'ABC-1234'),
  'TN': PlateFormat([
    PlateBox(1, 3, _d),
    PlateBox.fixed('TU'),
    PlateBox(1, 4, _d)
  ], '123 TU 4567', sep: ' '),
  'BR': PlateFormat([PlateBox(3, 3, _l), PlateBox(4, 4, _m)], 'ABC 1D23',
      sep: ' '),
  'IN': PlateFormat([
    PlateBox(2, 2, _l),
    PlateBox(1, 2, _d),
    PlateBox(0, 3, _l),
    PlateBox(4, 4, _d)
  ], 'WB 24 AE 4770', sep: ' '),
  'SG': PlateFormat([
    PlateBox(1, 3, _l),
    PlateBox(1, 4, _d),
    PlateBox(1, 1, _l)
  ], 'SBA 1234 A', sep: ' '),
  'MY': PlateFormat(
      [PlateBox(1, 3, _l), PlateBox(1, 4, _d), PlateBox(0, 1, _l)], 'WXY 1234',
      sep: ' '),
  'NZ': PlateFormat([PlateBox(3, 3, _l), PlateBox(1, 3, _d)], 'ABC 123',
      sep: ' '),
  // Formats différents selon l'État ou la province : une seule case.
  'US': PlateFormat([PlateBox(1, 8, _m)], 'ABC1234'),
  'CA': PlateFormat([PlateBox(2, 8, _m)], 'ABCD123'),
  'AU': PlateFormat([PlateBox(1, 7, _m)], 'ABC12D'),
  'MX': PlateFormat([PlateBox(5, 8, _m)], 'ABC123D'),
  'ZA': PlateFormat([PlateBox(3, 10, _m)], 'CA123456'),
};

/// Format libre (plaque personnalisée ou pays sans format connu).
const kFreePlate = PlateFormat([PlateBox(2, 12, _m)], '');

/// Saisie d'une plaque étrangère en cases selon le pays. Le curseur passe
/// tout seul à la case suivante ; « effacer » dans une case vide revient à la
/// précédente. [controller] reçoit la plaque avec ses séparateurs
/// (ex. « AB-123-CD », « B AB 1234 »).
class ForeignPlateField extends StatefulWidget {
  final TextEditingController controller;
  final PlateFormat format;
  final String? errorText;
  final VoidCallback? onSubmitted;
  final Widget? help;
  const ForeignPlateField(
      {super.key,
      required this.controller,
      required this.format,
      this.errorText,
      this.onSubmitted,
      this.help});

  /// La plaque remplit toutes les cases au minimum demandé.
  static bool isComplete(PlateFormat f, List<String> parts) {
    for (var i = 0; i < f.boxes.length; i++) {
      final b = f.boxes[i];
      final v = i < parts.length ? parts[i] : '';
      if (!b.accepts(v)) return false;
    }
    return true;
  }

  @override
  State<ForeignPlateField> createState() => _ForeignPlateFieldState();
}

class _ForeignPlateFieldState extends State<ForeignPlateField> {
  List<TextEditingController> _c = [];
  List<FocusNode> _f = [];

  List<PlateBox> get _boxes => widget.format.boxes;

  @override
  void initState() {
    super.initState();
    _build();
  }

  @override
  void didUpdateWidget(ForeignPlateField old) {
    super.didUpdateWidget(old);
    if (!identical(old.format, widget.format)) {
      _disposeBoxes();
      _build();
      widget.controller.text = '';
    }
  }

  void _build() {
    _c = [for (final _ in _boxes) TextEditingController()];
    _f = [
      for (var i = 0; i < _boxes.length; i++)
        FocusNode(onKeyEvent: (node, e) {
          if (e is KeyDownEvent &&
              e.logicalKey == LogicalKeyboardKey.backspace &&
              _c[i].text.isEmpty) {
            final p = _prev(i);
            if (p != null) {
              _f[p].requestFocus();
              return KeyEventResult.handled;
            }
          }
          return KeyEventResult.ignored;
        })
    ];
  }

  int? _next(int i) {
    for (var j = i + 1; j < _boxes.length; j++) {
      if (_boxes[j].fixed == null) return j;
    }
    return null;
  }

  int? _prev(int i) {
    for (var j = i - 1; j >= 0; j--) {
      if (_boxes[j].fixed == null) return j;
    }
    return null;
  }

  void _disposeBoxes() {
    for (final c in _c) {
      c.dispose();
    }
    for (final f in _f) {
      f.dispose();
    }
  }

  @override
  void dispose() {
    _disposeBoxes();
    super.dispose();
  }

  void _changed(int i, String v) {
    final b = _boxes[i];
    if (v.length >= b.max) _f[_next(i) ?? i].requestFocus();
    final parts = [
      for (var j = 0; j < _boxes.length; j++) _boxes[j].fixed ?? _c[j].text
    ];
    final typed = [
      for (var j = 0; j < _boxes.length; j++)
        if (_boxes[j].fixed == null) _c[j].text
    ];
    widget.controller.text = typed.every((x) => x.isEmpty)
        ? ''
        : parts.where((x) => x.isNotEmpty).join(widget.format.sep);
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final children = <Widget>[];
    for (var i = 0; i < _boxes.length; i++) {
      final b = _boxes[i];
      if (i > 0) {
        children.add(Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Text(widget.format.sep == ' ' ? '·' : '-',
              style:
                  const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
        ));
      }
      if (b.fixed != null) {
        children.add(Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: Text(b.fixed!,
              style: CaTheme.mono(size: 18, weight: FontWeight.w700)),
        ));
        continue;
      }
      children.add(Expanded(
        flex: b.max.clamp(2, 8),
        child: TextField(
          key: Key('fplate-$i'),
          controller: _c[i],
          focusNode: _f[i],
          textAlign: TextAlign.center,
          textCapitalization: TextCapitalization.characters,
          keyboardType: b.chars == PlateChars.digits
              ? TextInputType.number
              : TextInputType.visiblePassword,
          maxLength: b.max,
          inputFormatters: [
            _Upper(),
            FilteringTextInputFormatter.allow(switch (b.chars) {
              PlateChars.letters => RegExp('[A-Z]'),
              PlateChars.digits => RegExp('[0-9]'),
              PlateChars.mixed => RegExp('[A-Z0-9]'),
            }),
          ],
          style: CaTheme.mono(size: 18, weight: FontWeight.w600),
          onChanged: (x) => _changed(i, x),
          onSubmitted: (_) => widget.onSubmitted?.call(),
          decoration: InputDecoration(
            counterText: '',
            hintText: b.hint,
            contentPadding:
                const EdgeInsets.symmetric(vertical: 14, horizontal: 2),
          ),
        ),
      ));
    }
    if (widget.help != null) children.add(widget.help!);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      // Une plaque se lit toujours de gauche à droite, même en arabe.
      Directionality(
          textDirection: TextDirection.ltr, child: Row(children: children)),
      if (widget.format.example.isNotEmpty || widget.errorText != null) ...[
        const SizedBox(height: 4),
        Text(
          widget.errorText ??
              '${context.tr('Exemple')} : \u2066${widget.format.example}\u2069',
          style: TextStyle(
              color: widget.errorText != null ? CaTheme.danger : context.muted,
              fontSize: 12.5),
        ),
      ],
    ]);
  }
}

class _Upper extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
          TextEditingValue oldValue, TextEditingValue newValue) =>
      newValue.copyWith(text: newValue.text.toUpperCase());
}
