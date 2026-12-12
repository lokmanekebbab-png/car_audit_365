import 'package:caraudit/constants/colors.dart';
import 'package:caraudit/constants/dimens.dart';
import 'package:caraudit/helpers/navigator.dart';
import 'package:caraudit/models/subscription_model.dart';
import 'package:caraudit/ui/payment/payment_methods_screen.dart';
import 'package:coupon_uikit/coupon_uikit.dart';
import 'package:dotted_line/dotted_line.dart';
import 'package:flutter/material.dart';

class PlansScreen extends StatefulWidget {
  const PlansScreen({super.key});

  @override
  State<PlansScreen> createState() => _PlansScreenState();
}

class _PlansScreenState extends State<PlansScreen> {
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
                              // IconButton(
                              //     onPressed: () => AppNavigator.pop(context),
                              //     icon: const Icon(Icons.arrow_back)),
                              const Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text("Subscription Plans",
                                      style: TextStyle(
                                          color: Colors.black,
                                          fontWeight: FontWeight.w600,
                                          fontSize: 20)),
                                  Text(
                                    "You can check the CardAudit365 Subscriptions plans",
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
                            for (PlanModel plan in getSubscriptions())
                              SubscriptionCoupon(plan: plan)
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

class SubscriptionCoupon extends StatelessWidget {
  final PlanModel plan;

  const SubscriptionCoupon({super.key, required this.plan});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16.0),
      child: InkWell(
        onTap: () =>
            AppNavigator.fadeInPush(context, PaymentMethodsScreen(plan: plan)),
        child: CouponCard(
          height: 120,
          backgroundColor: Colors.white,
          curveAxis: Axis.vertical,
          borderRadius: 4,
          firstChild: Container(
            decoration: const BoxDecoration(
              color: Colors.white,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(10.0),
                    child: Container(
                      decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.blue.withOpacity(.07)),
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              plan.price,
                              style: const TextStyle(
                                color: Colors.black,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const Text(
                              'monthly',
                              style: TextStyle(
                                color: kSecondaryGrey,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          secondChild: SizedBox(
            width: double.maxFinite,
            child: Row(
              children: [
                const DottedLine(
                    direction: Axis.vertical, dashColor: Colors.black26),
                Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        plan.name,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.black,
                        ),
                      ),
                      SPACE_TINY,
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (PlanOption option in plan.options)
                            Text(
                              option.name,
                              style: TextStyle(
                                  color: kSecondaryGrey
                                      .withOpacity(option.enabled ? 1 : .4),
                                  decoration: !option.enabled
                                      ? TextDecoration.lineThrough
                                      : null,
                                  decorationColor:
                                      kSecondaryGrey.withOpacity(.4),
                                  fontSize: 12),
                            )
                        ],
                      )
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
