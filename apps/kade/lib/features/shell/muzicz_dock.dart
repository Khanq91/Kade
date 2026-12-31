// Chuyển thể hàng tab chỉ icon và khay mở rộng của Muzicz Bottom Dock (Snipz).
import 'dart:async';

import 'package:calendar_data/calendar_data.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import '../../core/event_style.dart';
import '../../core/formats.dart';
import '../../core/strings.dart';
import '../../core/theme/kade_theme_extension.dart';
import '../../data/month_provider.dart';
import '../../data/upcoming_provider.dart';
import 'snap_rail_navigation_bar.dart';

class MuziczCompactBar extends StatelessWidget {
  const MuziczCompactBar({
    super.key,
    required this.items,
    required this.index,
    required this.onSelected,
    required this.glass,
    required this.expansion,
    required this.expanded,
    this.today,
  });

  static const width = 244.0;
  final List<KadeNavigationItem> items;
  final int index;
  final ValueChanged<int> onSelected;
  final bool glass;
  final double expansion;
  final bool expanded;
  final Widget? today;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<KadeColors>()!;
    final motion = !MediaQuery.disableAnimationsOf(context);
    final duration = motion ? const Duration(milliseconds: 220) : Duration.zero;
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(12, 0, 12, 8),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final pillWidth = width.clamp(0.0, constraints.maxWidth);
          final dockWidth =
              pillWidth + (constraints.maxWidth - pillWidth) * expansion;
          return Center(
            heightFactor: 1,
            child: SizedBox(
              width: dockWidth,
              child: _DockMotion(
                expanded: expanded,
                child: _DockSurface(
                  glass: glass,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ?today,
                      SizedBox(
                        width: pillWidth,
                        height: 58,
                        child: Padding(
                          padding: const EdgeInsets.all(4),
                          child: Row(
                            children: [
                              for (final (i, item) in items.indexed)
                                Expanded(
                                  child: Semantics(
                                    selected: i == index,
                                    button: true,
                                    child: Tooltip(
                                      message: item.label,
                                      child: InkWell(
                                        customBorder: const StadiumBorder(),
                                        onTap: () => onSelected(i),
                                        child: AnimatedContainer(
                                          duration: duration,
                                          curve: Curves.easeOutCubic,
                                          decoration: ShapeDecoration(
                                            color: i == index
                                                ? colors.ac1
                                                : Colors.transparent,
                                            shape: const StadiumBorder(),
                                          ),
                                          alignment: Alignment.center,
                                          child: AnimatedScale(
                                            scale: i == index ? 1.08 : 1,
                                            duration: duration,
                                            curve: Curves.easeOutBack,
                                            child: Icon(
                                              i == index
                                                  ? item.selectedIcon
                                                  : item.icon,
                                              size: 23,
                                              color: i == index
                                                  ? colors.acT
                                                  : colors.mu,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class TodayDockToggle extends StatelessWidget {
  const TodayDockToggle({
    super.key,
    required this.expanded,
    required this.onPressed,
  });

  static const height = 36.0;
  final bool expanded;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<KadeColors>()!;
    return SizedBox(
      height: height,
      width: 48,
      child: IconButton(
        tooltip: expanded ? Strings.todayDockHide : Strings.todayDockShow,
        padding: EdgeInsets.zero,
        color: colors.acT,
        onPressed: onPressed,
        icon: DecoratedBox(
          decoration: ShapeDecoration(
            color: colors.sf,
            shape: StadiumBorder(side: BorderSide(color: colors.line)),
          ),
          child: SizedBox(
            width: 34,
            height: 24,
            child: AnimatedRotation(
              turns: expanded ? 0 : .5,
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 220),
              child: const Icon(Icons.keyboard_arrow_down_rounded, size: 21),
            ),
          ),
        ),
      ),
    );
  }
}

class TodayDockCard extends StatefulWidget {
  const TodayDockCard({
    super.key,
    required this.cell,
    required this.items,
    required this.glass,
    required this.onOpenDay,
    required this.onOpenUpcoming,
    this.compact = false,
    this.showGoogleBadge = true,
  });

  final DayCell cell;
  final List<UpcomingItem> items;
  final bool glass;
  final bool compact;
  final bool showGoogleBadge;
  final VoidCallback onOpenDay;
  final VoidCallback onOpenUpcoming;

  static double heightOf(BuildContext context) =>
      MediaQuery.textScalerOf(context).scale(14) * 2.4 + 24;

  @override
  State<TodayDockCard> createState() => _TodayDockCardState();
}

class _TodayDockCardState extends State<TodayDockCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _offset;
  int _index = 0;
  bool _dragging = false;
  double _width = 1;

  bool get _reduced => MediaQuery.disableAnimationsOf(context);

  @override
  void initState() {
    super.initState();
    _offset = AnimationController.unbounded(vsync: this);
  }

  @override
  void didUpdateWidget(covariant TodayDockCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.cell.date != widget.cell.date ||
        oldWidget.compact != widget.compact ||
        oldWidget.items.length != widget.items.length ||
        !Iterable<int>.generate(widget.items.length).every((i) {
          final a = oldWidget.items[i];
          final b = widget.items[i];
          return a.uniqueId == b.uniqueId;
        })) {
      _index = 0;
      _dragging = false;
      _offset.value = 0;
    }
  }

  void _start(DragStartDetails _) {
    _offset.stop();
    _dragging = true;
  }

  void _update(DragUpdateDetails details) {
    if (!_dragging) return;
    _offset.value = (_offset.value + details.delta.dx).clamp(-_width, _width);
    _DockSwipe(_offset.value / _width).dispatch(context);
  }

  Future<void> _end({double velocity = 0, bool commit = true}) async {
    if (!_dragging) return;
    _dragging = false;
    const _DockSwipe(0, release: true).dispatch(context);
    final fast = velocity.abs() > 450;
    final advance = commit && (fast || _offset.value.abs() > _width * .22);
    final direction = (fast ? velocity : _offset.value) < 0 ? 1 : -1;
    await _settleSwipe(advance ? direction : 0);
  }

  Future<void> _settleSwipe(int direction) async {
    final advance = direction != 0;
    try {
      if (advance && !_reduced) {
        await _offset
            .animateTo(
              -direction * _width,
              duration: const Duration(milliseconds: 150),
              curve: Curves.easeOutCubic,
            )
            .orCancel;
      }
      if (advance) {
        setState(() {
          _index = (_index + direction) % widget.items.length;
        });
        unawaited(HapticFeedback.selectionClick());
      }
      if (advance || _reduced) {
        _offset.value = 0;
      } else {
        await _offset
            .animateTo(
              0,
              duration: const Duration(milliseconds: 240),
              curve: Curves.easeOutCubic,
            )
            .orCancel;
      }
    } on TickerCanceled {
      // Một lượt kéo mới hoặc dispose đã tiếp quản vị trí.
    }
  }

  @override
  void dispose() {
    _offset.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<KadeColors>()!;
    final items = widget.items;
    Widget label(int i) => _TodayEventLabel(
      item: items[i],
      cell: widget.cell,
      showGoogleBadge: widget.showGoogleBadge,
      onTap: widget.onOpenDay,
    );
    final Widget labels;
    if (widget.compact) {
      labels = LayoutBuilder(
        builder: (_, constraints) {
          _width = constraints.maxWidth.clamp(1.0, double.infinity);
          return ClipRect(
            child: AnimatedBuilder(
              animation: _offset,
              builder: (_, _) {
                final dx = _reduced ? 0.0 : _offset.value;
                final direction = dx < 0 ? 1 : -1;
                return Stack(
                  fit: StackFit.expand,
                  children: [
                    Transform.translate(
                      offset: Offset(dx, 0),
                      child: Opacity(
                        opacity: (1 - dx.abs() / _width).clamp(0.0, 1.0),
                        child: label(_index),
                      ),
                    ),
                    if (dx != 0 && items.length > 1)
                      IgnorePointer(
                        child: ExcludeSemantics(
                          child: Transform.translate(
                            offset: Offset(dx + direction * _width, 0),
                            child: Opacity(
                              opacity: (dx.abs() / _width).clamp(0.0, 1.0),
                              child: label((_index + direction) % items.length),
                            ),
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          );
        },
      );
    } else {
      labels = PageView.builder(
        key: ValueKey((
          widget.cell.date,
          items.map((e) => e.uniqueId).join('|'),
        )),
        allowImplicitScrolling: true,
        itemCount: items.length,
        physics: items.length == 1
            ? const NeverScrollableScrollPhysics()
            : null,
        itemBuilder: (_, i) => label(i),
      );
    }
    final content = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Row(
        children: [
          Expanded(child: labels),
          Semantics(
            label: Strings.todayDockCount(items.length),
            excludeSemantics: true,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text(
                '${items.length}',
                style: TextStyle(
                  color: colors.acT,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: Strings.openUpcoming,
            onPressed: widget.onOpenUpcoming,
            icon: const Icon(Icons.arrow_forward_rounded),
          ),
        ],
      ),
    );
    if (!widget.compact) {
      return _DockSurface(glass: widget.glass, child: content);
    }
    if (items.length == 1) return content;
    return Semantics(
      onScrollLeft: () => _settleSwipe(1),
      onScrollRight: () => _settleSwipe(-1),
      child: GestureDetector(
        excludeFromSemantics: true,
        behavior: HitTestBehavior.opaque,
        dragStartBehavior: DragStartBehavior.down,
        onHorizontalDragStart: _start,
        onHorizontalDragUpdate: _update,
        onHorizontalDragEnd: (details) =>
            _end(velocity: details.primaryVelocity ?? 0),
        onHorizontalDragCancel: () => _end(commit: false),
        child: content,
      ),
    );
  }
}

class _TodayEventLabel extends StatelessWidget {
  const _TodayEventLabel({
    required this.item,
    required this.cell,
    required this.showGoogleBadge,
    required this.onTap,
  });

  final UpcomingItem item;
  final DayCell cell;
  final bool showGoogleBadge;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<KadeColors>()!;
    final event = item.appEvent;
    final google = item.googleEvent;
    final color = event != null
        ? kindColor(event.kind)
        : google != null
        ? googleEventColor(google)
        : userEventColor(item.userEvent!);
    final foreground = contrastOn(color);
    final avatarText = google != null && showGoogleBadge
        ? Strings.googleCalendarTag
        : typeTag(item.type);
    return InkWell(
      onTap: onTap,
      customBorder: const StadiumBorder(),
      splashFactory: NoSplash.splashFactory,
      highlightColor: Colors.transparent,
      overlayColor: WidgetStateProperty.resolveWith(
        (states) =>
            states.contains(WidgetState.pressed) ? Colors.transparent : null,
      ),
      child: Row(
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(11),
            ),
            child: SizedBox.square(
              dimension: 35,
              child: Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    avatarText,
                    style: TextStyle(
                      color: foreground,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.displayTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: colors.tx,
                    fontWeight: FontWeight.w700,
                    fontFeatures: google?.startTimeLabel != null
                        ? const [FontFeature.tabularFigures()]
                        : null,
                  ),
                ),
                Text(
                  item.type == CalendarType.lunar
                      ? formatLunar(cell.info.lunar)
                      : formatDate(cell.date),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(color: colors.mu),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DockSwipe extends Notification {
  const _DockSwipe(this.progress, {this.release = false});

  final double progress;
  final bool release;
}

class _DockMotion extends StatefulWidget {
  const _DockMotion({required this.expanded, required this.child});

  final bool expanded;
  final Widget child;

  @override
  State<_DockMotion> createState() => _DockMotionState();
}

class _DockMotionState extends State<_DockMotion>
    with SingleTickerProviderStateMixin {
  late final AnimationController _scale;
  bool _swiping = false;
  bool get _reduced => MediaQuery.disableAnimationsOf(context);

  @override
  void initState() {
    super.initState();
    _scale = AnimationController.unbounded(vsync: this, value: 1);
  }

  void _settle() {
    _swiping = false;
    if (_reduced) {
      _scale.value = 1;
      return;
    }
    _scale.animateTo(
      1,
      duration: const Duration(milliseconds: 480),
      curve: const Cubic(.34, 1.56, .64, 1),
    );
  }

  @override
  void didUpdateWidget(covariant _DockMotion oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.expanded && widget.expanded) {
      if (!_reduced) _scale.value = .96;
      _settle();
    } else if (oldWidget.expanded && !widget.expanded) {
      _settle();
    }
  }

  @override
  void dispose() {
    _scale.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => NotificationListener<_DockSwipe>(
    onNotification: (event) {
      if (event.release) {
        _settle();
      } else if (widget.expanded && !_reduced) {
        _swiping = true;
        _scale.value = .96 - event.progress.abs().clamp(0, 1) * .06;
      }
      return true;
    },
    child: Listener(
      onPointerDown: (_) {
        if (!_reduced) {
          _scale.animateTo(.96, duration: const Duration(milliseconds: 90));
        }
      },
      onPointerUp: (_) {
        if (!_swiping) _settle();
      },
      onPointerCancel: (_) {
        if (!_swiping) _settle();
      },
      child: AnimatedBuilder(
        animation: _scale,
        child: widget.child,
        builder: (_, child) => Transform.scale(
          scale: _reduced ? 1 : _scale.value,
          alignment: Alignment.bottomCenter,
          child: child,
        ),
      ),
    ),
  );
}

class _DockSurface extends StatelessWidget {
  const _DockSurface({required this.glass, required this.child});

  final bool glass;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<KadeColors>()!;
    const shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(30)),
    );
    if (glass) {
      return GlassCard(
        shape: const LiquidRoundedSuperellipse(borderRadius: 30),
        padding: EdgeInsets.zero,
        quality: GlassQuality.premium,
        useOwnLayer: true,
        clipBehavior: Clip.antiAlias,
        settings: LiquidGlassSettings(
          glassColor: colors.sf.withValues(alpha: .24),
          backerColor: colors.sf.withValues(alpha: .12),
          thickness: 28,
          blur: 4,
        ),
        child: Material(type: MaterialType.transparency, child: child),
      );
    }
    return Material(
      color: colors.sf,
      shape: shape.copyWith(side: BorderSide(color: colors.line)),
      clipBehavior: Clip.antiAlias,
      child: child,
    );
  }
}
