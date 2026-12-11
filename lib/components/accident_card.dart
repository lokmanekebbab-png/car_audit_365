import 'package:caraudit/components/custom_button.dart';
import 'package:caraudit/constants/colors.dart';
import 'package:caraudit/constants/dimens.dart';
import 'package:caraudit/helpers/dialoger.dart';
import 'package:flutter/material.dart';

class AccidentCard extends StatelessWidget {
  const AccidentCard({super.key});

  @override
  Widget build(BuildContext context) {
    List<String> images = [
      "assets/nissan_accidents/n1.jpg",
      "assets/nissan_accidents/n2.jpg",
      "assets/nissan_accidents/n3.jpg",
      "assets/nissan_accidents/n4.jpg",
      "assets/nissan_accidents/n5.jpg",
      "assets/nissan_accidents/n6.jpg",
      "assets/nissan_accidents/n7.jpg",
      "assets/nissan_accidents/n8.jpg",
      "assets/nissan_accidents/n9.jpg",
      "assets/nissan_accidents/n10.jpg",
      "assets/nissan_accidents/n11.jpg",
      "assets/nissan_accidents/n12.jpg",
      "assets/nissan_accidents/n13.jpg",
      "assets/nissan_accidents/n14.jpg",
    ];
    return Card(
      surfaceTintColor: kDetailedCardGrey,
      color: kDetailedCardGrey,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "Car collision",
                      style: TextStyle(
                          color: Colors.black,
                          fontWeight: FontWeight.w600,
                          fontSize: 16),
                    ),
                    SPACE_TINY,
                    Container(
                      decoration: BoxDecoration(
                          color: kYellowColor,
                          borderRadius: BorderRadius.circular(90)),
                      child: const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 8.0),
                        child: Text(
                          "Constantine - Daksi",
                          style: TextStyle(
                              fontSize: 12, fontWeight: FontWeight.w500),
                        ),
                      ),
                    ),
                  ],
                ),
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      "13/09/2021",
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    Text(
                      "15:22",
                      style: TextStyle(color: kSecondaryGrey),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Container(
            decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(12),
                  bottomRight: Radius.circular(12),
                )),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    "Damaged Parts",
                    style: TextStyle(
                        color: kSecondaryGrey,
                        fontWeight: FontWeight.w700,
                        fontSize: 12),
                  ),
                  const Text(
                    "Bumper - Hood - Headlights - Right Front Fender - Front Axle/Suspension",
                    style: TextStyle(
                        color: Colors.black, fontWeight: FontWeight.w600),
                  ),
                  const Divider(color: kDividerGrey),
                  const Text(
                    "Accident Images",
                    style: TextStyle(
                        color: kSecondaryGrey,
                        fontWeight: FontWeight.w700,
                        fontSize: 12),
                  ),
                  SizedBox(
                    height: 120,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        for (int i = 0; i < images.length; i++)
                          Padding(
                            padding: const EdgeInsets.all(8.0),
                            child: InkWell(
                              onTap: () => Dialoger.showImagePopup(
                                  context, images, i, true),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: Image.asset(
                                  images[i],
                                  fit: BoxFit.cover,
                                  width: 200,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const Divider(color: kDividerGrey),
                  const Text(
                    "Assurance",
                    style: TextStyle(
                        color: kSecondaryGrey,
                        fontWeight: FontWeight.w700,
                        fontSize: 12),
                  ),
                  const Text(
                    "Société Nationale d'Assurance SAA",
                    style: TextStyle(
                        color: Colors.black, fontWeight: FontWeight.w600),
                  ),
                  SPACE_BIG,
                  CustomButton.filled(
                    height: 40,
                    child: const Text(
                      "Completed Repairs",
                      style: TextStyle(color: Colors.white),
                    ),
                    onPressed: () {},
                  )
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
