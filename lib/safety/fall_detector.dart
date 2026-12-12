/// Détecte une chute ou un choc violent à partir de la norme de
/// l'accélération (m/s²).
///
/// Chute : une phase de chute libre (accélération proche de 0) suivie, en
/// moins d'une seconde, d'un impact fort. Choc : un pic très élevé même sans
/// chute libre (accident, coup violent). Après une détection, plus rien n'est
/// signalé pendant [cooldown].
class FallDetector {
  static const double g = 9.81;

  final double freeFallBelow;
  final Duration minFreeFall;
  final double impactAbove;
  final Duration impactWindow;
  final double shockAbove;
  final Duration cooldown;

  FallDetector({
    this.freeFallBelow = 0.35 * g,
    this.minFreeFall = const Duration(milliseconds: 80),
    this.impactAbove = 2.5 * g,
    this.impactWindow = const Duration(milliseconds: 1000),
    this.shockAbove = 6 * g,
    this.cooldown = const Duration(seconds: 30),
  });

  DateTime? _freeFallStart;
  DateTime? _freeFallEnd;
  DateTime? _lastAlert;

  /// Ajoute une mesure. Renvoie true quand une chute ou un choc est détecté.
  bool add(double magnitude, DateTime t) {
    if (_lastAlert != null && t.difference(_lastAlert!) < cooldown) {
      return false;
    }
    if (magnitude < freeFallBelow) {
      _freeFallStart ??= t;
      _freeFallEnd = null;
      return false;
    }
    if (_freeFallStart != null && _freeFallEnd == null) {
      if (t.difference(_freeFallStart!) >= minFreeFall) {
        _freeFallEnd = t;
      } else {
        _freeFallStart = null;
      }
    }
    final fell = _freeFallEnd != null &&
        t.difference(_freeFallEnd!) <= impactWindow &&
        magnitude > impactAbove;
    if (_freeFallEnd != null && t.difference(_freeFallEnd!) > impactWindow) {
      _freeFallStart = null;
      _freeFallEnd = null;
    }
    if (fell || magnitude > shockAbove) {
      _lastAlert = t;
      _freeFallStart = null;
      _freeFallEnd = null;
      return true;
    }
    return false;
  }

  void reset() {
    _freeFallStart = null;
    _freeFallEnd = null;
    _lastAlert = null;
  }
}
