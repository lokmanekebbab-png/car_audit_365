import 'package:caraudit/components/car_added_success_widget.dart';
import 'package:caraudit/components/custom_button.dart';
import 'package:caraudit/constants/colors.dart';
import 'package:caraudit/constants/dimens.dart';
import 'package:caraudit/helpers/navigator.dart';
import 'package:caraudit/ui/car/add_new/f_car_basics.dart';
import 'package:caraudit/ui/car/add_new/f_car_maintenance.dart';
import 'package:caraudit/ui/car/add_new/f_car_photos.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

class AddNewCarScreen extends StatefulWidget {
  const AddNewCarScreen({super.key});

  @override
  State<AddNewCarScreen> createState() => _AddNewCarScreenState();
}

class _AddNewCarScreenState extends State<AddNewCarScreen> {
  int _currentIndex = 0;
  final PageController _controller = PageController();

  bool success = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          Positioned(
            top: 0,
            right: 0,
            left: 0,
            child: Container(
              height: 270,
              color: AppColors.primary,
            ),
          ),
          Positioned.fill(
            child: SafeArea(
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
                            IconButton(
                                onPressed: () => AppNavigator.pop(context),
                                icon: const Icon(Icons.arrow_back)),
                            const Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text("Add your car",
                                    style: TextStyle(
                                        color: Colors.black,
                                        fontWeight: FontWeight.w600,
                                        fontSize: 20)),
                                Text(
                                  "Easy steps to add your car to our system",
                                  style: TextStyle(
                                      fontSize: 12, color: Colors.black87),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),
                    SPACE_GIANT,
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Column(
                          children: [
                            SvgPicture.asset(
                              'assets/icons/ic_basics.svg',
                            ),
                            SPACE_SMALL,
                            const Text(
                              "Basics",
                              style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600),
                            )
                          ],
                        ),
                        const Padding(
                          padding: EdgeInsets.only(top: 16.0),
                          child: Icon(
                            Icons.arrow_forward_ios_rounded,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                        Column(
                          children: [
                            SvgPicture.asset(
                              'assets/icons/ic_maintenance_${_currentIndex > 0 ? "enabled" : "disabled"}.svg',
                            ),
                            SPACE_SMALL,
                            Text(
                              "Maintenance",
                              style: TextStyle(
                                  color: _currentIndex > 0
                                      ? Colors.white
                                      : Colors.white30,
                                  fontWeight: FontWeight.w600),
                            )
                          ],
                        ),
                        Padding(
                          padding: const EdgeInsets.only(top: 16.0),
                          child: Icon(
                            Icons.arrow_forward_ios_rounded,
                            color: _currentIndex > 0
                                ? Colors.white
                                : Colors.white30,
                            size: 20,
                          ),
                        ),
                        Column(
                          children: [
                            SvgPicture.asset(
                              'assets/icons/ic_photos_${_currentIndex > 1 ? "enabled" : "disabled"}.svg',
                            ),
                            SPACE_SMALL,
                            Text(
                              "Photos",
                              style: TextStyle(
                                  color: _currentIndex > 1
                                      ? Colors.white
                                      : Colors.white30,
                                  fontWeight: FontWeight.w600),
                            )
                          ],
                        ),
                      ],
                    ),
                    SPACE_HUGE,
                    Expanded(
                      child: success
                          ? const CarAddedSucceedWidget()
                          : PageView(
                              physics: const NeverScrollableScrollPhysics(),
                              controller: _controller,
                              onPageChanged: (index) {
                                setState(() {
                                  _currentIndex = index;
                                });
                              },
                              children: const [
                                CarBasicsFragment(),
                                CarMaintenanceFragment(),
                                CarPhotosFragment()
                              ],
                            ),
                    ),
                    SPACE_HUGE,
                    Row(
                      children: [
                        if (_currentIndex > 0 && !success)
                          Row(
                            children: [
                              SizedBox(
                                width: 54,
                                child: CustomButton.border(
                                  onPressed: () => _controller.previousPage(
                                      duration:
                                          const Duration(milliseconds: 400),
                                      curve: Curves.easeIn),
                                  child: const Icon(
                                    Icons.arrow_back_ios_rounded,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ),
                              SPACE_NORMAL
                            ],
                          ),
                        Expanded(
                            child: CustomButton.filled(
                          onPressed: () async {
                            if (success) AppNavigator.pop(context);
                            if (_currentIndex < 2) {
                              _controller.nextPage(
                                  duration: const Duration(milliseconds: 400),
                                  curve: Curves.easeIn);
                            } else {
                              setState(() {
                                success = true;
                              });
                            }
                          },
                          text: success ? "Homepage" : "Next step",
                        ))
                      ],
                    ),
                    SPACE_NORMAL,
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }
}
