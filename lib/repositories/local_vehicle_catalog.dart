/// Catalogue local des marques et modèles les plus courants en Algérie.
///
/// Il sert de base hors ligne et passe en tête des listes : les API publiques
/// (vPIC surtout) couvrent mal certains modèles du marché algérien.
/// À enrichir librement.
const Map<String, List<String>> localVehicleCatalog = {
  'Renault': ['Clio', 'Symbol', 'Megane', 'Kangoo', 'Captur', 'Master'],
  'Dacia': ['Logan', 'Sandero', 'Sandero Stepway', 'Duster', 'Dokker'],
  'Peugeot': ['208', '301', '308', '2008', '3008', 'Partner', 'Boxer'],
  'Citroën': ['C3', 'C4', 'Berlingo', 'C-Elysée', 'Jumper'],
  'Volkswagen': ['Polo', 'Golf', 'Caddy', 'Passat', 'Tiguan'],
  'SEAT': ['Ibiza', 'Leon', 'Arona'],
  'Škoda': ['Fabia', 'Octavia', 'Rapid'],
  'Fiat': ['Tipo', 'Doblo', 'Panda', '500'],
  'Hyundai': ['Atos', 'i10', 'Accent', 'Elantra', 'Tucson', 'Creta'],
  'Kia': ['Picanto', 'Rio', 'Cerato', 'Sportage'],
  'Toyota': ['Yaris', 'Corolla', 'Hilux', 'Land Cruiser', 'RAV4'],
  'Nissan': ['Sunny', 'Micra', 'Qashqai', 'Navara'],
  'Suzuki': ['Alto', 'Swift', 'Celerio', 'Vitara'],
  'Chevrolet': ['Spark', 'Aveo', 'Sail'],
  'Ford': ['Fiesta', 'Focus', 'Ranger'],
  'Mercedes-Benz': ['Classe A', 'Classe C', 'Classe E', 'Sprinter'],
  'BMW': ['Série 1', 'Série 3', 'Série 5', 'X3'],
  'Audi': ['A3', 'A4', 'A6', 'Q3', 'Q5'],
  'Chery': ['Tiggo'],
  'Geely': ['Emgrand'],
};
