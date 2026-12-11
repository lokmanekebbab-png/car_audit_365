import 'package:caraudit/components/maintenance_card.dart';
import 'package:caraudit/models/car_model.dart';
import 'package:flutter/material.dart';

class DMaintenanceScreen extends StatelessWidget {
  final Car car;

  const DMaintenanceScreen({super.key, required this.car});

  @override
  Widget build(BuildContext context) {
    return MediaQuery.removePadding(
      context: context,
      removeTop: true,
      child: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: car.name.toLowerCase().contains("sunny")
            ? sunnyMaintenanceList.reversed.toList()
            : [
                const MaintenanceCard(
                    date: "13/09/2021",
                    mileage: "155626",
                    children: {
                      "Front brakes": true,
                      "Engine oil": true,
                      "Front-L shock absorber": true,
                    },
                    location: "Al hooda oil change services")
              ],
      ),
    );
  }
}

List<Widget> sunnyMaintenanceList = [
  const MaintenanceCard(
      date: "01/07/2020",
      mileage: "249407",
      children: {
        "Huile moteur Type Castrol 15 W 40": true,
        "Filtre à l'huile": true,
      },
      location: "Station multi Service Teboub Lamine Bentchiko"),
  const MaintenanceCard(
      date: "05/01/2021",
      mileage: "256943",
      children: {
        "Huile moteur Type Castrol 15 W 40": true,
        "Filtre à l'huile": true,
      },
      location: "Station multi Service Teboub Lamine Bentchiko"),
  const MaintenanceCard(
      date: "10/06/2021",
      mileage: "265000",
      children: {
        "Huile moteur Type Castrol 15 W 40": true,
        "Filtre à l'huile": true,
        "Filtre à air": true,
        "Vidange Boite de vitesse 3L": true,
      },
      location: "Bosch-Service Chemin Forestier"),
  const MaintenanceCard(
      date: "08/11/2021",
      mileage: "272589",
      children: {
        "Huile moteur Type Total 5W40": true,
        "Filtre à l'huile": true,
        "Tendeur de couroie d'accessoire": true,
      },
      location: "Bosch-Service Chemin Forestier"),
  const MaintenanceCard(
      date: "23/03/2022",
      mileage: "279046",
      children: {
        "Huile moteur Type Total 5W40": true,
        "Filtre à l'huile": true,
        "Filtre à air": true,
      },
      location: "Bosch-Service Chemin Forestier"),
  const MaintenanceCard(
      date: "14/11/2022",
      mileage: "287257",
      children: {
        "Huile moteur Type Total 5W40": true,
        "Filtre à l'huile": true,
        "Filtre à air": true,
      },
      location: "Bosch-Service Chemin Forestier"),
  const MaintenanceCard(
      date: "19/1/2023",
      mileage: "294191",
      children: {
        "Changement des Bougies d'allumage": true,
      },
      location: "Bosch-Service Chemin Forestier"),
  const MaintenanceCard(
      date: "09/02/2023",
      mileage: "294984",
      children: {
        "Huile moteur Type Total 5W40": true,
        "Changement joint de cache culbuteur": true,
      },
      location: "Bosch-Service Chemin Forestier"),
  const MaintenanceCard(
      date: "17/07/2023",
      mileage: "302613",
      children: {
        "Huile moteur Type Total 5W40": true,
        "Filtre à l'huile": true,
        "Filtre à air": true,
        "Filtre à carburant": true,
      },
      location: "Bosch-Service Chemin Forestier"),
  const MaintenanceCard(
      date: "24/07/2023",
      mileage: "303197",
      children: {
        "Détartrage du bloc moteur": true,
        "Changement glaciol": true,
      },
      location: "Bosch-Service Chemin Forestier"),
  const MaintenanceCard(
      date: "24/12/2023",
      mileage: "310890",
      children: {
        "Huile moteur Type Total 5W40": true,
        "Filtre à l'huile": true,
      },
      location: "Bosch-Service Chemin Forestier"),
];
