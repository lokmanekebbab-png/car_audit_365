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
    "https://images.unsplash.com/photo-1489824904134-891ab64532f1?q=80&w=1000&auto=format&fit=crop&ixlib=rb-4.0.3&ixid=M3wxMjA3fDB8MHxzZWFyY2h8MTF8fGNhcnxlbnwwfHwwfHx8MA%3D%3D",
    "https://images.unsplash.com/photo-1494976388531-d1058494cdd8?q=80&w=1000&auto=format&fit=crop&ixlib=rb-4.0.3&ixid=M3wxMjA3fDB8MHxzZWFyY2h8Nnx8Y2FyfGVufDB8fDB8fHww",
    "https://images.unsplash.com/photo-1542228262-3d663b306a53?q=80&w=1000&auto=format&fit=crop&ixlib=rb-4.0.3&ixid=M3wxMjA3fDB8MHxleHBsb3JlLWZlZWR8MTB8fHxlbnwwfHx8fHw%3D",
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
    isSunny = widget.car.image.contains("assets");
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
        SPACE_HUGE,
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
                                (widget.car.image.replaceFirst("1", "1")),
                                (widget.car.image.replaceFirst("1", "2")),
                                (widget.car.image.replaceFirst("1", "3")),
                                (widget.car.image.replaceFirst("1", "4"))
                              ]
                            : images,
                        i,
                        isSunny),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: isSunny
                          ? Image.asset(
                              widget.car.image.replaceFirst("1", "${i + 1}"),
                              fit: BoxFit.cover,
                              width: 200,
                            )
                          : Image.network(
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
        SPACE_HUGE,
        if (!isSunny)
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
        if (!isSunny)
          SizedBox(
            height: 120,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                for (int i = 0; i < images.length; i++)
                  Padding(
                    padding: const EdgeInsets.all(8.0),
                    child: InkWell(
                      onTap: () => Dialoger.showImagePopup(context, images, i),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.network(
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
        SPACE_HUGE,
      ],
    );
  }
}
