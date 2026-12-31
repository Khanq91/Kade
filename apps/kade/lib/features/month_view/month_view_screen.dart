import 'dart:async';
import 'dart:collection';
import 'dart:math' as math;

import 'package:calendar_data/calendar_data.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lunar_core/lunar_core.dart';

import '../../core/breakpoints.dart';
import '../../core/event_style.dart';
import '../../core/formats.dart';
import '../../core/lunar_utils.dart';
import '../../core/router.dart';
import '../../core/strings.dart';
import '../../core/theme/kade_theme.dart';
import '../../core/theme/kade_theme_extension.dart';
import '../../data/google_calendar_provider.dart';
import '../../data/models/event_layer.dart';
import '../../data/month_provider.dart';
import '../../data/settings_provider.dart';
import '../../data/upcoming_provider.dart';
import '../upcoming/upcoming_screen.dart';
import 'month_number_roll.dart';
import 'month_picker.dart';
import 'today_card.dart';

const _monthHeaderHeight = 140.0;

/// Lưới tháng dương (plan §3.3). Tháng lấy từ route `/YYYY/MM` nên reload giữ
/// tháng. [lunar] (`?lunar=1`, D033): ◀ ▶ nhảy theo tháng âm. Layout theo
/// bề rộng (plan §4.2): ≥ 1024 thêm panel phải (hero hôm nay + Sắp tới),
/// 600–1023 Sắp tới dưới lưới. Phím: ← → đổi tháng, T hôm nay (plan §4.7).
class MonthViewScreen extends ConsumerStatefulWidget {
  const MonthViewScreen({
    super.key,
    required this.year,
    required this.month,
    this.lunar = false,
  });

  final int year;
  final int month;

  /// Đang duyệt theo tháng âm.
  final bool lunar;

  @override
  ConsumerState<MonthViewScreen> createState() => _MonthViewScreenState();
}

class _MonthViewScreenState extends ConsumerState<MonthViewScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _progress;
  final _queuedShifts = Queue<int>();
  _MonthMove? _move;
  Offset? _dragStart;
  Axis? _dragAxis;
  double _dragExtent = 0;
  bool _settling = false;
  double? _rollFrom;

  int get year => widget.year;
  int get month => widget.month;
  bool get lunar => widget.lunar;

  @override
  void initState() {
    super.initState();
    _progress = AnimationController(vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _ensureGoogleWindow());
  }

  void _ensureGoogleWindow() {
    if (!mounted) return;
    if (!ref.read(enableGoogleCalendarProvider)) return;
    if (!ref.read(googleCalendarProvider).enabled) return;
    unawaited(
      ref
          .read(googleCalendarProvider.notifier)
          .ensureWindow(DateTime.utc(year, month, 1)),
    );
  }

  @override
  void didUpdateWidget(MonthViewScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if ((year, month, lunar) ==
        (oldWidget.year, oldWidget.month, oldWidget.lunar)) {
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _ensureGoogleWindow());
    final arrived =
        _rollFrom != null &&
        _move?.target == (year, month) &&
        lunar == oldWidget.lunar;
    _resetMotion(clearQueue: !arrived);
    if (arrived && _queuedShifts.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _startQueuedShift();
      });
    }
  }

  @override
  void dispose() {
    _progress.dispose();
    super.dispose();
  }

  void _resetMotion({required bool clearQueue}) {
    _progress.value = 0;
    _move = null;
    _dragStart = null;
    _dragAxis = null;
    _rollFrom = null;
    _settling = false;
    if (clearQueue) _queuedShifts.clear();
  }

  void _goMonth(int y, int m, {bool lunar = false}) {
    setState(() => _resetMotion(clearQueue: true));
    context.go(monthPath(y, m, lunar: lunar));
  }

  _MonthMove? _adjacent(Axis axis, int delta) {
    final solar = DateTime.utc(year, month + delta);
    if (solar.year < 1 || solar.year > 9999) return null;
    final target = lunar
        ? shiftLunarMonth(year, month, delta)
        : (solar.year, solar.month);
    if (target.$1 < 1 || target.$1 > 9999 || target == (year, month)) {
      return null;
    }
    return _MonthMove(axis: axis, delta: delta, target: target);
  }

  bool _shift(int delta) {
    if (_settling || _dragStart != null) {
      _queuedShifts.addLast(delta);
      return true;
    }
    final move = _adjacent(Axis.horizontal, delta);
    if (move == null) return false;
    setState(() => _move = move);
    unawaited(_settle(commit: true));
    return true;
  }

  void _startQueuedShift() {
    if (_settling || _dragStart != null) return;
    while (_queuedShifts.isNotEmpty) {
      if (_shift(_queuedShifts.removeFirst())) return;
    }
  }

  void _onDragStart(DragStartDetails details) {
    if (_settling) return;
    _dragStart = details.globalPosition;
    _dragAxis = null;
  }

  void _onDragUpdate(DragUpdateDetails details, Size size) {
    final start = _dragStart;
    if (start == null) return;
    final drag = details.globalPosition - start;
    if (_dragAxis == null && drag.distance < kTouchSlop) return;
    final axis = _dragAxis ??= drag.dx.abs() >= drag.dy.abs()
        ? Axis.horizontal
        : Axis.vertical;
    final distance = axis == Axis.horizontal ? drag.dx : drag.dy;
    _dragExtent = axis == Axis.horizontal ? size.width : size.height;
    if (_dragExtent <= 0) return;

    final delta = distance <= 0 ? 1 : -1;
    if (_move?.delta != delta && distance != 0) {
      setState(() => _move = _adjacent(axis, delta));
    }
    // Dành đoạn cuối cho lưới và số tháng cùng chốt sau khi nhả tay.
    _progress.value = _move == null
        ? 0
        : (distance.abs() / _dragExtent).clamp(0.0, .95);
  }

  void _onDragEnd(DragEndDetails details) {
    if (_dragStart == null) return;
    final speed = _dragAxis == Axis.horizontal
        ? details.velocity.pixelsPerSecond.dx
        : details.velocity.pixelsPerSecond.dy;
    final move = _move;
    final distance = _progress.value * _dragExtent;
    final commit =
        move != null &&
        (distance >= math.min(90, _dragExtent * .25) ||
            (distance >= 24 && -speed * move.delta >= 500));
    unawaited(_settle(commit: commit));
  }

  Future<void> _settle({required bool commit}) async {
    _dragStart = null;
    final move = _move;
    if (move == null) {
      _startQueuedShift();
      return;
    }
    final start = _progress.value;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    setState(() {
      _settling = true;
      _rollFrom = commit ? start : null;
    });
    try {
      if (!reduceMotion) {
        final end = commit ? 1.0 : 0.0;
        final milliseconds = math.max(140, (300 * (end - start).abs()).round());
        await _progress
            .animateTo(
              end,
              duration: Duration(milliseconds: milliseconds),
              curve: Curves.easeOutCubic,
            )
            .orCancel;
      }
    } on TickerCanceled {
      return;
    }
    if (!mounted) return;
    if (commit) {
      final (y, m) = move.target;
      context.go(monthPath(y, m, lunar: lunar));
    } else {
      setState(() => _resetMotion(clearQueue: false));
      _startQueuedShift();
    }
  }

  Future<void> _pickSolar(BuildContext context) async {
    final r = await showSolarMonthPicker(context, year: year, month: month);
    if (r != null && context.mounted) _goMonth(r.$1, r.$2);
  }

  /// Chọn tháng âm → nhảy tới tháng dương chứa mùng 1 của tháng đó, bật
  /// chế độ duyệt theo tháng âm.
  Future<void> _pickLunar(BuildContext context, MonthData data) async {
    final first = data.days.values.first.info.lunar;
    final r = await showLunarMonthPicker(
      context,
      year: first.year,
      month: first.month,
    );
    if (r == null || !context.mounted) return;
    final solar = lunarToSolar(
      LunarDate(day: 1, month: r.month, year: r.year, isLeapMonth: r.isLeap),
    );
    if (solar != null) _goMonth(solar.year, solar.month, lunar: true);
  }

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(monthProvider((year, month)));
    final today = ref.watch(todayProvider);
    final priorityOrder = ref.watch(effectiveEventPriorityOrderProvider);
    final showGoogleBadge = ref.watch(showGoogleBadgeProvider);
    final layout = layoutOf(MediaQuery.sizeOf(context).width);
    final lunarMonths = _lunarMonths(data);
    final move = _move;
    final preview = move == null ? null : ref.watch(monthProvider(move.target));
    final calendar = MonthCalendar(
      grid: _buildGrid(
        data,
        today,
        move,
        preview,
        priorityOrder,
        showGoogleBadge,
      ),
    );
    final Widget body = switch (layout) {
      AppLayout.wide => Row(
        children: [
          Expanded(flex: 65, child: calendar),
          const VerticalDivider(width: 1),
          Expanded(
            flex: 35,
            child: Column(
              children: [
                const TodayCard(),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      Strings.upcomingTitle,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                ),
                const Expanded(child: UpcomingList(compact: true)),
              ],
            ),
          ),
        ],
      ),
      AppLayout.medium => Column(
        children: [
          Expanded(flex: 3, child: calendar),
          const Divider(height: 1),
          const Expanded(flex: 2, child: UpcomingList(compact: true)),
        ],
      ),
      AppLayout.compact => calendar,
    };
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.arrowLeft): () => _shift(-1),
        const SingleActivator(LogicalKeyboardKey.arrowRight): () => _shift(1),
        const SingleActivator(LogicalKeyboardKey.keyT): () =>
            _goMonth(today.year, today.month),
      },
      child: Focus(
        autofocus: true,
        child: Scaffold(
          appBar: PreferredSize(
            preferredSize: const Size.fromHeight(_monthHeaderHeight),
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 6, 8, 0),
                child: _MonthHeader(
                  monthTitle: _buildMonthTitle(context, move),
                  lunarMonths: lunarMonths,
                  onPickMonth: () => _pickSolar(context),
                  onPrev: () => _shift(-1),
                  onNext: () => _shift(1),
                  lunarActive: lunar,
                  onToggleLunar: () => _pickLunar(context, data),
                  onToday: () => _goMonth(today.year, today.month),
                ),
              ),
            ),
          ),
          body: Column(
            children: [
              if (ref.watch(webNoticeProvider)) const _WebNotice(),
              Expanded(child: body),
              if (layout == AppLayout.compact)
                SizedBox(height: compactNavigationScrollPadding(context)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildGrid(
    MonthData data,
    DateTime today,
    _MonthMove? move,
    MonthData? preview,
    List<EventPriorityGroup> priorityOrder,
    bool showGoogleBadge,
  ) {
    final current = RepaintBoundary(
      child: _MonthGrid(
        data: data,
        today: today,
        priorityOrder: priorityOrder,
        showGoogleBadge: showGoogleBadge,
      ),
    );
    final next = preview == null
        ? null
        : RepaintBoundary(
            child: _MonthGrid(
              data: preview,
              today: today,
              priorityOrder: priorityOrder,
              showGoogleBadge: showGoogleBadge,
            ),
          );
    return LayoutBuilder(
      builder: (_, constraints) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        dragStartBehavior: DragStartBehavior.down,
        onPanStart: _onDragStart,
        onPanUpdate: (details) => _onDragUpdate(details, constraints.biggest),
        onPanEnd: _onDragEnd,
        onPanCancel: () {
          if (_dragStart != null) unawaited(_settle(commit: false));
        },
        child: move == null || next == null
            ? current
            : ClipRect(
                child: AnimatedBuilder(
                  animation: _progress,
                  builder: (_, _) => ExcludeSemantics(
                    child: IgnorePointer(
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          FractionalTranslation(
                            translation: move.offset(-_progress.value),
                            child: current,
                          ),
                          FractionalTranslation(
                            translation: move.offset(1 - _progress.value),
                            child: next,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
      ),
    );
  }

  Widget _buildMonthTitle(BuildContext context, _MonthMove? move) {
    final style = Theme.of(context).textTheme.headlineSmall;
    final start = _rollFrom;
    if (move == null ||
        start == null ||
        MediaQuery.disableAnimationsOf(context)) {
      return Text(
        Strings.monthTitle(month, year),
        textAlign: TextAlign.center,
        style: style,
      );
    }
    return AnimatedBuilder(
      animation: _progress,
      builder: (_, _) => MonthNumberRoll(
        from: (year, month),
        to: move.target,
        direction: move.delta,
        progress: ((_progress.value - start) / (1 - start)).clamp(0.0, 1.0),
        style: style,
      ),
    );
  }
}

class _MonthMove {
  const _MonthMove({
    required this.axis,
    required this.delta,
    required this.target,
  });

  final Axis axis;
  final int delta;
  final (int, int) target;

  Offset offset(double progress) => axis == Axis.horizontal
      ? Offset(delta * progress, 0)
      : Offset(0, delta * progress);
}

/// Header màn Lịch tháng theo thiết kế mới (`.dc.html` §isMonth): nút tròn
/// ◀ ▶ (tap = đổi tháng dương), tiêu đề Baloo 2 (tap = mở picker tháng
/// dương) + dòng tháng âm nhỏ màu `acT` ngay dưới, pill "Tháng âm" (tap =
/// mở picker tháng âm — plan giữ nguyên hành vi cũ, không thêm nút bật/tắt
/// chế độ) + pill "Hôm nay". Chuyển từ 2 `IconButton` + dòng tháng âm cũ
/// trong [MonthCalendar] lên đây (`_lunarMonths(data)` tính 1 lần trong
/// `build()`, không đụng logic tính).
class _MonthHeader extends StatelessWidget {
  const _MonthHeader({
    required this.monthTitle,
    required this.lunarMonths,
    required this.onPickMonth,
    required this.onPrev,
    required this.onNext,
    required this.lunarActive,
    required this.onToggleLunar,
    required this.onToday,
  });

  final Widget monthTitle;
  final String lunarMonths;
  final VoidCallback onPickMonth;
  final VoidCallback onPrev;
  final VoidCallback onNext;
  final bool lunarActive;
  final VoidCallback onToggleLunar;
  final VoidCallback onToday;

  @override
  Widget build(BuildContext context) {
    final k = Theme.of(context).extension<KadeColors>();
    return Column(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            _RoundIconButton(
              tooltip: Strings.prevMonth,
              icon: Icons.chevron_left,
              onPressed: onPrev,
            ),
            Expanded(
              child: TextButton(
                onPressed: onPickMonth,
                style: TextButton.styleFrom(
                  foregroundColor: Theme.of(context).colorScheme.onSurface,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    monthTitle,
                    Text(
                      lunarMonths,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: kadeBodyFont,
                        fontWeight: FontWeight.w500,
                        fontSize: 11.5,
                        color: k?.acT,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            _RoundIconButton(
              tooltip: Strings.nextMonth,
              icon: Icons.chevron_right,
              onPressed: onNext,
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.only(top: 4, bottom: 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _PillButton(
                label: Strings.lunarMonthButton,
                onPressed: onToggleLunar,
                selected: lunarActive,
                selectedColor: k?.ac2,
                foregroundColor: k?.acT,
              ),
              const SizedBox(width: 8),
              _PillButton(
                label: Strings.today,
                onPressed: onToday,
                selected: true,
                selectedColor: k?.ac,
                foregroundColor: k?.on,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Nút tròn (back/prev/next) nền `sf`, bóng nhẹ. Private trong file này —
/// các phase sau (Chi tiết ngày, Giao diện, Sự kiện của tôi) định nghĩa
/// widget tương tự riêng theo cùng phong cách nếu cần (không import từ đây).
class _RoundIconButton extends StatelessWidget {
  const _RoundIconButton({
    required this.icon,
    required this.onPressed,
    this.tooltip,
  });

  final IconData icon;
  final VoidCallback onPressed;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final k = Theme.of(context).extension<KadeColors>();
    final scheme = Theme.of(context).colorScheme;
    return Tooltip(
      message: tooltip ?? '',
      child: Material(
        color: k?.sf ?? scheme.surfaceContainer,
        shape: const CircleBorder(),
        elevation: 1,
        shadowColor: k?.sh,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onPressed,
          child: SizedBox(
            width: 40,
            height: 40,
            child: Icon(icon, size: 22, color: k?.acT ?? scheme.primary),
          ),
        ),
      ),
    );
  }
}

/// Nút pill bo tròn hoàn toàn (999px) dùng cho "Tháng âm"/"Hôm nay" và các
/// nút hành động nhỏ theo thiết kế mới.
class _PillButton extends StatelessWidget {
  const _PillButton({
    required this.label,
    required this.onPressed,
    required this.selected,
    this.selectedColor,
    this.foregroundColor,
  });

  final String label;
  final VoidCallback onPressed;
  final bool selected;
  final Color? selectedColor;
  final Color? foregroundColor;

  @override
  Widget build(BuildContext context) {
    final k = Theme.of(context).extension<KadeColors>();
    final scheme = Theme.of(context).colorScheme;
    final bg = selected ? (selectedColor ?? k?.ac) : (k?.sf ?? scheme.surface);
    final fg = selected
        ? (foregroundColor ?? k?.on)
        : (k?.acT ?? scheme.primary);
    return Material(
      color: bg,
      shape: const StadiumBorder(),
      elevation: selected ? 0 : 1,
      shadowColor: k?.sh,
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onPressed,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          child: Text(
            label,
            style: TextStyle(
              fontFamily: kadeBodyFont,
              fontWeight: FontWeight.w600,
              fontSize: 12.5,
              color: fg,
            ),
          ),
        ),
      ),
    );
  }
}

/// Cảnh báo một lần trên web (plan §4.4): dữ liệu nằm trong trình duyệt.
class _WebNotice extends ConsumerWidget {
  const _WebNotice();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifier = ref.read(webNoticeProvider.notifier);
    return MaterialBanner(
      key: const ValueKey('web-notice'),
      leading: const Icon(Icons.info_outline),
      content: const Text(Strings.webStorageNotice),
      actions: [
        TextButton(
          key: const ValueKey('web-notice-sync'),
          onPressed: () {
            notifier.dismiss();
            context.go('/settings');
          },
          child: const Text(Strings.enableSync),
        ),
        TextButton(
          key: const ValueKey('web-notice-ok'),
          onPressed: notifier.dismiss,
          child: const Text(Strings.gotIt),
        ),
      ],
    );
  }
}

/// Phần lịch: header thứ, lưới ô ngày, chú giải; vuốt trái/phải đổi tháng
/// (◀ ▶ và dòng tháng âm chuyển lên `_MonthHeader` trong AppBar — Phase 1).
/// Public để test tìm chú giải trong đúng phần này (panel Sắp tới nằm ngoài).
class MonthCalendar extends StatelessWidget {
  const MonthCalendar({super.key, required this.grid});

  final Widget grid;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 960),
        child: Column(
          children: [
            const SizedBox(height: 8),
            const _WeekdayHeader(),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: grid,
              ),
            ),
            const _Legend(),
          ],
        ),
      ),
    );
  }
}

/// "Tháng Chạp Bính Ngọ · Tháng Giêng Đinh Mùi": các tháng âm tháng dương này chạm tới.
String _lunarMonths(MonthData data) {
  final seen = <String>[];
  for (final c in data.days.values) {
    final l = c.info.lunar;
    final t = Strings.lunarMonthTitle(
      l.month,
      l.isLeapMonth,
      c.info.canChiYear,
    );
    if (seen.isEmpty || seen.last != t) seen.add(t);
  }
  return seen.join(' · ');
}

class _WeekdayHeader extends StatelessWidget {
  const _WeekdayHeader();

  @override
  Widget build(BuildContext context) {
    final k = Theme.of(context).extension<KadeColors>();
    final scheme = Theme.of(context).colorScheme;
    return Row(
      children: [
        for (var i = 0; i < 7; i++)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Text(
                Strings.weekdaysShort[i],
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: kadeBodyFont,
                  fontWeight: FontWeight.w600,
                  fontSize: 11,
                  letterSpacing: 0.6,
                  color: i == 6
                      ? (k?.sun ?? scheme.error)
                      : (k?.mu ?? scheme.onSurfaceVariant),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _MonthGrid extends StatelessWidget {
  const _MonthGrid({
    required this.data,
    required this.today,
    required this.priorityOrder,
    required this.showGoogleBadge,
  });

  final MonthData data;
  final DateTime today;
  final List<EventPriorityGroup> priorityOrder;
  final bool showGoogleBadge;

  @override
  Widget build(BuildContext context) {
    final first = DateTime.utc(data.year, data.month, 1);
    final offset = first.weekday - DateTime.monday;
    final count = data.days.length;
    final rows = ((offset + count) / 7).ceil();
    final maxTags = maxEventTagsForRows(rows);
    return Column(
      children: [
        for (var r = 0; r < rows; r++)
          Expanded(
            child: Row(
              children: [
                for (var c = 0; c < 7; c++)
                  Expanded(
                    child: _tile(context, r * 7 + c - offset + 1, maxTags),
                  ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _tile(BuildContext context, int day, int maxTags) {
    if (day < 1 || day > data.days.length) return const SizedBox.shrink();
    final cell = data.days[DateTime.utc(data.year, data.month, day)]!;
    return DayTile(
      key: ValueKey('day-${isoDate(cell.date)}'),
      cell: cell,
      isToday: cell.date == today,
      maxTags: maxTags,
      priorityOrder: priorityOrder,
      showGoogleBadge: showGoogleBadge,
      onTap: () => openDay(context, cell.date),
    );
  }
}

/// Số nhãn sự kiện tối đa trong mỗi ô lịch theo số hàng của tháng:
/// 4 hàng → tối đa 3 nhãn (+N nếu dư), 5 hàng → 2 (+N), 6 hàng → 1 (+N).
int maxEventTagsForRows(int rows) => switch (rows) {
  <= 4 => 3,
  5 => 2,
  _ => 1,
};

/// Một ô ngày: số dương, số âm (mùng 1 dạng "1/M"), nền nghỉ, viền hôm nay,
/// nhãn ÂL/DL màu theo kind (D021). Public để test đọc [cell].
///
/// Thiết kế mới (`.dc.html` §isMonth `c.style`, Phase 1): mỗi ô là 1 thẻ bo
/// góc riêng biệt (nền `sf`/`off`/`ac` tùy trạng thái, bóng nhẹ) thay vì ô
/// liền nhau trong suốt như bản cũ — [Container] đầu tiên bên trong
/// [InkWell] vẫn là nơi tô nền/bo góc (test `month_view_test.dart` đọc
/// đúng widget này). Cơ chế `LayoutBuilder` quyết định hiện/ẩn tên sự kiện
/// theo `constraints.maxWidth`, và `EventTag`/`UserEventTag` trong ô, giữ
/// nguyên 100% theo yêu cầu plan §3 — chỉ đổi style bọc ngoài.
class DayTile extends StatelessWidget {
  const DayTile({
    super.key,
    required this.cell,
    required this.isToday,
    required this.onTap,
    this.maxTags = 3,
    this.priorityOrder = EventPriorityOrderNotifier.defaultOrder,
    this.showGoogleBadge = true,
  });

  final DayCell cell;
  final bool isToday;
  final VoidCallback onTap;
  final int maxTags;
  final List<EventPriorityGroup> priorityOrder;
  final bool showGoogleBadge;

  @override
  Widget build(BuildContext context) {
    final k = Theme.of(context).extension<KadeColors>();
    final scheme = Theme.of(context).colorScheme;
    final lunar = cell.info.lunar;
    final isSunday = cell.date.weekday == DateTime.sunday;
    final Color tileBg = isToday
        ? (k?.ac ?? scheme.primary)
        : cell.isOffDay
        ? (k?.off ?? scheme.errorContainer)
        : (k?.sf ?? scheme.surface);
    final Color dayColor = isToday
        ? (k?.on ?? scheme.onPrimary)
        : cell.isOffDay
        ? (k?.offT ?? scheme.error)
        : isSunday
        ? (k?.sun ?? scheme.error)
        : (k?.tx ?? scheme.onSurface);
    final Color lunarColor = isToday
        ? (k?.on ?? scheme.onPrimary)
        : lunar.day == 1
        ? (k?.acT ?? scheme.primary)
        : (k?.mu ?? scheme.onSurfaceVariant);
    final events = cell.appEvents;
    final userEvents = cell.userEvents;
    final googleEvents = cell.googleEvents;
    // Tên & nhãn hiện trong ô xếp theo thứ tự ưu tiên 3 nhóm lớn (T3).
    String? firstTitle;
    Color? firstColor;
    final tags = <Widget>[];
    for (final group in priorityOrder) {
      switch (group) {
        case EventPriorityGroup.app:
          for (final e in events) {
            firstTitle ??= e.title;
            firstColor ??= kindColor(e.kind);
            tags.add(EventTag(event: e));
          }
        case EventPriorityGroup.personal:
          for (final e in userEvents) {
            firstTitle ??= e.title;
            firstColor ??= userEventColor(e);
            tags.add(UserEventTag(event: e));
          }
        case EventPriorityGroup.google:
          for (final e in googleEvents) {
            final c = googleEventColor(e);
            firstTitle ??= e.title;
            firstColor ??= c;
            tags.add(
              GoogleEventBadges(
                color: c,
                showGgBadge: showGoogleBadge,
                compactTile: true,
              ),
            );
          }
      }
    }
    final visibleTags = tags.take(maxTags).toList();
    final remainingTags = tags.length - visibleTags.length;
    final Color moreBg = isToday
        ? (k?.on ?? scheme.onPrimary).withValues(alpha: 0.22)
        : (k?.ac2 ?? scheme.secondaryContainer);
    final Color moreFg = isToday
        ? (k?.on ?? scheme.onPrimary)
        : (k?.acT ?? scheme.onSecondaryContainer);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(kadeDayTileRadius),
        onTap: onTap,
        child: Container(
          margin: const EdgeInsets.all(2),
          padding: const EdgeInsets.fromLTRB(6, 6, 6, 5),
          decoration: BoxDecoration(
            color: tileBg,
            borderRadius: BorderRadius.circular(kadeDayTileRadius),
            boxShadow: [
              BoxShadow(
                color: k?.sh ?? Colors.black12,
                blurRadius: isToday ? 12 : 2,
                offset: Offset(0, isToday ? 4 : 1),
              ),
            ],
          ),
          child: LayoutBuilder(
            builder: (context, constraints) => ClipRect(
              child: OverflowBox(
                alignment: Alignment.topLeft,
                maxHeight: double.infinity,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${cell.date.day}',
                      style: TextStyle(
                        fontFamily: kadeDisplayFont,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        height: 1.2,
                        color: dayColor,
                      ),
                    ),
                    Text(
                      lunarCellText(lunar),
                      maxLines: 1,
                      softWrap: false,
                      overflow: TextOverflow.clip,
                      style: TextStyle(
                        fontFamily: kadeBodyFont,
                        fontSize: 10.5,
                        fontWeight: lunar.day == 1
                            ? FontWeight.w700
                            : FontWeight.w500,
                        color: lunarColor,
                      ),
                    ),
                    if (tags.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (constraints.maxWidth >= 96 &&
                                firstTitle != null)
                              Text(
                                firstTitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontFamily: kadeBodyFont,
                                  fontSize: 10,
                                  color: isToday ? dayColor : firstColor,
                                ),
                              ),
                            Wrap(
                              spacing: 2,
                              runSpacing: 2,
                              children: [
                                ...visibleTags,
                                if (remainingTags > 0)
                                  MoreEventsTag(
                                    count: remainingTags,
                                    background: moreBg,
                                    foreground: moreFg,
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend();

  @override
  Widget build(BuildContext context) {
    final k = Theme.of(context).extension<KadeColors>();
    final scheme = Theme.of(context).colorScheme;
    final dotStyle = TextStyle(
      fontFamily: kadeBodyFont,
      fontWeight: FontWeight.w500,
      fontSize: 10.5,
      color: k?.mu ?? scheme.onSurfaceVariant,
    );
    Widget pill(String label, {Color? dotColor, Color? bg, Color? fg}) =>
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
          decoration: BoxDecoration(
            color: bg ?? k?.sf ?? scheme.surface,
            borderRadius: BorderRadius.circular(kadePillRadius),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (dotColor != null) ...[
                Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: dotColor,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 5),
              ],
              Text(
                label,
                style: fg != null ? dotStyle.copyWith(color: fg) : dotStyle,
              ),
            ],
          ),
        );
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 6),
      child: Wrap(
        spacing: 6,
        runSpacing: 6,
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          pill(Strings.kindHoliday, dotColor: kindColor(EventKind.vnHoliday)),
          pill(Strings.kindMemorial, dotColor: kindColor(EventKind.vnMemorial)),
          pill(
            Strings.kindInternational,
            dotColor: kindColor(EventKind.international),
          ),
          pill(
            Strings.offDay,
            bg: k?.off ?? scheme.errorContainer,
            fg: k?.offT ?? scheme.error,
          ),
          Text(Strings.tagLegend, style: dotStyle),
        ],
      ),
    );
  }
}
