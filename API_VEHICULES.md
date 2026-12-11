# CarAudit365 — Intégration des API véhicules

Cette mise à jour connecte l'application à des bases de données véhicules en ligne. Elle identifie un véhicule à partir de son VIN et remplit les listes de marques et de modèles. Aucune nouvelle dépendance n'est nécessaire : `http`, `flutter_riverpod` et `shared_preferences` sont déjà dans `pubspec.yaml`.

## Sources de données

| Source | Coût | Clé | Utilisée pour |
| --- | --- | --- | --- |
| [NHTSA vPIC](https://vpic.nhtsa.dot.gov/api/) | Gratuit | Aucune | Décodage VIN, marques, modèles |
| [API Ninjas Cars](https://api-ninjas.com/api/cars) `/v2/carfacets` | Gratuit | Oui | Marques et modèles, marché mondial |
| API Ninjas `/v2/cars` | Premium | Oui | Fiches techniques complètes (moteurs, puissance, dimensions) |
| Catalogue local (`lib/repositories/local_vehicle_catalog.dart`) | — | — | Marques et modèles courants en Algérie, hors ligne |
| Analyse locale du VIN (`lib/helpers/vin_utils.dart`) | — | — | Constructeur, région, année, chiffre de contrôle, hors ligne |

Limites à connaître :

- **vPIC** décode surtout les véhicules du marché nord-américain. Pour un VIN européen (Renault, Dacia, Peugeot), il reconnaît souvent la marque mais pas toujours le modèle. L'analyse locale et API Ninjas complètent.
- **API Ninjas** : selon ses conditions, l'usage commercial exige un abonnement premium.
- **Plaques algériennes** : aucune API publique ne relie une plaque à un véhicule. La recherche par plaque reste limitée aux véhicules enregistrés dans CarAudit365 (aujourd'hui `static/cars_data.dart`, demain votre backend).

## Configuration

Sans clé, l'application utilise NHTSA vPIC et le catalogue local.

```bash
# Avec une clé API Ninjas gratuite (listes de marques et modèles mondiales)
flutter run --dart-define=API_NINJAS_KEY=votre_cle

# Avec un abonnement premium (fiches techniques, liste des moteurs)
flutter build apk --dart-define=API_NINJAS_KEY=votre_cle --dart-define=API_NINJAS_PREMIUM=true
```

La clé n'est jamais écrite dans le code source. Créez-la sur https://api-ninjas.com.

## Ce qui change dans l'application

1. **Recherche par VIN** (`ui/search/search_sheet.dart`) : un VIN absent de CarAudit365 est maintenant décodé par les API. L'écran du véhicule s'ouvre avec les données constructeur et le statut « Not Verified ». Les résultats aléatoires de démonstration sont supprimés.
2. **Recherche par plaque** : la plaque est validée au format algérien (`NNNNN-CAA-WW`), puis cherchée parmi les véhicules connus. Si elle n'y est pas, l'écran « CAR NOT FOUND » s'affiche. Avant, un véhicule fictif s'affichait parfois au hasard.
3. **Fiche véhicule** (`view_car_screen.dart`, `d_main_screen.dart`) : nouvelle section « Données constructeur » qui décode le VIN du véhicule (marque, modèle, année, moteur, carrosserie, usine).
4. **Ajout d'une voiture, étape 1** (`f_car_basics.dart`) : les marques et les modèles viennent des API, les marques courantes en Algérie en tête. Les moteurs viennent des fiches premium, sinon de l'ancienne liste locale.
5. **android/app/build.gradle** : si `key.properties` est absent, la version release est signée avec la clé de débogage au lieu d'échouer.
6. **AndroidManifest.xml** : ajout de la permission `INTERNET`, absente jusqu'ici. Sans elle, aucun appel réseau n'aboutissait en version release.

## Nouveaux fichiers

```
lib/
├── api/vehicle/
│   ├── vehicle_api_config.dart    URLs, clé (--dart-define), délais, durées de cache
│   ├── vehicle_api_client.dart    client HTTP : timeout, JSON, erreurs
│   ├── api_exception.dart         erreur unique + message en français
│   ├── nhtsa_vpic_service.dart    DecodeVinValues, GetMakesForVehicleType, GetModelsForMake
│   └── api_ninjas_service.dart    /v2/carfacets (gratuit), /v2/cars (premium)
├── models/vehicle_catalog.dart    VehicleMake, VehicleModelName, VinDecodeResult, CarSpecification
├── repositories/
│   ├── vehicle_repository.dart    combine les sources, gère les pannes et le hors-ligne
│   ├── vehicle_cache.dart         cache persistant (7 jours listes, 30 jours VIN)
│   └── local_vehicle_catalog.dart marques et modèles courants en Algérie
├── providers/vehicle_catalog_provider.dart   providers Riverpod
├── helpers/
│   ├── vin_utils.dart             validation VIN, chiffre de contrôle, WMI, année
│   └── dz_plate.dart              plaque algérienne + 58 wilayas
└── components/vehicle_specs_section.dart     section « Données constructeur »
test/
├── vin_utils_test.dart
└── vehicle_repository_test.dart   tests sans réseau (MockClient)
```

## Utiliser la couche dans d'autres écrans

```dart
// Décoder un VIN
final result = await ref.read(vehicleRepositoryProvider).decodeVin(vin);

// Dans un widget : liste des modèles d'une marque
final models = ref.watch(vehicleModelsProvider(const ModelsQuery('Dacia')));

// Valider une plaque saisie
final plate = DzPlate.tryParse('01750-108-25'); // Constantine, 2008
```

Les erreurs sont toutes des `ApiException`, avec `userMessage` prêt à afficher.

## Vérifier

```bash
flutter pub get
flutter analyze
flutter test test/vin_utils_test.dart test/vehicle_repository_test.dart
```

Le fichier `test/widget_test.dart` d'origine (test « counter » du modèle Flutter) échouait déjà avant cette mise à jour. Il est à supprimer ou à réécrire.

## Prochaine étape conseillée

Brancher l'historique réel (kilométrage, entretiens, accidents, assurance) sur votre backend `BASE_URL`, déjà configuré dans `constants/strings.dart`. Le `VehicleRepository` peut alors interroger ce backend en premier pour une plaque ou un VIN, puis compléter avec les API publiques.

## Obtenir l'APK sans installer Flutter

Le fichier `.github/workflows/build-apk.yml` compile l'APK sur les serveurs de GitHub, gratuitement.

1. Envoyez le projet sur un dépôt GitHub (le vôtre, `car_audit_365`).
2. Onglet **Actions** > **Build APK** > **Run workflow** (il se lance aussi à chaque push sur `main`).
3. Après 5 à 10 minutes, ouvrez le run terminé et téléchargez **CarAudit365-apk** dans la section *Artifacts* (un zip contenant `app-release.apk`).
4. Sur le téléphone : copiez l'APK, ouvrez-le et autorisez l'installation depuis cette source.

Sans fichier `android/key.properties` (jamais envoyé sur GitHub), l'APK est signé avec la clé de débogage : il s'installe sur un téléphone mais ne peut pas être publié sur Google Play. Sur un poste qui possède `key.properties`, `flutter build apk` utilise toujours votre clé de publication.

Avec Flutter installé sur un ordinateur, la commande équivalente est :

```bash
flutter build apk --release
# résultat : build/app/outputs/flutter-apk/app-release.apk
```
