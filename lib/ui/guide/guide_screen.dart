import 'package:caraudit/constants/app_theme.dart';
import 'package:caraudit/helpers/navigator.dart';
import 'package:caraudit/l10n/l10n.dart';
import 'package:caraudit/ui/widgets/ca_widgets.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'guide_content.dart';

/// Mémorise si le guide a déjà été vu (ou passé) au premier lancement.
class GuideSeen {
  static const _key = 'guide_seen_v1';

  static Future<bool> get() async {
    final p = await SharedPreferences.getInstance();
    return p.getBool(_key) ?? false;
  }

  static Future<void> set() async {
    final p = await SharedPreferences.getInstance();
    await p.setBool(_key, true);
  }
}

/// Guide d'utilisation : un bouton par partie de l'application, chacun
/// avec une courte description. Au premier lancement ([firstRun]),
/// « Passer » et « Commencer » mènent à [next].
class GuideScreen extends StatelessWidget {
  final bool firstRun;
  final Widget? next;
  const GuideScreen({super.key, this.firstRun = false, this.next});

  Future<void> _finish(BuildContext context) async {
    await GuideSeen.set();
    if (!context.mounted) return;
    if (next != null) {
      AppNavigator.fadeInPushReplacement(context, next!);
    } else {
      Navigator.of(context).maybePop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final skip = TextButton(
      key: const Key('guide-skip'),
      onPressed: () => _finish(context),
      child: Text(context.tr('Passer'),
          style: const TextStyle(fontWeight: FontWeight.w700)),
    );
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: !firstRun,
        title: Text(context.tr("Guide d'utilisation")),
        actions: [if (firstRun) skip],
      ),
      body: RadarBackdrop(
        child: SafeArea(
          top: false,
          child: Column(children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                children: [
                  if (firstRun) ...[
                    Text(context.tr('Bienvenue sur CarAudit365'),
                        style: Theme.of(context)
                            .textTheme
                            .headlineSmall
                            ?.copyWith(fontWeight: FontWeight.w800)),
                    const SizedBox(height: 6),
                  ] else ...[
                    RadarLabel(context
                        .tr("Comment utiliser chaque partie de l'application")),
                    const SizedBox(height: 6),
                  ],
                  Text(
                      context.tr(
                          "Touche une partie de l'application pour découvrir comment elle marche, étape par étape."),
                      style: TextStyle(color: context.muted)),
                  const SizedBox(height: 14),
                  for (final t in kGuideTopics) ...[
                    _TopicButton(topic: t),
                    const SizedBox(height: 10),
                  ],
                ],
              ),
            ),
            if (firstRun)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  SizedBox(
                    width: double.infinity,
                    child: PillButton(
                        key: const Key('guide-start'),
                        label: context.tr('Commencer'),
                        onPressed: () => _finish(context)),
                  ),
                  const SizedBox(height: 6),
                  Text(
                      context.tr(
                          "Revoir le guide à tout moment : Compte > Guide d'utilisation."),
                      textAlign: TextAlign.center,
                      style: TextStyle(color: context.muted, fontSize: 12)),
                ]),
              ),
          ]),
        ),
      ),
    );
  }
}

class _TopicButton extends StatelessWidget {
  final GuideTopic topic;
  const _TopicButton({required this.topic});

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    return Material(
      color: cs.surface,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: cs.outlineVariant)),
      child: InkWell(
        key: Key('guide-topic-${topic.id}'),
        customBorder:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        onTap: () => Navigator.of(context).push(MaterialPageRoute(
            builder: (_) => GuideTopicScreen(topic: topic))),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                  color: topic.color.withOpacity(.16),
                  borderRadius: BorderRadius.circular(12)),
              child: Icon(topic.icon, color: topic.color, size: 24),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(context.tr(topic.title),
                        style: const TextStyle(
                            fontWeight: FontWeight.w700, fontSize: 15.5)),
                    const SizedBox(height: 3),
                    Text(context.tr(topic.summary),
                        style: TextStyle(color: context.muted, fontSize: 13)),
                    const SizedBox(height: 6),
                    Text(
                        context.tr('{n} étapes',
                            {'n': topic.steps.length}),
                        style: CaTheme.mono(size: 11, color: context.muted)),
                  ]),
            ),
            const SizedBox(width: 6),
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Icon(Icons.chevron_right, color: context.muted),
            ),
          ]),
        ),
      ),
    );
  }
}

/// Une partie du guide, page par page.
class GuideTopicScreen extends StatefulWidget {
  final GuideTopic topic;
  final int initialStep;
  const GuideTopicScreen(
      {super.key, required this.topic, this.initialStep = 0});

  @override
  State<GuideTopicScreen> createState() => _GuideTopicScreenState();
}

class _GuideTopicScreenState extends State<GuideTopicScreen> {
  late final PageController _pc =
      PageController(initialPage: widget.initialStep);
  late int _i = widget.initialStep;

  @override
  void dispose() {
    _pc.dispose();
    super.dispose();
  }

  void _go(int i) => _pc.animateToPage(i,
      duration: const Duration(milliseconds: 280), curve: Curves.easeOut);

  @override
  Widget build(BuildContext context) {
    final t = widget.topic;
    final n = t.steps.length;
    final last = _i == n - 1;
    return Scaffold(
      appBar: AppBar(title: Text(context.tr(t.title))),
      body: RadarBackdrop(
        child: SafeArea(
          top: false,
          child: Column(children: [
            Expanded(
              child: PageView.builder(
                controller: _pc,
                itemCount: n,
                onPageChanged: (i) => setState(() => _i = i),
                itemBuilder: (context, i) => _StepPage(
                    topic: t, index: i, step: t.steps[i], total: n),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Wrap(
                alignment: WrapAlignment.center,
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (var k = 0; k < n; k++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width: k == _i ? 22 : 8,
                      height: 8,
                      decoration: BoxDecoration(
                          color: k == _i
                              ? t.color
                              : context.muted.withOpacity(.35),
                          borderRadius: BorderRadius.circular(4)),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: Row(children: [
                Expanded(
                  child: OutlinedButton(
                    key: const Key('guide-prev'),
                    style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(48)),
                    onPressed: _i == 0 ? null : () => _go(_i - 1),
                    child: FittedBox(child: Text(context.tr('Précédent'))),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: PillButton(
                    key: const Key('guide-next'),
                    label: context.tr(last ? 'Terminé' : 'Suivant'),
                    onPressed: () =>
                        last ? Navigator.of(context).maybePop() : _go(_i + 1),
                  ),
                ),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

class _StepPage extends StatelessWidget {
  final GuideTopic topic;
  final GuideStep step;
  final int index, total;
  const _StepPage(
      {required this.topic,
      required this.step,
      required this.index,
      required this.total});

  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
        children: [
          Center(
            child: Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: topic.color.withOpacity(.14),
                border: Border.all(color: topic.color.withOpacity(.5)),
              ),
              alignment: Alignment.center,
              child: Text('${index + 1}',
                  style: CaTheme.mono(
                      size: 40, weight: FontWeight.w700, color: topic.color)),
            ),
          ),
          const SizedBox(height: 18),
          Center(
            child: RadarLabel(context.tr(
                'Étape {n} sur {t}', {'n': index + 1, 't': total})),
          ),
          const SizedBox(height: 10),
          Text(context.tr(step.title),
              textAlign: TextAlign.center,
              style: Theme.of(context)
                  .textTheme
                  .titleLarge
                  ?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 12),
          Text(context.tr(step.body),
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 15.5, height: 1.45)),
        ],
      );
}
