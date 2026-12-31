// Model cho danh sách lịch và sự kiện Google Calendar (chỉ đọc ở bước Setup,
// lưu cache Hive dạng JSON). Sau khi sửa file này chạy `dart run build_runner build`.
import 'package:freezed_annotation/freezed_annotation.dart';

part 'google_calendar_models.freezed.dart';
part 'google_calendar_models.g.dart';

/// Thông tin một lịch con trên Google Calendar (`calendarList.list`).
@freezed
abstract class GoogleCalendarMeta with _$GoogleCalendarMeta {
  const GoogleCalendarMeta._();

  const factory GoogleCalendarMeta({
    required String id,
    required String summary,
    String? backgroundColor,
    @Default(false) bool primary,
    @Default('reader') String accessRole,
    @Default(true) bool selected,
  }) = _GoogleCalendarMeta;

  factory GoogleCalendarMeta.fromJson(Map<String, dynamic> json) =>
      _$GoogleCalendarMetaFromJson(json);

  /// Lịch ngày lễ công cộng mặc định của Google (thường trùng lễ Kade).
  bool get isHolidayCalendar =>
      id.contains('#holiday@group.v.calendar.google.com');

  /// Lịch sinh nhật danh bạ của Google.
  bool get isContactsCalendar =>
      id.contains('#contacts@group.v.calendar.google.com');

  /// Mặc định bỏ chọn khi kết nối lần đầu để tránh trùng lễ / nhiễu lịch.
  bool get isDefaultUnchecked => isHolidayCalendar || isContactsCalendar;
}

/// Một sự kiện từ Google Calendar (`events.list(singleEvents: true)`).
/// - Khi [isAllDay] = true: [startUtc] là `DateTime.utc(y, m, d)` và [endUtc]
///   là ngày kết thúc exclusive theo đúng Google Calendar API (`end.date`).
/// - Khi [isAllDay] = false: [startUtc] / [endUtc] là mốc UTC thật.
@freezed
abstract class GoogleCalendarEvent with _$GoogleCalendarEvent {
  const GoogleCalendarEvent._();

  const factory GoogleCalendarEvent({
    required String id,
    required String calendarId,
    required String title,
    String? description,
    String? location,
    String? htmlLink,
    String? calendarSummary,
    String? colorHex,
    required bool isAllDay,
    required DateTime startUtc,
    required DateTime endUtc,
    String? etag,
    String? recurringEventId,
  }) = _GoogleCalendarEvent;

  factory GoogleCalendarEvent.fromJson(Map<String, dynamic> json) =>
      _$GoogleCalendarEventFromJson(json);

  /// Ngày bắt đầu (0h UTC) sau khi chuẩn hóa theo lịch hiển thị.
  DateTime get startDateUtc {
    if (isAllDay) {
      return DateTime.utc(startUtc.year, startUtc.month, startUtc.day);
    }
    final local = startUtc.toLocal();
    return DateTime.utc(local.year, local.month, local.day);
  }

  /// Ngày kết thúc inclusive (0h UTC).
  /// - Cả ngày: trừ 1 ngày ở `endUtc` exclusive (không nhỏ hơn [startDateUtc]).
  /// - Có giờ: chuyển sang giờ máy; nếu kết thúc đúng `00:00:00.000` sau thời
  ///   điểm bắt đầu thì trừ 1 ngày để không tràn sang ngày kế tiếp.
  DateTime get inclusiveEndDateUtc {
    final startDay = startDateUtc;
    if (isAllDay) {
      final rawEnd = DateTime.utc(endUtc.year, endUtc.month, endUtc.day);
      final inclusive = rawEnd.isAfter(startDay)
          ? rawEnd.subtract(const Duration(days: 1))
          : startDay;
      return inclusive.isBefore(startDay) ? startDay : inclusive;
    }
    final localStart = startUtc.toLocal();
    final localEnd = endUtc.toLocal();
    if (!localEnd.isAfter(localStart)) return startDay;
    var endDay = DateTime.utc(localEnd.year, localEnd.month, localEnd.day);
    final exactMidnight =
        localEnd.hour == 0 &&
        localEnd.minute == 0 &&
        localEnd.second == 0 &&
        localEnd.millisecond == 0 &&
        localEnd.microsecond == 0;
    if (exactMidnight) {
      endDay = endDay.subtract(const Duration(days: 1));
    }
    return endDay.isBefore(startDay) ? startDay : endDay;
  }

  /// Sự kiện có rơi vào ngày dương [utcDate] (chỉ xét y/m/d) hay không.
  bool occursOnDate(DateTime utcDate) {
    final target = DateTime.utc(utcDate.year, utcDate.month, utcDate.day);
    return !target.isBefore(startDateUtc) &&
        !target.isAfter(inclusiveEndDateUtc);
  }

  /// Số ngày kéo dài (tối thiểu 1).
  int get durationDays =>
      inclusiveEndDateUtc.difference(startDateUtc).inDays + 1;

  /// Giờ bắt đầu 24h (`09:00`), hoặc `null` nếu cả ngày.
  String? get startTimeLabel {
    if (isAllDay) return null;
    final local = startUtc.toLocal();
    return _hhmm(local);
  }

  /// Khung giờ 24h (`09:00 – 10:30`), hoặc `null` nếu cả ngày.
  String? get timeRangeLabel {
    if (isAllDay) return null;
    final localStart = startUtc.toLocal();
    final localEnd = endUtc.toLocal();
    return '${_hhmm(localStart)} – ${_hhmm(localEnd)}';
  }

  /// Khóa duy nhất theo lịch con + id sự kiện.
  String get uniqueKey => '$calendarId::$id';
}

String _hhmm(DateTime dt) {
  final h = dt.hour.toString().padLeft(2, '0');
  final m = dt.minute.toString().padLeft(2, '0');
  return '$h:$m';
}

/// Lọc sự kiện Google Calendar rơi vào [utcDate]; xếp cả ngày trước, rồi theo
/// giờ bắt đầu (T3).
List<GoogleCalendarEvent> googleEventsOn(
  DateTime utcDate,
  List<GoogleCalendarEvent> events,
) {
  final list = [
    for (final e in events)
      if (e.occursOnDate(utcDate)) e,
  ];
  list.sort(compareGoogleEvents);
  return list;
}

/// So sánh 2 sự kiện Google Calendar: cả ngày trước, rồi theo `startUtc`, rồi tên.
int compareGoogleEvents(GoogleCalendarEvent a, GoogleCalendarEvent b) {
  if (a.isAllDay != b.isAllDay) return a.isAllDay ? -1 : 1;
  final c = a.startUtc.compareTo(b.startUtc);
  if (c != 0) return c;
  return a.title.compareTo(b.title);
}
