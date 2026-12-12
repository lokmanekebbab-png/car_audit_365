import 'package:caraudit/api/payment/chargily_service.dart';
import 'package:caraudit/constants/colors.dart';
import 'package:caraudit/constants/dimens.dart';
import 'package:caraudit/helpers/navigator.dart';
import 'package:caraudit/models/subscription_model.dart';
import 'package:caraudit/ui/payment/chargily_checkout_screen.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Clé SharedPreferences du dernier abonnement payé.
const String kActivePlanKey = 'active_plan';

class PaymentMethodsScreen extends StatefulWidget {
  final PlanModel plan;

  const PaymentMethodsScreen({super.key, required this.plan});

  @override
  State<PaymentMethodsScreen> createState() => _PaymentMethodsScreenState();
}

class _PaymentMethodsScreenState extends State<PaymentMethodsScreen> {
  final ChargilyService _chargily = ChargilyService();
  bool _busy = false;

  Future<void> _pay(ChargilyPaymentMethod method) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final checkout = await _chargily.createCheckout(
        amount: widget.plan.amount,
        method: method,
        description: 'CarAudit365 - ${widget.plan.name}',
        metadata: {'plan': widget.plan.name},
      );
      if (!mounted) return;
      await AppNavigator.fadeInPush(
          context, ChargilyCheckoutScreen(checkoutUrl: checkout.checkoutUrl));
      // La redirection ne suffit pas : on relit toujours l'état réel du
      // paiement auprès de Chargily avant d'activer l'abonnement.
      final status = (await _chargily.getCheckout(checkout.id)).status;
      if (!mounted) return;
      if (status == ChargilyStatus.paid) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(kActivePlanKey, widget.plan.name);
        if (!mounted) return;
        await _showResult(
            true, 'Paiement réussi. Votre abonnement « ${widget.plan.name} » est actif.');
        if (mounted) AppNavigator.pop(context, true);
      } else if (status == ChargilyStatus.pending ||
          status == ChargilyStatus.processing) {
        await _showResult(false,
            'Le paiement n\'est pas encore confirmé. Réessayez dans quelques instants.');
      } else {
        await _showResult(false, 'Le paiement a échoué ou a été annulé.');
      }
    } on ChargilyException catch (e) {
      if (mounted) await _showResult(false, e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _showResult(bool success, String message) => showDialog<void>(
        context: context,
        builder: (c) => AlertDialog(
          icon: Icon(success ? Icons.check_circle : Icons.error_outline,
              color: success ? kGreenColor : kRedColor, size: 48),
          content: Text(message, textAlign: TextAlign.center),
          actions: [
            TextButton(
                onPressed: () => Navigator.of(c).pop(), child: const Text('OK'))
          ],
        ),
      );

  void _payCash() => _showResult(true,
      'Présentez-vous à notre agence pour régler ${widget.plan.price} en espèces.');

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      body: Stack(
        children: [
          Container(height: 180, color: AppColors.primary),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Column(
                children: [
                  SPACE_NORMAL,
                  Row(
                    children: [
                      IconButton(
                          onPressed: () => AppNavigator.pop(context),
                          icon: const Icon(Icons.arrow_back)),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text("Paiement",
                                style: TextStyle(
                                    color: Colors.black,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 20)),
                            Text(
                              "${widget.plan.name} : ${widget.plan.price}",
                              style: const TextStyle(
                                  fontSize: 12, color: Colors.black87),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  SPACE_HUGE,
                  PaymentMethodTile(
                    title: "Payer par carte Edahabia (CCP)",
                    leadingAsset: "ic_baridi",
                    onTap: () => _pay(ChargilyPaymentMethod.edahabia),
                  ),
                  PaymentMethodTile(
                    title: "Payer par carte CIB",
                    leadingAsset: "ic_cib",
                    onTap: () => _pay(ChargilyPaymentMethod.cib),
                  ),
                  PaymentMethodTile(
                    title: "Payer en espèces à l'agence",
                    leadingAsset: "ic_cash",
                    onTap: _payCash,
                  ),
                  SPACE_NORMAL,
                  const Text(
                    "Paiement sécurisé par Chargily Pay",
                    style: TextStyle(fontSize: 12, color: kSecondaryGrey),
                  ),
                ],
              ),
            ),
          ),
          if (_busy)
            Container(
              color: Colors.black26,
              child: const Center(child: CircularProgressIndicator()),
            ),
        ],
      ),
    );
  }
}

class PaymentMethodTile extends StatelessWidget {
  final String title;
  final String leadingAsset;
  final Function() onTap;

  const PaymentMethodTile({
    super.key,
    required this.title,
    required this.leadingAsset,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: InkWell(
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: kBorderColor.withOpacity(.4)),
              color: Colors.white),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8.0),
            child: ListTile(
              title: Text(
                title,
                style: const TextStyle(
                    color: Colors.black, fontWeight: FontWeight.w700),
              ),
              leading: Image.asset(
                'assets/icons/$leadingAsset.png',
              ),
            ),
          ),
        ),
      ),
    );
  }
}
