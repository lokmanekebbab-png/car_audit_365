import 'package:caraudit/constants/colors.dart';
import 'package:caraudit/constants/dimens.dart';
import 'package:dotted_line/dotted_line.dart';
import 'package:flutter/material.dart';

class DMileageScreen extends StatelessWidget {
  const DMileageScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return MediaQuery.removePadding(
      context: context,
      removeTop: true,
      child: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: [
          Card(
            surfaceTintColor: Colors.white,
            color: Colors.white,
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // const Text(
                  //   "Actual Owner",
                  //   style: TextStyle(
                  //       color: Colors.black, fontWeight: FontWeight.w700),
                  // ),
                  // SPACE_NORMAL,
                  // Padding(
                  //   padding: const EdgeInsets.symmetric(vertical: 8),
                  //   child: Row(
                  //     children: [
                  //       Container(
                  //         width: 40,
                  //         height: 40,
                  //         decoration: BoxDecoration(
                  //             borderRadius: BorderRadius.circular(8),
                  //             color: Colors.black26),
                  //       ),
                  //       SPACE_NORMAL,
                  //       const Expanded(
                  //         child: Column(
                  //           crossAxisAlignment: CrossAxisAlignment.start,
                  //           children: [
                  //             Text(
                  //               "Nedjai Mohammed",
                  //               style: TextStyle(
                  //                   color: Colors.black,
                  //                   fontWeight: FontWeight.w600,
                  //                   fontSize: 15),
                  //             ),
                  //             SPACE_TINY,
                  //             Row(
                  //               children: [
                  //                 Icon(
                  //                   Icons.phone,
                  //                   size: 14,
                  //                   color: kSecondaryGrey,
                  //                 ),
                  //                 SPACE_SMALL,
                  //                 Text(
                  //                   "00213 666 66 66 66",
                  //                   style: TextStyle(fontSize: 12),
                  //                 ),
                  //               ],
                  //             ),
                  //           ],
                  //         ),
                  //       ),
                  //       const Column(
                  //         crossAxisAlignment: CrossAxisAlignment.end,
                  //         children: [
                  //           Text(
                  //             "Purchase date",
                  //             style: TextStyle(
                  //                 color: kSecondaryGrey, fontSize: 12),
                  //           ),
                  //           SPACE_TINY,
                  //           Text(
                  //             "13/09/2021",
                  //             style: TextStyle(fontWeight: FontWeight.w600),
                  //           ),
                  //         ],
                  //       ),
                  //     ],
                  //   ),
                  // ),
                  // Divider(color: kSecondaryGrey.withOpacity(.1)),
                  const Text(
                    "Mileage History",
                    style: TextStyle(
                        color: Colors.black, fontWeight: FontWeight.w700),
                  ),
                  SPACE_BIG,
                  MediaQuery.removePadding(
                    context: context,
                    removeTop: true,
                    removeBottom: true,
                    child: ListView(
                      physics: const NeverScrollableScrollPhysics(),
                      shrinkWrap: true,
                      children: [
                                    buildMileageRow(
                                        name: "",
                                        city: "Company",
                                        date: "01/07/2020",
                                        mileage: "249407",
                                   ),
                                    buildMileageRow(
                                        name: "",
                                        city: "Company",
                                        date: "05/01/2021",
                                        mileage: "256943",
                                        additionalMileage: "7536"
                                   ),
                                    buildMileageRow(
                                        name: "",
                                        city: "Personal",
                                        date: "10/07/2021",
                                        mileage: "265000",
                                        additionalMileage: "8057"
                                   ),
                                    buildMileageRow(
                                        name: "",
                                        city: "Personal",
                                        date: "10/07/2021",
                                        mileage: "265108",
                                        additionalMileage: "108"
                                   ),
                                    buildMileageRow(
                                        name: "",
                                        city: "Personal",
                                        date: "08/11/2021",
                                        mileage: "272589",
                                        additionalMileage: "7481"
                                   ),
                                    buildMileageRow(
                                        name: "",
                                        city: "Personal",
                                        date: "24/11/2021",
                                        mileage: "273233",
                                        additionalMileage: "644"
                                   ),
                                    buildMileageRow(
                                        name: "",
                                        city: "Personal",
                                        date: "23/03/2022",
                                        mileage: "279046",
                                        additionalMileage: "5813"
                                   ),
                                    buildMileageRow(
                                        name: "",
                                        city: "Personal",
                                        date: "14/09/2022",
                                        mileage: "287257",
                                        additionalMileage: "8211"
                                   ),
                                    buildMileageRow(
                                        name: "",
                                        city: "Personal",
                                        date: "06/12/2022",
                                        mileage: "292257",
                                        additionalMileage: "5000"
                                   ),
                                    buildMileageRow(
                                        name: "",
                                        city: "Personal",
                                        date: "19/01/2023",
                                        mileage: "294191",
                                        additionalMileage: "1934"
                                   ),
                                    buildMileageRow(
                                        name: "",
                                        city: "Personal",
                                        date: "09/02/2023",
                                        mileage: "294984",
                                        additionalMileage: "793"
                                   ),
                                    buildMileageRow(
                                        name: "",
                                        city: "Personal",
                                        date: "20/03/2023",
                                        mileage: "296561",
                                        additionalMileage: "1577"
                                   ),
                                    buildMileageRow(
                                        name: "",
                                        city: "Personal",
                                        date: "23/04/2023",
                                        mileage: "298311",
                                        additionalMileage: "1750"
                                   ),
                                    buildMileageRow(
                                        name: "",
                                        city: "Personal",
                                        date: "17/07/2023",
                                        mileage: "302613",
                                        additionalMileage: "4302"
                                   ),
                                    buildMileageRow(
                                        name: "",
                                        city: "Personal",
                                        date: "24/07/2023",
                                        mileage: "303197",
                                        additionalMileage: "584"
                                   ),
                                    buildMileageRow(
                                        name: "",
                                        city: "Personal",
                                        date: "24/12/2023",
                                        mileage: "310890",
                                        additionalMileage: "7693",
                                        isFirst: true
                                   )
                                ]
                    ),
                  ),
                ],
              ),
            ),
          ),
          SPACE_GIANT,
        ],
      ),
    );
  }

  Row buildMileageRow({
    required String name,
    required String mileage,
    required String city,
    required String date,
    bool isFirst = false,
    String? additionalMileage,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          children: [
            Icon(
              isFirst ? Icons.square : Icons.circle,
              color: isFirst ? Colors.black : kYellowColor,
              size: 20,
            ),
            SPACE_TINY,
            if (!isFirst)
              const SizedBox(
                height: 40,
                child: DottedLine(
                  direction: Axis.vertical,
                ),
              )
          ],
        ),
        SPACE_NORMAL,
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    "$mileage km",
                    style: const TextStyle(
                        color: Colors.black,
                        fontWeight: FontWeight.w600,
                        fontSize: 15),
                  ),
                  if (additionalMileage != null)
                    Text(
                      " (+$additionalMileage km)",
                      style: const TextStyle(
                          color: kGreenColor,
                          fontWeight: FontWeight.w800,
                          fontSize: 12),
                    ),
                  SPACE_TINY,
                  Text(
                    city,
                    style: const TextStyle(fontSize: 12, color: kSecondaryGrey),
                  ),
                ],
              ),
              SPACE_TINY,
              // Row(
              //   children: [
              //     const Text(
              //       "Mileage:",
              //       style: TextStyle(
              //           color: Colors.black,
              //           fontWeight: FontWeight.w600,
              //           fontSize: 12),
              //     ),
              //     SPACE_TINY,
              //     Text(
              //       "${mileage}km",
              //       style: const TextStyle(fontSize: 12, color: kSecondaryGrey),
              //     ),
              //   ],
              // ),
            ],
          ),
        ),
        Text(
          date,
          style: const TextStyle(fontSize: 12, color: kSecondaryGrey),
        ),
      ],
    );
  }
}
