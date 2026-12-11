import 'package:caraudit/components/bottom_nav.dart';
import 'package:caraudit/components/report_problem_widget.dart';
import 'package:caraudit/constants/colors.dart';
import 'package:caraudit/helpers/sheeter.dart';
import 'package:caraudit/ui/main/home_screen.dart';
import 'package:caraudit/ui/payment/plans_screen.dart';
import 'package:caraudit/ui/payment/payment_methods_screen.dart';
import 'package:caraudit/ui/search/search_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/svg.dart';
/*
import 'package:shake/shake.dart';
*/

class MainScreen extends ConsumerStatefulWidget {
  const MainScreen({super.key});

  @override
  ConsumerState<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends ConsumerState<MainScreen> {
  int _currentIndex = 0;

  bool _reportOpened = false;

  @override
  void initState() {
   /* ShakeDetector detector = ShakeDetector.autoStart(onPhoneShake: () async {
      if (_reportOpened) return;
      _reportOpened = true;
      await Sheeter.showSheet(context, const ReportProblemWidget())
          .then((value) => _reportOpened = false);
    });*/
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      body: SafeArea(
          top: false,
          child: _currentIndex == 0 ? const HomeScreen() : const PaymentMethodsScreen()),
      bottomNavigationBar: CustomNavBar(
        currentIndex: _currentIndex,
        onTap: (index) => setState(() => _currentIndex = index),
      ),
      floatingActionButton: FloatingActionButton(
          shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.all(Radius.circular(90.0))),
          onPressed: () {
            Sheeter.showSheet(context, const SearchSheet());
          },
          child: SvgPicture.asset('assets/icons/ic_search.svg')),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
    );
  }
}
