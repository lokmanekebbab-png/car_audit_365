import 'package:caraudit/api/payment/chargily_config.dart';
import 'package:caraudit/constants/colors.dart';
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
}
