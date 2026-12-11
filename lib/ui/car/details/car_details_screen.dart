import 'package:caraudit/components/car_tile.dart';
import 'package:caraudit/models/car_model.dart';
import 'package:caraudit/ui/car/details/d_assurance_screen.dart';
import 'package:caraudit/ui/car/details/d_mileage_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../constants/colors.dart';
import '../../../constants/dimens.dart';
import 'd_accidents_screen.dart';
import 'd_main_screen.dart';
import 'd_maintenance_screen.dart';

class CarDetailsScreen extends ConsumerStatefulWidget {
  final Car car;

  const CarDetailsScreen({super.key, required this.car});

  @override
  ConsumerState<CarDetailsScreen> createState() => _AssetDetailsScreenState();
}

class _AssetDetailsScreenState extends ConsumerState<CarDetailsScreen> {
  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 5,
      child: Scaffold(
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
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Row(
                        children: [
                          const BackButton(),
                          const Text(
                            "More information",
                            style: TextStyle(fontWeight: FontWeight.w500),
                          ),
                          const Spacer(),
                          Container(
                            decoration: BoxDecoration(
                                color: kSecondaryGrey.withOpacity(.12),
                                borderRadius: BorderRadius.circular(90)),
                            child: Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 8.0),
                              child: Text(
                                widget.car.plateNumber,
                                style: const TextStyle(fontSize: 12),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Divider(
                      color: kDividerGrey,
                      thickness: 1,
                    ),
                    CarTile(
                      car: widget.car,
                      removePadding: true,
                      skipTap: true,
                    ),
                    SizedBox(
                      height: 40,
                      child: TabBar(
                        labelColor: kYellowColor,
                        indicatorColor: kYellowColor,
                        unselectedLabelColor: kSecondaryGrey,
                        isScrollable: true,
                        tabAlignment: TabAlignment.start,
                        tabs: [
                          const Tab(
                              child: Text(
                            "MAIN",
                            style: TextStyle(
                                fontWeight: FontWeight.w700, fontSize: 13),
                          )),
                          Tab(
                              child: Text(
                            "Mileage".toUpperCase(),
                            style: const TextStyle(
                                fontWeight: FontWeight.w700, fontSize: 13),
                          )),
                          Tab(
                              child: Text(
                            "Accidents".toUpperCase(),
                            style: const TextStyle(
                                fontWeight: FontWeight.w700, fontSize: 13),
                          )),
                          Tab(
                              child: Text(
                            "Maintenance".toUpperCase(),
                            style: const TextStyle(
                                fontWeight: FontWeight.w700, fontSize: 13),
                          )),
                          Tab(
                              child: Text(
                            "Legal".toUpperCase(),
                            style: const TextStyle(
                                fontWeight: FontWeight.w700, fontSize: 13),
                          )),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SPACE_NORMAL,
            Expanded(
              child: TabBarView(
                children: [
                  DMainScreen(car: widget.car),
                  DMileageScreen(car: widget.car),
                  DAccidentsScreen(car: widget.car),
                  DMaintenanceScreen(car: widget.car),
                  DAssuranceScreen(car: widget.car),
                ],
              ),
            ),
            SPACE_BIG,
          ],
        ),
      ),
    );
  }
}
