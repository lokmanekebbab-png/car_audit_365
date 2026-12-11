import 'package:caraudit/components/cars_list_fragment.dart';
import 'package:caraudit/components/custom_button.dart';
import 'package:caraudit/constants/colors.dart';
import 'package:caraudit/constants/dimens.dart';
import 'package:caraudit/helpers/navigator.dart';
import 'package:caraudit/models/car_model.dart';
import 'package:caraudit/static/cars_data.dart';
import 'package:caraudit/ui/car/add_new/add_new_car_screen.dart';
import 'package:flutter/material.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _myCars = false;

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_myCars,
      onPopInvoked: (value) {
        if (_myCars) {
          setState(() {
            _myCars = false;
          });
        }
      },
      child: SingleChildScrollView(
        child: Column(
          children: [
            Stack(
              children: [
                Container(
                  height: _myCars ? 180 : 280,
                  color: AppColors.primary,
                ),
                SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0),
                    child: Column(
                      children: [
                        SPACE_NORMAL,
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                if (_myCars)
                                  IconButton(
                                    onPressed: () =>
                                        setState(() => _myCars = false),
                                    icon: const Icon(Icons.arrow_back),
                                  ),
                                const Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text("Hi, Kebbab Lokmane 👋",
                                        style: TextStyle(
                                            color: Colors.black,
                                            fontWeight: FontWeight.w600,
                                            fontSize: 20)),
                                    Text(
                                      "Welcome back to CarAudit365",
                                      style: TextStyle(
                                          fontSize: 12, color: Colors.black87),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            InkWell(
                              onTap: () {},
                              child: Container(
                                decoration: const BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: Colors.white),
                                child: const Padding(
                                  padding: EdgeInsets.all(8.0),
                                  child: Icon(
                                    Icons.notifications_outlined,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ),
                            )
                          ],
                        ),
                        SPACE_HUGE,
                        if (!_myCars)
                          Row(
                            children: [
                              Expanded(
                                child: CustomButton.filled(
                                    fillColor: Colors.black12,
                                    child: const Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Icon(
                                          Icons.add_circle_outline_rounded,
                                          color: Colors.white,
                                          size: 20,
                                        ),
                                        SPACE_SMALL,
                                        Text(
                                          "Add a new car",
                                          style: TextStyle(
                                              color: Colors.white,
                                              fontWeight: FontWeight.w700),
                                        )
                                      ],
                                    ),
                                    onPressed: () => AppNavigator.fadeInPush(
                                        context, const AddNewCarScreen())),
                              ),
                              SPACE_BIG,
                              Expanded(
                                child: CustomButton.filled(
                                    fillColor: Colors.white,
                                    child: const Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Icon(
                                          Icons.visibility_outlined,
                                          color: AppColors.primary,
                                        ),
                                        SPACE_SMALL,
                                        Text(
                                          "View my car list",
                                          style: TextStyle(
                                              color: AppColors.primary,
                                              fontWeight: FontWeight.w700),
                                        )
                                      ],
                                    ),
                                    onPressed: () =>
                                        setState(() => _myCars = true)),
                              ),
                            ],
                          ),
                        if (!_myCars) SPACE_HUGE,
                        SingleChildScrollView(
                          child: Column(
                            children: [
                              CarsListFragment(
                                title:
                                    _myCars ? "My Cars" : "My Search History",
                                cars: _myCars ? [sunnyCar] : getMyCars(),
                                actionable: _myCars,
                              ),
                            ],
                          ),
                        ),
                        SPACE_HUGE,
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
