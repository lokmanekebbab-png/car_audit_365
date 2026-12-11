import 'package:caraudit/constants/dimens.dart';
import 'package:caraudit/models/car_model.dart';
import 'package:flutter/material.dart';

import '../../helpers/dialoger.dart';

class GalleryScreen extends StatefulWidget {
  final Car car;

  const GalleryScreen({super.key, required this.car});

  @override
  State<GalleryScreen> createState() => _GalleryScreenState();
}

class _GalleryScreenState extends State<GalleryScreen> {
  List<String> images = [
    "assets/nissan_samples/1.jpeg",
    "assets/nissan_samples/2.jpeg",
    "assets/nissan_samples/3.jpeg",
    "assets/nissan_samples/4.jpeg",
  ];

  // List<String> sunnyImages = [
  //   "assets/nissan_samples/1.jpeg",
  //   "assets/nissan_samples/2.jpeg",
  //   "assets/nissan_samples/3.jpeg",
  //   "assets/nissan_samples/4.jpeg",
  // ];
  //
  bool isSunny = false;

  @override
  void initState() {
    isSunny = widget.car.name.contains("Sunny");
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          widget.car.name.toUpperCase(),
          style: const TextStyle(
              fontWeight: FontWeight.w700, color: Colors.black87, fontSize: 16),
        ),
        if (isSunny) SPACE_HUGE,
        if (isSunny)
          const Row(
            children: [
              Padding(
                padding: EdgeInsets.only(bottom: 8, left: 4, right: 4),
                child: Text(
                  'Uploaded 01/03/2024',
                  style: TextStyle(
                      fontSize: 14,
                      color: Colors.black,
                      fontWeight: FontWeight.w500),
                ),
              ),
            ],
          ),
        if (isSunny)
          SizedBox(
            height: 120,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                for (int i = 0; i < (isSunny ? 4 : images.length); i++)
                  Padding(
                    padding: const EdgeInsets.all(8.0),
                    child: InkWell(
                      onTap: () => Dialoger.showImagePopup(
                          context,
                          isSunny
                              ? [
                                  "assets/nissan_samples/1.jpeg",
                                  "assets/nissan_samples/2.jpeg",
                                  "assets/nissan_samples/3.jpeg",
                                  "assets/nissan_samples/4.jpeg",
                                ]
                              : [],
                          i,
                          isSunny),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: isSunny
                            ? Image.asset(
                                images[i],
                                fit: BoxFit.cover,
                                width: 200,
                              )
                            : null,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        if (isSunny) SPACE_HUGE,
      ],
    );
  }
}
