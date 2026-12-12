import 'package:caraudit/ui/account/legal_texts_i18n.dart';

// Textes juridiques de CarAudit365 (Algérie).
//
// Structure inspirée des pages juridiques usuelles des applications
// algériennes (loi n° 18-07 du 10 juin 2018), rédigée pour CarAudit365.
// À FAIRE RELIRE PAR UN JURISTE AVANT LA MISE EN LIGNE.

/// Informations légales de l'éditeur.
class CompanyInfo {
  static const brand = 'CarAudit365';
  static const name = 'SARL ELEGANCE EVENTS (startup)';
  static const address = 'Lot El Hayet N°311, Constantine, Algérie';
  static const rc = '24B0074622-00/25';
  static const nif = '002425007462253';
  static const nis = '002425010025170';
  static const support = 'support@caraudit365.com';
  static const dpo = 'dpo@caraudit365.com';
  static const phone = '+213 794 57 87 27';
}

enum LegalDocKind { privacy, terms, cookies }

class LegalDoc {
  final String title;
  final String updated;
  final List<(String, String)> sections;
  const LegalDoc(this.title, this.updated, this.sections);

  /// Document dans la langue demandée (français par défaut, version qui fait foi).
  static LegalDoc of(LegalDocKind k, [String lang = 'fr']) =>
      switch ((k, lang)) {
        (LegalDocKind.privacy, 'en') => legalPrivacyEn,
        (LegalDocKind.terms, 'en') => legalTermsEn,
        (LegalDocKind.cookies, 'en') => legalCookiesEn,
        (LegalDocKind.privacy, 'ar') => legalPrivacyAr,
        (LegalDocKind.terms, 'ar') => legalTermsAr,
        (LegalDocKind.cookies, 'ar') => legalCookiesAr,
        (LegalDocKind.privacy, 'zh') => legalPrivacyZh,
        (LegalDocKind.terms, 'zh') => legalTermsZh,
        (LegalDocKind.cookies, 'zh') => legalCookiesZh,
        (LegalDocKind.privacy, _) => privacyPolicy,
        (LegalDocKind.terms, _) => termsOfUse,
        (LegalDocKind.cookies, _) => cookiesPolicy,
      };

  /// Mention « la version française fait foi » (vide en français).
  static String notice(String lang) => switch (lang) {
        'en' => legalNoticeEn,
        'ar' => legalNoticeAr,
        'zh' => legalNoticeZh,
        _ => '',
      };
}

const _updated = 'Dernière mise à jour : 12 décembre 2026';

const _editor = '''${CompanyInfo.name}
Siège social : ${CompanyInfo.address}
Registre de commerce : ${CompanyInfo.rc}
NIF : ${CompanyInfo.nif}
NIS : ${CompanyInfo.nis}
Adresse électronique : ${CompanyInfo.support} | ${CompanyInfo.dpo}
Service client : ${CompanyInfo.phone}''';

// ---------------------------------------------------------------------------
// POLITIQUE DE CONFIDENTIALITÉ
// ---------------------------------------------------------------------------
const privacyPolicy = LegalDoc('Politique de confidentialité', _updated, [
  (
    'Préambule',
    "CarAudit365 attache une grande importance à la protection de la vie privée de ses utilisateurs. La présente politique est établie conformément à la loi n° 18-07 du 10 juin 2018 relative à la protection des personnes physiques dans le traitement des données à caractère personnel, ainsi qu'aux autres textes algériens applicables."
  ),
  (
    '1. Définitions',
    "« Donnée à caractère personnel » : toute information concernant une personne physique identifiée ou identifiable.\n« Utilisateur » : toute personne qui télécharge, installe ou utilise l'application CarAudit365.\n« Rapport » : document d'historique d'un véhicule établi à partir de son numéro d'identification (VIN).\n« CarAudit365 », « nous » : la société éditrice de l'application, désignée ci-dessous."
  ),
  (
    '2. Objet de la présente politique',
    "Cette politique explique quelles données nous collectons, pourquoi, sur quel fondement, avec qui elles sont partagées, combien de temps elles sont conservées et comment vous pouvez exercer vos droits."
  ),
  ('3. Responsable du traitement', _editor),
  (
    '4. Délégué à la protection des données',
    "Pour toute question relative à vos données personnelles, vous pouvez contacter notre délégué à la protection des données (DPO) à l'adresse ${CompanyInfo.dpo}."
  ),
  (
    '5. Données collectées',
    "• Données de compte : nom ou pseudo, adresse électronique, photo de profil Google le cas échéant et mode de connexion (Google ou e-mail). Le mot de passe est géré par Google Firebase Authentication : CarAudit365 n'y a jamais accès.\n• Données de recherche : numéros VIN et immatriculations saisis ou scannés, rapports achetés.\n• Carnet d'entretien (si vous l'utilisez) : fiche du véhicule (VIN, marque, modèle, motorisation, immatriculation, kilométrage, dates d'échéance du contrôle technique, de l'assurance et de la vignette), interventions, dépenses, factures, photos et vidéos que vous ajoutez, avec leur date, leur kilométrage, leur empreinte numérique et, si vous l'autorisez, leur position GPS. Votre identité et l'immatriculation ne sont jamais publiées.\n• Contributions partagées (si vous le choisissez) : interventions publiées dans l'historique d'un VIN après validation, sans votre nom, et photos de véhicule floutées sur le téléphone (plaque masquée) pour la base des modèles.\n• Carte grise : lorsque vous la scannez, la lecture se fait sur le téléphone. Seuls le VIN, l'immatriculation, l'année de première mise en circulation, la marque et l'énergie sont repris. Le nom, l'adresse et la date de naissance ne sont jamais lus ni enregistrés, et la photo est supprimée.\n• Photos prises avec la caméra pour lire le VIN : l'analyse se fait sur le téléphone, la photo n'est pas envoyée à nos serveurs.\n• Contact d'urgence (si vous l'activez) : nom et numéro de téléphone de la personne que vous désignez, et vos choix (SMS automatique, photos, surveillance application fermée). Si un choc est détecté et que vous ne répondez pas, un SMS contenant votre position GPS et un lien privé vers les photos des caméras avant et arrière est envoyé depuis votre téléphone à ce seul contact.\n• Sauvegarde du compte : vos réglages, rapports achetés, factures et contact d'urgence sont enregistrés sur votre compte pour être retrouvés sur un autre téléphone.\n• Données de paiement : montant, offre choisie, identifiant et statut de la transaction. Les données de carte CIB ou Edahabia sont saisies directement chez Chargily Pay ; CarAudit365 n'y a jamais accès.\n• Position GPS : uniquement pour un signalement, pour l'alerte au contact d'urgence et pour les photos du carnet, après votre autorisation.\n• Données de l'accéléromètre : analysées sur le téléphone pour la détection de choc, jamais enregistrées ni transmises.\n• Messages envoyés au service client.\n• Données techniques : modèle de l'appareil, version d'Android et de l'application, langue, journaux d'erreurs."
  ),
  (
    '6. Finalités',
    "Vos données servent à :\n• créer et gérer votre compte, et sauvegarder vos données pour les retrouver sur un autre téléphone ;\n• établir et vous fournir les rapports de véhicules ;\n• tenir votre carnet d'entretien et vous rappeler les échéances ;\n• enrichir l'historique des véhicules avec les contributions que vous choisissez de partager ;\n• traiter vos paiements et émettre vos factures ;\n• alerter votre contact d'urgence après un choc, et préparer les signalements que vous décidez d'envoyer aux autorités ou à vos proches ;\n• répondre à vos demandes ;\n• prévenir la fraude et sécuriser le service ;\n• respecter nos obligations légales, comptables et fiscales ;\n• améliorer l'application (statistiques anonymes)."
  ),
  (
    '7. Fondements du traitement',
    "• L'exécution du contrat qui nous lie (compte, rapports, paiements).\n• Le respect d'une obligation légale (facturation, réquisitions des autorités).\n• Notre intérêt légitime (sécurité, lutte contre la fraude, amélioration du service).\n• Votre consentement (position GPS, notifications), que vous pouvez retirer à tout moment dans les réglages du téléphone ou de l'application."
  ),
  (
    '8. Destinataires des données',
    "• Le personnel habilité de CarAudit365, dans la limite de ses fonctions.\n• Google (Firebase Authentication et Cloud Firestore) : connexion et hébergement de votre compte, de votre carnet et de vos sauvegardes.\n• Cloudflare : serveur de l'application et stockage des photos et vidéos du carnet et des alertes.\n• Chargily Pay, pour le traitement des paiements.\n• Les fournisseurs de données sur les véhicules (bases internationales de décodage VIN, de kilométrage, de vol et de rappels) : seul le numéro VIN leur est transmis, jamais votre identité.\n• Votre contact d'urgence, uniquement lors d'une alerte : SMS avec votre position et lien privé vers les photos.\n• Les autorités administratives et judiciaires, sur réquisition légale.\nUn signalement (SMS ou partage) n'est envoyé qu'aux destinataires que vous choisissez vous-même. CarAudit365 ne transmet aucune donnée à la Police ou à la Gendarmerie sans votre action. Nous ne vendons pas vos données et ne les utilisons pas pour de la publicité."
  ),
  (
    "9. Transferts hors d'Algérie",
    "Votre compte, votre carnet et vos sauvegardes sont hébergés par Google Firebase dans l'Union européenne (Belgique). Le serveur de l'application et les photos et vidéos sont hébergés par Cloudflare. Certains fournisseurs de données sur les véhicules sont situés à l'étranger ; seul le numéro VIN, qui ne permet pas à lui seul de vous identifier, leur est transmis. Ces transferts sont effectués dans le respect des conditions prévues par la loi n° 18-07, avec des prestataires tenus à la confidentialité et à la sécurité des données."
  ),
  (
    '10. Durées de conservation',
    "• Compte et sauvegarde (réglages, rapports achetés, factures, contact d'urgence) : jusqu'à la suppression du compte, ou 3 ans après la dernière activité.\n• Carnet d'entretien, photos et vidéos : jusqu'à ce que vous les supprimiez ou que vous supprimiez votre compte.\n• Photos d'une alerte de choc : 7 jours, puis supprimées automatiquement (ou dès que vous indiquez que tout va bien).\n• Contributions validées dans l'historique d'un VIN et photos floutées de la base des modèles : conservées sans lien avec votre identité.\n• Factures et données comptables : 10 ans, conformément à la loi.\n• Messages au service client : 3 ans.\n• Données de lutte contre la fraude : 5 ans maximum."
  ),
  (
    '11. Sécurité',
    "Nous mettons en œuvre des mesures techniques et organisationnelles adaptées (chiffrement des échanges, stockage sécurisé des identifiants, accès restreints) pour protéger vos données contre la perte, l'accès non autorisé ou la divulgation. En cas de violation de données susceptible de porter atteinte à vos droits, nous informerons l'autorité compétente et les personnes concernées dans les conditions prévues par la loi."
  ),
  (
    '12. Cookies et traceurs',
    "L'application et le site CarAudit365 peuvent utiliser des cookies et traceurs. Leur fonctionnement est détaillé dans notre Politique de cookies."
  ),
  (
    '13. Mineurs',
    "CarAudit365 est destiné aux personnes âgées de 18 ans et plus. Nous ne collectons pas sciemment de données concernant des mineurs."
  ),
  (
    '14. Vos droits',
    "Conformément à la loi n° 18-07, vous disposez d'un droit d'information, d'accès, de rectification, d'opposition et de suppression de vos données. Vous pouvez exercer ces droits en écrivant à dpo@caraudit365.com, en précisant votre demande et en joignant tout élément permettant de vous identifier. Nous répondons dans les délais légaux.\nVous pouvez supprimer votre compte et ses données à tout moment dans l'application (Compte > Supprimer mon compte) ou en suivant les indications de la page https://caraudit365-api.lokmanekebbab.workers.dev/account/delete.\nVous pouvez également saisir l'Autorité nationale de protection des données à caractère personnel (ANPDP)."
  ),
  (
    '15. Modifications',
    "Nous pouvons modifier la présente politique pour tenir compte de l'évolution de l'application ou de la loi. La version en vigueur est toujours accessible dans l'application, avec sa date de mise à jour. En cas de changement important, vous en serez informé."
  ),
  (
    '16. Entrée en vigueur',
    'La présente politique entre en vigueur à la date de sa publication dans l\'application.'
  ),
]);

// ---------------------------------------------------------------------------
// CONDITIONS GÉNÉRALES D'UTILISATION ET DE VENTE
// ---------------------------------------------------------------------------
const termsOfUse = LegalDoc("Conditions générales d'utilisation", _updated, [
  ('Éditeur', _editor),
  (
    '1. Objet',
    "Les présentes conditions générales d'utilisation et de vente (« CGU ») encadrent l'accès à l'application CarAudit365 et l'achat de rapports d'historique de véhicules. En créant un compte ou en utilisant l'application, vous acceptez les CGU sans réserve."
  ),
  (
    '2. Description du service',
    "CarAudit365 permet de rechercher un véhicule par son numéro VIN (saisi ou scanné) ou, pour certains pays, par son immatriculation, et d'obtenir :\n• un aperçu gratuit (marque, modèle, année, caractéristiques) ;\n• un rapport complet payant : photos, relevés kilométriques, dommages, vérification de vol, rappels constructeur, chronologie et spécifications, téléchargeable en PDF.\nL'application propose aussi des outils de sécurité : signalement d'un incident et détection de chute."
  ),
  (
    "3. Conditions d'accès et compte",
    "Le service est réservé aux personnes âgées de 18 ans et plus. Vous vous engagez à fournir des informations exactes et à garder vos identifiants confidentiels. Toute activité réalisée depuis votre compte est réputée effectuée par vous. Vous pouvez demander la fermeture de votre compte à tout moment à ${CompanyInfo.support}."
  ),
  (
    '4. Offres, prix et paiement',
    "Les rapports sont vendus à l'unité ou par lot, aux prix affichés dans l'application en dinars algériens (DA), toutes taxes comprises. Le paiement s'effectue en ligne par carte CIB ou Edahabia via Chargily Pay. Les crédits sont ajoutés à votre compte dès la confirmation du paiement par Chargily Pay. Chaque rapport débloqué consomme un crédit ; un rapport déjà débloqué peut être consulté à nouveau sans frais. Les crédits sont valables 6 mois à compter de l'achat. CarAudit365 n'est pas responsable des paiements effectués avec une carte utilisée frauduleusement."
  ),
  (
    '5. Absence de remboursement',
    "Le rapport étant un contenu numérique fourni immédiatement après le paiement, vous reconnaissez qu'il est exécuté dès son déblocage. Les crédits achetés, utilisés ou non, ne sont ni remboursables ni échangeables contre de l'argent. En cas de double débit ou d'erreur technique imputable au service, contactez le service client : la situation sera régularisée."
  ),
  (
    '6. Nature et fiabilité des informations',
    "Les rapports rassemblent des données issues de bases de données tierces, algériennes et internationales. CarAudit365 n'en est pas l'auteur et ne peut garantir qu'elles sont exhaustives, exactes ou à jour : l'absence d'un événement dans un rapport ne prouve pas qu'il n'a pas eu lieu. Le rapport est une aide à la décision et ne remplace ni l'inspection du véhicule par un professionnel, ni le contrôle technique, ni la vérification des documents officiels. CarAudit365 est tenu à une obligation de moyens."
  ),
  (
    '7. Signalements et outils de sécurité',
    "Les fonctions « Signaler un incident », « Alerter les autorités » et « Détection de chute » préparent un appel ou un message ; elles n'envoient rien automatiquement et ne remplacent pas les services d'urgence. CarAudit365 n'est pas relié directement à la Police, à la Gendarmerie ni à la Protection civile. Vous vous engagez à ne pas effectuer de faux signalements : un signalement abusif peut engager votre responsabilité pénale. Face à un véhicule signalé volé, ne prenez aucun risque et laissez agir les autorités."
  ),
  (
    '8. Utilisations interdites',
    "Il est interdit :\n• d'utiliser le service à des fins illicites, frauduleuses ou de harcèlement ;\n• de chercher à identifier le propriétaire d'un véhicule ;\n• d'extraire, copier ou revendre les rapports ou les données de l'application de manière automatisée ou à grande échelle ;\n• de perturber le fonctionnement de l'application ou de contourner ses mesures de sécurité."
  ),
  (
    '9. Sanctions',
    "En cas de manquement aux CGU, CarAudit365 peut suspendre ou fermer le compte concerné, sans préjudice de toute action en justice."
  ),
  (
    '10. Propriété intellectuelle',
    "La marque CarAudit365, son logo, l'application, ses textes, graphismes, bases de données et rapports sont protégés. Toute reproduction ou utilisation sans autorisation écrite est interdite. Les rapports sont destinés à votre usage personnel ; vous pouvez les partager avec l'acheteur ou le vendeur du véhicule concerné. Les logos des marques automobiles appartiennent à leurs propriétaires respectifs et sont affichés à titre d'identification."
  ),
  (
    '11. Responsabilité',
    "CarAudit365 ne saurait être tenu responsable des dommages indirects, des décisions d'achat ou de vente prises sur la base d'un rapport, des interruptions du service dues à la maintenance, à un fournisseur tiers, au réseau ou à un cas de force majeure."
  ),
  (
    '12. Données personnelles',
    "Le traitement de vos données est décrit dans notre Politique de confidentialité, établie conformément à la loi n° 18-07."
  ),
  (
    '13. Liens et services tiers',
    "L'application peut renvoyer vers des services tiers (Chargily Pay, cartes, applications de messagerie). Leur utilisation est soumise à leurs propres conditions."
  ),
  (
    '14. Réclamations',
    "Toute réclamation peut être adressée à ${CompanyInfo.support} ou au ${CompanyInfo.phone}. Les contestations de facturation doivent être formulées dans un délai de 30 jours après le paiement."
  ),
  (
    '15. Modification des CGU',
    "CarAudit365 peut modifier les présentes CGU. La version applicable est celle en vigueur à la date de votre achat ou de votre utilisation."
  ),
  (
    '16. Droit applicable et litiges',
    "Les présentes CGU sont soumises au droit algérien. En cas de litige, une solution amiable sera recherchée en priorité ; à défaut, le litige sera porté devant la juridiction territorialement compétente de Constantine."
  ),
]);

// ---------------------------------------------------------------------------
// POLITIQUE DE COOKIES
// ---------------------------------------------------------------------------
const cookiesPolicy = LegalDoc('Politique de cookies', _updated, [
  (
    'Introduction',
    "Cette politique explique comment CarAudit365 utilise les cookies et technologies similaires sur son site et dans son application. Elle complète notre Politique de confidentialité."
  ),
  (
    "1. Qu'est-ce qu'un cookie ?",
    "Un cookie est un petit fichier enregistré sur votre appareil lorsque vous consultez un site ou utilisez une application. Dans l'application, des équivalents (stockage local, identifiants techniques) jouent le même rôle : retenir vos choix et assurer le bon fonctionnement du service."
  ),
  (
    '2. Cookies et traceurs que nous utilisons',
    "• Strictement nécessaires : connexion à votre compte, sécurité, paiement. Ils ne peuvent pas être désactivés et ne nécessitent pas de consentement.\n"
        "• Fonctionnels : mémorisation de la langue, du thème (clair ou sombre), de vos crédits et rapports sur votre téléphone, du réglage de la détection de chute.\n"
        "• Mesure d'audience : statistiques anonymes d'utilisation pour améliorer le service, uniquement avec votre accord.\n"
        "CarAudit365 n'utilise pas de cookies publicitaires."
  ),
  (
    '3. Cookies de tiers',
    "Lors du paiement, la page sécurisée de Chargily Pay peut déposer ses propres cookies, régis par la politique de Chargily. Il en va de même pour les services tiers que vous ouvrez depuis l'application (cartes, messageries)."
  ),
  (
    '4. Durée de conservation',
    "Les cookies de session sont supprimés à la fermeture. Les autres sont conservés au maximum 13 mois. Les réglages enregistrés sur votre téléphone sont supprimés à la désinstallation de l'application."
  ),
  (
    '5. Gérer vos choix',
    "Sur le site, vous pouvez accepter, refuser ou paramétrer les cookies non essentiels à tout moment, et les supprimer dans les réglages de votre navigateur. Dans l'application, vous pouvez effacer les données locales depuis les réglages Android (Applications > CarAudit365 > Stockage). Refuser certains cookies peut limiter certaines fonctions."
  ),
  (
    '6. Mises à jour',
    "Cette politique peut évoluer. La version en vigueur est toujours disponible dans l'application et sur notre site."
  ),
  ('Contact', "Pour toute question : ${CompanyInfo.dpo}"),
]);
