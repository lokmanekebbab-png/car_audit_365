import 'package:caraudit/constants/app_theme.dart';
import 'package:caraudit/l10n/l10n.dart';
import 'package:caraudit/marketplace/market_cloud.dart';
import 'package:caraudit/marketplace/pro_cloud.dart';
import 'package:caraudit/marketplace/pro_models.dart';
import 'package:caraudit/ui/marketplace/market_widgets.dart';
import 'package:caraudit/ui/marketplace/pro_screens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class Stars extends StatelessWidget {
  final double value;
  final double size;
  const Stars(this.value, {super.key, this.size = 16});

  @override
  Widget build(BuildContext context) =>
      Row(mainAxisSize: MainAxisSize.min, children: [
        for (var i = 1; i <= 5; i++)
          Icon(
              value >= i
                  ? Icons.star_rounded
                  : (value >= i - .5
                      ? Icons.star_half_rounded
                      : Icons.star_outline_rounded),
              size: size,
              color: const Color(0xFFF5B301)),
      ]);
}

/// « ★★★★☆ 4,3 · 12 avis » → liste des avis du vendeur.
class SellerRatingRow extends ConsumerWidget {
  final String sellerUid;
  const SellerRatingRow(this.sellerUid, {super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = ref.watch(sellerRatingProvider(sellerUid));
    return InkWell(
      onTap: () =>
          marketPush(context, SellerReviewsScreen(sellerUid: sellerUid)),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(children: [
          Stars(r.average),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
                r.count == 0
                    ? context.tr('Pas encore d\'avis')
                    : context.tr('{a} · {n} avis',
                        {'a': r.average.toStringAsFixed(1), 'n': r.count}),
                style: const TextStyle(fontWeight: FontWeight.w600)),
          ),
          Icon(Icons.chevron_right, color: context.muted),
        ]),
      ),
    );
  }
}

class SellerReviewsScreen extends ConsumerWidget {
  final String sellerUid;
  const SellerReviewsScreen({super.key, required this.sellerUid});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final list =
        ref.watch(sellerReviewsProvider(sellerUid)).valueOrNull ?? const [];
    final r = SellerRating.of(list);
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Avis sur le vendeur'))),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Row(children: [
          Text(r.count == 0 ? '—' : r.average.toStringAsFixed(1),
              style: CaTheme.mono(size: 40, weight: FontWeight.w700)),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
            Stars(r.average, size: 22),
            Text(context.tr('{n} avis d\'acheteurs vérifiés', {'n': r.count}),
                style: TextStyle(color: context.muted)),
          ])),
        ]),
        const SizedBox(height: 6),
        Text(
            context.tr(
                'Seuls les acheteurs ayant reçu leur commande (ou échangé avec le vendeur pour une voiture) peuvent laisser un avis.'),
            style: TextStyle(color: context.muted, fontSize: 12.5)),
        const SizedBox(height: 12),
        for (final v in list)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      Stars(v.rating.toDouble()),
                      const Spacer(),
                      Text(fmtDate(v.createdAt),
                          style: TextStyle(color: context.muted, fontSize: 12)),
                    ]),
                    const SizedBox(height: 6),
                    if (v.comment.isNotEmpty) Text(v.comment),
                    const SizedBox(height: 6),
                    Text('${v.buyerName} · ${v.subjectTitle}',
                        style: TextStyle(color: context.muted, fontSize: 12.5)),
                  ]),
            ),
          ),
      ]),
    );
  }
}

/// Formulaire « Noter le vendeur ». [reviewId] = commande ou conversation.
Future<void> rateSeller(BuildContext context, WidgetRef ref,
    {required String reviewId,
    required String kind,
    required String sellerUid,
    required String subjectTitle}) async {
  final me = ref.read(currentMarketUserProvider);
  if (me == null) return goLogin(context);
  final done = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (c) => _RateSheet(
        reviewId: reviewId,
        kind: kind,
        sellerUid: sellerUid,
        subjectTitle: subjectTitle),
  );
  if (done == true && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.tr('Merci ! Ton avis est publié.'))));
  }
}

class _RateSheet extends ConsumerStatefulWidget {
  final String reviewId, kind, sellerUid, subjectTitle;
  const _RateSheet(
      {required this.reviewId,
      required this.kind,
      required this.sellerUid,
      required this.subjectTitle});

  @override
  ConsumerState<_RateSheet> createState() => _RateSheetState();
}

class _RateSheetState extends ConsumerState<_RateSheet> {
  int _rating = 0;
  final _comment = TextEditingController();
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_rating == 0) {
      setState(() => _error = context.tr('Choisis une note de 1 à 5 étoiles.'));
      return;
    }
    final me = ref.read(currentMarketUserProvider)!;
    setState(() => _busy = true);
    try {
      await ref.read(proCloudProvider).submitReview(SellerReview(
            id: widget.reviewId,
            kind: widget.kind,
            sellerUid: widget.sellerUid,
            buyerUid: me.uid,
            buyerName: me.displayName.trim().split(RegExp(r'\s+')).first,
            rating: _rating,
            comment: _comment.text,
            subjectTitle: widget.subjectTitle.length > 120
                ? widget.subjectTitle.substring(0, 120)
                : widget.subjectTitle,
            createdAt: DateTime.now(),
          ));
      if (mounted) Navigator.pop(context, true);
    } catch (_) {
      if (mounted) {
        setState(() => _error = context.tr(
            'Avis refusé : tu as déjà noté cet achat, ou la commande n\'est pas encore reçue.'));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.fromLTRB(
            16, 0, 16, 16 + MediaQuery.of(context).viewInsets.bottom),
        child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(context.tr('Noter le vendeur'),
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              Text(widget.subjectTitle, style: TextStyle(color: context.muted)),
              const SizedBox(height: 12),
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                for (var i = 1; i <= 5; i++)
                  IconButton(
                    key: Key('rate-$i'),
                    iconSize: 40,
                    onPressed: () => setState(() => _rating = i),
                    icon: Icon(
                        i <= _rating
                            ? Icons.star_rounded
                            : Icons.star_outline_rounded,
                        color: const Color(0xFFF5B301)),
                  ),
              ]),
              TextField(
                controller: _comment,
                maxLength: 500,
                maxLines: 3,
                decoration: InputDecoration(
                    labelText: context.tr('Commentaire (facultatif)')),
              ),
              if (_error != null)
                Text(_error!, style: const TextStyle(color: CaTheme.danger)),
              const SizedBox(height: 8),
              FilledButton(
                key: const Key('rate-send'),
                onPressed: _busy ? null : _send,
                child: Text(context.tr('Publier mon avis')),
              ),
            ]),
      );
}

/// Signaler un vendeur après un problème (vu par l'équipe CarAudit365).
Future<void> reportSeller(BuildContext context, WidgetRef ref,
    {required String sellerUid,
    required String subjectId,
    required String subjectTitle}) async {
  final me = ref.read(currentMarketUserProvider);
  if (me == null) return goLogin(context);
  final done = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (c) => _ReportSheet(
        sellerUid: sellerUid, subjectId: subjectId, subjectTitle: subjectTitle),
  );
  if (done == true && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(context
            .tr('Signalement envoyé. L\'équipe CarAudit365 va l\'examiner.'))));
  }
}

class _ReportSheet extends ConsumerStatefulWidget {
  final String sellerUid, subjectId, subjectTitle;
  const _ReportSheet(
      {required this.sellerUid,
      required this.subjectId,
      required this.subjectTitle});

  @override
  ConsumerState<_ReportSheet> createState() => _ReportSheetState();
}

class _ReportSheetState extends ConsumerState<_ReportSheet> {
  String? _reason;
  final _details = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _details.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_reason == null) {
      setState(() => _error = context.tr('Choisis un motif.'));
      return;
    }
    setState(() => _busy = true);
    try {
      await ref.read(proCloudProvider).submitReport(SellerReport(
            reporterUid: ref.read(currentMarketUserProvider)!.uid,
            sellerUid: widget.sellerUid,
            subjectId: widget.subjectId,
            subjectTitle: widget.subjectTitle.length > 120
                ? widget.subjectTitle.substring(0, 120)
                : widget.subjectTitle,
            reason: _reason!,
            details: _details.text,
            createdAt: DateTime.now(),
          ));
      if (mounted) Navigator.pop(context, true);
    } catch (_) {
      if (mounted) {
        setState(() => _error = context.tr(
            'Envoi impossible pour le moment. Vérifie ta connexion puis réessaie.'));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.fromLTRB(
            16, 0, 16, 16 + MediaQuery.of(context).viewInsets.bottom),
        child: SingleChildScrollView(
          child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(context.tr('Signaler le vendeur'),
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                for (final r in kSellerReportReasons)
                  RadioListTile<String>(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    value: r,
                    groupValue: _reason,
                    onChanged: (v) => setState(() => _reason = v),
                    title: Text(context.tr(r)),
                  ),
                TextField(
                  controller: _details,
                  maxLength: 1000,
                  maxLines: 3,
                  decoration: InputDecoration(
                      labelText: context.tr('Explique ce qui s\'est passé')),
                ),
                if (_error != null)
                  Text(_error!, style: const TextStyle(color: CaTheme.danger)),
                const SizedBox(height: 8),
                FilledButton(
                  style: FilledButton.styleFrom(
                      backgroundColor: CaTheme.yellow,
                      foregroundColor: CaTheme.ink),
                  onPressed: _busy ? null : _send,
                  child: Text(context.tr('Envoyer le signalement')),
                ),
              ]),
        ),
      );
}

/// Administration : signalements reçus.
class AdminReportsScreen extends ConsumerWidget {
  const AdminReportsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final list = ref.watch(_reportsProvider).valueOrNull ?? const [];
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Signalements'))),
      body: list.isEmpty
          ? Center(child: Text(context.tr('Aucun signalement.')))
          : ListView(padding: const EdgeInsets.all(16), children: [
              for (final r in list)
                Card(
                  child: ListTile(
                    title: Text(context.tr(r.reason)),
                    subtitle: Text(
                        '${r.subjectTitle} · ${fmtDate(r.createdAt)}\n${r.details}\n${context.tr('Vendeur')} : ${r.sellerUid}'),
                    isThreeLine: true,
                    trailing: r.status == 'open'
                        ? TextButton(
                            onPressed: () =>
                                ref.read(proCloudProvider).closeReport(r.id),
                            child: Text(context.tr('Traité')))
                        : const Icon(Icons.check, color: CaTheme.success),
                  ),
                ),
            ]),
    );
  }
}

final _reportsProvider = StreamProvider<List<SellerReport>>(
    (ref) => ref.watch(proCloudProvider).reports());
