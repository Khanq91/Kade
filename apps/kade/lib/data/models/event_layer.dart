import 'package:calendar_data/calendar_data.dart' show EventKind;

/// 5 lớp sự kiện bật/tắt ở "Sắp tới" (plan §3.6 + T6):
/// 3 kind của sự kiện app + cá nhân + Google Calendar.
enum EventLayer {
  vnHoliday,
  vnMemorial,
  international,
  personal,
  googleCalendar,
}

/// Lớp của sự kiện app theo [EventKind].
EventLayer layerOfKind(EventKind kind) => switch (kind) {
  EventKind.vnHoliday => EventLayer.vnHoliday,
  EventKind.vnMemorial => EventLayer.vnMemorial,
  EventKind.international => EventLayer.international,
};

/// 3 nhóm lớn để sắp xếp thứ tự ưu tiên hiển thị (T3).
enum EventPriorityGroup { app, personal, google }

/// Quy đổi lớp sự kiện sang 1 trong 3 nhóm ưu tiên lớn.
EventPriorityGroup priorityGroupOf(EventLayer layer) => switch (layer) {
  EventLayer.vnHoliday ||
  EventLayer.vnMemorial ||
  EventLayer.international => EventPriorityGroup.app,
  EventLayer.personal => EventPriorityGroup.personal,
  EventLayer.googleCalendar => EventPriorityGroup.google,
};
