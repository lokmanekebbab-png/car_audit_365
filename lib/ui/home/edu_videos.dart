import 'package:caraudit/constants/app_theme.dart';
import 'package:caraudit/l10n/l10n.dart';
import 'package:caraudit/ui/widgets/ca_widgets.dart';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

/// Vidéo éducative CarAudit365 (entretien : comprendre une panne).
/// Fichiers servis par le site : www.caraudit365.com/edu/{id}.mp4 et .jpg.
class EduVideo {
  final String id;
  final String title;
  final String subtitle;
  final String description;
  final Duration duration;
  const EduVideo(
      this.id, this.title, this.subtitle, this.description, this.duration);

  static const base = 'https://www.caraudit365.com/edu';
  String get video => '$base/$id.mp4';
  String get poster => '$base/$id.jpg';
}

/// Les vidéos présentes dès l'ouverture d'Explorer.
const kEduVideos = <EduVideo>[
  EduVideo(
      'surchauffe-moteur',
      'Surchauffe moteur',
      'Circuit de refroidissement',
      "Comment fonctionne le circuit de refroidissement (pompe à eau, thermostat, radiateur), pourquoi un moteur surchauffe et quoi faire : s'arrêter, laisser refroidir, vérifier le niveau de liquide et faire contrôler la pompe, le thermostat et les durites.",
      Duration(seconds: 53)),
  EduVideo(
      'freins-qui-grincent',
      'Freins qui grincent',
      'Plaquettes et disques',
      'Le fonctionnement du frein à disque (étrier, plaquettes, disque), pourquoi les freins grincent ou vibrent, et quand remplacer plaquettes et disques. Un freinage qui grince est un signal à ne jamais ignorer.',
      Duration(seconds: 51)),
  EduVideo(
      'batterie-a-plat',
      'Batterie à plat',
      'Batterie et alternateur',
      "Le rôle de la batterie et de l'alternateur, les signes d'une batterie faible (démarrage lent, voyant batterie), les causes (bornes oxydées, alternateur, batterie usée) et les bons réflexes avant de la remplacer.",
      Duration(seconds: 51)),
  EduVideo(
      'embrayage-qui-patine',
      'Embrayage qui patine',
      'Volant moteur, disque et mécanisme',
      "Comment l'embrayage transmet la puissance du moteur à la boîte de vitesses, les signes d'un embrayage qui patine (régime qui monte sans accélération, odeur de brûlé) et les solutions pour le préserver ou le remplacer.",
      Duration(seconds: 56)),
  EduVideo(
      'courroie-de-distribution',
      'Courroie de distribution',
      'Synchroniser pistons et soupapes',
      'À quoi sert la courroie de distribution, pourquoi sa rupture peut détruire le moteur, et quand la changer (kilométrage ou âge indiqués par le constructeur), avec le galet tendeur et souvent la pompe à eau.',
      Duration(seconds: 56)),
  EduVideo(
      'huile-moteur',
      "Huile moteur et pression d'huile",
      'Lubrification du moteur',
      "Le rôle de l'huile moteur et de la pompe à huile, ce que signifie le voyant rouge de pression d'huile, les causes (niveau bas, huile usée, fuite, pompe) et l'entretien : niveau régulier, vidange et filtre aux échéances.",
      Duration(seconds: 54)),
  EduVideo(
      "pneus-uses",
      "Pneus usés",
      "Pression et usure",
      "Comment un pneu tient la route (pression d'air, rainures qui évacuent l'eau), les signes d'un pneu dangereux (vibrations, glissade sous la pluie, témoin de pression), leurs causes et quoi faire : pression chaque mois, 1,6 mm de profondeur minimum, contrôle du parallélisme.",
      Duration(seconds: 49)),
  EduVideo(
      "moteur-qui-broute",
      "Moteur qui broute",
      "Allumage et injection",
      "Comment chaque cylindre produit sa puissance (injection, compression, étincelle de la bougie, explosion), pourquoi le moteur tremble ou perd de la puissance (bougie, bobine, injecteur, filtre à air) et quoi faire : lire les codes défaut et remplacer la pièce en cause.",
      Duration(seconds: 49)),
  EduVideo(
      "amortisseurs-fatigues",
      "Amortisseurs fatigués",
      "Suspension",
      "Comment le ressort et l'amortisseur gardent la roue collée à la route, les signes d'une suspension fatiguée (rebonds, plongée au freinage, bruits sourds), leurs causes (fuite d'huile, ressort cassé, silentblocs, coupelle) et quoi faire : contrôle régulier, changement par paire.",
      Duration(seconds: 49)),
  EduVideo(
      "clim-ne-refroidit-plus",
      "Clim qui ne refroidit plus",
      "Circuit de climatisation",
      "Comment fonctionne la climatisation (compresseur, condenseur, évaporateur), pourquoi l'air sort tiède ou sent mauvais (manque de gaz, fuite, compresseur, filtre d'habitacle) et quoi faire : recharge avec recherche de fuite, filtre neuf chaque année, clim utilisée même en hiver.",
      Duration(seconds: 50)),
  EduVideo(
      "voiture-qui-tire",
      "Voiture qui tire",
      "Direction et parallélisme",
      "Comment le volant oriente les roues (crémaillère, biellettes, rotules) et pourquoi elles doivent être alignées, les signes d'une direction déréglée, leurs causes (parallélisme, pression inégale, rotule usée, choc contre un trottoir) et quoi faire : pression, réglage sur banc, rotules neuves.",
      Duration(seconds: 47)),
  EduVideo(
      "fumee-echappement",
      "Fumée à l'échappement",
      "Ce que dit sa couleur",
      "Le trajet des gaz (moteur, catalyseur, silencieux) et ce que dit la couleur de la fumée : bleue = le moteur brûle de l'huile, blanche épaisse = liquide de refroidissement (joint de culasse), noire = trop de carburant (injecteurs, filtre à air). Quoi faire : surveiller les niveaux, tester le joint de culasse, faire un diagnostic.",
      Duration(seconds: 52)),
];

String _mmss(Duration d) =>
    '${d.inMinutes}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';

/// Case d'une vidéo éducative dans la grille d'Explorer.
class EduVideoTile extends StatelessWidget {
  final EduVideo video;
  const EduVideoTile({super.key, required this.video});

  @override
  Widget build(BuildContext context) => GestureDetector(
        key: Key('edu-${video.id}'),
        onTap: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => EduVideoScreen(video: video))),
        child: Stack(fit: StackFit.expand, children: [
          Image.network(video.poster,
              fit: BoxFit.cover,
              alignment: Alignment.topCenter,
              webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
              errorBuilder: (_, __, ___) =>
                  const ColoredBox(color: Color(0xFF151515))),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0x00000000), Color(0xDD000000)],
                  stops: [.45, 1]),
            ),
          ),
          PositionedDirectional(
            start: 6,
            end: 6,
            top: 6,
            child: LayoutBuilder(builder: (context, box) {
              // Case étroite (téléphone, 3 colonnes) : icône seule.
              final narrow = box.maxWidth < 150;
              return Row(children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                      color: CaTheme.yellow,
                      borderRadius: BorderRadius.circular(6)),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.school_outlined,
                        size: 12, color: CaTheme.ink),
                    if (!narrow) ...[
                      const SizedBox(width: 3),
                      Text(context.tr('Entretien'),
                          style: const TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              color: CaTheme.ink)),
                    ],
                  ]),
                ),
                const Spacer(),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: .65),
                      borderRadius: BorderRadius.circular(6)),
                  child: Text(_mmss(video.duration),
                      style: CaTheme.mono(size: 11, color: Colors.white)),
                ),
              ]);
            }),
          ),
          PositionedDirectional(
            start: 8,
            end: 8,
            bottom: 8,
            child: Row(children: [
              const Icon(Icons.play_circle_fill,
                  color: CaTheme.yellow, size: 20),
              const SizedBox(width: 6),
              Expanded(
                child: Text(context.tr(video.title),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        height: 1.15,
                        fontWeight: FontWeight.w700)),
              ),
            ]),
          ),
        ]),
      );
}

/// Lecture d'une vidéo éducative avec sa description.
class EduVideoScreen extends StatefulWidget {
  final EduVideo video;
  const EduVideoScreen({super.key, required this.video});

  @override
  State<EduVideoScreen> createState() => _EduVideoScreenState();
}

class _EduVideoScreenState extends State<EduVideoScreen> {
  late final VideoPlayerController _c =
      VideoPlayerController.networkUrl(Uri.parse(widget.video.video));
  bool _error = false;

  @override
  void initState() {
    super.initState();
    _c.addListener(() {
      if (mounted) setState(() {});
    });
    _c.initialize().then((_) => _c.play()).catchError((_) {
      if (mounted) setState(() => _error = true);
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final v = widget.video;
    final ready = _c.value.isInitialized;
    final player = AspectRatio(
      aspectRatio: 9 / 16,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: ColoredBox(
          color: Colors.black,
          child: _error
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                        context.tr('Vidéo indisponible pour le moment.'),
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.white)),
                  ),
                )
              : !ready
                  ? Stack(fit: StackFit.expand, children: [
                      Image.network(v.poster,
                          fit: BoxFit.cover,
                          webHtmlElementStrategy:
                              WebHtmlElementStrategy.fallback,
                          errorBuilder: (_, __, ___) =>
                              const SizedBox.shrink()),
                      const Center(
                          child:
                              CircularProgressIndicator(color: CaTheme.yellow)),
                    ])
                  : GestureDetector(
                      onTap: () => _c.value.isPlaying ? _c.pause() : _c.play(),
                      child: Stack(fit: StackFit.expand, children: [
                        VideoPlayer(_c),
                        if (!_c.value.isPlaying)
                          const Center(
                            child: Icon(Icons.play_circle_fill,
                                color: CaTheme.yellow, size: 72),
                          ),
                        Positioned(
                          left: 0,
                          right: 0,
                          bottom: 0,
                          child: VideoProgressIndicator(_c,
                              allowScrubbing: true,
                              colors: const VideoProgressColors(
                                  playedColor: CaTheme.yellow)),
                        ),
                      ]),
                    ),
        ),
      ),
    );
    final info = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(children: [
            const Icon(Icons.school_outlined, size: 18, color: CaTheme.yellow),
            const SizedBox(width: 6),
            Text(context.tr('Vidéo éducative · Entretien'),
                style: TextStyle(color: context.muted, fontSize: 13)),
          ]),
          const SizedBox(height: 8),
          Text(context.tr(v.title),
              style:
                  const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          Text('${context.tr(v.subtitle)} · ${_mmss(v.duration)}',
              style: TextStyle(color: context.muted)),
          const SizedBox(height: 14),
          Text(context.tr(v.description),
              style: const TextStyle(fontSize: 15.5, height: 1.45)),
          const SizedBox(height: 18),
          RadarLabel(context.tr('Autres vidéos')),
          const SizedBox(height: 6),
          for (final o in kEduVideos.where((o) => o.id != v.id))
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.play_circle_outline),
              title: Text(context.tr(o.title),
                  style: const TextStyle(fontWeight: FontWeight.w600)),
              subtitle: Text(context.tr(o.subtitle)),
              onTap: () => Navigator.of(context).pushReplacement(
                  MaterialPageRoute(builder: (_) => EduVideoScreen(video: o))),
            ),
        ]);
    return Scaffold(
      appBar: AppBar(title: Text(context.tr(v.title))),
      body: LayoutBuilder(builder: (context, box) {
        if (box.maxWidth >= 760) {
          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              SizedBox(
                  width: (box.maxHeight - 60).clamp(300.0, 900.0) * 9 / 16,
                  child: player),
              const SizedBox(width: 24),
              Expanded(child: info),
            ]),
          );
        }
        return ListView(padding: const EdgeInsets.all(16), children: [
          Center(
            child: ConstrainedBox(
                constraints: BoxConstraints(
                    maxHeight: MediaQuery.sizeOf(context).height * .72),
                child: player),
          ),
          const SizedBox(height: 16),
          info,
        ]);
      }),
    );
  }
}
