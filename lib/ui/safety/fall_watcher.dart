import 'dart:async';

import 'package:caraudit/report/account_store.dart';
import 'package:caraudit/safety/fall_detector.dart';
import 'package:caraudit/safety/safety_service.dart';
import 'package:caraudit/ui/safety/fall_alert_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Écoute l'accéléromètre tant que l'application est ouverte et que la
/// détection est activée (Compte). Ouvre « Tout va bien ? » en cas de chute.
class FallWatcher extends ConsumerStatefulWidget {
  /// Désactive l'écoute (tests et captures, sans téléphone).
  static bool debugDisabled = false;

  final Widget child;
  const FallWatcher({super.key, required this.child});

  @override
  ConsumerState<FallWatcher> createState() => _FallWatcherState();
}

class _FallWatcherState extends ConsumerState<FallWatcher>
    with WidgetsBindingObserver {
  final _detector = FallDetector();
  StreamSubscription<double>? _sub;
  bool _showing = false;
  bool _foreground = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _sub?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    _foreground = s == AppLifecycleState.resumed;
    _sync(ref.read(accountProvider).fallDetection);
  }

  void _sync(bool enabled) {
    final want = enabled && _foreground && !FallWatcher.debugDisabled;
    if (want && _sub == null) {
      _detector.reset();
      _sub = const SafetyService().accelerometer().listen(
        (m) {
          if (_detector.add(m, DateTime.now())) _alert();
        },
        onError: (_) {},
        cancelOnError: true,
      );
    } else if (!want && _sub != null) {
      _sub!.cancel();
      _sub = null;
    }
  }

  Future<void> _alert() async {
    if (_showing || !mounted) return;
    _showing = true;
    await Navigator.of(context).push(MaterialPageRoute(
        fullscreenDialog: true, builder: (_) => const FallAlertScreen()));
    _showing = false;
  }

  @override
  Widget build(BuildContext context) {
    final account = ref.watch(accountProvider);
    if (account.loaded) {
      WidgetsBinding.instance
          .addPostFrameCallback((_) => _sync(account.fallDetection));
    }
    return widget.child;
  }
}
