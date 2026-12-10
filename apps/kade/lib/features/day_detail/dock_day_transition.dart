// Chuyển thể thao tác mở và đóng khay Now Playing của Muzicz Bottom Dock.
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../../core/theme/kade_theme_extension.dart';

class DockDayEntrance {
  const DockDayEntrance(this.origin, this.progress);

  final Rect origin;
  final double progress;

  DockDayEntrance get replacement => DockDayEntrance(origin, 1);
}

/// Đẩy trang qua router sau khi chạm hoặc sau khi kéo thẻ qua ngưỡng mở.
class DockDayLauncher extends StatefulWidget {
  const DockDayLauncher({
    super.key,
    required this.draggable,
    required this.onOpen,
    required this.previewBuilder,
    required this.builder,
  });

  final bool draggable;
  final ValueChanged<DockDayEntrance> onOpen;
  final WidgetBuilder previewBuilder;
  final Widget Function(BuildContext, VoidCallback) builder;

  @override
  State<DockDayLauncher> createState() => _DockDayLauncherState();
}

class _DockDayLauncherState extends State<DockDayLauncher>
    with SingleTickerProviderStateMixin {
  late final AnimationController _progress;
  OverlayEntry? _preview;
  Rect? _origin;
  bool _dragging = false;

  OverlayState get _overlay =>
      Navigator.of(context, rootNavigator: true).overlay!;

  @override
  void initState() {
    super.initState();
    _progress = AnimationController(vsync: this);
  }

  Rect _cardBounds() {
    final box = context.findRenderObject()! as RenderBox;
    final target = _overlay.context.findRenderObject()! as RenderBox;
    return MatrixUtils.transformRect(
      box.getTransformTo(target),
      Offset.zero & box.size,
    );
  }

  void _removePreview() {
    _preview?.remove();
    _preview?.dispose();
    _preview = null;
  }

  void _open() {
    widget.onOpen(DockDayEntrance(_origin ?? _cardBounds(), _progress.value));
    _removePreview();
    _origin = null;
    _progress.value = 0;
  }

  void _update(DragUpdateDetails details) {
    if (!_dragging) return;
    final origin = _origin!;
    _progress.value =
        (_progress.value - details.delta.dy / math.max(1, origin.top)).clamp(
          0.0,
          1.0,
        );
    if (_preview != null ||
        _progress.value == 0 ||
        MediaQuery.disableAnimationsOf(context)) {
      return;
    }
    _preview = OverlayEntry(
      builder: (context) => Positioned.fill(
        child: IgnorePointer(
          child: ExcludeFocus(
            child: ExcludeSemantics(
              child: _DockDayExpansion(
                origin: origin,
                progress: _progress,
                child: TickerMode(
                  enabled: false,
                  child: Builder(builder: widget.previewBuilder),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    _overlay.insert(_preview!);
  }

  Future<void> _end({double velocity = 0, bool canceled = false}) async {
    if (!_dragging) return;
    _dragging = false;
    if (!canceled &&
        (velocity < -450 || (_progress.value > .22 && velocity < 450))) {
      _open();
      return;
    }
    try {
      if (_preview != null) {
        await _progress
            .animateTo(
              0,
              duration: const Duration(milliseconds: 230),
              curve: Curves.easeOutCubic,
            )
            .orCancel;
      }
      _removePreview();
      _origin = null;
      _progress.value = 0;
    } on TickerCanceled {
      // Lượt kéo mới hoặc dispose đã tiếp quản phần xem trước.
    }
  }

  @override
  void dispose() {
    _removePreview();
    _progress.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final child = widget.builder(context, _open);
    return GestureDetector(
      behavior: widget.draggable
          ? HitTestBehavior.opaque
          : HitTestBehavior.deferToChild,
      dragStartBehavior: DragStartBehavior.down,
      onVerticalDragStart: !widget.draggable
          ? null
          : (_) {
              _progress.stop();
              _origin ??= _cardBounds();
              _dragging = true;
            },
      onVerticalDragUpdate: widget.draggable ? _update : null,
      onVerticalDragEnd: !widget.draggable
          ? null
          : (details) => _end(velocity: details.primaryVelocity ?? 0),
      onVerticalDragCancel: widget.draggable
          ? () => _end(canceled: true)
          : null,
      child: child,
    );
  }
}

class DockDayPage extends Page<void> {
  const DockDayPage({
    required this.entrance,
    required this.child,
    required this.reduceMotion,
    super.key,
  });

  final DockDayEntrance entrance;
  final Widget child;
  final bool reduceMotion;

  @override
  Route<void> createRoute(BuildContext context) => _DockDayRoute(this);
}

class _DockDayRoute extends PageRoute<void> {
  _DockDayRoute(DockDayPage page) : super(settings: page);

  DockDayPage get _page => settings as DockDayPage;
  bool get _reduced => _page.reduceMotion;
  AnimationController get motion => controller!;

  @override
  bool get opaque => false;
  @override
  bool get maintainState => true;
  @override
  Color? get barrierColor => null;
  @override
  String? get barrierLabel => null;
  @override
  Duration get transitionDuration =>
      _reduced ? Duration.zero : const Duration(milliseconds: 420);
  @override
  Duration get reverseTransitionDuration =>
      _reduced ? Duration.zero : const Duration(milliseconds: 320);

  @override
  bool canTransitionFrom(TransitionRoute<dynamic> previousRoute) => false;

  // Dùng cùng hình học cho thao tác kéo và animation route khi thả tay.
  double _time(double progress) => 1 - math.pow(1 - progress, 1 / 3).toDouble();

  @override
  AnimationController createAnimationController() =>
      super.createAnimationController()..value = _time(_page.entrance.progress);

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) => _page.child;

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    return _DockDayPullToClose(
      route: this,
      child: _reduced
          ? child
          : _DockDayExpansion(
              origin: _page.entrance.origin,
              progress: animation.drive(const _DockDayProgress()),
              child: child,
            ),
    );
  }
}

class _DockDayProgress extends Animatable<double> {
  const _DockDayProgress();

  @override
  double transform(double t) => 1 - math.pow(1 - t, 3).toDouble();
}

class _DockDayPullToClose extends StatefulWidget {
  const _DockDayPullToClose({required this.route, required this.child});

  final _DockDayRoute route;
  final Widget child;

  @override
  State<_DockDayPullToClose> createState() => _DockDayPullToCloseState();
}

class _DockDayPullToCloseState extends State<_DockDayPullToClose> {
  double _distance = 0;
  bool _pulling = false;
  bool _fromList = false;

  _DockDayRoute get _route => widget.route;
  double get _travel => math.max(1, _route._page.entrance.origin.top);

  void _update(double dy, {required bool fromList}) {
    if (!_route.isCurrent || (!_pulling && dy <= 0)) return;
    if (!_pulling) {
      _pulling = true;
      _fromList = fromList;
      _distance =
          _travel *
          (1 - const _DockDayProgress().transform(_route.motion.value));
    }
    if (_fromList != fromList) return;
    _distance = (_distance + dy).clamp(0.0, _travel * .98);
    if (!_route._reduced) {
      _route.motion.value = _route._time(1 - _distance / _travel);
    }
  }

  void _end({double velocity = 0, bool canceled = false}) {
    if (!_pulling) return;
    _pulling = false;
    if (!_route.isCurrent) return;
    if (!canceled &&
        (velocity > 600 ||
            (_distance > math.min(132, _travel * .22) && velocity > -450))) {
      _route.navigator!.pop();
    } else if (!_route._reduced) {
      _route.motion.forward();
    }
  }

  bool _onScroll(ScrollNotification notification) {
    if (notification.depth != 0 || notification.metrics.axis != Axis.vertical) {
      return false;
    }
    if (notification is OverscrollNotification &&
        notification.dragDetails != null &&
        notification.overscroll < 0) {
      _update(-notification.overscroll, fromList: true);
    } else if (_pulling && _fromList) {
      if (notification is ScrollEndNotification) {
        _end(velocity: notification.dragDetails?.primaryVelocity ?? 0);
      } else if (notification is ScrollUpdateNotification &&
          notification.dragDetails != null) {
        _update(notification.dragDetails!.delta.dy, fromList: true);
      }
    }
    return false;
  }

  @override
  Widget build(BuildContext context) => Listener(
    onPointerCancel: (_) => _end(canceled: true),
    child: GestureDetector(
      behavior: HitTestBehavior.translucent,
      dragStartBehavior: DragStartBehavior.down,
      onVerticalDragUpdate: (details) =>
          _update(details.delta.dy, fromList: false),
      onVerticalDragEnd: (details) =>
          _end(velocity: details.primaryVelocity ?? 0),
      child: NotificationListener<ScrollNotification>(
        onNotification: _onScroll,
        child: ScrollConfiguration(
          behavior: ScrollConfiguration.of(context).copyWith(overscroll: false),
          child: widget.child,
        ),
      ),
    ),
  );
}

class _DockDayExpansion extends StatelessWidget {
  const _DockDayExpansion({
    required this.origin,
    required this.progress,
    required this.child,
  });

  final Rect origin;
  final Animation<double> progress;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<KadeColors>()!;
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest;
        return AnimatedBuilder(
          animation: progress,
          child: RepaintBoundary(child: child),
          builder: (context, content) {
            final t = progress.value;
            return Stack(
              children: [
                Positioned.fill(
                  child: IgnorePointer(
                    child: ColoredBox(
                      color: Colors.black.withValues(alpha: .18 * t),
                    ),
                  ),
                ),
                Positioned.fromRect(
                  rect: Rect.lerp(origin, Offset.zero & size, t)!,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(28 * (1 - t)),
                    child: ColoredBox(
                      color: Color.lerp(
                        colors.sf,
                        colors.bg,
                        t,
                      )!.withValues(alpha: (t * 8).clamp(0.0, 1.0)),
                      child: OverflowBox(
                        alignment: Alignment.topCenter,
                        minWidth: size.width,
                        maxWidth: size.width,
                        minHeight: size.height,
                        maxHeight: size.height,
                        child: Opacity(opacity: t, child: content),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}
