import 'package:caraudit/api/payment/chargily_config.dart';
import 'package:caraudit/constants/colors.dart';
import 'package:caraudit/helpers/web/web_bridge.dart';
import 'package:caraudit/l10n/l10n.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

/// Force https sur une adresse http:// (le trafic en clair est interdit sur
/// Android et la page de paiement doit rester chiffrée).
String secureCheckoutUrl(String url) {
  final t = url.trim();
  return t.toLowerCase().startsWith('http://')
      ? 'https://${t.substring(7)}'
      : t;
}

/// Résultat de la page de paiement : null si l'utilisateur a fermé la page.
enum CheckoutReturn { success, failure }

/// Affiche la page de paiement Chargily dans l'application et se ferme
/// automatiquement quand Chargily redirige vers success_url ou failure_url.
class ChargilyCheckoutScreen extends StatefulWidget {
  final String checkoutUrl;

  const ChargilyCheckoutScreen({super.key, required this.checkoutUrl});

  @override
  State<ChargilyCheckoutScreen> createState() => _ChargilyCheckoutScreenState();
}

class _ChargilyCheckoutScreenState extends State<ChargilyCheckoutScreen> {
  late final WebViewController _controller;
  int _progress = 0;
  bool _closed = false;

  @override
  void initState() {
    super.initState();
    if (kIsWeb) {
      // Site web : la page Chargily s'ouvre dans un nouvel onglet. Au retour,
      // « J'ai terminé » ferme cet écran et l'état réel est relu chez Chargily.
      WebBridge.open(secureCheckoutUrl(widget.checkoutUrl));
      return;
    }
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(NavigationDelegate(
        onProgress: (p) {
          if (mounted) setState(() => _progress = p);
        },
        onNavigationRequest: (request) {
          final result = _matchReturn(request.url);
          if (result != null) {
            _close(result);
            return NavigationDecision.prevent;
          }
          // Chargily renvoie parfois des liens en http:// : Android les
          // bloque (ERR_CLEARTEXT_NOT_PERMITTED). On recharge en https.
          final secure = secureCheckoutUrl(request.url);
          if (secure != request.url) {
            _controller.loadRequest(Uri.parse(secure));
            return NavigationDecision.prevent;
          }
          return NavigationDecision.navigate;
        },
        onUrlChange: (change) {
          final url = change.url;
          if (url == null) return;
          final result = _matchReturn(url);
          if (result != null) _close(result);
        },
      ))
      ..loadRequest(Uri.parse(secureCheckoutUrl(widget.checkoutUrl)));
  }

  CheckoutReturn? _matchReturn(String raw) {
    final url = secureCheckoutUrl(raw);
    if (url.startsWith(ChargilyConfig.successUrl)) {
      return CheckoutReturn.success;
    }
    if (url.startsWith(ChargilyConfig.failureUrl)) {
      return CheckoutReturn.failure;
    }
    return null;
  }

  void _close(CheckoutReturn result) {
    if (_closed || !mounted) return;
    _closed = true;
    Navigator.of(context).pop(result);
  }

  @override
  Widget build(BuildContext context) {
    if (kIsWeb) return _webWaiting(context);
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.black,
        title: const Text('Paiement sécurisé'),
        bottom: _progress < 100
            ? PreferredSize(
                preferredSize: const Size.fromHeight(3),
                child: LinearProgressIndicator(value: _progress / 100),
              )
            : null,
      ),
      body: WebViewWidget(controller: _controller),
    );
  }

  Widget _webWaiting(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(context.tr('Paiement sécurisé'))),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.lock_outline, size: 48),
              const SizedBox(height: 16),
              Text(
                context.tr(
                    'La page de paiement Chargily s\'est ouverte dans un nouvel onglet. Revenez ici une fois le paiement terminé.'),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text(context.tr('J\'ai terminé')),
              ),
              TextButton(
                onPressed: () =>
                    WebBridge.open(secureCheckoutUrl(widget.checkoutUrl)),
                child: Text(context.tr('Rouvrir la page de paiement')),
              ),
            ]),
          ),
        ),
      );
}
