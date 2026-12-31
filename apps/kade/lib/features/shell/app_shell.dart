import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import '../../core/android_interface.dart';
import '../../core/breakpoints.dart';
import '../../core/router.dart';
import '../../core/strings.dart';
import '../../core/theme/kade_theme_extension.dart';
import '../../data/month_provider.dart';
import '../../data/settings_provider.dart';
import '../../data/upcoming_provider.dart';
import '../day_detail/day_detail_screen.dart';
import '../day_detail/dock_day_transition.dart';
import 'muzicz_dock.dart';
import 'snap_rail_navigation_bar.dart';

/// Khung điều hướng [Lịch] [Sắp tới] [Đổi ngày] [Cài đặt] (plan §5.1):
/// < 600 bottom nav, ≥ 600 NavigationRail bên trái (plan §4.2).
/// `StatefulShellRoute` giữ tháng đang xem khi chuyển tab.
class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

// Sống theo ProviderScope của app, kể cả khi điều hướng dựng lại shell.
final _todayDockHidden = NotifierProvider<_TodayDockHidden, bool>(
  _TodayDockHidden.new,
);

class _TodayDockHidden extends Notifier<bool> {
  @override
  bool build() => false;

  void toggle() => state = !state;
}

class _AppShellState extends ConsumerState<AppShell> {
  StatefulNavigationShell get shell => widget.shell;
  (int, int)? _tabSlide;

  static const List<KadeNavigationItem> _items = [
    (
      icon: Icons.calendar_month_outlined,
      selectedIcon: Icons.calendar_month,
      label: Strings.navCalendar,
    ),
    (
      icon: Icons.upcoming_outlined,
      selectedIcon: Icons.upcoming,
      label: Strings.navUpcoming,
    ),
    (
      icon: Icons.swap_horiz,
      selectedIcon: Icons.swap_horiz,
      label: Strings.navConvert,
    ),
    (
      icon: Icons.settings_outlined,
      selectedIcon: Icons.settings,
      label: Strings.navSettings,
    ),
  ];

  void _select(int i, {bool slide = false}) {
    final current = shell.currentIndex;
    _tabSlide =
        slide && i != current && !MediaQuery.disableAnimationsOf(context)
        ? (current, i)
        : null;
    shell.goBranch(i, initialLocation: i == current);
  }

  void _openUpcoming() {
    if (shell.currentIndex == 1) return;
    _select(1, slide: true);
  }

  bool _takeTabSlide(int from, int to) {
    final slide = _tabSlide == (from, to);
    _tabSlide = null;
    return slide;
  }

  @override
  Widget build(BuildContext context) {
    if (layoutOf(MediaQuery.sizeOf(context).width) == AppLayout.compact) {
      final fancy = ref.watch(graphicsModeProvider) == GraphicsMode.fancy;
      final colors = Theme.of(context).extension<KadeColors>()!;
      final Widget bottomBar;
      if (fancy) {
        bottomBar = GlassTabBar.bottom(
          tabs: [
            for (final item in _items)
              GlassTab(
                icon: Icon(item.icon),
                activeIcon: Icon(item.selectedIcon),
                label: item.label,
                glowColor: colors.ac,
              ),
          ],
          selectedIndex: shell.currentIndex,
          onTabSelected: _select,
          horizontalPadding: 12,
          verticalPadding: 8,
          barHeight: 64,
          quality: GlassQuality.premium,
          backgroundQuality: GlassQuality.premium,
          settings: LiquidGlassSettings(
            glassColor: colors.sf.withValues(alpha: .12),
            backerColor: colors.sf.withValues(alpha: .08),
            blur: 4,
            thickness: 28,
            refractiveIndex: 1.25,
            lightIntensity: .75,
            ambientStrength: .12,
            saturation: 1.4,
          ),
          indicatorColor: colors.ac.withValues(alpha: .2),
          selectedIconColor: colors.acT,
          selectedLabelColor: colors.acT,
          unselectedIconColor: colors.mu,
          unselectedLabelColor: colors.mu,
          textStyle: Theme.of(context).textTheme.labelSmall?.copyWith(
            decoration: TextDecoration.none,
            decorationColor: Colors.transparent,
          ),
        );
      } else {
        bottomBar = SnapRailNavigationBar(
          items: _items,
          selectedIndex: shell.currentIndex,
          onSelected: _select,
        );
      }

      if (!ref.watch(androidInterfaceProvider)) {
        return _scaffold(fancy, colors, bottomBar);
      }
      final compact = ref.watch(dockStyleProvider) == DockStyle.compact;
      final cell = ref.watch(dayCellProvider(ref.watch(todayProvider)));
      final priorityOrder = ref.watch(effectiveEventPriorityOrderProvider);
      final showGoogleBadge = ref.watch(showGoogleBadgeProvider);
      final items = visibleDayItems(
        cell,
        ref.watch(layersProvider),
        priorityOrder: priorityOrder,
      );
      final hidden = ref.watch(_todayDockHidden);
      final expanded = items.isNotEmpty && !hidden;
      final reduceMotion = MediaQuery.disableAnimationsOf(context);
      final cardHeight = TodayDockCard.heightOf(context);
      final gap = compact ? 0.0 : 4.0;
      final card = items.isEmpty
          ? null
          : DockDayLauncher(
              draggable: compact && expanded,
              onOpen: (entrance) => openDockDay(context, cell.date, entrance),
              previewBuilder: (_) => DayDetailScreen(date: cell.date),
              builder: (context, open) => TodayDockCard(
                cell: cell,
                items: items,
                glass: fancy,
                compact: compact,
                showGoogleBadge: showGoogleBadge,
                onOpenDay: open,
                onOpenUpcoming: _openUpcoming,
              ),
            );
      return TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: expanded ? 1 : 0),
        duration: reduceMotion
            ? Duration.zero
            : const Duration(milliseconds: 320),
        curve: Curves.easeOutCubic,
        child: card,
        builder: (context, progress, child) {
          final extra = (cardHeight + gap) * progress;
          final slot = SizedBox(
            height: extra,
            child: child == null
                ? null
                : Offstage(
                    offstage: extra == 0,
                    child: IgnorePointer(
                      ignoring: !expanded,
                      child: ExcludeSemantics(
                        excluding: !expanded,
                        child: ClipRect(
                          child: OverflowBox(
                            alignment: Alignment.topCenter,
                            minHeight: cardHeight + gap,
                            maxHeight: cardHeight + gap,
                            child: Opacity(
                              opacity: progress,
                              child: Padding(
                                padding: EdgeInsets.only(bottom: gap),
                                child: child,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
          );
          final dock = compact
              ? MuziczCompactBar(
                  items: _items,
                  index: shell.currentIndex,
                  onSelected: (i) => _select(i, slide: true),
                  glass: fancy,
                  expansion: progress,
                  expanded: expanded,
                  today: slot,
                )
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: slot,
                    ),
                    bottomBar,
                  ],
                );
          final hasItems = items.isNotEmpty;
          final bar = hasItems
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TodayDockToggle(
                      expanded: expanded,
                      onPressed: ref.read(_todayDockHidden.notifier).toggle,
                    ),
                    dock,
                  ],
                )
              : dock;
          return _scaffold(
            fancy,
            colors,
            bar,
            extra: extra + (hasItems ? TodayDockToggle.height : 0),
          );
        },
      );
    }
    return Scaffold(
      body: Row(
        children: [
          NavigationRail(
            selectedIndex: shell.currentIndex,
            onDestinationSelected: _select,
            labelType: NavigationRailLabelType.all,
            destinations: [
              for (final item in _items)
                NavigationRailDestination(
                  icon: Icon(item.icon),
                  selectedIcon: Icon(item.selectedIcon),
                  label: Text(item.label),
                ),
            ],
          ),
          const VerticalDivider(width: 1),
          Expanded(child: shell),
        ],
      ),
    );
  }

  Widget _scaffold(
    bool fancy,
    KadeColors colors,
    Widget bottomBar, {
    double? extra,
  }) => GlassScaffold(
    backgroundColor: fancy ? Colors.transparent : colors.bg,
    topEdgeFade: false,
    bottomEdgeFade: fancy,
    bottomEdgeFadeExtent: fancy ? -20 : 0,
    bottomBarHeight: extra == null ? null : 64 + extra,
    extendBody: true,
    body: extra == null ? shell : DockContentInset(extra: extra, child: shell),
    bottomBar: bottomBar,
  );
}

/// Giữ Navigator riêng và trượt theo thứ tự tab khi dock yêu cầu.
class AndroidTabViewport extends StatefulWidget {
  const AndroidTabViewport({
    super.key,
    required this.index,
    required this.children,
  });

  final int index;
  final List<Widget> children;

  @override
  State<AndroidTabViewport> createState() => _AndroidTabViewportState();
}

class _AndroidTabViewportState extends State<AndroidTabViewport>
    with SingleTickerProviderStateMixin {
  late final _slide = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 350),
    value: 1,
  );
  int? _previous;

  @override
  void didUpdateWidget(AndroidTabViewport oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.index == oldWidget.index) return;
    final appShell = context.findAncestorStateOfType<_AppShellState>();
    final animate =
        appShell?._takeTabSlide(oldWidget.index, widget.index) ?? false;
    _previous = animate ? oldWidget.index : null;
    if (animate) {
      _slide.forward(from: 0);
    } else {
      _slide.value = 1;
    }
  }

  @override
  void dispose() {
    _slide.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _slide,
    builder: (context, _) {
      final t = Curves.easeOutCubic.transform(_slide.value);
      final previous = t < 1 ? _previous : null;
      final direction = (previous ?? widget.index) > widget.index ? -1.0 : 1.0;
      return ClipRect(
        child: Stack(
          fit: StackFit.expand,
          children: [
            for (final i in [
              for (var i = 0; i < widget.children.length; i++)
                if (i != widget.index) i,
              widget.index,
            ])
              Offstage(
                key: ValueKey(i),
                offstage: i != widget.index && i != previous,
                child: TickerMode(
                  enabled: i == widget.index || i == previous,
                  child: IgnorePointer(
                    ignoring: i != widget.index,
                    child: ExcludeSemantics(
                      excluding: i != widget.index,
                      child: FractionalTranslation(
                        translation: Offset(
                          direction * .30 * (i == previous ? -t : 1 - t),
                          0,
                        ),
                        child: Opacity(
                          opacity: i == previous ? 1 - t : t,
                          child: widget.children[i],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      );
    },
  );
}
