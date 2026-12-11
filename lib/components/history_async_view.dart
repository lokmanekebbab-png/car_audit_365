import 'package:caraudit/api/vehicle/api_exception.dart';
import 'package:caraudit/constants/colors.dart';
import 'package:caraudit/helpers/vin_utils.dart';
import 'package:caraudit/providers/vehicle_history_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Affiche une donnée d'historique réel (carapi.dev) avec les états
/// communs : VIN invalide, clé absente, chargement, erreur, résultat.
class HistoryAsyncView<T> extends ConsumerWidget {
  final String vin;
  final ProviderBase<AsyncValue<T>> Function(String vin) provider;
  final Widget Function(BuildContext context, T value) builder;

  /// false : la donnée a des sources gratuites, la clé carapi.dev
  /// n'est pas indispensable.
  final bool requiresCarApiKey;

  const HistoryAsyncView({
    this.requiresCarApiKey = true,
    super.key,
    required this.vin,
    required this.provider,
    required this.builder,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!VinUtils.isValid(vin)) {
      return const HistoryMessage(
          'Numéro de châssis (VIN) absent ou invalide : '
          'impossible de rechercher l\'historique.');
    }
    if (requiresCarApiKey &&
        !ref.watch(vehicleHistoryRepositoryProvider).isConfigured) {
      return const HistoryMessage(
          'Source carapi.dev non configurée (clé API manquante).');
    }
    final normalized = VinUtils.normalize(vin);
    return ref.watch(provider(normalized)).when(
          loading: () => const Padding(
            padding: EdgeInsets.all(32),
            child: Column(
              children: [
                CircularProgressIndicator(strokeWidth: 2),
                SizedBox(height: 12),
                Text(
                    'Recherche dans les bases en ligne…\n'
                    'La première recherche peut prendre jusqu\'à une minute.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12, color: kSecondaryGrey)),
              ],
            ),
          ),
          error: (e, _) => Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    e is ApiException
                        ? e.userMessage
                        : 'Le service est momentanément indisponible.',
                    style: const TextStyle(color: kRedColor, fontSize: 13),
                  ),
                ),
                TextButton(
                  onPressed: () => ref.invalidate(provider(normalized)),
                  child: const Text('Réessayer'),
                ),
              ],
            ),
          ),
          data: (v) => builder(context, v),
        );
  }
}

class HistoryMessage extends StatelessWidget {
  final String text;
  const HistoryMessage(this.text, {super.key});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(24),
        child: Text(text,
            textAlign: TextAlign.center,
            style: const TextStyle(color: kSecondaryGrey, fontSize: 13)),
      );
}

const kHistorySourceNote = Text(
  'Source : carapi.dev (bases européennes)',
  style: TextStyle(fontSize: 11, color: kSecondaryGrey),
);

class SourceNote extends StatelessWidget {
  final List<String> sources;
  const SourceNote(this.sources, {super.key});

  @override
  Widget build(BuildContext context) => Text(
        'Source${sources.length > 1 ? 's' : ''} : ${sources.join(' · ')}',
        style: const TextStyle(fontSize: 11, color: kSecondaryGrey),
      );
}
