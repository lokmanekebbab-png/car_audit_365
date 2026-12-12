import 'package:caraudit/constants/app_theme.dart';
import 'package:caraudit/l10n/l10n.dart';
import 'package:caraudit/report/car_report.dart';
import 'package:caraudit/safety/safety_service.dart';
import 'package:caraudit/ui/widgets/ca_widgets.dart';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

/// Signaler un vol, un accident, un autre incident ou un véhicule recherché.
/// L'utilisateur appelle lui-même les secours ou envoie le message pré-rempli
/// (avec sa dernière position) : rien ne part automatiquement.
class IncidentScreen extends StatefulWidget {
  final IncidentType initialType;
  final String? vin;
  final String? vehicle;
  final List<String> stolenCountries;

  /// Ouvert après une chute ou un choc détecté.
  final bool afterFall;

  /// Pour les tests et captures : pas d'appel au GPS.
  final GeoResult? debugLocation;

  const IncidentScreen({
    super.key,
    this.initialType = IncidentType.theft,
    this.vin,
    this.vehicle,
    this.stolenCountries = const [],
    this.afterFall = false,
    this.debugLocation,
  });

  @override
  State<IncidentScreen> createState() => _IncidentScreenState();
}

class _IncidentScreenState extends State<IncidentScreen> {
  static const _safety = SafetyService();
  late IncidentType _type = widget.initialType;
  final _details = TextEditingController();
  final _plate = TextEditingController();
  GeoResult? _geo;
  bool _locating = false;

  /// Photos et vidéos de la scène (fichiers locaux).
  final List<SceneMedia> _media = [];
  static const _maxMedia = 6;

  @override
  void initState() {
    super.initState();
    if (widget.debugLocation != null) {
      _geo = widget.debugLocation;
    } else {
      _locate();
    }
  }

  @override
  void dispose() {
    _details.dispose();
    _plate.dispose();
    super.dispose();
  }

  Future<void> _locate() async {
    setState(() => _locating = true);
    final g = await _safety.location();
    if (mounted) {
      setState(() {
        _geo = g;
        _locating = false;
      });
    }
  }

  String _message() => buildIncidentMessage(
        type: _type,
        fix: _geo?.fix,
        vin: widget.vin,
        vehicle: widget.vehicle,
        plate: _plate.text.trim(),
        details: _details.text,
        stolenCountries: widget.stolenCountries,
      );

  String _sms() => buildIncidentSms(
        type: _type,
        fix: _geo?.fix,
        vin: widget.vin,
        plate: _plate.text.trim(),
        details: _details.text,
      );

  List<String> get _files => [for (final m in _media) m.path];

  Future<void> _capture(bool video) async {
    if (_media.length >= _maxMedia) return;
    try {
      final picker = ImagePicker();
      final f = video
          ? await picker.pickVideo(
              source: ImageSource.camera,
              maxDuration: const Duration(minutes: 1))
          : await picker.pickImage(
              source: ImageSource.camera, imageQuality: 80, maxWidth: 1920);
      if (f != null && mounted) {
        setState(() => _media.add(SceneMedia(f.path, video)));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(context.tr("Impossible d'ouvrir la caméra."))));
      }
    }
  }

  Future<void> _run(Future<bool> Function() action) async {
    final ok = await action();
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(
              context.tr("Aucune application disponible pour cette action."))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final wanted = _type == IncidentType.wanted;
    final numbers = switch (_type) {
      IncidentType.accident => [kCivilProtection, kPolice, kGendarmerie],
      _ => [kPolice, kGendarmerie, kPoliceGreen, kCivilProtection],
    };
    return Scaffold(
      appBar: AppBar(
          title: Text(context
              .tr(wanted ? 'Alerter les autorités' : 'Signaler un incident'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (wanted) ...[
            Callout(
              level: ReportLevel.warning,
              title: context.tr('Ce véhicule est signalé volé !'),
              body: context.tr(
                  "Ne t'approche pas du véhicule et ne confronte personne. Préviens la Police ou la Gendarmerie avec la position ci-dessous."),
            ),
            const SizedBox(height: 14),
          ],
          if (widget.afterFall) ...[
            Callout(
              level: ReportLevel.warning,
              title: context.tr('Chute ou choc détecté'),
              body: context.tr(
                  "Si tu es blessé ou en danger, appelle les secours. Sinon, tu peux envoyer ta position à un proche."),
            ),
            const SizedBox(height: 14),
          ],
          if (!wanted) ...[
            Text(context.tr('Type de signalement'),
                style: const TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final (IncidentType t, IconData i, String l) in [
                (IncidentType.theft, Icons.no_crash_outlined, 'Vol'),
                (IncidentType.accident, Icons.car_crash_outlined, 'Accident'),
                (IncidentType.other, Icons.report_outlined, 'Autre incident'),
              ])
                ChoiceChip(
                  avatar: Icon(i, size: 18),
                  label: Text(context.tr(l)),
                  selected: _type == t,
                  selectedColor: CaTheme.yellow,
                  labelStyle: TextStyle(color: _type == t ? CaTheme.ink : null),
                  onSelected: (_) => setState(() => _type = t),
                ),
            ]),
            const SizedBox(height: 18),
          ],
          Text(context.tr('Appeler les secours'),
              style: const TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          CaCard(
            padding: EdgeInsets.zero,
            child: Column(children: [
              for (final n in numbers)
                ListTile(
                  key: Key('dial-${n.number}'),
                  leading: CircleAvatar(
                    backgroundColor: CaTheme.danger.withOpacity(.12),
                    child: const Icon(Icons.call, color: CaTheme.danger),
                  ),
                  title: Text(context.tr(n.label),
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                  trailing: Text('\u2066${n.number}\u2069',
                      style: const TextStyle(
                          fontSize: 20, fontWeight: FontWeight.w800)),
                  onTap: () => _run(() => _safety.dial(n.number)),
                ),
            ]),
          ),
          const SizedBox(height: 18),
          Text(context.tr('Ta position'),
              style: const TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          _LocationCard(geo: _geo, locating: _locating, onRetry: _locate),
          const SizedBox(height: 18),
          if (widget.vin != null)
            InfoRow('VIN', widget.vin!)
          else
            TextField(
              controller: _plate,
              decoration: InputDecoration(
                  labelText: context.tr('Immatriculation ou VIN (facultatif)')),
            ),
          const SizedBox(height: 12),
          TextField(
            controller: _details,
            minLines: 2,
            maxLines: 5,
            decoration: InputDecoration(
                labelText: context.tr('Que se passe-t-il ? (facultatif)')),
          ),
          const SizedBox(height: 18),
          Text(context.tr('Photos / vidéos de la scène'),
              style: const TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          _MediaStrip(
            media: _media,
            canAdd: _media.length < _maxMedia,
            onPhoto: () => _capture(false),
            onVideo: () => _capture(true),
            onRemove: (m) => setState(() => _media.remove(m)),
          ),
          if (_media.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
                context.tr(
                    'Les photos et vidéos sont jointes à WhatsApp et au partage (pas au SMS).'),
                style: TextStyle(color: context.muted, fontSize: 12.5)),
          ],
          const SizedBox(height: 18),
          ElevatedButton.icon(
            key: const Key('send-whatsapp'),
            style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF25D366),
                foregroundColor: Colors.white),
            icon: const Icon(Icons.chat),
            label: Text(context.tr('Envoyer sur WhatsApp')),
            onPressed: () =>
                _run(() => _safety.whatsapp(_message(), files: _files)),
          ),
          const SizedBox(height: 10),
          ElevatedButton.icon(
            key: const Key('send-sms'),
            icon: const Icon(Icons.sms_outlined),
            label: Text(context.tr('Envoyer par SMS')),
            onPressed: () => _run(() => _safety.sms(_sms())),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            icon: const Icon(Icons.share_outlined),
            label: Text(context.tr('Partager le signalement')),
            onPressed: () =>
                _run(() => _safety.share(_message(), files: _files)),
          ),
          const SizedBox(height: 16),
          Text(
            context.tr(
                "Rien n'est envoyé automatiquement : tu choisis le destinataire et tu confirmes l'envoi. La Police et la Gendarmerie ne reçoivent pas encore les signalements directement depuis l'application."),
            style: TextStyle(color: context.muted, fontSize: 12.5, height: 1.4),
          ),
        ],
      ),
    );
  }
}

class _LocationCard extends StatelessWidget {
  final GeoResult? geo;
  final bool locating;
  final VoidCallback onRetry;
  const _LocationCard(
      {required this.geo, required this.locating, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final fix = geo?.fix;
    final String title;
    String? sub;
    IconData icon = Icons.location_on;
    Color color = CaTheme.success;
    if (locating) {
      title = context.tr('Recherche de ta position…');
      icon = Icons.my_location;
      color = context.muted;
    } else if (fix != null) {
      title =
          '\u2066${fix.lat.toStringAsFixed(5)}, ${fix.lng.toStringAsFixed(5)}\u2069';
      sub = context.tr('Précision ± {m} m · {t}', {
        'm': fix.accuracy.round(),
        't': formatDateTime(fix.time),
      });
    } else {
      color = CaTheme.warning;
      icon = Icons.location_off;
      title = context.tr(switch (geo?.error) {
        GeoError.denied => 'Accès à la position refusé.',
        GeoError.disabled => 'La localisation du téléphone est désactivée.',
        _ => 'Position indisponible.',
      });
      sub = context.tr('Le signalement sera envoyé sans position.');
    }
    return CaCard(
      child: Row(children: [
        Icon(icon, color: color),
        const SizedBox(width: 12),
        Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
            if (sub != null)
              Text(sub, style: TextStyle(color: context.muted, fontSize: 13)),
          ]),
        ),
        if (locating)
          const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2))
        else
          IconButton(
              tooltip: context.tr('Actualiser'),
              onPressed: onRetry,
              icon: const Icon(Icons.refresh)),
      ]),
    );
  }
}

/// Photo ou vidéo prise pour le signalement.
class SceneMedia {
  final String path;
  final bool video;
  const SceneMedia(this.path, this.video);
}

class _MediaStrip extends StatelessWidget {
  final List<SceneMedia> media;
  final bool canAdd;
  final VoidCallback onPhoto;
  final VoidCallback onVideo;
  final ValueChanged<SceneMedia> onRemove;
  const _MediaStrip({
    required this.media,
    required this.canAdd,
    required this.onPhoto,
    required this.onVideo,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    Widget addButton(
            Key key, IconData icon, String label, VoidCallback onTap) =>
        InkWell(
          key: key,
          onTap: canAdd ? onTap : null,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            width: 84,
            height: 84,
            decoration: BoxDecoration(
              color: CaTheme.yellow.withOpacity(context.isDark ? .18 : .25),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: CaTheme.yellow),
            ),
            child:
                Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(icon, size: 28),
              const SizedBox(height: 4),
              Text(context.tr(label),
                  style: const TextStyle(
                      fontSize: 12.5, fontWeight: FontWeight.w600)),
            ]),
          ),
        );

    return SizedBox(
      height: 84,
      child: ListView(scrollDirection: Axis.horizontal, children: [
        addButton(const Key('add-photo'), Icons.photo_camera, 'Photo', onPhoto),
        const SizedBox(width: 8),
        addButton(const Key('add-video'), Icons.videocam, 'Vidéo', onVideo),
        for (final m in media) ...[
          const SizedBox(width: 8),
          Stack(children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Container(
                width: 84,
                height: 84,
                color: Colors.black,
                child: m.video
                    ? const Icon(Icons.play_circle_fill,
                        color: Colors.white, size: 36)
                    : Image.file(File(m.path),
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) =>
                            const Icon(Icons.image, color: Colors.white54)),
              ),
            ),
            Positioned(
              top: 2,
              right: 2,
              child: InkWell(
                onTap: () => onRemove(m),
                child: const CircleAvatar(
                    radius: 12,
                    backgroundColor: Colors.black54,
                    child: Icon(Icons.close, size: 16, color: Colors.white)),
              ),
            ),
          ]),
        ],
      ]),
    );
  }
}
