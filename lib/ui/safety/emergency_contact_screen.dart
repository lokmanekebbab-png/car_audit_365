import 'package:caraudit/api/credits/credits_api.dart';
import 'package:caraudit/constants/app_theme.dart';
import 'package:caraudit/l10n/l10n.dart';
import 'package:caraudit/report/car_report.dart';
import 'package:caraudit/safety/safety_service.dart';
import 'package:caraudit/safety/sos.dart';
import 'package:caraudit/ui/safety/fall_alert_screen.dart';
import 'package:caraudit/ui/widgets/ca_widgets.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Message qui prévient la personne qu'elle a été choisie comme contact
/// d'urgence (elle sait ainsi pourquoi elle pourrait recevoir une alerte).
const kSosInviteSms =
    "CarAudit365 : je t'ai choisi comme contact d'urgence. Si mon telephone "
    'detecte un choc violent ou une chute et que je ne reponds pas, tu '
    'recevras un SMS avec ma position GPS et un lien vers des photos (valable '
    '7 jours). Appelle-moi, puis le 14 ou le 17 si je ne reponds pas.';

/// Choix du contact d'urgence et consentements (loi 18-07).
class EmergencyContactScreen extends ConsumerStatefulWidget {
  final SosNative native;
  final SafetyService safety;
  const EmergencyContactScreen(
      {super.key,
      this.native = const SosNative(),
      this.safety = const SafetyService()});

  @override
  ConsumerState<EmergencyContactScreen> createState() =>
      _EmergencyContactScreenState();
}

class _EmergencyContactScreenState
    extends ConsumerState<EmergencyContactScreen> {
  final _form = GlobalKey<FormState>();
  late final EmergencyContact? _initial = ref.read(emergencyContactProvider);
  late final _name = TextEditingController(text: _initial?.name ?? '');
  late final _phone = TextEditingController(text: _initial?.phone ?? '');
  late bool _autoSms = _initial?.autoSms ?? true;
  late bool _photos = _initial?.photos ?? true;
  late bool _background = _initial?.background ?? true;
  bool _batteryWarn = false;

  /// iPhone : iOS interdit l'envoi de SMS sans appui sur « Envoyer », les
  /// photos sans aperçu et la surveillance appli fermée.
  bool get _ios => defaultTargetPlatform == TargetPlatform.iOS;

  @override
  void initState() {
    super.initState();
    widget.native.batteryOptimized().then((v) {
      if (mounted) setState(() => _batteryWarn = v);
    });
  }

  late bool _consent = _initial != null;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  void _snack(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    if (!_consent) {
      _snack(context.tr('Coche la case de consentement pour continuer.'));
      return;
    }
    setState(() => _saving = true);
    final c = EmergencyContact(
      name: _name.text.trim(),
      phone: normalizePhone(_phone.text)!,
      autoSms: _autoSms && !_ios,
      photos: _photos && !_ios,
      background: _background && !_ios,
      consentAt: DateTime.now(),
    );
    final granted =
        await widget.native.requestPermissions(sms: _autoSms, camera: _photos);
    await ref.read(emergencyContactProvider.notifier).save(c);
    await _syncBackground(c);
    if (!mounted) return;
    setState(() => _saving = false);
    final missing = [
      if (_autoSms && granted['sms'] == false) context.tr('SMS'),
      if (_photos && granted['camera'] == false) context.tr('caméra'),
      if (granted['location'] == false) context.tr('position'),
    ];
    _snack(missing.isEmpty
        ? context.tr("Contact d'urgence enregistré.")
        : context.tr(
            'Contact enregistré, mais permission refusée : {p}. Tu peux la donner dans les réglages du téléphone.',
            {'p': missing.join(', ')}));
  }

  /// Démarre ou arrête la surveillance appli fermée (service Android).
  Future<void> _syncBackground(EmergencyContact? c) async {
    final api = ref.read(sosApiProvider);
    String? key;
    if (c != null && c.background && c.photos && api != null) {
      try {
        key = await api.createKey().timeout(const Duration(seconds: 15));
      } catch (_) {
        key = null;
      }
    } else if (api != null) {
      try {
        await api.revokeKey().timeout(const Duration(seconds: 15));
      } catch (_) {}
    }
    await widget.native.configure(c, key: key, apiUrl: ApiEndpoint.candidates.join(','));
  }

  Future<void> _invite() async {
    final c = ref.read(emergencyContactProvider);
    if (c == null) return;
    final r =
        c.autoSms ? await widget.native.sendSms(c.phone, kSosInviteSms) : '';
    if (r == 'sent') {
      if (mounted) {
        _snack(context.tr('SMS envoyé à {name}.', {'name': c.name}));
      }
      return;
    }
    final ok = await widget.safety.sms(kSosInviteSms, number: c.phone);
    if (!ok && mounted) {
      _snack(context.tr("Aucune application disponible pour cette action."));
    }
  }

  Future<void> _remove() async {
    final c = ref.read(emergencyContactProvider);
    if (c == null) return;
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ctx.tr("Supprimer le contact d'urgence ?")),
        content: Text(ctx.tr(
            "{name} ne sera plus prévenu en cas de choc et la surveillance appli fermée s'arrête. Ton consentement est retiré.",
            {'name': c.name})),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(ctx.tr('Annuler'))),
          TextButton(
              key: const Key('sos-remove-confirm'),
              style: TextButton.styleFrom(foregroundColor: CaTheme.danger),
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(ctx.tr('Supprimer'))),
        ],
      ),
    );
    if (yes != true) return;
    await ref.read(emergencyContactProvider.notifier).clear();
    await _syncBackground(null);
    if (!mounted) return;
    setState(() {
      _name.clear();
      _phone.clear();
      _consent = false;
      _autoSms = true;
      _photos = true;
      _background = true;
    });
    _snack(context.tr("Contact d'urgence supprimé."));
  }

  @override
  Widget build(BuildContext context) {
    final saved = ref.watch(emergencyContactProvider);
    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr("Contact d'urgence")),
        actions: [
          if (saved != null)
            IconButton(
              key: const Key('sos-remove-top'),
              tooltip: context.tr("Supprimer le contact d'urgence"),
              icon: const Icon(Icons.delete_outline),
              onPressed: _remove,
            ),
        ],
      ),
      body: Form(
        key: _form,
        child: ListView(padding: const EdgeInsets.all(16), children: [
          Callout(
            level: ReportLevel.unknown,
            title: context.tr('Comment ça marche ?'),
            body: context.tr(
                "Si le téléphone détecte une chute ou un choc violent pendant que l'application est ouverte, l'écran « Tout va bien ? » s'affiche 30 secondes. Sans réponse, ton contact reçoit un SMS avec ta position GPS et un lien vers une photo de la caméra avant et de la caméra arrière. Si tu réponds « Je vais bien », rien n'est envoyé."),
          ),
          const SizedBox(height: 16),
          TextFormField(
            key: const Key('sos-name'),
            controller: _name,
            textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(
                labelText: context.tr('Nom du contact'),
                prefixIcon: const Icon(Icons.person_outline)),
            validator: (v) => (v == null || v.trim().isEmpty)
                ? context.tr('Indique un nom.')
                : null,
          ),
          const SizedBox(height: 12),
          TextFormField(
            key: const Key('sos-phone'),
            controller: _phone,
            keyboardType: TextInputType.phone,
            decoration: InputDecoration(
                labelText: context.tr('Numéro de téléphone'),
                hintText: '05 / 06 / 07 …',
                prefixIcon: const Icon(Icons.phone_outlined)),
            validator: (v) => normalizePhone(v ?? '') == null
                ? context.tr('Numéro invalide (ex. 0661 23 45 67).')
                : null,
          ),
          const SizedBox(height: 8),
          if (_ios)
            Text(
                context.tr(
                    "Sur iPhone, l'alerte ouvre un SMS pré-rempli avec ta position : il suffit d'appuyer sur Envoyer. iOS ne permet pas l'envoi automatique ni la surveillance quand l'application est fermée."),
                style: TextStyle(color: context.muted, fontSize: 13)),
          if (!_ios) ...[
            SwitchListTile(
              key: const Key('sos-auto'),
              contentPadding: EdgeInsets.zero,
              title: Text(context.tr('Envoyer le SMS automatiquement')),
              subtitle: Text(context.tr(
                  "Sinon, l'application SMS s'ouvre avec le message et il faut appuyer sur Envoyer.")),
              value: _autoSms,
              onChanged: (v) => setState(() => _autoSms = v),
            ),
            SwitchListTile(
              key: const Key('sos-photos'),
              contentPadding: EdgeInsets.zero,
              title: Text(context.tr('Joindre les photos avant et arrière')),
              subtitle: Text(context.tr(
                  'Nécessite un compte Google connecté et Internet. Photos visibles par lien privé, supprimées après 7 jours.')),
              value: _photos,
              onChanged: (v) => setState(() => _photos = v),
            ),
            SwitchListTile(
              key: const Key('sos-background'),
              contentPadding: EdgeInsets.zero,
              title: Text(context.tr("Aussi quand l'application est fermée")),
              subtitle: Text(context.tr(
                  "Une notification discrète reste affichée tant que la surveillance est active (obligatoire sur Android). Après un redémarrage du téléphone, ouvre l'application une fois.")),
              value: _background,
              onChanged: (v) => setState(() => _background = v),
            ),
            if (_background && _batteryWarn)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: OutlinedButton.icon(
                  key: const Key('sos-battery'),
                  icon: const Icon(Icons.battery_alert_outlined),
                  label: Text(context
                      .tr("Autoriser l'appli en arrière-plan (batterie)")),
                  onPressed: () async {
                    await widget.native.openBatterySettings();
                    final v = await widget.native.batteryOptimized();
                    if (mounted) setState(() => _batteryWarn = v);
                  },
                ),
              ),
          ],
          const SizedBox(height: 4),
          CheckboxListTile(
            key: const Key('sos-consent'),
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            value: _consent,
            onChanged: (v) => setState(() => _consent = v ?? false),
            title: Text(
              context.tr(
                  "J'accepte qu'en cas d'alerte sans réponse, ma position et ces photos soient transmises uniquement à ce contact (loi 18-07). J'ai informé cette personne."),
              style: const TextStyle(fontSize: 13.5),
            ),
          ),
          const SizedBox(height: 12),
          ElevatedButton(
            key: const Key('sos-save'),
            onPressed: _saving ? null : _save,
            child: Text(context.tr('Enregistrer')),
          ),
          if (saved != null) ...[
            const SizedBox(height: 18),
            Text(context.tr("Tester l'alerte"),
                style: const TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            Text(context.tr(
                "Simule un choc sans faire tomber le téléphone. {name} reçoit un vrai SMS marqué « TEST, rien de grave ».",
                {'name': saved.name})),
            const SizedBox(height: 8),
            ElevatedButton.icon(
              key: const Key('sos-test'),
              icon: const Icon(Icons.play_arrow_rounded),
              label: Text(context.tr("Tester l'alerte (appli ouverte)")),
              onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                  fullscreenDialog: true,
                  builder: (_) =>
                      const FallAlertScreen(seconds: 10, test: true))),
            ),
            if (saved.background && !_ios) ...[
              const SizedBox(height: 8),
              OutlinedButton.icon(
                key: const Key('sos-test-bg'),
                icon: const Icon(Icons.notifications_active_outlined),
                label: Text(context.tr("Tester l'alerte appli fermée")),
                onPressed: () async {
                  final ok = await widget.native.testBackground();
                  if (!mounted) return;
                  _snack(ok
                      ? context.tr(
                          "Ferme l'application maintenant : la notification d'alerte arrive dans 10 secondes.")
                      : context.tr(
                          "La surveillance appli fermée n'est pas active. Vérifie les permissions (position, notifications)."));
                },
              ),
            ],
            const SizedBox(height: 10),
            OutlinedButton.icon(
              key: const Key('sos-invite'),
              icon: const Icon(Icons.sms_outlined),
              label: Text(
                  context.tr('Prévenir {name} par SMS', {'name': saved.name})),
              onPressed: _invite,
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              key: const Key('sos-remove'),
              style: OutlinedButton.styleFrom(
                  foregroundColor: CaTheme.danger,
                  side: const BorderSide(color: CaTheme.danger)),
              icon: const Icon(Icons.delete_outline),
              label: Text(context.tr("Supprimer le contact d'urgence")),
              onPressed: _remove,
            ),
          ],
        ]),
      ),
    );
  }
}
