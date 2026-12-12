import 'package:caraudit/api/payment/chargily_service.dart';
import 'package:caraudit/constants/app_theme.dart';
import 'package:caraudit/l10n/l10n.dart';
import 'package:caraudit/report/account_store.dart';
import 'package:caraudit/report/offers.dart';
import 'package:caraudit/ui/payment/chargily_checkout_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Demande le moyen de paiement puis paie [offer] avec Chargily Pay.
/// Renvoie true si Chargily confirme le paiement (crédits ajoutés).
Future<bool> payOfferWithChargily(
    BuildContext context, WidgetRef ref, ReportOffer offer) async {
  final method = await showModalBottomSheet<ChargilyPaymentMethod>(
    context: context,
    showDragHandle: true,
    builder: (c) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(c.tr('Choisis ton moyen de paiement'),
                style:
                    const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            Text('${c.tr(offer.reports == 1 ? '1 rapport' : '{n} rapports', {'n': offer.reports})} · ${formatDa(offer.totalPrice)}',
                style: TextStyle(color: c.muted)),
            const SizedBox(height: 16),
            _MethodTile(
              asset: 'assets/icons/ic_baridi.png',
              title: c.tr('Carte Edahabia (Algérie Poste)'),
              onTap: () => Navigator.pop(c, ChargilyPaymentMethod.edahabia),
            ),
            const SizedBox(height: 10),
            _MethodTile(
              asset: 'assets/icons/ic_cib.png',
              title: c.tr('Carte CIB'),
              onTap: () => Navigator.pop(c, ChargilyPaymentMethod.cib),
            ),
            const SizedBox(height: 14),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(Icons.lock_outline, size: 16, color: c.muted),
              const SizedBox(width: 6),
              Text(c.tr('Paiement sécurisé par Chargily Pay'),
                  style: TextStyle(color: c.muted, fontSize: 12.5)),
            ]),
          ],
        ),
      ),
    ),
  );
  if (method == null || !context.mounted) return false;

  final chargily = ChargilyService();
  final nav = Navigator.of(context);
  showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()));
  try {
    final checkout = await chargily.createCheckout(
      amount: offer.totalPrice,
      method: method,
      locale: switch (context.lang) {
        AppLang.ar => 'ar',
        AppLang.en || AppLang.zh => 'en',
        AppLang.fr => 'fr',
      },
      description: 'CarAudit365 - ${offer.reports} rapport(s)',
      metadata: {'reports': '${offer.reports}'},
    );
    nav.pop();
    await nav.push(MaterialPageRoute(
        builder: (_) =>
            ChargilyCheckoutScreen(checkoutUrl: checkout.checkoutUrl)));
    if (!context.mounted) return false;
    showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => const Center(child: CircularProgressIndicator()));
    // La redirection ne suffit pas : on relit l'état réel chez Chargily.
    final status = (await chargily.getCheckout(checkout.id)).status;
    nav.pop();
    if (!context.mounted) return false;
    if (status == ChargilyStatus.paid) {
      await ref.read(accountProvider.notifier).addPurchase(Invoice(
            id: checkout.id,
            date: DateTime.now(),
            amount: offer.totalPrice,
            reports: offer.reports,
            method: method.apiValue,
          ));
      if (!context.mounted) return true;
      await _result(context, true,
          context.tr('Paiement réussi ! {n} rapport(s) ajouté(s) à ton compte.', {'n': offer.reports}));
      return true;
    }
    await _result(
        context,
        false,
        status == ChargilyStatus.pending || status == ChargilyStatus.processing
            ? context.tr("Le paiement n'est pas encore confirmé. Réessaie dans quelques instants.")
            : context.tr('Le paiement a échoué ou a été annulé.'));
  } on ChargilyException catch (e) {
    if (nav.canPop()) nav.pop();
    if (context.mounted) {
      await _result(
          context,
          false,
          e.statusCode == null && e.message.contains('clé')
              ? context.tr('Paiement indisponible : clé Chargily non configurée.')
              : e.message);
    }
  }
  return false;
}

Future<void> _result(BuildContext context, bool ok, String message) =>
    showDialog<void>(
      context: context,
      builder: (c) => AlertDialog(
        icon: Icon(ok ? Icons.check_circle : Icons.error_outline,
            color: ok ? CaTheme.success : CaTheme.danger, size: 48),
        content: Text(message, textAlign: TextAlign.center),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: const Text('OK'))
        ],
      ),
    );

class _MethodTile extends StatelessWidget {
  final String asset;
  final String title;
  final VoidCallback onTap;
  const _MethodTile(
      {required this.asset, required this.title, required this.onTap});

  @override
  Widget build(BuildContext context) => Card(
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          onTap: onTap,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          leading: Container(
            width: 56,
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
                color: Colors.white, borderRadius: BorderRadius.circular(6)),
            child: Image.asset(asset, height: 32),
          ),
          title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
          trailing: const Icon(Icons.chevron_right),
        ),
      );
}
