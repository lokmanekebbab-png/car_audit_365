import 'dart:math' as math;
import 'dart:ui' show PointerDeviceKind;

import 'package:caraudit/constants/app_theme.dart';
import 'package:flutter/material.dart';

/// Carrousel de photos et vidéos d'une publication : glissement avec effet
/// de profondeur, flèches (souris), points et compteur « 2/8 ».
class MediaCarousel extends StatefulWidget {
  final int count;
  final IndexedWidgetBuilder itemBuilder;
  final double height;

  /// Texte du badge en bas à droite (ex. « 2/8 · 1 vidéo »).
  final String Function(int index)? badge;

  /// Distance des points depuis le bas (au-dessus d'un bandeau éventuel).
  final double dotsBottom;
  final ValueChanged<int>? onTap;
  const MediaCarousel({
    super.key,
    required this.count,
    required this.itemBuilder,
    required this.height,
    this.badge,
    this.dotsBottom = 12,
    this.onTap,
  });

  @override
  State<MediaCarousel> createState() => _MediaCarouselState();
}

class _MediaCarouselState extends State<MediaCarousel> {
  final _pc = PageController();
  int _i = 0;
  bool _hover = false;

  @override
  void dispose() {
    _pc.dispose();
    super.dispose();
  }

  void _go(int d) => _pc.animateToPage((_i + d).clamp(0, widget.count - 1),
      duration: const Duration(milliseconds: 380), curve: Curves.easeOutCubic);

  Widget _arrow(IconData icon, VoidCallback onTap, Key key) => Material(
        key: key,
        color: Colors.white.withValues(alpha: .92),
        shape: const CircleBorder(),
        elevation: 3,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(6),
            child: Icon(icon, size: 22, color: CaTheme.ink),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final n = widget.count;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    // Points : 7 au plus, centrés sur la photo affichée.
    final first = n <= 7 ? 0 : (_i - 3).clamp(0, n - 7);
    final last = math.min(n, first + 7);
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: SizedBox(
        height: widget.height,
        width: double.infinity,
        child: Stack(children: [
          // La souris peut aussi faire glisser les photos (site web).
          ScrollConfiguration(
            behavior: ScrollConfiguration.of(context).copyWith(dragDevices: {
              PointerDeviceKind.touch,
              PointerDeviceKind.mouse,
              PointerDeviceKind.trackpad,
              PointerDeviceKind.stylus,
            }),
            child: PageView.builder(
              controller: _pc,
              itemCount: n,
              onPageChanged: (i) => setState(() => _i = i),
              itemBuilder: (context, i) => AnimatedBuilder(
                animation: _pc,
                builder: (context, child) {
                  // Effet carrousel : la photo qui sort recule et s'estompe.
                  var d = 0.0;
                  if (_pc.hasClients && _pc.position.haveDimensions) {
                    d = ((_pc.page ?? 0) - i).abs().clamp(0.0, 1.0);
                  }
                  return Opacity(
                    opacity: 1 - .35 * d,
                    child: Transform.scale(scale: 1 - .12 * d, child: child),
                  );
                },
                child: GestureDetector(
                  onTap: widget.onTap == null ? null : () => widget.onTap!(i),
                  child: widget.itemBuilder(context, i),
                ),
              ),
            ),
          ),
          if (n > 1) ...[
            if (_i > 0)
              PositionedDirectional(
                start: 10,
                top: 0,
                bottom: 0,
                child: Center(
                  child: AnimatedOpacity(
                    opacity: _hover ? 1 : .75,
                    duration: const Duration(milliseconds: 150),
                    child: _arrow(
                        rtl ? Icons.chevron_right : Icons.chevron_left,
                        () => _go(-1),
                        const Key('carousel-prev')),
                  ),
                ),
              ),
            if (_i < n - 1)
              PositionedDirectional(
                end: 10,
                top: 0,
                bottom: 0,
                child: Center(
                  child: AnimatedOpacity(
                    opacity: _hover ? 1 : .75,
                    duration: const Duration(milliseconds: 150),
                    child: _arrow(
                        rtl ? Icons.chevron_left : Icons.chevron_right,
                        () => _go(1),
                        const Key('carousel-next')),
                  ),
                ),
              ),
            Positioned(
              left: 0,
              right: 0,
              bottom: widget.dotsBottom,
              child: IgnorePointer(
                child:
                    Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  for (var k = first; k < last; k++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      width: k == _i ? 18 : 7,
                      height: 7,
                      decoration: BoxDecoration(
                        color: k == _i
                            ? CaTheme.yellow
                            : Colors.white.withValues(alpha: .8),
                        borderRadius: BorderRadius.circular(4),
                        boxShadow: const [
                          BoxShadow(color: Color(0x55000000), blurRadius: 3)
                        ],
                      ),
                    ),
                ]),
              ),
            ),
          ],
          if (widget.badge != null)
            PositionedDirectional(
              end: 12,
              top: 12,
              child: IgnorePointer(
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: .6),
                      borderRadius: BorderRadius.circular(8)),
                  child: Text(widget.badge!(_i),
                      style: CaTheme.mono(size: 12, color: Colors.white)),
                ),
              ),
            ),
        ]),
      ),
    );
  }
}

/// Case « vidéo » d'un carrousel.
class VideoTile extends StatelessWidget {
  final Widget? background;
  const VideoTile({super.key, this.background});

  @override
  Widget build(BuildContext context) => Stack(fit: StackFit.expand, children: [
        background ?? const ColoredBox(color: Colors.black),
        const ColoredBox(color: Color(0x66000000)),
        const Center(
          child: Icon(Icons.play_circle_fill, color: Colors.white, size: 64),
        ),
      ]);
}
