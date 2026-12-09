// Chuyển thể vòng lan của Droplet (Snipz Theme Switch, MIT, Khang).
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

/// Giữ một khung hình của theme cũ bên ngoài vòng mở rộng. Route và nội
/// dung thật chỉ có một bản, tiếp tục dùng cùng trạng thái và vị trí cuộn.
class ThemeReveal extends StatefulWidget {
  const ThemeReveal({super.key, required this.child});

  final Widget child;

  static void change(BuildContext context, Offset origin, VoidCallback apply) {
    final reveal = context.findAncestorStateOfType<_ThemeRevealState>();
    if (reveal == null || MediaQuery.disableAnimationsOf(context)) {
      apply();
    } else {
      reveal._change(origin, apply);
    }
  }

  @override
  State<ThemeReveal> createState() => _ThemeRevealState();
}

class _ThemeRevealState extends State<ThemeReveal>
    with SingleTickerProviderStateMixin {
  final _scene = GlobalKey();
  late final AnimationController _animation;
  ui.Image? _previous;
  var _origin = Offset.zero;

  @override
  void initState() {
    super.initState();
    _animation =
        AnimationController(
          vsync: this,
          duration: const Duration(milliseconds: 480),
        )..addStatusListener((status) {
          if (status == AnimationStatus.completed) _replaceImage(null);
        });
  }

  void _change(Offset globalOrigin, VoidCallback apply) {
    final boundary = _scene.currentContext?.findRenderObject();
    if (boundary is! RenderRepaintBoundary || !boundary.hasSize) {
      apply();
      return;
    }
    final origin = boundary.globalToLocal(globalOrigin);
    ui.Image? image;
    try {
      image = boundary.toImageSync(
        pixelRatio: MediaQuery.devicePixelRatioOf(context),
      );
    } catch (_) {
      // Ví dụ cửa sổ bị thu nhỏ trong lúc lấy ảnh. Vẫn áp dụng lựa chọn.
    }
    _origin = origin;
    _replaceImage(image);
    apply();
    if (image != null) _animation.forward(from: 0);
  }

  void _replaceImage(ui.Image? image) {
    final old = _previous;
    setState(() => _previous = image);
    if (old != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
    }
  }

  @override
  void dispose() {
    _previous?.dispose();
    _animation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      RepaintBoundary(key: _scene, child: widget.child),
      if (_previous case final image?)
        IgnorePointer(
          child: ClipPath(
            clipper: _RevealOutside(_origin, _animation),
            child: RawImage(image: image, fit: BoxFit.fill),
          ),
        ),
    ],
  );
}

class _RevealOutside extends CustomClipper<Path> {
  const _RevealOutside(this.origin, this.animation) : super(reclip: animation);

  final Offset origin;
  final Animation<double> animation;

  @override
  Path getClip(Size size) {
    final dx = math.max(origin.dx.abs(), (size.width - origin.dx).abs());
    final dy = math.max(origin.dy.abs(), (size.height - origin.dy).abs());
    final radius =
        (math.sqrt(dx * dx + dy * dy) + 1) *
        Curves.easeOutCubic.transform(animation.value);
    return Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(Offset.zero & size)
      ..addOval(Rect.fromCircle(center: origin, radius: radius));
  }

  @override
  bool shouldReclip(_RevealOutside previous) => origin != previous.origin;
}
