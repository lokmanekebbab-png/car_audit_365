import 'dart:convert';
import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:caraudit/api/credits/credits_api.dart';
import 'package:caraudit/auth/auth_service.dart';
import 'package:caraudit/constants/app_theme.dart';
import 'package:caraudit/diagnostic/diag_api.dart';
import 'package:caraudit/diagnostic/diag_history.dart';
import 'package:caraudit/diagnostic/diag_models.dart';
import 'package:caraudit/diagnostic/engine_recorder.dart';
import 'package:caraudit/helpers/rear_camera.dart';
import 'package:caraudit/helpers/web/web_bridge.dart';
import 'package:caraudit/l10n/l10n.dart';
import 'package:caraudit/maintenance/maintenance_model.dart';
import 'package:caraudit/maintenance/maintenance_repository.dart';
import 'package:caraudit/report/car_report.dart' show formatDate;
import 'package:caraudit/report/offers.dart';
import 'package:caraudit/ui/diagnostic/diag_result_view.dart';
import 'package:caraudit/ui/maintenance/garage_paywall.dart';
import 'package:caraudit/ui/maintenance/vehicle_form_screen.dart';
import 'package:caraudit/ui/payment/chargily_payment.dart';
import 'package:image_picker/image_picker.dart' show XFile;
import 'package:caraudit/ui/widgets/path_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';

typedef DiagStatus = ({int credits, bool welcome, bool free});

/// Diagnostic IA côté serveur : crédits, diagnostic offert, mode gratuit.
/// En cas d'erreur, on laisse essayer : le serveur décide.
final diagStatusProvider = FutureProvider.autoDispose<DiagStatus?>((ref) async {
  final api = ref.watch(creditsApiProvider);
  final user = ref.watch(authUserProvider).valueOrNull;
  if (api == null || user == null) return null;
  try {
    return await api.diagStatus();
  } catch (_) {
    return null;
  }
});

/// Photo redimensionnée et convertie en JPEG (format attendu par le serveur).
Uint8List? _toJpeg(Uint8List bytes) {
  final im = img.decodeImage(bytes);
  if (im == null) return null;
  final big = math.max(im.width, im.height);
  final out = big > 1280
      ? img.copyResize(im,
          width: im.width >= im.height ? 1280 : null,
          height: im.height > im.width ? 1280 : null)
      : im;
  return Uint8List.fromList(img.encodeJpg(out, quality: 75));
}

/// Diagnostic de panne par IA : le conducteur décrit ce qui se passe
/// (symptômes, texte, photos, son du moteur), l'IA pose quelques questions
/// puis donne les causes probables, l'urgence et une fiche pour le garagiste.
/// Réservé aux véhicules dont le carnet est payé ; 1 crédit par diagnostic.
class DiagnosticScreen extends ConsumerStatefulWidget {
  final String? vin;
  const DiagnosticScreen({super.key, this.vin});

  @override
  ConsumerState<DiagnosticScreen> createState() => _DiagnosticScreenState();
}

enum _Step { form, loading, questions, result }

class _DiagnosticScreenState extends ConsumerState<DiagnosticScreen> {
  static const _maxSeconds = 30;

  /// VIN d'un véhicule du carnet, ou '' : véhicule non précisé.
  String? _vin;
  final _make = TextEditingController();
  final _model = TextEditingController();
  final _year = TextEditingController();
  final _km = TextEditingController();
  final _symptoms = <String>{};
  final _text = TextEditingController();
  final _photos = <String>[]; // chemins JPEG
  String? _audioPath;
  int _audioMs = 0;
  bool _recording = false;
  double _level = 0;
  int _recElapsed = 0;
  Timer? _recTimer;

  _Step _step = _Step.form;
  String? _session;
  String _audioNotes = '';
  int _round = 0;
  List<DiagQuestion> _questions = const [];
  final _answers = <DiagAnswer>[];
  final _picked = <int, String>{};
  final _other = <int, TextEditingController>{};
  DiagRecord? _record;
  String? _error;

  @override
  void initState() {
    super.initState();
    _vin = widget.vin;
  }

  @override
  void dispose() {
    _recTimer?.cancel();
    if (_recording) const EngineRecorder().stop(cancel: true);
    _text.dispose();
    _make.dispose();
    _model.dispose();
    _year.dispose();
    _km.dispose();
    for (final c in _other.values) {
      c.dispose();
    }
    super.dispose();
  }

  // ------------------------------------------------------------ médias

  Future<void> _addPhoto(ImageSource source) async {
    if (_photos.length >= 3) return;
    final f =
        await RearCamera.pick(source: source, maxWidth: 1600, imageQuality: 85);
    if (f == null) return;
    final jpg = await compute(_toJpeg, await f.readAsBytes());
    if (jpg == null || !mounted) return;
    if (kIsWeb) {
      // Site web : pas de dossier temporaire, la photo reste en mémoire.
      setState(
          () => _photos.add('data:image/jpeg;base64,${base64Encode(jpg)}'));
      return;
    }
    final dir = Directory.systemTemp;
    final out =
        File('${dir.path}/diag_${DateTime.now().millisecondsSinceEpoch}.jpg');
    await out.writeAsBytes(jpg);
    setState(() => _photos.add(out.path));
  }

  Future<void> _toggleRecord() async {
    const rec = EngineRecorder();
    if (_recording) {
      _recTimer?.cancel();
      final r = await rec.stop();
      setState(() {
        _recording = false;
        _level = 0;
        if (r != null) {
          _audioPath = r.path;
          _audioMs = r.ms;
        }
      });
      return;
    }
    final ok = await rec.start(maxSeconds: _maxSeconds);
    if (!mounted) return;
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(context.tr(kIsWeb
              ? 'Micro indisponible : autorise le micro dans le navigateur.'
              : 'Micro indisponible : autorise le micro dans les réglages du téléphone.'))));
      return;
    }
    setState(() {
      _recording = true;
      _recElapsed = 0;
      _audioPath = null;
    });
    final started = DateTime.now();
    _recTimer = Timer.periodic(const Duration(milliseconds: 150), (_) async {
      final l = await rec.level();
      if (!mounted) return;
      setState(() {
        _level = l.level;
        _recElapsed = DateTime.now().difference(started).inSeconds;
      });
      if (!l.running && _recording) _toggleRecord(); // durée max atteinte
    });
  }

  Future<void> _playAudio() async {
    final p = _audioPath;
    if (p == null) return;
    if (kIsWeb) return WebBridge.playAudio(p);
    try {
      await const MethodChannel('caraudit/safety').invokeMethod<bool>(
          'playAudio', {'bytes': await File(p).readAsBytes()});
    } catch (_) {}
  }

  // --------------------------------------------------------- serveur

  DiagCar _car(VehicleCard? c) {
    if (c == null) {
      String? t(TextEditingController x) =>
          x.text.trim().isEmpty ? null : x.text.trim();
      return DiagCar(
          make: t(_make),
          model: t(_model),
          year: int.tryParse(_year.text.trim()),
          km: int.tryParse(_km.text.replaceAll(RegExp(r'\D'), '')));
    }
    return _carOf(c);
  }

  DiagCar _carOf(VehicleCard? c) => DiagCar(
        vin: c?.vin,
        make: c?.make,
        model: c?.model,
        year: c?.year ?? c?.firstRegistration?.year,
        engine: c?.engine,
        fuel: c?.fuel,
        gearbox: c?.gearbox,
        km: c?.currentKm,
      );

  List<String> _history() {
    final entries = (ref.read(myMaintenanceProvider).valueOrNull ?? const [])
        .where((e) => e.vin == _vin)
        .toList()
      ..sort((a, b) => b.date.compareTo(a.date));
    return [
      for (final e in entries.take(15))
        '${formatDate(e.date)} · ${e.type.label} · ${e.mileage} km'
            '${(e.notes ?? '').isNotEmpty ? ' · ${e.notes}' : ''}'
    ];
  }

  Future<void> _send({bool finalAnswer = false}) async {
    final cards = ref.read(myVehiclesProvider).valueOrNull ?? const [];
    final card = (_vin ?? '').isEmpty
        ? null
        : cards.where((c) => c.vin == _vin).firstOrNull;
    final car = _car(card);
    final lang = context.lang.locale.languageCode;
    setState(() {
      _step = _Step.loading;
      _error = null;
    });
    try {
      final photos = [for (final p in _photos) await XFile(p).readAsBytes()];
      final audio = _session == null && _audioPath != null
          ? await XFile(_audioPath!).readAsBytes()
          : null;
      final reply = await ref.read(diagApiProvider).ask(
            lang: lang,
            car: car,
            session: _session,
            history: _history(),
            symptoms: _symptoms.toList(),
            text: _text.text.trim(),
            answers: _answers,
            photos: photos,
            audio: audio,
            audioNotes: _audioNotes,
            round: _round,
            finalAnswer: finalAnswer,
          );
      if (!mounted) return;
      _session = reply.session ?? _session;
      _audioNotes =
          reply.audioNotes.isNotEmpty ? reply.audioNotes : _audioNotes;
      if (_round == 0) ref.invalidate(diagStatusProvider);
      if (reply.result != null) {
        final r = DiagRecord(
          id: '${DateTime.now().millisecondsSinceEpoch}',
          at: DateTime.now(),
          car: car,
          symptoms: _symptoms.toList(),
          text: _text.text.trim(),
          answers: List.of(_answers),
          result: reply.result!,
          photos: List.of(_photos),
          audioPath: _audioPath,
          audioNotes: _audioNotes,
        );
        await DiagHistory.add(r);
        ref.invalidate(diagHistoryProvider);
        if (!mounted) return;
        setState(() {
          _record = r;
          _step = _Step.result;
        });
      } else {
        setState(() {
          _questions = reply.questions;
          _picked.clear();
          _step = _Step.questions;
          _round++;
        });
      }
    } on DiagException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = _errorText(e.code);
        // Code précis pour comprendre la panne (ex. gemini : http_429…).
        if (!_knownCodes.contains(e.code)) {
          _error = '${_error!}\n[${e.code}]'
              '${e.detail.isEmpty ? '' : '\n${e.detail}'}';
        }
        _step = _questions.isEmpty ? _Step.form : _Step.questions;
        if (e.code == 'session_expired') {
          _session = null;
          _step = _Step.form;
        }
      });
      if (e.code == 'no_diag_credits' || e.code == 'carnet_required') {
        ref.invalidate(diagStatusProvider);
        ref.invalidate(garageQuotaProvider);
      }
    }
  }

  static const _knownCodes = {
    'login_required',
    'carnet_required',
    'no_diag_credits',
    'too_many',
    'session_expired',
    'diag_not_configured',
    'too_large',
    'network',
  };

  String _errorText(String code) => context.tr(switch (code) {
        'login_required' => 'Connecte-toi pour utiliser le diagnostic.',
        'carnet_required' =>
          'Le diagnostic IA est réservé aux véhicules avec le carnet payant.',
        'no_diag_credits' =>
          'Tu n’as plus de diagnostic. Achètes-en pour continuer.',
        'too_many' => 'Limite atteinte pour aujourd’hui. Réessaie demain.',
        'session_expired' => 'Ce diagnostic a expiré. Recommence-le.',
        'diag_not_configured' =>
          'Le diagnostic IA n’est pas encore activé sur le serveur.',
        'too_large' =>
          'Photos ou son trop lourds. Retire une photo et réessaie.',
        'network' =>
          'Pas de connexion au serveur. Vérifie Internet et réessaie.',
        _ => 'Le diagnostic n’a pas pu aboutir. Réessaie dans un instant.',
      });

  void _continue() {
    for (var i = 0; i < _questions.length; i++) {
      final other = _other[i]?.text.trim() ?? '';
      final a = other.isNotEmpty ? other : _picked[i];
      if (a != null && a.isNotEmpty)
        _answers.add(DiagAnswer(_questions[i].q, a));
    }
    _send();
  }

  // -------------------------------------------------------------- vue

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authUserProvider).valueOrNull;
    return PopScope(
      canPop: _step != _Step.loading,
      child: Scaffold(
        appBar: AppBar(
          title: Text(context.tr('Diagnostic IA')),
          actions: [
            IconButton(
              key: const Key('diag-history'),
              tooltip: context.tr('Mes diagnostics'),
              icon: const Icon(Icons.history),
              onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const DiagHistoryScreen())),
            ),
          ],
        ),
        body: SafeArea(
          child: user == null
              ? _centered(
                  context.tr('Connecte-toi pour utiliser le diagnostic.'))
              : switch (_step) {
                  _Step.form => _form(context),
                  _Step.loading => _loading(context),
                  _Step.questions => _questionsView(context),
                  _Step.result => ListView(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                      children: [
                        DiagResultView(record: _record!),
                        if ((_record!.car.vin ?? '').isEmpty) ...[
                          const SizedBox(height: 16),
                          FilledButton.tonalIcon(
                            key: const Key('diag-add-car'),
                            style: FilledButton.styleFrom(
                                minimumSize: const Size.fromHeight(48)),
                            onPressed: () => Navigator.of(context).push(
                                MaterialPageRoute(
                                    builder: (_) => VehicleFormScreen(
                                        prefill: VehicleCard(
                                            vin: '',
                                            createdAt: DateTime.now(),
                                            make: _record!.car.make,
                                            model: _record!.car.model,
                                            year: _record!.car.year,
                                            currentKm: _record!.car.km)))),
                            icon: const Icon(Icons.garage_outlined),
                            label: Text(
                                context.tr('Ajouter mon véhicule au carnet')),
                          ),
                          const SizedBox(height: 4),
                          Text(
                              context.tr(
                                  'Avec ta voiture dans le carnet, les prochains diagnostics tiennent compte du modèle, du moteur et de l’entretien.'),
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                  color: context.muted, fontSize: 12)),
                        ],
                        const SizedBox(height: 16),
                        OutlinedButton.icon(
                          onPressed: () => Navigator.of(context)
                              .pushReplacement(MaterialPageRoute(
                                  builder: (_) => DiagnosticScreen(vin: _vin))),
                          icon: const Icon(Icons.refresh),
                          label: Text(context.tr('Nouveau diagnostic')),
                        ),
                      ],
                    ),
                },
        ),
      ),
    );
  }

  Widget _centered(String s) => Center(
      child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(s, textAlign: TextAlign.center)));

  Widget _loading(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 20),
            Text(context.tr('Analyse en cours…'),
                style: const TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 6),
            Text(
                context.tr(
                    'L’IA étudie ta description, les photos et le son. Cela peut prendre jusqu’à une minute.'),
                textAlign: TextAlign.center,
                style: TextStyle(color: context.muted)),
          ]),
        ),
      );

  Widget _safetyBanner(BuildContext context) => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
            color: CaTheme.danger.withOpacity(.10),
            borderRadius: BorderRadius.circular(12)),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Icon(Icons.warning_amber_rounded, color: CaTheme.danger),
          const SizedBox(width: 10),
          Expanded(
              child: Text(context.tr(
                  'Fumée, odeur d’essence, freins qui lâchent ou voyant rouge : arrête-toi en sécurité, coupe le moteur et appelle une dépanneuse (Protection civile : 14).'))),
        ]),
      );

  Widget _form(BuildContext context) {
    final cards = ref.watch(myVehiclesProvider);
    final quota = ref.watch(garageQuotaProvider).valueOrNull;
    final status = ref.watch(diagStatusProvider).valueOrNull;
    final list = cards.valueOrNull ?? const <VehicleCard>[];
    if (cards.isLoading && !cards.hasValue) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_vin == null || (_vin!.isNotEmpty && !list.any((c) => c.vin == _vin))) {
      _vin = list.isNotEmpty ? list.first.vin : '';
    }
    final fromCarnet = _vin!.isNotEmpty;
    final hasInput = _symptoms.isNotEmpty ||
        _text.text.trim().isNotEmpty ||
        _photos.isNotEmpty ||
        _audioPath != null;

    Widget access() {
      if (status == null) return const SizedBox.shrink();
      if (status.free) {
        return _note(Icons.card_giftcard,
            context.tr('Diagnostic gratuit pendant la version d’essai.'));
      }
      if (status.welcome) {
        return _note(Icons.card_giftcard,
            context.tr('Ton premier diagnostic est offert.'));
      }
      if (!fromCarnet || !(quota?.isPaid(_vin!) ?? false)) {
        return _paywallCarnet(context, fromCarnet);
      }
      return _creditsLine(context, status.credits);
    }

    Widget opt(TextEditingController c, String label, {bool number = false}) =>
        Expanded(
          child: TextField(
            controller: c,
            keyboardType: number ? TextInputType.number : TextInputType.text,
            decoration: InputDecoration(
                isDense: true,
                border: const OutlineInputBorder(),
                labelText: label),
          ),
        );

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      children: [
        _safetyBanner(context),
        const SizedBox(height: 16),
        _label(context.tr('Véhicule')),
        DropdownButtonFormField<String>(
          key: const Key('diag-car'),
          value: _vin,
          isExpanded: true,
          items: [
            for (final c in list)
              DropdownMenuItem(
                  value: c.vin,
                  child: Text(c.title.isEmpty ? c.vin : c.title,
                      overflow: TextOverflow.ellipsis)),
            DropdownMenuItem(
                value: '',
                child: Text(context.tr('Autre véhicule / ne pas préciser'),
                    overflow: TextOverflow.ellipsis)),
          ],
          onChanged: (v) => setState(() => _vin = v),
        ),
        if (!fromCarnet) ...[
          const SizedBox(height: 8),
          Text(
              context.tr(
                  'Facultatif : la marque, le modèle et le kilométrage aident l’IA.'),
              style: TextStyle(color: context.muted, fontSize: 13)),
          const SizedBox(height: 8),
          Row(children: [
            opt(_make, context.tr('Marque')),
            const SizedBox(width: 8),
            opt(_model, context.tr('Modèle')),
          ]),
          const SizedBox(height: 8),
          Row(children: [
            opt(_year, context.tr('Année'), number: true),
            const SizedBox(width: 8),
            opt(_km, context.tr('Kilométrage'), number: true),
          ]),
        ],
        const SizedBox(height: 12),
        access(),
        const SizedBox(height: 16),
        _label(context.tr('Que se passe-t-il ?')),
        Wrap(spacing: 8, runSpacing: 4, children: [
          for (final e in kDiagSymptoms.entries)
            FilterChip(
              label: Text(context.tr(e.value)),
              selected: _symptoms.contains(e.key),
              onSelected: (v) => setState(
                  () => v ? _symptoms.add(e.key) : _symptoms.remove(e.key)),
            ),
        ]),
        const SizedBox(height: 12),
        TextField(
          key: const Key('diag-text'),
          controller: _text,
          maxLines: 4,
          maxLength: 1500,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            border: const OutlineInputBorder(),
            hintText: context.tr(
                'Décris la panne avec tes mots (français, arabe ou darija). Ex. : le moteur coupe d’un coup quand il fait chaud, puis redémarre après 10 minutes.'),
          ),
        ),
        const SizedBox(height: 8),
        _label(context.tr('Photos (facultatif, 3 au plus)')),
        Text(
            context
                .tr('Voyant du tableau de bord, fuite, fumée, pièce abîmée…'),
            style: TextStyle(color: context.muted, fontSize: 13)),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (var i = 0; i < _photos.length; i++)
            Stack(children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: PathImage(_photos[i],
                    width: 92, height: 92, fit: BoxFit.cover),
              ),
              Positioned(
                right: 0,
                top: 0,
                child: IconButton.filledTonal(
                  visualDensity: VisualDensity.compact,
                  iconSize: 16,
                  onPressed: () => setState(() => _photos.removeAt(i)),
                  icon: const Icon(Icons.close),
                ),
              ),
            ]),
          if (_photos.length < 3) ...[
            _square(context, Icons.photo_camera_outlined, context.tr('Photo'),
                () => _addPhoto(ImageSource.camera)),
            _square(context, Icons.photo_library_outlined,
                context.tr('Galerie'), () => _addPhoto(ImageSource.gallery)),
          ],
        ]),
        const SizedBox(height: 16),
        _label(context.tr('Son du moteur (facultatif)')),
        Text(
            context.tr(
                'Moteur allumé, capot ouvert si possible, téléphone à 30 cm du moteur (jamais près des pièces qui tournent). 15 à 30 secondes, sans parler.'),
            style: TextStyle(color: context.muted, fontSize: 13)),
        const SizedBox(height: 8),
        _recorder(context),
        if (_error != null) ...[
          const SizedBox(height: 12),
          Text(_error!, style: const TextStyle(color: CaTheme.danger)),
        ],
        const SizedBox(height: 20),
        FilledButton.icon(
          key: const Key('diag-start'),
          style: FilledButton.styleFrom(
              backgroundColor: CaTheme.yellow,
              foregroundColor: CaTheme.ink,
              minimumSize: const Size.fromHeight(52)),
          onPressed: hasInput && !_recording ? _send : null,
          icon: const Icon(Icons.auto_awesome),
          label: Text(context.tr('Lancer le diagnostic')),
        ),
        const SizedBox(height: 10),
        Text(
            context.tr(
                'Pré-diagnostic établi par intelligence artificielle : à confirmer par un professionnel.'),
            textAlign: TextAlign.center,
            style: TextStyle(color: context.muted, fontSize: 12)),
      ],
    );
  }

  Widget _label(String s) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(s,
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
      );

  Widget _square(BuildContext context, IconData icon, String label,
          VoidCallback onTap) =>
      InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Container(
          width: 92,
          height: 92,
          decoration: BoxDecoration(
              border: Border.all(color: context.muted.withOpacity(.4)),
              borderRadius: BorderRadius.circular(10)),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(icon),
            const SizedBox(height: 4),
            Text(label,
                style: const TextStyle(fontSize: 12),
                textAlign: TextAlign.center),
          ]),
        ),
      );

  Widget _recorder(BuildContext context) {
    final secs = (_audioMs / 1000).round();
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
          color: context.surfaceAlt, borderRadius: BorderRadius.circular(12)),
      child: Row(children: [
        IconButton.filled(
          key: const Key('diag-rec'),
          style: IconButton.styleFrom(
              backgroundColor: _recording ? CaTheme.danger : CaTheme.yellow,
              foregroundColor: _recording ? Colors.white : CaTheme.ink),
          onPressed: _toggleRecord,
          icon: Icon(_recording ? Icons.stop : Icons.mic),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _recording
              ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(context.tr('Enregistrement… {s} s / {max} s',
                      {'s': _recElapsed, 'max': _maxSeconds})),
                  const SizedBox(height: 6),
                  LinearProgressIndicator(
                      value: _level.clamp(0.02, 1.0), color: CaTheme.danger),
                ])
              : Text(_audioPath == null
                  ? context.tr('Appuie pour enregistrer le moteur')
                  : context.tr('Son enregistré ({s} s)', {'s': secs})),
        ),
        if (_audioPath != null && !_recording) ...[
          IconButton(
              tooltip: context.tr('Écouter'),
              onPressed: _playAudio,
              icon: const Icon(Icons.play_arrow)),
          IconButton(
              tooltip: context.tr('Supprimer'),
              onPressed: () => setState(() => _audioPath = null),
              icon: const Icon(Icons.delete_outline)),
        ],
      ]),
    );
  }

  Widget _note(IconData icon, String text) => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
            color: CaTheme.success.withOpacity(.12),
            borderRadius: BorderRadius.circular(12)),
        child: Row(children: [
          Icon(icon, color: CaTheme.success),
          const SizedBox(width: 10),
          Expanded(
              child: Text(text,
                  style: const TextStyle(fontWeight: FontWeight.w600))),
        ]),
      );

  Widget _paywallCarnet(BuildContext context, bool fromCarnet) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
            color: CaTheme.yellow.withOpacity(.18),
            borderRadius: BorderRadius.circular(12)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(context.tr('Réservé au carnet payant'),
              style: const TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          Text(context.tr(
              'Abonne-toi au carnet ({price} par an pour {n} véhicules) : ton premier diagnostic IA est offert.',
              {'price': formatDa(kGaragePriceDa), 'n': kGarageVehiclesPerSub})),
          const SizedBox(height: 10),
          if (!fromCarnet)
            Text(
                context.tr(
                    'Ajoute d’abord ta voiture dans le carnet d’entretien : l’IA s’appuie sur le modèle, le moteur et l’historique.'),
                style: TextStyle(color: context.muted, fontSize: 13))
          else
            FilledButton(
              key: const Key('diag-pay-carnet'),
              onPressed: () async {
                final ok = await askGarageUpgrade(context, ref, _vin!);
                ref.invalidate(garageQuotaProvider);
                if (ok) ref.invalidate(diagStatusProvider);
              },
              child: Text(context.tr('S’abonner au carnet')),
            ),
        ]),
      );

  Widget _creditsLine(BuildContext context, int n) => Row(children: [
        const Icon(Icons.auto_awesome, size: 20),
        const SizedBox(width: 8),
        Expanded(
            child: Text(context.tr('{n} diagnostic(s) disponible(s)', {'n': n}),
                style: const TextStyle(fontWeight: FontWeight.w600))),
        TextButton(
          key: const Key('diag-buy'),
          onPressed: () => _buy(context),
          child: Text(context.tr('Acheter')),
        ),
      ]);

  Future<void> _buy(BuildContext context) async {
    final n = await showModalBottomSheet<int>(
      context: context,
      builder: (c) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(c.tr('Crédits diagnostic IA'),
                style:
                    const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
          ),
          for (final e in kDiagOffers.entries)
            ListTile(
              key: Key('diag-offer-${e.key}'),
              leading: const Icon(Icons.auto_awesome),
              title: Text(c.tr('{n} diagnostic(s) IA', {'n': e.key})),
              trailing: Text(formatDa(e.value),
                  style: const TextStyle(
                      fontWeight: FontWeight.w700, fontSize: 16)),
              onTap: () => Navigator.pop(c, e.key),
            ),
          const SizedBox(height: 8),
        ]),
      ),
    );
    if (n == null || !context.mounted) return;
    await payDiagCredits(context, ref, n);
    ref.invalidate(diagStatusProvider);
  }

  Widget _questionsView(BuildContext context) => ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          Text(context.tr('Quelques questions pour affiner'),
              style:
                  const TextStyle(fontWeight: FontWeight.w700, fontSize: 18)),
          const SizedBox(height: 4),
          Text(context.tr('Touche la réponse qui correspond, ou écris-la.'),
              style: TextStyle(color: context.muted)),
          const SizedBox(height: 16),
          for (var i = 0; i < _questions.length; i++) ...[
            Text(_questions[i].q,
                style: const TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Wrap(spacing: 8, runSpacing: 4, children: [
              for (final o in _questions[i].options)
                ChoiceChip(
                  label: Text(o),
                  selected: _picked[i] == o,
                  onSelected: (v) =>
                      setState(() => v ? _picked[i] = o : _picked.remove(i)),
                ),
            ]),
            TextField(
              controller: _other.putIfAbsent(i, TextEditingController.new),
              decoration: InputDecoration(
                  isDense: true, hintText: context.tr('Autre réponse…')),
            ),
            const SizedBox(height: 20),
          ],
          if (_error != null) ...[
            Text(_error!, style: const TextStyle(color: CaTheme.danger)),
            const SizedBox(height: 12),
          ],
          FilledButton(
            key: const Key('diag-continue'),
            style: FilledButton.styleFrom(
                backgroundColor: CaTheme.yellow,
                foregroundColor: CaTheme.ink,
                minimumSize: const Size.fromHeight(50)),
            onPressed: _continue,
            child: Text(context.tr('Continuer')),
          ),
          TextButton(
            onPressed: () => _send(finalAnswer: true),
            child: Text(context.tr('Passer et voir le résultat')),
          ),
        ],
      );
}

/// Diagnostics précédents (gardés sur le téléphone).
class DiagHistoryScreen extends ConsumerWidget {
  const DiagHistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final list = ref.watch(diagHistoryProvider);
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Mes diagnostics'))),
      body: list.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => const SizedBox(),
        data: (items) => items.isEmpty
            ? Center(
                child: Text(context.tr('Aucun diagnostic pour le moment.')))
            : ListView.separated(
                itemCount: items.length,
                separatorBuilder: (_, __) => const Divider(height: 1),
                itemBuilder: (c, i) {
                  final r = items[i];
                  return ListTile(
                    leading: Icon(Icons.circle,
                        size: 14, color: diagUrgencyColor(r.result.urgency)),
                    title: Text(
                        r.result.causes.isNotEmpty
                            ? r.result.causes.first.title
                            : r.result.summary,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis),
                    subtitle: Text('${r.car.title} · ${formatDate(r.at)}'),
                    onTap: () => Navigator.of(context).push(MaterialPageRoute(
                        builder: (_) => Scaffold(
                              appBar: AppBar(
                                  title: Text(context.tr('Diagnostic IA')),
                                  actions: [
                                    IconButton(
                                      tooltip: context.tr('Supprimer'),
                                      icon: const Icon(Icons.delete_outline),
                                      onPressed: () async {
                                        await DiagHistory.remove(r.id);
                                        ref.invalidate(diagHistoryProvider);
                                        if (context.mounted)
                                          Navigator.pop(context);
                                      },
                                    ),
                                  ]),
                              body: ListView(
                                  padding:
                                      const EdgeInsets.fromLTRB(16, 8, 16, 32),
                                  children: [DiagResultView(record: r)]),
                            ))),
                  );
                },
              ),
      ),
    );
  }
}
