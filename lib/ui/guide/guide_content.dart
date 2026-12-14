// Généré par tool/guide_gen.py : ne pas modifier à la main.
import 'package:flutter/material.dart';

class GuideStep {
  final String title;
  final String body;
  const GuideStep(this.title, this.body);
}

class GuideTopic {
  final String id;
  final IconData icon;
  final Color color;
  final String title;
  final String summary;
  final List<GuideStep> steps;
  const GuideTopic(this.id, this.icon, this.color, this.title, this.summary, this.steps);
}

/// Parties du guide, dans l'ordre d'affichage (textes en français,
/// traduits par context.tr).
const List<GuideTopic> kGuideTopics = [
  GuideTopic("vin", Icons.pin, Color(0xFFFFD21E), "Chercher par numéro de châssis",
      "Trouve l'historique d'une voiture avec les 17 caractères de son VIN.", [
    GuideStep("Ouvre l'onglet Vérifier",
        "En bas de l'écran, touche l'icône radar au centre, puis choisis VIN au-dessus du champ de saisie."),
    GuideStep("Tape ou scanne le VIN",
        "Tape les 17 caractères, ou touche « Scanner le code VIN » pour le lire avec l'appareil photo. Le VIN se trouve sur la carte grise, en bas du pare-brise côté conducteur ou sur le montant de la portière."),
    GuideStep("Lance le scan",
        "Touche « Lancer le scan ». L'aperçu gratuit affiche la marque, le modèle, l'année, le moteur, et ce que le rapport contient (sinistres, photos…)."),
    GuideStep("Obtiens le rapport complet",
        "Touche « Acheter le rapport complet » : un crédit est utilisé. Le rapport reste ensuite dans l'onglet Rapports, tu peux le rouvrir sans payer de nouveau."),
  ]),
  GuideTopic("plate", Icons.badge, Color(0xFF1E88E5), "Chercher par plaque d'immatriculation",
      "Plaque algérienne ou étrangère, saisie case par case.", [
    GuideStep("Choisis IMM",
        "Dans l'onglet Vérifier, touche IMM au-dessus du champ, puis choisis le pays de la plaque (Algérie par défaut)."),
    GuideStep("Remplis les cases",
        "Plaque algérienne : le numéro (3 à 6 chiffres), puis 3 chiffres (type et année), puis 2 chiffres (wilaya). Le curseur passe tout seul à la case suivante. Les plaques étrangères ont leurs propres cases."),
    GuideStep("Véhicule trouvé",
        "Si la voiture est dans la base CarAudit365, l'aperçu s'ouvre comme pour un VIN. Le VIN reste masqué pour protéger le propriétaire."),
    GuideStep("Plaque pas encore connue",
        "Sinon, l'application te propose de scanner le VIN. Les propriétaires peuvent rendre leur voiture trouvable par sa plaque depuis le carnet d'entretien."),
  ]),
  GuideTopic("report", Icons.description, Color(0xFF2E7D32), "Comprendre le rapport",
      "Les 9 rubriques du rapport, dans l'application ou en PDF.", [
    GuideStep("Aperçu",
        "Le résumé : photo, identité du véhicule et nombre de contrôles sans problème. Vert = rien trouvé, orange = à vérifier, rouge = problème important. Les onglets en haut mènent à chaque rubrique."),
    GuideStep("Photos",
        "Les photos de la voiture trouvées dans les bases consultées. Quand ce sont des photos du modèle et non de cette voiture, c'est écrit « à titre indicatif »."),
    GuideStep("Kilométrage",
        "Tous les relevés du compteur connus, avec leur date et leur source, sur une courbe. Si le kilométrage baisse d'un relevé à l'autre, le compteur a peut-être été trafiqué."),
    GuideStep("Dommage",
        "Les sinistres et accidents enregistrés : date, zone touchée, dossier d'assurance, remboursement et photos des dégâts."),
    GuideStep("Vol",
        "La vérification dans les bases de véhicules volés. Si la voiture est signalée, une alerte s'affiche et tu peux prévenir la police (17) ou la gendarmerie (1055)."),
    GuideStep("Rappels",
        "Les campagnes de rappel du constructeur pour un défaut de fabrication. La réparation est gratuite chez le concessionnaire de la marque."),
    GuideStep("Entretien",
        "Les entretiens et contrôles techniques enregistrés : vidanges, pièces changées, garage et kilométrage à chaque passage."),
    GuideStep("Chronologie",
        "Tous les événements de la voiture dans l'ordre des dates : relevés, sinistres, entretiens, contrôles. Pratique pour repérer une période suspecte."),
    GuideStep("Spécifications",
        "La fiche technique complète : moteur, puissance, carburant, boîte de vitesses, carrosserie, constructeur et pays d'assemblage."),
    GuideStep("Le rapport en PDF",
        "Touche « Télécharger le PDF » pour l'enregistrer, ou l'icône de partage pour l'envoyer par WhatsApp ou e-mail. Le PDF contient les mêmes rubriques, dans la langue de l'application."),
  ]),
  GuideTopic("market_buy", Icons.storefront, Color(0xFF8E24AA), "Marketplace : acheter",
      "Trouve une voiture vérifiée ou une pièce de rechange.", [
    GuideStep("Ouvre le Marketplace",
        "Touche l'onglet Marketplace en bas. Choisis Voitures (neuves, occasions, moins de 3 ans, showrooms) ou Pièces et accessoires."),
    GuideStep("Cherche et filtre",
        "Utilise la barre de recherche et les filtres : marque, modèle, prix, année, kilométrage, carburant, wilaya… Pour les pièces, tu peux chercher selon une voiture de ton carnet."),
    GuideStep("Vérifie la fiche",
        "Chaque voiture publiée a été vérifiée : documents puis inspection. Regarde les badges (Véhicule vérifié, Documents contrôlés, Réserves constatées) et le rapport d'inspection."),
    GuideStep("Achète une pièce en sécurité",
        "Touche « Acheter », choisis la livraison à domicile ou en agence stop desk, puis paie dans l'application. Le vendeur n'est payé qu'une fois la commande reçue."),
  ]),
  GuideTopic("market_sell", Icons.sell, Color(0xFFF4511E), "Marketplace : vendre",
      "Publie ta voiture, tes pièces ou tes accessoires.", [
    GuideStep("Crée ton annonce",
        "Dans le Marketplace, touche « Vendre mon véhicule » ou « Vendre une pièce ». Ajoute photos, vidéos, prix et description."),
    GuideStep("Vérification de la voiture",
        "Une voiture n'est jamais publiée sans vérification : VIN et documents, puis inspection dans un centre partenaire. Tu suis chaque étape jusqu'à la publication."),
    GuideStep("Particulier ou professionnel",
        "Un particulier peut publier 1 voiture tous les 3 mois et 10 pièces par mois. Au-delà, crée un compte professionnel (RC, NIF, NIS) depuis Mon espace."),
    GuideStep("Gère tes ventes",
        "Touche l'icône Mon espace en haut du Marketplace : annonces, commandes à expédier, avis des acheteurs. Tu peux aussi booster une annonce pour qu'elle passe en premier."),
  ]),
  GuideTopic("carnet", Icons.menu_book, Color(0xFF00897B), "Carnet d'entretien",
      "Garde l'historique de ta voiture et augmente sa valeur.", [
    GuideStep("Ajoute ta voiture",
        "Ouvre l'onglet Carnet et touche « Ajouter un véhicule ». « Scanner la carte grise » remplit le VIN et la plaque pour toi. Les 2 premiers véhicules sont gratuits."),
    GuideStep("Note chaque intervention",
        "Touche « Ajouter un entretien » : vidange, freins, pièces changées, garage, prix et kilométrage, avec photos, vidéos et facture comme preuves."),
    GuideStep("Suis ton tableau de bord",
        "Prochain entretien, dépenses par année, chronologie et échéances (assurance, contrôle technique…). Tu reçois un rappel avant chaque échéance."),
    GuideStep("Valorise ta voiture",
        "Les interventions vérifiées apparaissent dans les rapports CarAudit365 : un acheteur voit que ta voiture est bien entretenue. Ton nom et ta plaque ne sont jamais montrés."),
  ]),
  GuideTopic("contact", Icons.forum, Color(0xFF3949AB), "Contacter un vendeur ou un client",
      "Messages chiffrés, appels audio et vidéo.", [
    GuideStep("Envoie un message",
        "Dans une annonce, touche « Message » pour écrire au vendeur. Tu peux envoyer du texte, un message vocal, des photos, des vidéos et ta position."),
    GuideStep("Appelle",
        "Dans une discussion, touche le téléphone pour un appel vocal ou la caméra pour un appel vidéo, sans donner ton numéro."),
    GuideStep("Tes échanges restent privés",
        "Les conversations sont chiffrées de bout en bout : personne d'autre ne peut les lire, même pas CarAudit365. Pour une pièce, la discussion s'ouvre après le paiement."),
    GuideStep("Retrouve tes discussions",
        "Toutes tes conversations sont dans Compte > Discussions, ou derrière l'icône messages en haut du Marketplace."),
  ]),
  GuideTopic("invite", Icons.person_add, Color(0xFFD81B60), "Inviter un ami",
      "Partage ton invitation et discute avec tes amis.", [
    GuideStep("Ouvre Amis et invitations",
        "Va dans l'onglet Compte, puis touche « Amis et invitations »."),
    GuideStep("Partage ton invitation",
        "Touche « Partager mon invitation » pour l'envoyer par WhatsApp, SMS ou e-mail. Ton ami installe l'application et t'ajoute."),
    GuideStep("Ajoute avec un identifiant",
        "Chaque compte a un identifiant (« Mon identifiant » en haut du Compte, touche-le pour le copier). Tape celui de ton ami dans « Ajouter un ami »."),
    GuideStep("Discute avec tes amis",
        "Tes amis apparaissent dans « Mes amis » : touche un ami pour lui écrire ou l'appeler."),
  ]),
  GuideTopic("credits", Icons.account_balance_wallet, Color(0xFFFFA000), "Acheter du solde",
      "Des crédits pour obtenir des rapports, payés par Edahabia ou CIB.", [
    GuideStep("Ouvre les offres",
        "Touche « Acheter des rapports » (onglet Vérifier ou Rapports) ou « Recharger » dans le Compte."),
    GuideStep("Choisis ton offre",
        "1 rapport : 5 000 DA. 2 rapports : 9 000 DA. 5 rapports : 22 000 DA. Plus tu en prends, moins chaque rapport coûte."),
    GuideStep("Paie en sécurité",
        "Le paiement se fait par carte Edahabia ou CIB, sur la page sécurisée de Chargily Pay. Ton solde est mis à jour dès que le paiement est confirmé."),
    GuideStep("Utilise tes crédits",
        "1 crédit = 1 rapport complet. Connecte-toi pour retrouver ton solde sur un autre téléphone. Tes factures sont dans Compte > Facturation. Les crédits ne sont pas remboursables."),
  ]),
  GuideTopic("account", Icons.person, Color(0xFF546E7A), "La fenêtre Compte",
      "Profil, solde, amis, sécurité et réglages.", [
    GuideStep("Profil et solde",
        "En haut : ton profil, ton identifiant (touche-le pour le copier) et ton solde de rapports avec le bouton Recharger."),
    GuideStep("Communauté et rapports",
        "Ton compte Marketplace, amis et invitations, discussions. Puis tes factures, ton historique d'utilisation et les offres d'assurance auto."),
    GuideStep("Sécurité",
        "Signale un incident (vol, accident), choisis un contact d'urgence et active la détection de chute : après un choc, l'application te demande si tout va bien et peut prévenir ton contact."),
    GuideStep("Apparence, langue et compte",
        "Mode clair, sombre ou comme le téléphone ; français, arabe, anglais ou chinois. En bas : ce guide, les documents juridiques et la déconnexion."),
  ]),
];
