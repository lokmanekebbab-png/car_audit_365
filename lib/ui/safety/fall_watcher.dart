import 'dart:async';

import 'package:caraudit/report/account_store.dart';
import 'package:caraudit/safety/fall_detector.dart';
import 'package:caraudit/safety/safety_service.dart';
import 'package:caraudit/ui/safety/fall_alert_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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

  static const _native = MethodChannel('caraudit/safety');

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Choc détecté par le service Android (surveillance appli fermée) alors
    // que l'application est à l'écran : même écran « Tout va bien ? ».
    if (!FallWatcher.debugDisabled) {
      _native.setMethodCallHandler((call) async {
        if (call.method == 'fallDetected') {
          final args = call.arguments;
          _alert(test: args is Map && args['test'] == true);
        }
        return null;
      });
    }
  }

  @override
  void dispose() {
    if (!FallWatcher.debugDisabled) _native.setMethodCallHandler(null);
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

  Future<void> _alert({bool test = false}) async {
    if (_showing || !mounted) return;
    _showing = true;
    await Navigator.of(context).push(MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => FallAlertScreen(test: test, seconds: test ? 10 : 30)));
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
