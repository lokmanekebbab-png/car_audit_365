import 'package:caraudit/components/latest_mileage_text.dart';
import 'package:caraudit/components/car_tile.dart';
import 'package:caraudit/components/custom_button.dart';
import 'package:caraudit/helpers/navigator.dart';
import 'package:caraudit/helpers/sheeter.dart';
import 'package:caraudit/models/car_model.dart';
import 'package:caraudit/ui/car/details/car_details_screen.dart';
import 'package:caraudit/ui/car/details/d_main_screen.dart';
import 'package:caraudit/ui/car/gallery_screen.dart';
import 'package:caraudit/components/vehicle_specs_section.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../constants/colors.dart';
import '../../constants/dimens.dart';

class ViewCarScreen extends ConsumerStatefulWidget {
  final Car car;

  const ViewCarScreen({super.key, required this.car});

  @override
  ConsumerState<ViewCarScreen> createState() => _AssetDetailsScreenState();
}

class _AssetDetailsScreenState extends ConsumerState<ViewCarScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      body: Column(
        children: [
          Container(
            width: double.infinity,
            color: Colors.white,
            child: SafeArea(
              bottom: false,
              child: Column(
                children: [
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      children: [
                        BackButton(),
                        Text(
                          "Viewing your car",
                          style: TextStyle(fontWeight: FontWeight.w500),
                        )
                      ],
                    ),
                  ),
                  const Divider(
                    color: kDividerGrey,
                    thickness: 1,
                  ),
                  CarTile(
                    car: widget.car,
                    skipTap: true,
                  ),
                ],
              ),
            ),
          ),
          SPACE_NORMAL,
          Expanded(
            child: buildList(context, widget.car),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8),
            child: Row(
              children: [
                Expanded(
                  flex: 8,
                  child: CustomButton.filled(
                    height: 46,
                    onPressed: () {
                      AppNavigator.fadeInPush(
                          context, CarDetailsScreen(car: widget.car));
                    },
                    text: "More information",
                  ),
                ),
                SPACE_SMALL,
                Expanded(
                  flex: 5,
                  child: CustomButton.border(
                    height: 46,
                    onPressed: () {
                      Sheeter.showSheet(
                          context, GalleryScreen(car: widget.car));
                    },
                    text: "Photos",
                  ),
                ),
              ],
            ),
          ),
          SPACE_BIG,
        ],
      ),
    );
  }

  MediaQuery buildList(BuildContext context, Car car) {
    return MediaQuery.removePadding(
      context: context,
      removeTop: true,
      removeBottom: true,
      child: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: [
          buildDetailsContainer(
            {
              "Status": car.status.isNotEmpty
                  ? InkWell(
                      onTap: () {
                        if (car.status.toLowerCase() != "verified") {
                          startVerifyProcess(context);
                        }
                      },
                      child: Text(
                        car.status,
                        style: TextStyle(
                            color: car.status.toLowerCase() == "verified"
                                ? kGreenColor
                                : kRedColor),
                      ),
                    )
                  : null,
              "VIN Number": car.vinNumber,
              "Plate number": car.plateNumber,
            },
          ),
          buildDetailsContainer(
            {
              "Fuel type": car.fuelType,
              "Transmission Type": car.transmissionType,
              "Motor": car.motor,
              "Power": car.power,
            },
          ),
          buildDetailsContainer(
            {
              "Date of production": car.dateOfProduction,
              "Mileage": LatestMileageText(
                  vin: car.vinNumber, declared: car.mileage),
              "Paint": car.paint,
            },
          ),
          VehicleSpecsSection(vin: car.vinNumber),
          SPACE_BIG,
        ],
      ),
    );
  }
}

buildDetailsContainer(Map<String, dynamic> items,
    {bool darkBackground = false}) {
  items.removeWhere(
      (key, value) => value == null || (value is String && value.isEmpty));
  if (darkBackground) print('items : $items');

  return Padding(
    padding: const EdgeInsets.all(8.0),
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      decoration: BoxDecoration(
          color: darkBackground ? kDetailedCardGrey : Colors.white,
          borderRadius: BorderRadius.circular(16)),
      child: Builder(builder: (context) {
        return MediaQuery.removePadding(
          context: context,
          removeBottom: true,
          child: ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemBuilder: (BuildContext context, int index) {
                var item = items.values.elementAt(index);
                return item == null
                    ? Container()
                    : Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 24.0, vertical: 8),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                items.keys.elementAt(index),
                                style:
                                    const TextStyle(color: AppColors.greyText),
                              ),
                            ),
                            SPACE_BIG,
                            item is String
                                ? Expanded(
                                    child: Text(
                                    item,
                                    textAlign: TextAlign.end,
                                    style: const TextStyle(
                                        color: Colors.black,
                                        fontWeight: FontWeight.w500),
                                  ))
                                : item
                          ],
                        ),
                      );
              },
              separatorBuilder: (BuildContext context, int index) {
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 0.0),
                  child: Divider(color: Colors.grey.shade100),
                );
              },
              itemCount: items.length),
        );
      }),
    ),
  );
}
