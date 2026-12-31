// Màn Cài đặt "Tiện ích" (Android-only, route `/settings/widget`, T3 / S-T1..S-T4).
// Gồm 3 block card riêng biệt:
//   1. Xem trước trực quan (dropdown 4×2 / 2×2, mặc định 4×2, dữ liệu thật + bù mẫu thiếu).
//   2. Số lượng sự kiện trên widget 4×2 (3 / 4 / 5, chuyển từ ThemeScreen).
//   3. Kéo thả thứ tự ưu tiên 3 nhóm lớn (Auto-save ngay + rung nhẹ + "Đã cập nhật" + tự chuyển 4×2).
import 'dart:async';

import 'package:calendar_data/calendar_data.dart' show CalendarType;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/event_style.dart';
import '../../core/formats.dart';
import '../../core/strings.dart';
import '../../core/theme/kade_theme.dart';
import '../../core/theme/kade_theme_extension.dart';
import '../../core/widgets/tab_pill_glide.dart';
import '../../data/google_calendar_provider.dart';
import '../../data/models/event_layer.dart';
import '../../data/month_provider.dart';
import '../../data/settings_provider.dart';
import '../../data/upcoming_provider.dart';

/// Kích thước xem trước trong Block 1 (mặc định `wide4x2`).
enum WidgetPreviewSize { wide4x2, small2x2 }

/// Một dòng trong xem trước widget 4×2.
@immutable
class WidgetPreviewEntry {
  const WidgetPreviewEntry({
    required this.group,
    required this.title,
    required this.dateLabel,
    required this.type,
    required this.color,
    this.isGoogle = false,
    this.isSample = false,
  });

  final EventPriorityGroup group;
  final String title;
  final String dateLabel;
  final CalendarType type;
  final Color color;
  final bool isGoogle;
  final bool isSample;
}

/// Kết quả tổng hợp dữ liệu cho Block 1 (S-T3).
@immutable
class WidgetPreviewResult {
  const WidgetPreviewResult({
    required this.entries,
    required this.hasSampleData,
  });

  final List<WidgetPreviewEntry> entries;
  final bool hasSampleData;
}

/// Tổng hợp dữ liệu xem trước cho Block 1 theo quy tắc S-T3:
/// - Nếu chưa bật Google Calendar (`googleEnabled == false`) → chỉ xét 2 nhóm
///   `app` và `personal`, tuyệt đối không chèn nhóm `google`.
/// - Lấy dữ liệu thật của user cho từng nhóm đang hoạt động; thiếu nhóm nào mới
///   bổ sung đúng 1 mục mẫu đại diện cho nhóm thiếu đó.
/// - Sắp xếp theo đúng [priorityOrder] đang chọn để thấy thay đổi live khi kéo thả.
WidgetPreviewResult buildWidgetPreviewEntries({
  required List<UpcomingDay> upcomingDays,
  required List<EventPriorityGroup> priorityOrder,
  required bool googleEnabled,
  required int limit,
  required DateTime today,
}) {
  final activeGroups = [
    for (final g in priorityOrder)
      if (g != EventPriorityGroup.google || googleEnabled) g,
  ];
  final realByGroup = <EventPriorityGroup, List<WidgetPreviewEntry>>{
    for (final g in activeGroups) g: <WidgetPreviewEntry>[],
  };

  for (final day in upcomingDays) {
    final dLabel =
        '${weekdayName(day.date.weekday)} ${day.date.day}/${day.date.month}';
    for (final item in day.items) {
      final group = item.priorityGroup;
      if (!realByGroup.containsKey(group)) continue;
      final color = item.appEvent != null
          ? kindColor(item.appEvent!.kind)
          : item.userEvent != null
          ? userEventColor(item.userEvent!)
          : googleEventColor(item.googleEvent!);
      realByGroup[group]!.add(
        WidgetPreviewEntry(
          group: group,
          title: item.displayTitle,
          dateLabel: dLabel,
          type: item.type,
          color: color,
          isGoogle: item.googleEvent != null,
          isSample: false,
        ),
      );
    }
  }

  var hasSample = false;
  final sampleDate = today.add(const Duration(days: 2));
  final sampleDateLabel =
      '${weekdayName(sampleDate.weekday)} ${sampleDate.day}/${sampleDate.month}';
  final primaryPerGroup = <EventPriorityGroup, WidgetPreviewEntry>{};
  final extrasByGroup = <EventPriorityGroup, List<WidgetPreviewEntry>>{};

  for (final g in activeGroups) {
    final list = realByGroup[g]!;
    if (list.isNotEmpty) {
      primaryPerGroup[g] = list.first;
      extrasByGroup[g] = list.skip(1).toList();
    } else {
      hasSample = true;
      primaryPerGroup[g] = _sampleForGroup(g, sampleDateLabel);
      extrasByGroup[g] = const [];
    }
  }

  // Đặt đại diện đầu tiên của mỗi nhóm theo đúng thứ tự ưu tiên để kéo thả
  // thay đổi ngay thứ tự các dòng đầu, sau đó lấp đầy tới `limit` bằng dữ liệu thật.
  final out = <WidgetPreviewEntry>[
    for (final g in activeGroups) primaryPerGroup[g]!,
  ];
  for (final g in activeGroups) {
    for (final extra in extrasByGroup[g]!) {
      if (out.length >= limit) break;
      out.add(extra);
    }
    if (out.length >= limit) break;
  }

  return WidgetPreviewResult(
    entries: out.take(limit).toList(),
    hasSampleData: hasSample,
  );
}

WidgetPreviewEntry _sampleForGroup(
  EventPriorityGroup group,
  String dateLabel,
) => switch (group) {
  EventPriorityGroup.app => WidgetPreviewEntry(
    group: group,
    title: Strings.widgetSampleAppTitle,
    dateLabel: dateLabel,
    type: CalendarType.solar,
    color: layerColor(EventLayer.vnHoliday),
    isSample: true,
  ),
  EventPriorityGroup.personal => WidgetPreviewEntry(
    group: group,
    title: Strings.widgetSamplePersonalTitle,
    dateLabel: dateLabel,
    type: CalendarType.lunar,
    color: layerColor(EventLayer.personal),
    isSample: true,
  ),
  EventPriorityGroup.google => WidgetPreviewEntry(
    group: group,
    title: '09:00 · ${Strings.widgetSampleGoogleTitle}',
    dateLabel: dateLabel,
    type: CalendarType.solar,
    color: googleCalendarFallbackColor,
    isGoogle: true,
    isSample: true,
  ),
};

/// Màn Cài đặt "Tiện ích" trên Android.
class WidgetSettingsScreen extends ConsumerStatefulWidget {
  const WidgetSettingsScreen({super.key});

  @override
  ConsumerState<WidgetSettingsScreen> createState() =>
      _WidgetSettingsScreenState();
}

class _WidgetSettingsScreenState extends ConsumerState<WidgetSettingsScreen> {
  WidgetPreviewSize _previewSize = WidgetPreviewSize.wide4x2;
  bool _showUpdatedBadge = false;
  Timer? _badgeTimer;

  @override
  void dispose() {
    _badgeTimer?.cancel();
    super.dispose();
  }

  void _triggerAutoSaveFeedback({bool switchTo4x2 = false}) {
    unawaited(HapticFeedback.selectionClick());
    _badgeTimer?.cancel();
    setState(() {
      if (switchTo4x2) _previewSize = WidgetPreviewSize.wide4x2;
      _showUpdatedBadge = true;
    });
    _badgeTimer = Timer(const Duration(milliseconds: 1500), () {
      if (mounted) setState(() => _showUpdatedBadge = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final gcalFeatureOn = ref.watch(enableGoogleCalendarProvider);
    final gcalEnabled =
        gcalFeatureOn && ref.watch(googleCalendarProvider).enabled;
    final priorityOrder = ref.watch(eventPriorityOrderProvider);
    final upcomingCount = ref.watch(widgetUpcomingCountProvider);
    final showGoogleBadge = ref.watch(showGoogleBadgeProvider);
    final today = ref.watch(todayProvider);
    final todayCell = ref.watch(dayCellProvider(today));
    final upcomingDays = ref.watch(upcomingProvider);

    final preview = buildWidgetPreviewEntries(
      upcomingDays: upcomingDays,
      priorityOrder: priorityOrder,
      googleEnabled: gcalEnabled,
      limit: upcomingCount,
      today: today,
    );

    final visibleGroups = [
      for (final g in priorityOrder)
        if (g != EventPriorityGroup.google || gcalEnabled) g,
    ];

    return Scaffold(
      appBar: AppBar(
        leading: BackButton(
          onPressed: () =>
              context.canPop() ? context.pop() : context.go('/settings'),
        ),
        title: const Text(Strings.widgetSettingsTitle),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _WidgetVisualizeBlock(
                size: _previewSize,
                onSizeChanged: (next) => setState(() => _previewSize = next),
                showUpdatedBadge: _showUpdatedBadge,
                todayCell: todayCell,
                preview: preview,
                showGoogleBadge: showGoogleBadge,
              ),
              const SizedBox(height: 12),
              _WidgetCountBlock(
                count: upcomingCount,
                onChanged: (next) {
                  ref.read(widgetUpcomingCountProvider.notifier).set(next);
                  _triggerAutoSaveFeedback();
                },
              ),
              const SizedBox(height: 12),
              _EventOrderBlock(
                visibleGroups: visibleGroups,
                onReorder: (oldIndex, newIndex) {
                  ref
                      .read(eventPriorityOrderProvider.notifier)
                      .reorderVisible(visibleGroups, oldIndex, newIndex);
                  _triggerAutoSaveFeedback(switchTo4x2: true);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WidgetVisualizeBlock extends StatelessWidget {
  const _WidgetVisualizeBlock({
    required this.size,
    required this.onSizeChanged,
    required this.showUpdatedBadge,
    required this.todayCell,
    required this.preview,
    required this.showGoogleBadge,
  });

  final WidgetPreviewSize size;
  final ValueChanged<WidgetPreviewSize> onSizeChanged;
  final bool showUpdatedBadge;
  final DayCell todayCell;
  final WidgetPreviewResult preview;
  final bool showGoogleBadge;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<KadeColors>()!;
    final text = Theme.of(context).textTheme;
    return Card(
      key: const ValueKey('widget-block-visualize'),
      color: colors.sf,
      elevation: 1,
      shadowColor: colors.sh,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        Strings.widgetPreviewTitle,
                        style: text.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: colors.tx,
                        ),
                      ),
                      const SizedBox(height: 2),
                      AnimatedOpacity(
                        key: const ValueKey('widget-updated-badge'),
                        opacity: showUpdatedBadge ? 1 : 0,
                        duration: const Duration(milliseconds: 220),
                        child: Text(
                          Strings.widgetUpdatedBadge,
                          style: text.labelSmall?.copyWith(
                            color: colors.acT,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                DropdownButtonHideUnderline(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    decoration: BoxDecoration(
                      color: colors.sf2,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: colors.line),
                    ),
                    child: DropdownButton<WidgetPreviewSize>(
                      key: const ValueKey('widget-preview-size-dropdown'),
                      value: size,
                      isDense: true,
                      borderRadius: BorderRadius.circular(14),
                      onChanged: (v) {
                        if (v != null) onSizeChanged(v);
                      },
                      items: const [
                        DropdownMenuItem(
                          value: WidgetPreviewSize.wide4x2,
                          child: Text(Strings.widgetSize4x2),
                        ),
                        DropdownMenuItem(
                          value: WidgetPreviewSize.small2x2,
                          child: Text(Strings.widgetSize2x2),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Center(
              child: size == WidgetPreviewSize.wide4x2
                  ? _WideWidgetPreview(
                      key: const ValueKey('widget-preview-4x2'),
                      todayCell: todayCell,
                      entries: preview.entries,
                      showGoogleBadge: showGoogleBadge,
                    )
                  : _SmallWidgetPreview(
                      key: const ValueKey('widget-preview-2x2'),
                      todayCell: todayCell,
                    ),
            ),
            if (size == WidgetPreviewSize.wide4x2 && preview.hasSampleData) ...[
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerRight,
                child: Container(
                  key: const ValueKey('widget-sample-badge'),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: colors.ac1,
                    borderRadius: BorderRadius.circular(kadePillRadius),
                  ),
                  child: Text(
                    Strings.widgetSampleBadge,
                    style: text.labelSmall?.copyWith(
                      color: colors.acT,
                      fontWeight: FontWeight.w600,
                      fontSize: 10.5,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SmallWidgetPreview extends StatelessWidget {
  const _SmallWidgetPreview({super.key, required this.todayCell});

  final DayCell todayCell;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<KadeColors>()!;
    return SizedBox(
      width: 156,
      height: 148,
      child: _WidgetLeftFace(todayCell: todayCell, colors: colors),
    );
  }
}

class _WideWidgetPreview extends StatelessWidget {
  const _WideWidgetPreview({
    super.key,
    required this.todayCell,
    required this.entries,
    required this.showGoogleBadge,
  });

  final DayCell todayCell;
  final List<WidgetPreviewEntry> entries;
  final bool showGoogleBadge;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<KadeColors>()!;
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 340),
      child: Container(
        height: 156,
        decoration: BoxDecoration(
          color: colors.ac,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: colors.sh,
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Row(
          children: [
            Expanded(
              flex: 44,
              child: _WidgetLeftFace(
                todayCell: todayCell,
                colors: colors,
                embedded: true,
              ),
            ),
            Expanded(
              flex: 56,
              child: Container(
                color: colors.sf,
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (entries.isEmpty)
                      Text(
                        Strings.noEvents,
                        style: TextStyle(
                          fontFamily: kadeBodyFont,
                          fontSize: 11,
                          color: colors.mu,
                        ),
                      )
                    else
                      for (var i = 0; i < entries.length; i++)
                        Padding(
                          padding: EdgeInsets.only(top: i == 0 ? 0 : 4),
                          child: _PreviewEventRow(
                            entry: entries[i],
                            showGoogleBadge: showGoogleBadge,
                            colors: colors,
                          ),
                        ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PreviewEventRow extends StatelessWidget {
  const _PreviewEventRow({
    required this.entry,
    required this.showGoogleBadge,
    required this.colors,
  });

  final WidgetPreviewEntry entry;
  final bool showGoogleBadge;
  final KadeColors colors;

  @override
  Widget build(BuildContext context) {
    final lunar = entry.type == CalendarType.lunar;
    final tagColor = lunar ? colors.acT : colors.bT;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            if (entry.isGoogle && showGoogleBadge) ...[
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                decoration: BoxDecoration(
                  color: entry.color,
                  borderRadius: BorderRadius.circular(3),
                ),
                child: Text(
                  Strings.googleCalendarTag,
                  style: TextStyle(
                    fontFamily: kadeBodyFont,
                    fontSize: 7.5,
                    fontWeight: FontWeight.w700,
                    color: contrastOn(entry.color),
                    height: 1.1,
                  ),
                ),
              ),
              const SizedBox(width: 2),
            ],
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
              decoration: BoxDecoration(
                color: tagColor.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(3),
              ),
              child: Text(
                typeTag(entry.type),
                style: TextStyle(
                  fontFamily: kadeBodyFont,
                  fontSize: 7.5,
                  fontWeight: FontWeight.w700,
                  color: tagColor,
                  height: 1.1,
                ),
              ),
            ),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                entry.dateLabel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: kadeDisplayFont,
                  fontSize: 9.5,
                  fontWeight: FontWeight.w700,
                  color: colors.acT,
                  height: 1.1,
                ),
              ),
            ),
            const SizedBox(width: 4),
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: entry.color,
                shape: BoxShape.circle,
              ),
            ),
          ],
        ),
        Text(
          entry.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontFamily: kadeBodyFont,
            fontSize: 10,
            color: colors.tx,
            height: 1.15,
          ),
        ),
      ],
    );
  }
}

class _WidgetLeftFace extends StatelessWidget {
  const _WidgetLeftFace({
    required this.todayCell,
    required this.colors,
    this.embedded = false,
  });

  final DayCell todayCell;
  final KadeColors colors;
  final bool embedded;

  @override
  Widget build(BuildContext context) {
    final lunar = todayCell.info.lunar;
    final inner = Stack(
      children: [
        Positioned(
          left: 10,
          top: 8,
          right: 8,
          child: Text(
            weekdayName(todayCell.date.weekday),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: kadeBodyFont,
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              color: colors.on,
            ),
          ),
        ),
        Positioned(
          left: -12,
          bottom: -12,
          child: Container(
            width: 82,
            height: 82,
            decoration: BoxDecoration(color: colors.sf, shape: BoxShape.circle),
            alignment: Alignment.center,
            padding: const EdgeInsets.only(left: 6, bottom: 6),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '${todayCell.date.day}',
                  style: TextStyle(
                    fontFamily: kadeDisplayFont,
                    fontSize: 30,
                    fontWeight: FontWeight.w800,
                    height: 1,
                    color: todayCell.isOffDay ? colors.offT : colors.tx,
                  ),
                ),
                Text(
                  'Tháng ${todayCell.date.month}',
                  style: TextStyle(
                    fontFamily: kadeBodyFont,
                    fontSize: 8.5,
                    color: colors.mu,
                  ),
                ),
              ],
            ),
          ),
        ),
        Positioned(
          right: 8,
          bottom: 10,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                Strings.lunarLabel.toUpperCase(),
                style: TextStyle(
                  fontFamily: kadeBodyFont,
                  fontSize: 7.5,
                  fontWeight: FontWeight.w700,
                  color: colors.on,
                ),
              ),
              Text(
                '${lunar.day}',
                style: TextStyle(
                  fontFamily: kadeDisplayFont,
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  height: 1,
                  color: colors.on,
                ),
              ),
              Text(
                'Tháng ${lunar.month}${lunar.isLeapMonth ? ' N' : ''}',
                style: TextStyle(
                  fontFamily: kadeBodyFont,
                  fontSize: 8,
                  color: colors.on,
                ),
              ),
            ],
          ),
        ),
      ],
    );
    if (embedded) return inner;
    return Container(
      decoration: BoxDecoration(
        color: colors.ac,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: colors.sh,
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: inner,
    );
  }
}

class _WidgetCountBlock extends StatelessWidget {
  const _WidgetCountBlock({required this.count, required this.onChanged});

  final int count;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<KadeColors>()!;
    final text = Theme.of(context).textTheme;
    return Card(
      key: const ValueKey('widget-block-count'),
      color: colors.sf,
      elevation: 1,
      shadowColor: colors.sh,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              Strings.widgetCountTitle,
              style: text.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: colors.tx,
              ),
            ),
            const SizedBox(height: 10),
            TabPillGlide(
              key: const ValueKey('widget-upcoming-count-control'),
              tabs: [
                for (final n in WidgetUpcomingCountNotifier.options)
                  TabPillGlideOption(label: Strings.widgetUpcomingOption(n)),
              ],
              index: WidgetUpcomingCountNotifier.options.indexOf(count),
              onChanged: (i) =>
                  onChanged(WidgetUpcomingCountNotifier.options[i]),
            ),
          ],
        ),
      ),
    );
  }
}

class _EventOrderBlock extends StatelessWidget {
  const _EventOrderBlock({
    required this.visibleGroups,
    required this.onReorder,
  });

  final List<EventPriorityGroup> visibleGroups;
  final ReorderCallback onReorder;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<KadeColors>()!;
    final text = Theme.of(context).textTheme;
    return Card(
      key: const ValueKey('widget-block-order'),
      color: colors.sf,
      elevation: 1,
      shadowColor: colors.sh,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              Strings.widgetPriorityTitle,
              style: text.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: colors.tx,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              Strings.widgetPriorityHint,
              style: text.bodySmall?.copyWith(color: colors.mu),
            ),
            const SizedBox(height: 10),
            ReorderableListView(
              key: const ValueKey('widget-priority-reorder-list'),
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              buildDefaultDragHandles: false,
              onReorderItem: onReorder,
              children: [
                for (var i = 0; i < visibleGroups.length; i++)
                  _PriorityGroupTile(
                    key: ValueKey('priority-group-${visibleGroups[i].name}'),
                    index: i,
                    group: visibleGroups[i],
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _PriorityGroupTile extends StatelessWidget {
  const _PriorityGroupTile({
    super.key,
    required this.index,
    required this.group,
  });

  final int index;
  final EventPriorityGroup group;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<KadeColors>()!;
    final text = Theme.of(context).textTheme;
    final (title, subtitle, icon, dotColor) = switch (group) {
      EventPriorityGroup.app => (
        Strings.priorityGroupApp,
        Strings.priorityGroupAppHint,
        Icons.celebration_outlined,
        layerColor(EventLayer.vnHoliday),
      ),
      EventPriorityGroup.personal => (
        Strings.priorityGroupPersonal,
        Strings.priorityGroupPersonalHint,
        Icons.event_note_outlined,
        layerColor(EventLayer.personal),
      ),
      EventPriorityGroup.google => (
        Strings.priorityGroupGoogle,
        Strings.priorityGroupGoogleHint,
        Icons.calendar_today_outlined,
        googleCalendarFallbackColor,
      ),
    };
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: colors.sf2,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colors.line),
      ),
      child: ListTile(
        dense: true,
        leading: CircleAvatar(
          radius: 16,
          backgroundColor: dotColor.withValues(alpha: 0.16),
          child: Icon(icon, size: 18, color: dotColor),
        ),
        title: Text(
          title,
          style: text.bodyMedium?.copyWith(
            fontWeight: FontWeight.w700,
            color: colors.tx,
          ),
        ),
        subtitle: Text(
          subtitle,
          style: text.bodySmall?.copyWith(color: colors.mu, fontSize: 11.5),
        ),
        trailing: ReorderableDragStartListener(
          index: index,
          child: Padding(
            padding: const EdgeInsets.all(6),
            child: Icon(Icons.drag_handle, color: colors.mu),
          ),
        ),
      ),
    );
  }
}
