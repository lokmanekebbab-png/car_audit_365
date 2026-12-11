import 'package:caraudit/components/latest_mileage_text.dart';
import 'package:caraudit/components/document_upload_success_widget.dart';
import 'package:caraudit/components/sheet_header_widget.dart';
import 'package:caraudit/constants/colors.dart';
import 'package:caraudit/helpers/navigator.dart';
import 'package:caraudit/helpers/sheeter.dart';
import 'package:caraudit/models/car_model.dart';
import 'package:caraudit/providers/verify_car_provider.dart';
import 'package:caraudit/ui/car/view_car_screen.dart';
import 'package:caraudit/ui/verify_car/verify_car_form.dart';
import 'package:caraudit/ui/verify_car/verify_car_images_form.dart';
import 'package:caraudit/components/vehicle_specs_section.dart';
import 'package:caraudit/constants/dimens.dart';
import 'package:flutter/material.dart';
import 'package:riverpod_context/riverpod_context.dart';

class DMainScreen extends StatelessWidget {
  final Car car;

  const DMainScreen({super.key, required this.car});

  @override
  Widget build(BuildContext context) {
    return MediaQuery.removePadding(
        context: context,
        removeTop: true,
        removeBottom: true,
        child: buildList(context, car));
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

  Map<String, dynamic> getItems() {
    return {
      "Engine Name": car.engineName,
      "Trim": car.trim,
      "Horsepower": car.power,
      "Number Of Cylinders": "4",
      "Transmission Type": car.transmissionType,
      "ABS": car.abs,
      "Hand Brake": "Yes",
      "Drive": "Front-Wheel Drive",
      "Sunroof": car.sunroof,
      "Airbags": "${car.airbags} Airbags",
    };
  }
}

Future<void> startVerifyProcess(BuildContext context) async {
  var provider = context.read(verifyCarProvider.notifier);

  ///step 1
  bool? s1Completed = await Sheeter.showSheet(
    context,
    Column(
      children: [
        SheetHeaderWidget(
          title: "Verify my car",
          onActionClicked: provider.resetFormControllers,
        ),
        VerifyCarForm(
          onNext: () {
            provider.setVinNumber();
            provider.setPlateNumber();
            openImagesForm(context);
          },
        ),
      ],
    ),
    dismissible: false,
  );
  if (!(s1Completed ?? false)) {
    provider.resetFormControllers();
    return;
  }
}

Future<void> openImagesForm(BuildContext context) async {
  var provider = context.read(verifyCarProvider.notifier);

  ///step 2
  bool? s2Completed = await Sheeter.showSheet(
    context,
    Column(
      children: [
        SheetHeaderWidget(
          title: "Upload Documents",
          onActionClicked: provider.clearImages,
        ),
        VerifyCarImagesForm(
          onPrevious: () => AppNavigator.pop(context),
          onNext: () {
            //todo : add verify logic with api

            ///temporary for ui only, fields must be cleared from the provider itself when logic is added
            provider.clearImages();
            provider.resetFormControllers();

            ///closing the step 1 sheet with success
            Future.delayed(const Duration(milliseconds: 500),
                () => showVerifySucceedSheet(context));
            AppNavigator.pop(context, true);
          },
        ),
      ],
    ),
    dismissible: false,
  );
  if (!(s2Completed ?? false)) {
    provider.clearImages();
    return;
  }
}

showVerifySucceedSheet(context) {
  Sheeter.showSheet(context, const DocumentUploadSucceedWidget());
}
