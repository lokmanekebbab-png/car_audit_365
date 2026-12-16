import 'package:caraudit/constants/colors.dart';
import 'package:flutter/material.dart';

class ImageDialog extends StatefulWidget {
  final List<String> images;
  final int initialIndex;
  final bool useAssets;

  const ImageDialog(
      {super.key,
      required this.images,
      required this.initialIndex,
      this.useAssets = false});

  @override
  State createState() => _ImageDialogState();
}

class _ImageDialogState extends State<ImageDialog> {
  late PageController pageController;
  int currentIndex = 0;

  @override
  void initState() {
    super.initState();
    currentIndex = widget.initialIndex;
    pageController = PageController(initialPage: widget.initialIndex);
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 8),
      surfaceTintColor: Colors.white,
      backgroundColor: Colors.white,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              InkWell(
                child: const Padding(
                  padding: EdgeInsets.all(4.0),
                  child: Icon(
                    Icons.arrow_back_ios_rounded,
                    size: 20,
                    color: kDisabledIndexColor,
                  ),
                ),
                onTap: () {
                  if (currentIndex > 0) {
                    pageController.previousPage(
                      duration: const Duration(milliseconds: 300),
                      curve: Curves.easeInOut,
                    );
                  }
                },
              ),
              Expanded(
                child: SizedBox(
                  height: 250, // Adjust the height as needed
                  child: ClipRRect(
                    child: PageView.builder(
                      controller: pageController,
                      itemCount: widget.images.length,
                      onPageChanged: (index) {
                        setState(() {
                          currentIndex = index;
                        });
                      },
                      itemBuilder: (context, index) {
                        return Padding(
                          padding: const EdgeInsets.all(8.0),
                          child: ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: widget.useAssets
                                  ? Image.asset(
                                      widget.images[index],
                                      fit: BoxFit.fitWidth,
                                    )
                                  : Image.network(
                                      webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
                                      widget.images[index],
                                      fit: BoxFit.fitWidth,
                                    )),
                        );
                      },
                    ),
                  ),
                ),
              ),
              InkWell(
                child: const Padding(
                  padding: EdgeInsets.all(4.0),
                  child: Icon(
                    Icons.arrow_forward_ios_rounded,
                    size: 20,
                    color: kDisabledIndexColor,
                  ),
                ),
                onTap: () {
                  if (currentIndex < widget.images.length - 1) {
                    pageController.nextPage(
                      duration: const Duration(milliseconds: 300),
                      curve: Curves.easeInOut,
                    );
                  }
                },
              ),
            ],
          ),
        ],
      ),
    );
  }
}
