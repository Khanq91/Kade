/// DepthPageTransition
/// Origin: original — ported from Muzicz page motion.
/// Deps: Flutter SDK only. Copy this file for reuse.
library;

import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

/// Slide/fade with a recessed background for Navigator push/pop, not tab swaps.
class DepthPageTransition extends StatelessWidget {
  const DepthPageTransition({
    super.key,
    required this.animation,
    required this.secondaryAnimation,
    required this.child,
    this.blur = 12,
    this.radius = 32,
    this.dim = .4,
    this.foregroundBackground,
  });

  final Animation<double> animation;
  final Animation<double> secondaryAnimation;
  final Widget child;
  final double blur, radius, dim;
  final Color? foregroundBackground;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    return AnimatedBuilder(
      animation: Listenable.merge([animation, secondaryAnimation]),
      child: RepaintBoundary(child: child),
      builder: (context, content) {
        final popping = animation.status == AnimationStatus.reverse;
        final entering = const Cubic(.2, 0, 0, 1).transform(animation.value);
        final behind = const Cubic(
          .2,
          0,
          0,
          1,
        ).transform(secondaryAnimation.value);
        final departure = 1 - animation.value;
        final x = popping
            ? departure * departure * departure
            : (1 - entering) / 3;
        final scale =
            (popping ? 1 - .15 * (1 - entering) : 1.0) * (1 - .05 * behind);
        final rounding = radius * (1 - entering + behind).clamp(0.0, 1.0);
        final background = foregroundBackground;
        return FractionalTranslation(
          translation: Offset(x - behind * .25, 0),
          child: Transform.scale(
            scale: scale,
            child: Opacity(
              opacity: popping ? 1 : entering,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(rounding),
                child: ImageFiltered(
                  enabled: behind > 0 && blur > 0,
                  imageFilter: ImageFilter.blur(
                    sigmaX: blur * behind,
                    sigmaY: blur * behind,
                  ),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      ColoredBox(
                        color:
                            background != null &&
                                (animation.isAnimating || behind > 0)
                            ? background
                            : Colors.transparent,
                        child: content!,
                      ),
                      IgnorePointer(
                        child: ColoredBox(
                          color: Colors.black.withValues(alpha: dim * behind),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
