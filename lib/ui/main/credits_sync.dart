import 'package:caraudit/api/credits/credits_api.dart';
import 'package:caraudit/auth/auth_service.dart';
import 'package:caraudit/report/account_store.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Récupère le solde de crédits sur le serveur dès qu'un compte Google est
/// connecté (et à chaque retour dans l'application).
class CreditsSync extends ConsumerStatefulWidget {
  final Widget child;
  const CreditsSync({super.key, required this.child});

  @override
  ConsumerState<CreditsSync> createState() => _CreditsSyncState();
}

class _CreditsSyncState extends ConsumerState<CreditsSync>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _sync());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.resumed) _sync();
  }

  Future<void> _sync() async {
    final api = ref.read(creditsApiProvider);
    if (api == null || ref.read(authServiceProvider).currentUser == null)
      return;
    try {
      final me = await api.me();
      if (!mounted) return;
      await ref
          .read(accountProvider.notifier)
          .setServerCredits(me.credits, unlocked: me.unlocked);
    } catch (_) {
      // Hors ligne : on garde le dernier solde connu.
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(authUserProvider, (prev, next) {
      if (next.valueOrNull != null) _sync();
    });
    return widget.child;
  }
}
