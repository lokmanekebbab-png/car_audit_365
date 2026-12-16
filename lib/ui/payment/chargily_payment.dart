import 'package:caraudit/api/credits/credits_api.dart';
import 'package:caraudit/api/payment/chargily_service.dart';
import 'package:caraudit/auth/auth_service.dart';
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
  final method = await pickChargilyMethod(context,
      summary:
          '${context.tr(offer.reports == 1 ? '1 rapport' : '{n} rapports', {
            'n': offer.reports
          })} · ${formatDa(offer.totalPrice)}');
  if (method == null || !context.mounted) return false;

  final api = ref.read(creditsApiProvider);
  if (api != null) return _payWithServer(context, ref, api, offer, method);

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
      locale: _locale(context),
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
      await _result(
          context,
          true,
          context.tr('Paiement réussi ! {n} rapport(s) ajouté(s) à ton compte.',
              {'n': offer.reports}));
      return true;
    }
    await _result(
        context,
        false,
        status == ChargilyStatus.pending || status == ChargilyStatus.processing
            ? context.tr(
                "Le paiement n'est pas encore confirmé. Réessaie dans quelques instants.")
            : context.tr('Le paiement a échoué ou a été annulé.'));
  } on ChargilyException catch (e) {
    if (nav.canPop()) nav.pop();
    if (context.mounted) {
      await _result(
          context,
          false,
          e.statusCode == null && e.message.contains('clé')
              ? context
                  .tr('Paiement indisponible : clé Chargily non configurée.')
              : e.message);
    }
  }
  return false;
}

/// Choix du moyen de paiement Chargily (Edahabia ou CIB).
Future<ChargilyPaymentMethod?> pickChargilyMethod(BuildContext context,
    {required String summary}) {
  return showModalBottomSheet<ChargilyPaymentMethod>(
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
            Text(summary, style: TextStyle(color: c.muted)),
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
}

/// Carnet : abonnement d'un an pour 1 ou 2 véhicules (500 DA), via le
/// serveur. Renvoie true si Chargily confirme le paiement.
Future<bool> payGarageVehicle(
    BuildContext context, WidgetRef ref, List<String> vins) async {
  final api = ref.read(creditsApiProvider);
  if (api == null) return false;
  final method = await pickChargilyMethod(context,
      summary: '${context.tr("Carnet d'entretien : {n} véhicule(s), 1 an", {
            'n': vins.length
          })} · ${formatDa(500)}');
  if (method == null || !context.mounted) return false;
  final nav = Navigator.of(context);
  void wait() => showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()));
  wait();
  try {
    final co = await api.garageCheckout(
        vins: vins, method: method.apiValue, locale: _locale(context));
    nav.pop();
    await nav.push(MaterialPageRoute(
        builder: (_) => ChargilyCheckoutScreen(checkoutUrl: co.url)));
    if (!context.mounted) return false;
    wait();
    var pay = await api.verify(co.id);
    for (var i = 0;
        i < 3 &&
            !pay.paid &&
            pay.status != 'failed' &&
            pay.status != 'canceled';
        i++) {
      await Future<void>.delayed(const Duration(seconds: 2));
      pay = await api.verify(co.id);
    }
    nav.pop();
    if (!context.mounted) return false;
    if (pay.paid) {
      final e = pay.expiresAt;
      await _result(
          context,
          true,
          context
              .tr('Paiement réussi ! Ton carnet est actif jusqu’au {date}.', {
            'date': e == null
                ? '—'
                : '${e.day.toString().padLeft(2, '0')}/${e.month.toString().padLeft(2, '0')}/${e.year}'
          }));
      return true;
    }
    await _result(
        context,
        false,
        pay.status == 'pending' || pay.status == 'processing'
            ? context.tr(
                "Le paiement n'est pas encore confirmé. Réessaie dans quelques instants.")
            : context.tr('Le paiement a échoué ou a été annulé.'));
  } catch (e) {
    debugPrint('Paiement carnet : $e');
    if (nav.canPop()) nav.pop();
    if (context.mounted)
      await _result(context, false, paymentError(context, e));
  }
  return false;
}

/// Paiement serveur générique (abonnement pro, achat de pièce) : ouvre
/// Chargily puis relit l'état chez le serveur. Renvoie le paiement vérifié
/// (null si annulé avant Chargily ou en cas d'erreur, message affiché).
Future<ServerPayment?> payOnServer(BuildContext context, WidgetRef ref,
    {required String summary,
    required Future<ServerCheckout> Function(
            CreditsApi api, String method, String locale)
        checkout}) async {
  final api = ref.read(creditsApiProvider);
  if (api == null) return null;
  final method = await pickChargilyMethod(context, summary: summary);
  if (method == null || !context.mounted) return null;
  final nav = Navigator.of(context);
  void wait() => showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()));
  wait();
  try {
    final co = await checkout(api, method.apiValue, _locale(context));
    nav.pop();
    await nav.push(MaterialPageRoute(
        builder: (_) => ChargilyCheckoutScreen(checkoutUrl: co.url)));
    if (!context.mounted) return null;
    wait();
    var pay = await api.verify(co.id);
    for (var i = 0;
        i < 3 &&
            !pay.paid &&
            pay.status != 'failed' &&
            pay.status != 'canceled';
        i++) {
      await Future<void>.delayed(const Duration(seconds: 2));
      pay = await api.verify(co.id);
    }
    nav.pop();
    if (!context.mounted) return pay;
    if (!pay.paid) {
      await _result(
          context,
          false,
          pay.status == 'pending' || pay.status == 'processing'
              ? context.tr(
                  "Le paiement n'est pas encore confirmé. Réessaie dans quelques instants.")
              : context.tr('Le paiement a échoué ou a été annulé.'));
    }
    return pay;
  } catch (e) {
    debugPrint('Paiement serveur : $e');
    if (nav.canPop()) nav.pop();
    if (context.mounted) {
      await _result(context, false, paymentError(context, e));
    }
    return null;
  }
}

/// Message de réussite après [payOnServer].
Future<void> showPaymentResult(BuildContext context, bool ok, String msg) =>
    _result(context, ok, msg);

String _locale(BuildContext context) => switch (context.lang) {
      AppLang.ar => 'ar',
      AppLang.en || AppLang.zh => 'en',
      AppLang.fr => 'fr',
    };

/// Paiement via le serveur CarAudit365 : prix, vérification Chargily et
/// crédits sont gérés côté serveur, sur le compte Google de l'utilisateur.
Future<bool> _payWithServer(BuildContext context, WidgetRef ref, CreditsApi api,
    ReportOffer offer, ChargilyPaymentMethod method) async {
  if (ref.read(authServiceProvider).currentUser == null) {
    final go = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        icon: const Icon(Icons.account_circle_outlined, size: 44),
        title: Text(c.tr('Connexion requise')),
        content: Text(c.tr(
            'Connecte-toi avec Google pour acheter des rapports : tes crédits seront gardés sur ton compte, même si tu changes de téléphone.')),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: Text(c.tr('Plus tard'))),
          FilledButton(
              onPressed: () => Navigator.pop(c, true),
              child: Text(c.tr('Continuer avec Google'))),
        ],
      ),
    );
    if (go != true || !context.mounted) return false;
    try {
      await ref.read(authServiceProvider).signInWithGoogle();
      await GuestMode.set(false);
    } on AuthException {
      return false;
    }
    if (!context.mounted) return false;
  }
  final nav = Navigator.of(context);
  void wait() => showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()));
  wait();
  try {
    final co = await api.checkout(
        reports: offer.reports,
        method: method.apiValue,
        locale: _locale(context));
    nav.pop();
    await nav.push(MaterialPageRoute(
        builder: (_) => ChargilyCheckoutScreen(checkoutUrl: co.url)));
    if (!context.mounted) return false;
    wait();
    // Le serveur relit l'état réel chez Chargily et ajoute les crédits.
    var pay = await api.verify(co.id);
    for (var i = 0;
        i < 3 &&
            !pay.paid &&
            pay.status != 'failed' &&
            pay.status != 'canceled';
        i++) {
      await Future<void>.delayed(const Duration(seconds: 2));
      pay = await api.verify(co.id);
    }
    nav.pop();
    if (!context.mounted) return false;
    if (pay.paid) {
      await ref.read(accountProvider.notifier).addServerPurchase(
          Invoice(
            id: co.id,
            date: DateTime.now(),
            amount: co.amount,
            reports: offer.reports,
            method: method.apiValue,
          ),
          pay.credits);
      if (!context.mounted) return true;
      await _result(
          context,
          true,
          context.tr('Paiement réussi ! {n} rapport(s) ajouté(s) à ton compte.',
              {'n': offer.reports}));
      return true;
    }
    await _result(
        context,
        false,
        pay.status == 'pending' || pay.status == 'processing'
            ? context.tr(
                "Le paiement n'est pas encore confirmé. Réessaie dans quelques instants.")
            : context.tr('Le paiement a échoué ou a été annulé.'));
  } catch (e) {
    debugPrint('Paiement rapports : $e');
    if (nav.canPop()) nav.pop();
    if (context.mounted)
      await _result(context, false, paymentError(context, e));
  }
  return false;
}

/// Message précis pour une erreur de paiement, avec le code technique
/// (à transmettre au support).
String paymentError(BuildContext context, Object e) {
  if (e is! CreditsApiException) {
    return context.tr('Pas de connexion Internet. Réessaie.');
  }
  final c = e.code;
  final msg = switch (c) {
    'login_required' || 'invalid_token' => context.tr(
        'Ta session a expiré. Déconnecte-toi puis reconnecte-toi, et réessaie.'),
    'not_found' => context.tr(
        'Le serveur CarAudit365 n’est pas à jour pour ce paiement. Réessaie plus tard.'),
    'bad_vin' => context.tr('Numéro VIN invalide (17 caractères).'),
    'not_yours' => context.tr('Ce paiement appartient à un autre compte.'),
    'pro_not_approved' => context.tr(
        'Envoie d\'abord ton registre du commerce, ton NIF et ton NIS pour activer le compte professionnel.'),
    'not_available' => context.tr('Cet article vient d\'être vendu ou retiré.'),
    'delivery_unavailable' =>
      context.tr('Ce mode de livraison n\'est pas proposé par le vendeur.'),
    'bad_shipping' => context
        .tr('Adresse de livraison incomplète ou numéro de téléphone invalide.'),
    'own_listing' => context.tr('C\'est ta propre annonce.'),
    _ when c.startsWith('chargily_') => context.tr(
        'Chargily Pay refuse le paiement pour le moment. Réessaie plus tard.'),
    _ => context.tr('Erreur du serveur CarAudit365. Réessaie plus tard.'),
  };
  return '$msg\n(${context.tr('code')} : $c)';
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
          title:
              Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
          trailing: const Icon(Icons.chevron_right),
        ),
      );
}

/// Crédits diagnostic IA : [diags] = 1 (150 DA) ou 5 (600 DA). Renvoie le
/// nouveau solde si le paiement est confirmé, sinon null.
Future<int?> payDiagCredits(
    BuildContext context, WidgetRef ref, int diags) async {
  final api = ref.read(creditsApiProvider);
  if (api == null) return null;
  final price = kDiagOffers[diags]!;
  final method = await pickChargilyMethod(context,
      summary:
          '${context.tr('{n} diagnostic(s) IA', {'n': diags})} · ${formatDa(price)}');
  if (method == null || !context.mounted) return null;
  final nav = Navigator.of(context);
  void wait() => showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()));
  wait();
  try {
    final co = await api.diagCheckout(
        diags: diags, method: method.apiValue, locale: _locale(context));
    nav.pop();
    await nav.push(MaterialPageRoute(
        builder: (_) => ChargilyCheckoutScreen(checkoutUrl: co.url)));
    if (!context.mounted) return null;
    wait();
    var pay = await api.verify(co.id);
    for (var i = 0;
        i < 3 &&
            !pay.paid &&
            pay.status != 'failed' &&
            pay.status != 'canceled';
        i++) {
      await Future<void>.delayed(const Duration(seconds: 2));
      pay = await api.verify(co.id);
    }
    final left = pay.paid ? await api.diagCredits() : null;
    nav.pop();
    if (!context.mounted) return left;
    await _result(
        context,
        pay.paid,
        pay.paid
            ? context.tr('Paiement réussi ! Tu as {n} diagnostic(s) IA.',
                {'n': left ?? diags})
            : pay.status == 'pending' || pay.status == 'processing'
                ? context.tr(
                    "Le paiement n'est pas encore confirmé. Réessaie dans quelques instants.")
                : context.tr('Le paiement a échoué ou a été annulé.'));
    return left;
  } catch (e) {
    debugPrint('Paiement diagnostic : $e');
    if (nav.canPop()) nav.pop();
    if (context.mounted) {
      await _result(context, false, paymentError(context, e));
    }
  }
  return null;
}
