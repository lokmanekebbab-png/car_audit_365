import 'package:caraudit/helpers/navigator.dart';
import 'package:caraudit/models/car_model.dart';
import 'package:caraudit/ui/car/view_car_screen.dart';
import 'package:flutter/material.dart';

import '../constants/colors.dart';

class CarTile extends StatelessWidget {
  final Car car;
  final bool removePadding;
  final bool skipTap;

  const CarTile(
      {super.key,
      required this.car,
      this.removePadding = false,
      this.skipTap = false});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () async {
        if (skipTap) return;
        AppNavigator.fadeInPush(context, ViewCarScreen(car: car));
      },
      child: Container(
        decoration: BoxDecoration(
          color: kSecondaryGrey.withOpacity(.0),
        ),
        child: ListTile(
          contentPadding: EdgeInsets.symmetric(
              vertical: removePadding ? 0 : 15.0, horizontal: 15),
          leading: Container(
            width: 80.0,
            color: Colors.black12,
            child: car.image.isNotEmpty && car.image.contains("assets")
                ? Image.asset(
                    car.image,
                    width: 80.0,
                    height: 80.0,
                    fit: BoxFit.cover,
                  )
                : null,
          ),
          title: Row(
            children: [
              Expanded(
                child: Text(
                  car.name.toUpperCase(),
                  style: const TextStyle(
                      fontWeight: FontWeight.w800, color: kDarkIndigoColor),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              _buildVerified(),
            ],
          ),
          subtitle: Text(
            "Chassis Number: ${car.vinNumber}",
            style: const TextStyle(
              color: kSecondaryGrey,
              fontSize: 12,
            ),
          ),
        ),
      ),
    );
  }

  _buildVerified() => Container(
        margin: const EdgeInsets.symmetric(horizontal: 6),
        padding: const EdgeInsets.symmetric(horizontal: 8),
        decoration: BoxDecoration(
            color: car.verified ? kGreenColor : kRedColor,
            borderRadius: BorderRadius.circular(4)),
        child: Text(
          car.verified ? "Verified" : "Not Verified",
          style: const TextStyle(
              fontSize: 10, color: Colors.white, fontWeight: FontWeight.w600),
        ),
      );
}
