// Chuyển thể hàng tab chỉ icon và khay mở rộng của Muzicz Bottom Dock (Snipz).
import 'package:calendar_data/calendar_data.dart';
import 'package:flutter/material.dart';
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
    this.today,
  });

  static const width = 244.0;
  final List<KadeNavigationItem> items;
  final int index;
  final ValueChanged<int> onSelected;
  final bool glass;
  final double expansion;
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
          );
        },
      ),
    );
  }
}

class TodayDockCard extends StatelessWidget {
  const TodayDockCard({
    super.key,
    required this.cell,
    required this.items,
    required this.glass,
    required this.onOpenDay,
    required this.onOpenUpcoming,
    this.useSurface = true,
  });

  final DayCell cell;
  final List<UpcomingItem> items;
  final bool glass;
  final bool useSurface;
  final VoidCallback onOpenDay;
  final VoidCallback onOpenUpcoming;

  static double heightOf(BuildContext context) =>
      MediaQuery.textScalerOf(context).scale(14) * 2.4 + 24;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<KadeColors>()!;
    final content = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Row(
        children: [
          Expanded(
            child: PageView.builder(
              key: ValueKey((
                cell.date,
                items.map((e) => e.appEvent?.id ?? e.userEvent!.id).join('|'),
              )),
              allowImplicitScrolling: true,
              itemCount: items.length,
              physics: items.length == 1
                  ? const NeverScrollableScrollPhysics()
                  : null,
              itemBuilder: (context, i) {
                final item = items[i];
                return InkWell(
                  onTap: onOpenDay,
                  customBorder: const StadiumBorder(),
                  child: Row(
                    children: [
                      DecoratedBox(
                        decoration: ShapeDecoration(
                          color: colors.ac1,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(11),
                          ),
                        ),
                        child: SizedBox.square(
                          dimension: 35,
                          child: Center(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                typeTag(item.type),
                                style: TextStyle(
                                  color: colors.acT,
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
                              item.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: colors.tx,
                                fontWeight: FontWeight.w700,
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
              },
            ),
          ),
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
            onPressed: onOpenUpcoming,
            icon: const Icon(Icons.arrow_forward_rounded),
          ),
        ],
      ),
    );
    return useSurface ? _DockSurface(glass: glass, child: content) : content;
  }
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
