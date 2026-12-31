// Dữ liệu widget Android (plan §5.2 + S3): Dart tính sẵn 35 ngày từ hôm nay
// (mỗi ngày = `TodayCardData`) kèm danh sách sự kiện sắp tới 95 ngày theo lớp
// đang bật, thứ tự ưu tiên 3 nhóm lớn và cờ `showGoogleBadge`, native chỉ đọc
// JSON `days_json` và chọn ngày == hôm nay theo giờ máy → app không mở cả tháng
// widget vẫn đúng. Pure + provider.
import 'dart:convert';

import 'package:calendar_data/calendar_data.dart'
    show CalendarType, YearOverrides;
import 'package:flutter/foundation.dart' show immutable;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/event_style.dart';
import '../core/formats.dart';
import 'google_calendar_provider.dart';
import 'models/event_layer.dart';
import 'models/google_calendar_models.dart';
import 'models/user_event.dart';
import 'month_provider.dart';
import 'settings_provider.dart';
import 'today_card.dart';
import 'upcoming_provider.dart';
import 'user_events_provider.dart';

/// Số ngày ghi cho widget.
const widgetDays = 35;

/// Cửa sổ sự kiện sắp tới cho widget 4×2 (đủ 60 ngày kế tiếp ngay cả ở cuối
/// chu kỳ 35 ngày và các tháng thưa lễ).
const widgetUpcomingHorizonDays = widgetDays + upcomingWindowDays;

/// Số sự kiện tối đa mỗi ngày trong payload widget (khớp giới hạn cao nhất
/// của widget 4×2).
const widgetMaxEventsPerDay = 5;

/// Key SharedPreferences native đọc (home_widget `saveWidgetData`).
const widgetDaysKey = 'days_json';

/// Một sự kiện sắp tới trong payload widget 4×2 (đã gộp sự kiện nhiều ngày về
/// ngày bắt đầu như tab "Sắp tới").
@immutable
class WidgetUpcomingEvent {
  const WidgetUpcomingEvent({
    required this.date,
    required this.weekday,
    required this.solarDay,
    required this.solarMonth,
    required this.title,
    required this.type,
    required this.layer,
    required this.color,
  });

  final DateTime date;
  final String weekday;
  final int solarDay;
  final int solarMonth;
  final String title;
  final CalendarType type;
  final EventLayer layer;
  final int color;

  Map<String, Object?> toJson() => {
    'date': isoDate(date),
    'weekday': weekday,
    'solarDay': solarDay,
    'solarMonth': solarMonth,
    'title': title,
    'type': type.name,
    'layer': layer.name,
    'color': color,
  };
}

/// Gói dữ liệu cho widget: [days] liên tiếp từ ngày đầu + [upcoming] cho 4×2.
@immutable
class WidgetData {
  const WidgetData({
    required this.generatedAt,
    required this.days,
    this.upcoming = const [],
    this.showGoogleBadge = true,
  });

  final DateTime generatedAt;
  final List<TodayCardData> days;
  final List<WidgetUpcomingEvent> upcoming;
  final bool showGoogleBadge;

  Map<String, Object?> toJson() => {
    'schema': 1,
    'generatedAt': generatedAt.toUtc().toIso8601String(),
    'showGoogleBadge': showGoogleBadge,
    'days': [for (final d in days) d.toJson()],
    'upcoming': [for (final u in upcoming) u.toJson()],
  };

  String encode() => jsonEncode(toJson());
}

List<WidgetUpcomingEvent> _buildUpcomingEvents(
  List<DayCell> cells,
  Set<EventLayer> layers,
  List<EventPriorityGroup> priorityOrder,
) {
  final result = <WidgetUpcomingEvent>[];
  for (var i = 1; i < cells.length; i++) {
    final cell = cells[i];
    final items = visibleDayItems(
      cell,
      layers,
      previous: cells[i - 1],
      priorityOrder: priorityOrder,
    );
    for (final item in items) {
      final color = item.appEvent != null
          ? kindColor(item.appEvent!.kind).toARGB32()
          : item.userEvent != null
          ? userEventColor(item.userEvent!).toARGB32()
          : googleEventColor(item.googleEvent!).toARGB32();
      result.add(
        WidgetUpcomingEvent(
          date: cell.date,
          weekday: weekdayName(cell.date.weekday),
          solarDay: cell.date.day,
          solarMonth: cell.date.month,
          title: item.displayTitle,
          type: item.type,
          layer: item.layer,
          color: color,
        ),
      );
    }
  }
  return result;
}

/// Từ ô lịch của từng ngày, giữ sự kiện thuộc [layers] (≤ 5 mỗi ngày) xếp theo
/// [priorityOrder] và danh sách sự kiện sắp tới từ [upcomingCells].
WidgetData buildWidgetData(
  List<DayCell> cells, {
  List<DayCell>? upcomingCells,
  required Set<EventLayer> layers,
  required DateTime generatedAt,
  List<EventPriorityGroup> priorityOrder =
      EventPriorityOrderNotifier.defaultOrder,
  bool showGoogleBadge = true,
}) => WidgetData(
  generatedAt: generatedAt,
  showGoogleBadge: showGoogleBadge,
  days: [
    for (final c in cells)
      TodayCardData(
        date: c.date,
        lunar: c.info.lunar,
        canChiDay: c.info.canChiDay,
        canChiYear: c.info.canChiYear,
        isOffDay: c.isOffDay,
        events: cardEventsFromCell(
          c,
          layers: layers,
          priorityOrder: priorityOrder,
          maxCount: widgetMaxEventsPerDay,
        ),
      ),
  ],
  upcoming: _buildUpcomingEvents(upcomingCells ?? cells, layers, priorityOrder),
);

/// [widgetDays] ngày từ [today] + sự kiện sắp tới trong
/// [widgetUpcomingHorizonDays] ngày, tính thẳng từ nguồn (`buildMonth`) —
/// không qua cache provider để `WidgetUpdater` đọc ngay sau khi sự kiện đổi
/// vẫn lấy bản mới (E019).
WidgetData computeWidgetData({
  required DateTime today,
  required List<UserEvent> events,
  required YearOverrides overrides,
  required Set<EventLayer> layers,
  required DateTime generatedAt,
  List<GoogleCalendarEvent> googleEvents = const [],
  List<EventPriorityGroup> priorityOrder =
      EventPriorityOrderNotifier.defaultOrder,
  bool showGoogleBadge = true,
}) {
  final months = <(int, int), MonthData>{};
  final allCells = [
    for (var i = 0; i < widgetUpcomingHorizonDays; i++)
      if (today.add(Duration(days: i)) case final d)
        months.putIfAbsent(
          (d.year, d.month),
          () => buildMonth(
            d.year,
            d.month,
            overrides,
            userEvents: events,
            googleEvents: googleEvents,
          ),
        )[d]!,
  ];
  return buildWidgetData(
    allCells.take(widgetDays).toList(),
    upcomingCells: allCells,
    layers: layers,
    generatedAt: generatedAt,
    priorityOrder: priorityOrder,
    showGoogleBadge: showGoogleBadge,
  );
}

/// [computeWidgetData] theo provider; tính lại khi hôm nay, sự kiện, overrides,
/// lớp hiển thị, thứ tự ưu tiên hoặc cờ `[GG]` đổi.
final widgetDataProvider = Provider<WidgetData>(
  (ref) => computeWidgetData(
    today: ref.watch(todayProvider),
    events: ref.watch(userEventsProvider),
    overrides: ref.watch(overridesProvider),
    layers: ref.watch(layersProvider),
    googleEvents: ref.watch(activeGoogleEventsProvider),
    priorityOrder: ref.watch(effectiveEventPriorityOrderProvider),
    showGoogleBadge: ref.watch(showGoogleBadgeProvider),
    generatedAt: DateTime.now(),
  ),
);
