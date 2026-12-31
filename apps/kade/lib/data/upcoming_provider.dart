// "Sắp tới" (plan §3.6 + S3): quét 60 ngày từ hôm nay qua cache tháng, gom
// theo ngày, lọc theo lớp đang bật và sắp xếp theo thứ tự ưu tiên 3 nhóm lớn.
// Sự kiện nhiều ngày chỉ liệt kê ở ngày bắt đầu (hoặc ở "Hôm nay" nếu đang diễn ra).
import 'package:calendar_data/calendar_data.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/formats.dart';
import 'models/event_layer.dart';
import 'models/google_calendar_models.dart';
import 'models/user_event.dart';
import 'month_provider.dart';
import 'settings_provider.dart';

/// Hôm nay (0h UTC theo y/m/d máy); tính lúc tạo provider, test override.
final todayProvider = Provider<DateTime>((ref) => dateOnly(DateTime.now()));

/// Số ngày quét, kể cả hôm nay.
const upcomingWindowDays = 60;

/// Một dòng "Sắp tới": đúng một trong [appEvent] / [userEvent] / [googleEvent] khác null.
class UpcomingItem {
  const UpcomingItem({
    required this.date,
    this.appEvent,
    this.userEvent,
    this.googleEvent,
  }) : assert(
         (appEvent != null ? 1 : 0) +
                 (userEvent != null ? 1 : 0) +
                 (googleEvent != null ? 1 : 0) ==
             1,
       );

  /// Ngày dương diễn ra (ngày bắt đầu, hoặc hôm nay nếu đang diễn ra).
  final DateTime date;
  final Event? appEvent;
  final UserEvent? userEvent;
  final GoogleCalendarEvent? googleEvent;

  String get title => appEvent?.title ?? userEvent?.title ?? googleEvent!.title;

  /// Tiêu đề hiển thị gọn: ghép `HH:mm · ` cho sự kiện Google có giờ (T7).
  String get displayTitle {
    final g = googleEvent;
    if (g != null && g.startTimeLabel != null) {
      return '${g.startTimeLabel} · ${g.title}';
    }
    return title;
  }

  CalendarType get type =>
      appEvent?.type ?? userEvent?.type ?? CalendarType.solar;

  int get durationDays =>
      appEvent?.durationDays ??
      userEvent?.durationDays ??
      googleEvent!.durationDays;

  EventLayer get layer => appEvent != null
      ? layerOfKind(appEvent!.kind)
      : userEvent != null
      ? EventLayer.personal
      : EventLayer.googleCalendar;

  EventPriorityGroup get priorityGroup => priorityGroupOf(layer);

  String get uniqueId =>
      appEvent?.id ?? userEvent?.id ?? googleEvent!.uniqueKey;
}

/// Các sự kiện của một ngày trong cửa sổ; [daysFromToday] 0 = hôm nay.
class UpcomingDay {
  const UpcomingDay({
    required this.cell,
    required this.daysFromToday,
    required this.items,
  });

  final DayCell cell;
  final int daysFromToday;
  final List<UpcomingItem> items;

  DateTime get date => cell.date;
}

/// Các mục đang diễn ra trong ô lịch, theo lớp hiển thị đang bật và thứ tự ưu
/// tiên 3 nhóm lớn [priorityOrder] (T3 / S-T4).
/// Khi có [previous], chỉ lấy mục bắt đầu trong ngày này.
List<UpcomingItem> visibleDayItems(
  DayCell cell,
  Set<EventLayer> layers, {
  DayCell? previous,
  List<EventPriorityGroup> priorityOrder =
      EventPriorityOrderNotifier.defaultOrder,
}) {
  final out = <UpcomingItem>[];
  for (final group in priorityOrder) {
    switch (group) {
      case EventPriorityGroup.app:
        for (final e in cell.appEvents) {
          if (layers.contains(layerOfKind(e.kind)) &&
              !(previous?.appEvents.contains(e) ?? false)) {
            out.add(UpcomingItem(date: cell.date, appEvent: e));
          }
        }
      case EventPriorityGroup.personal:
        if (layers.contains(EventLayer.personal)) {
          for (final e in cell.userEvents) {
            if (!(previous?.userEvents.any((x) => x.id == e.id) ?? false)) {
              out.add(UpcomingItem(date: cell.date, userEvent: e));
            }
          }
        }
      case EventPriorityGroup.google:
        if (layers.contains(EventLayer.googleCalendar)) {
          for (final e in cell.googleEvents) {
            if (!(previous?.googleEvents.any(
                  (x) => x.uniqueKey == e.uniqueKey,
                ) ??
                false)) {
              out.add(UpcomingItem(date: cell.date, googleEvent: e));
            }
          }
        }
    }
  }
  return out;
}

/// Ngày có sự kiện trong [upcomingWindowDays] ngày tới, theo lớp đang bật và
/// thứ tự ưu tiên 3 nhóm lớn.
final upcomingProvider = Provider<List<UpcomingDay>>((ref) {
  final today = ref.watch(todayProvider);
  final layers = ref.watch(layersProvider);
  final priorityOrder = ref.watch(effectiveEventPriorityOrderProvider);
  DayCell cellOf(DateTime d) => ref.watch(monthProvider((d.year, d.month)))[d]!;

  final result = <UpcomingDay>[];
  for (var i = 0; i < upcomingWindowDays; i++) {
    final d = today.add(Duration(days: i));
    final cell = cellOf(d);
    final items = visibleDayItems(
      cell,
      layers,
      previous: i == 0 ? null : cellOf(d.subtract(const Duration(days: 1))),
      priorityOrder: priorityOrder,
    );
    if (items.isNotEmpty) {
      result.add(UpcomingDay(cell: cell, daysFromToday: i, items: items));
    }
  }
  return result;
});
