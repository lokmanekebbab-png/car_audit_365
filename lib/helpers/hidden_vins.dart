import 'package:shared_preferences/shared_preferences.dart';

/// VIN trouvés par la plaque (base CarAudit365) : jamais affichés en entier,
/// ni à l'écran, ni dans le PDF, ni dans l'historique (choix de Luka,
/// 2026-12-13). Seuls les 3 premiers caractères (constructeur) restent visibles.
class HiddenVins {
  static const _pref = 'hidden_vins';
  static final Set<String> _set = {};

  static Future<void> load() async {
    try {
      final p = await SharedPreferences.getInstance();
      _set.addAll(p.getStringList(_pref) ?? const []);
    } catch (_) {}
  }

  static Future<void> hide(String vin) async {
    if (!_set.add(vin)) return;
    try {
      final p = await SharedPreferences.getInstance();
      await p.setStringList(_pref, _set.toList());
    } catch (_) {}
  }

  static bool isHidden(String vin) => _set.contains(vin);

  static String mask(String vin) =>
      vin.length > 3 ? '${vin.substring(0, 3)}${'•' * (vin.length - 3)}' : vin;

  /// Le VIN tel qu'il peut être affiché.
  static String show(String vin) => isHidden(vin) ? mask(vin) : vin;
}
