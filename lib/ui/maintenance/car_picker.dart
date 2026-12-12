import 'package:caraudit/constants/app_theme.dart';
import 'package:caraudit/l10n/l10n.dart';
import 'package:caraudit/maintenance/car_catalog_dz.dart';
import 'package:flutter/material.dart';

/// Motorisation issue du catalogue : « 1.5 dCi 90 ch|Diesel|1.5|90 ».
class EngineSpec {
  final String label;
  final String fuel;
  final String displacement;
  final int? hp;
  const EngineSpec(this.label, this.fuel, this.displacement, this.hp);

  factory EngineSpec.parse(String s) {
    final p = s.split('|');
    return EngineSpec(p[0], p.length > 1 ? p[1] : '', p.length > 2 ? p[2] : '',
        p.length > 3 ? int.tryParse(p[3]) : null);
  }

  String get summary => [
        fuel,
        if (displacement.isNotEmpty) '$displacement L',
        if (hp != null) '$hp ch'
      ].join(' · ');
}

List<String> catalogMakes() => kCarCatalog.keys.toList();

/// « Voitures particulières », « Motos et scooters »… (null si inconnu).
String? makeKind(String make) => _find(kMakeKinds, make);

List<String> catalogModels(String? make) {
  final m = _find(kCarCatalog, make);
  return m == null ? const [] : m.keys.toList();
}

List<EngineSpec> catalogEngines(String? make, String? model) {
  final m = _find(kCarCatalog, make);
  final e = m == null ? null : _find(m, model);
  return e == null ? const [] : e.map(EngineSpec.parse).toList();
}

V? _find<V>(Map<String, V> m, String? key) {
  final k = (key ?? '').trim().toLowerCase();
  if (k.isEmpty) return null;
  for (final e in m.entries) {
    if (e.key.toLowerCase() == k) return e.value;
  }
  return null;
}

/// Liste qui défile, avec recherche. Retourne l'élément choisi, ou le texte
/// saisi à la main (« Autre »), ou null si on ferme.
Future<String?> pickFromList(
  BuildContext context, {
  required String title,
  required List<String> items,
  Widget Function(String item)? leading,
  String? Function(String item)? subtitle,
}) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (c) => _PickerSheet(
        title: title, items: items, leading: leading, subtitle: subtitle),
  );
}

class _PickerSheet extends StatefulWidget {
  final String title;
  final List<String> items;
  final Widget Function(String item)? leading;
  final String? Function(String item)? subtitle;
  const _PickerSheet(
      {required this.title, required this.items, this.leading, this.subtitle});

  @override
  State<_PickerSheet> createState() => _PickerSheetState();
}

class _PickerSheetState extends State<_PickerSheet> {
  final _q = TextEditingController();

  @override
  void dispose() {
    _q.dispose();
    super.dispose();
  }

  Future<void> _other() async {
    final c = TextEditingController(text: _q.text);
    final v = await showDialog<String>(
      context: context,
      builder: (d) => AlertDialog(
        title: Text(d.tr('Autre')),
        content: TextField(
            controller: c,
            autofocus: true,
            textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(hintText: d.tr(widget.title))),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(d), child: Text(d.tr('Annuler'))),
          FilledButton(
              onPressed: () => Navigator.pop(d, c.text.trim()),
              child: Text(d.tr('Valider'))),
        ],
      ),
    );
    if (v != null && v.isNotEmpty && mounted) Navigator.pop(context, v);
  }

  @override
  Widget build(BuildContext context) {
    final q = _q.text.trim().toLowerCase();
    final list =
        widget.items.where((i) => i.toLowerCase().contains(q)).toList();
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: .85,
      maxChildSize: .95,
      builder: (context, scroll) => Column(children: [
        const SizedBox(height: 8),
        Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
                color: context.muted.withValues(alpha: .4),
                borderRadius: BorderRadius.circular(2))),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Text(context.tr(widget.title),
              style:
                  const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: TextField(
            key: const Key('picker-search'),
            controller: _q,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search),
                hintText: context.tr('Rechercher')),
          ),
        ),
        const SizedBox(height: 6),
        Expanded(
          child: ListView.builder(
            controller: scroll,
            itemCount: list.length + 1,
            itemBuilder: (context, i) {
              if (i == list.length) {
                return ListTile(
                  leading: const Icon(Icons.edit_outlined),
                  title: Text(context.tr('Autre : saisir à la main')),
                  onTap: _other,
                );
              }
              final it = list[i];
              final sub = widget.subtitle?.call(it);
              return ListTile(
                key: ValueKey('pick-$it'),
                leading: widget.leading?.call(it),
                title: Text(it,
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                subtitle: sub == null ? null : Text(sub),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.pop(context, it),
              );
            },
          ),
        ),
      ]),
    );
  }
}

/// Champ qui ouvre une liste (au lieu d'un clavier).
class PickerField extends StatelessWidget {
  final String label;
  final String? value;
  final VoidCallback onTap;
  final Widget? leading;
  const PickerField(
      {super.key,
      required this.label,
      required this.value,
      required this.onTap,
      this.leading});

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: InputDecorator(
          isEmpty: (value ?? '').isEmpty,
          decoration: InputDecoration(
            labelText: context.tr(label),
            suffixIcon: const Icon(Icons.arrow_drop_down),
          ),
          child: Row(children: [
            if (leading != null && (value ?? '').isNotEmpty) ...[
              leading!,
              const SizedBox(width: 8),
            ],
            Expanded(
              child: Text(value ?? '',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: context.cs.onSurface)),
            ),
          ]),
        ),
      );
}
