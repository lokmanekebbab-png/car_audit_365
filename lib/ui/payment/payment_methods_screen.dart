import 'package:caraudit/constants/colors.dart';
import 'package:caraudit/constants/dimens.dart';
import 'package:caraudit/helpers/navigator.dart';
import 'package:flutter/material.dart';

class PaymentMethodsScreen extends StatefulWidget {
  const PaymentMethodsScreen({super.key});

  @override
  State<PaymentMethodsScreen> createState() => _PaymentMethodsScreenState();
}

class _PaymentMethodsScreenState extends State<PaymentMethodsScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      body: Column(
        children: [
          Stack(
            children: [
              Container(
                height: 180,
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
                            /*   IconButton(
                                  onPressed: () => AppNavigator.pop(context),
                                  icon: const Icon(Icons.arrow_back)), */
                              const Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text("Payment",
                                      style: TextStyle(
                                          color: Colors.black,
                                          fontWeight: FontWeight.w600,
                                          fontSize: 20)),
                                  Text(
                                    "Choose the best payment method for you",
                                    style: TextStyle(
                                        fontSize: 12, color: Colors.black87),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ],
                      ),
                      SPACE_HUGE,
                      SingleChildScrollView(
                        child: Column(
                          children: [
                            PaymentMethodTile(
                              title: "Pay using CCP",
                              leadingAsset: "ic_baridi",
                              onTap: () {},
                            ),
                            PaymentMethodTile(
                              title: "Pay using CIB",
                              leadingAsset: "ic_cib",
                              onTap: () {},
                            ),
                            PaymentMethodTile(
                              title: "Pay cash on the office",
                              leadingAsset: "ic_cash",
                              onTap: () {},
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
    );
  }
}

class PaymentMethodTile extends StatelessWidget {
  final String title;
  final String leadingAsset;
  final Function() onTap;

  const PaymentMethodTile({
    super.key,
    required this.title,
    required this.leadingAsset,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: InkWell(
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: kBorderColor.withOpacity(.4)),
              color: Colors.white),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8.0),
            child: ListTile(
              title: Text(
                title,
                style: const TextStyle(
                    color: Colors.black, fontWeight: FontWeight.w700),
              ),
              leading: Image.asset(
                'assets/icons/$leadingAsset.png',
              ),
            ),
          ),
        ),
      ),
    );
  }
}
