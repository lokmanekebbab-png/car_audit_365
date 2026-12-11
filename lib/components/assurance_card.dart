import 'package:caraudit/constants/colors.dart';
import 'package:caraudit/constants/dimens.dart';
import 'package:caraudit/models/assurance_model.dart';
import 'package:flutter/material.dart';

class AssuranceCard extends StatelessWidget {
  final List<PaperModel> assurances;

  const AssuranceCard({
    super.key,
    required this.assurances,
  });

  @override
  Widget build(BuildContext context) {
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
                const Text(
                  "Legally authorized to Circulate",
                  style: TextStyle(
                      color: Colors.black,
                      fontWeight: FontWeight.w600,
                      fontSize: 16),
                ),
                ConstrainedBox(
                  constraints: BoxConstraints(
                      maxWidth: MediaQuery.of(context).size.width * .55),
                  child: Container(
                    decoration: BoxDecoration(
                        color: kGreenColor,
                        borderRadius: BorderRadius.circular(90)),
                    child: const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 8.0),
                      child: Text(
                        "YES",
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: Colors.white),
                      ),
                    ),
                  ),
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
            child: Column(
              children: [
                SPACE_SMALL,
                Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 8.0),
                    decoration: BoxDecoration(
                        color: kDetailedCardGrey,
                        borderRadius: BorderRadius.circular(16)),
                    child: MediaQuery.removePadding(
                      context: context,
                      removeBottom: true,
                      child: ListView.separated(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemBuilder: (BuildContext context, int index) {
                            var item = assurances.elementAt(index);
                            return Padding(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 16.0, vertical: 8),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Text(
                                        item.name,
                                        style: const TextStyle(
                                            color: AppColors.greyText,
                                            fontSize: 15),
                                      ),
                                      Expanded(
                                        child: Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.end,
                                          children: [
                                            if (item.status ==
                                                AssuranceStatus.Passed)
                                              const Padding(
                                                padding: EdgeInsets.symmetric(
                                                    horizontal: 8.0),
                                                child: Icon(
                                                  Icons.check_circle_rounded,
                                                  color: kGreenColor,
                                                ),
                                              ),
                                            Text(
                                              item.getStatusString(),
                                              style: TextStyle(
                                                  color: item.getStatusColor(),
                                                  fontWeight: FontWeight.w600),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                  SPACE_TINY,
                                  Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Text(
                                            item.renewDate != null
                                                ? "Start date: "
                                                : "Current year: ",
                                            style: const TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w500),
                                          ),
                                          Text(
                                            item.formattedRegisteredDate,
                                            style: const TextStyle(
                                                color: AppColors.greyText,
                                                fontSize: 12),
                                          ),
                                        ],
                                      ),
                                      if (item.renewDate != null)
                                        Row(
                                          children: [
                                            const Text(
                                              "End date: ",
                                              style: TextStyle(
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w500),
                                            ),
                                            Text(
                                              item.formattedRenewDate,
                                              style: const TextStyle(
                                                  color: AppColors.greyText,
                                                  fontSize: 12),
                                            ),
                                          ],
                                        ),
                                    ],
                                  )
                                ],
                              ),
                            );
                          },
                          separatorBuilder: (BuildContext context, int index) {
                            return Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 0.0),
                              child: Divider(color: Colors.grey.shade100),
                            );
                          },
                          itemCount: assurances.length),
                    ),
                  ),
                ),
                SPACE_SMALL,
              ],
            ),
          ),
        ],
      ),
    );
  }
}
