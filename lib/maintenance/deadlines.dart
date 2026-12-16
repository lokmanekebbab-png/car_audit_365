import 'package:caraudit/maintenance/maintenance_model.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Échéances administratives d'un véhicule (Algérie).
enum DeadlineKind {
  ct('ct', 'Contrôle technique',
      'Pense à prendre rendez-vous au centre de contrôle technique.'),
  insurance('insurance', 'Assurance',
      "Pense à renouveler ton assurance avant l'échéance."),
  vignette('vignette', 'Vignette', 'Pense à acheter la vignette automobile.');

  final String code;
  final String label;
  final String advice;
  const DeadlineKind(this.code, this.label, this.advice);
}

class Deadline {
  final DeadlineKind kind;
  final DateTime date;
  const Deadline(this.kind, this.date);

  /// Jours restants (négatif = expiré), en jours calendaires.
  int daysLeft([DateTime? now]) {
    final n = now ?? DateTime.now();
    final today = DateTime(n.year, n.month, n.day);
    return DateTime(date.year, date.month, date.day).difference(today).inDays;
  }
}

List<Deadline> deadlinesOf(VehicleCard? c) => [
      if (c?.ctExpiry != null) Deadline(DeadlineKind.ct, c!.ctExpiry!),
      if (c?.insuranceExpiry != null)
        Deadline(DeadlineKind.insurance, c!.insuranceExpiry!),
      if (c?.vignetteExpiry != null)
        Deadline(DeadlineKind.vignette, c!.vignetteExpiry!),
    ]..sort((a, b) => a.date.compareTo(b.date));

/// Un rappel programmé dans le téléphone.
class PlannedReminder {
  final String id;
  final DateTime at;
  final String title;
  final String body;
  const PlannedReminder(this.id, this.at, this.title, this.body);
}

/// Rappels J-30, J-7, J-1 et jour J à 9 h (heure du téléphone).
const kReminderOffsets = [30, 7, 1, 0];

String reminderId(String vin, DeadlineKind k, int offset) =>
    '${vin}_${k.code}_$offset';

List<PlannedReminder> planReminders(VehicleCard c,
    {required String Function(String fr, [Map<String, Object>? a]) tr,
    DateTime? now}) {
  final n = now ?? DateTime.now();
  final name = c.title;
  return [
    for (final d in deadlinesOf(c))
      for (final off in kReminderOffsets)
        if (DateTime(d.date.year, d.date.month, d.date.day - off, 9).isAfter(n))
          PlannedReminder(
            reminderId(c.vin, d.kind, off),
            DateTime(d.date.year, d.date.month, d.date.day - off, 9),
            off == 0
                ? tr('{what} expire aujourd\'hui', {'what': tr(d.kind.label)})
                : tr('{what} : expire dans {n} jour(s)',
                    {'what': tr(d.kind.label), 'n': off}),
            '$name · ${tr(d.kind.advice)}',
          ),
  ];
}

/// Programme les notifications locales (AlarmManager natif, sans plugin).
/// Elles sonnent même si l'application est fermée et sont reprogrammées
/// après un redémarrage du téléphone.
class DeadlineReminders {
  static const _ch = MethodChannel('caraudit/safety');

  static Future<void> sync(VehicleCard c,
      String Function(String fr, [Map<String, Object>? a]) tr) async {
    try {
      for (final k in DeadlineKind.values) {
        for (final off in kReminderOffsets) {
          await _ch.invokeMethod(
              'cancelReminder', {'id': reminderId(c.vin, k, off)});
        }
      }
      final plan = planReminders(c, tr: tr);
      if (plan.isEmpty) return;
      await _ch.invokeMethod('notifPermission');
      for (final r in plan) {
        await _ch.invokeMethod('scheduleReminder', {
          'id': r.id,
          'at': r.at.millisecondsSinceEpoch,
          'title': r.title,
          'body': r.body,
        });
      }
    } on MissingPluginException {
      // Tests / plateformes sans le canal natif.
    } catch (e) {
      debugPrint('reminders: $e');
    }
  }
}

/// Rappel du contrôle du mois (pression des pneus, niveaux, batterie),
/// 30 jours après le dernier contrôle, à 9 h.
class CareReminders {
  static const _ch = MethodChannel('caraudit/safety');

  static String id(String vin) => '${vin}_care_monthly';

  static DateTime nextAt(DateTime lastCheck) =>
      DateTime(lastCheck.year, lastCheck.month, lastCheck.day + 30, 9);

  static Future<void> schedule(String vin, String name, DateTime lastCheck,
      String Function(String fr, [Map<String, Object>? a]) tr) async {
    try {
      await _ch.invokeMethod('cancelReminder', {'id': id(vin)});
      await _ch.invokeMethod('notifPermission');
      await _ch.invokeMethod('scheduleReminder', {
        'id': id(vin),
        'at': nextAt(lastCheck).millisecondsSinceEpoch,
        'title': tr('Contrôle du mois'),
        'body':
            '$name · ${tr('Pression des pneus, niveaux, feux et batterie : 5 minutes pour garder ta voiture en forme.')}',
      });
    } on MissingPluginException {
      // Tests / plateformes sans le canal natif.
    } catch (e) {
      debugPrint('care reminder: $e');
    }
  }
}

/// Rappels de fin d'essai du carnet : J-7, J-3 et dernier jour, à 9 h.
class TrialReminders {
  static const _ch = MethodChannel('caraudit/safety');
  static const offsets = [7, 3, 0];

  static List<PlannedReminder> plan(DateTime trialEnd,
      {required String Function(String fr, [Map<String, Object>? a]) tr,
      DateTime? now}) {
    final n = now ?? DateTime.now();
    return [
      for (final off in offsets)
        if (DateTime(trialEnd.year, trialEnd.month, trialEnd.day - off, 9)
            .isAfter(n))
          PlannedReminder(
            'carnet_trial_$off',
            DateTime(trialEnd.year, trialEnd.month, trialEnd.day - off, 9),
            off == 0
                ? tr("Dernier jour d'essai du carnet")
                : tr("Essai du carnet : encore {n} jours", {'n': off}),
            tr('Abonnement carnet : 500 DA par an pour 2 véhicules. Ton historique est conservé, et le suivi des pleins reste gratuit.'),
          ),
    ];
  }

  static Future<void> sync(DateTime? trialEnd,
      String Function(String fr, [Map<String, Object>? a]) tr) async {
    try {
      for (final off in offsets) {
        await _ch.invokeMethod('cancelReminder', {'id': 'carnet_trial_$off'});
      }
      if (trialEnd == null) return;
      for (final r in plan(trialEnd, tr: tr)) {
        await _ch.invokeMethod('scheduleReminder', {
          'id': r.id,
          'at': r.at.millisecondsSinceEpoch,
          'title': r.title,
          'body': r.body,
        });
      }
    } on MissingPluginException {
      // Tests / plateformes sans le canal natif.
    } catch (e) {
      debugPrint('trial reminders: $e');
    }
  }
}
