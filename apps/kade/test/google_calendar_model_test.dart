// Kiểm tra model Google Calendar (S2/S6): isAllDay exclusive end, giờ xuyên đêm
// & kết thúc đúng 00:00 không tràn ngày, màu hex gốc 100% + contrastOn, thứ tự
// cả ngày trước rồi theo giờ.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kade/core/event_style.dart';
import 'package:kade/data/models/google_calendar_models.dart';

void main() {
  test(
    'isAllDay: end.date exclusive trừ 1 ngày cho cả sự kiện 1 ngày và nhiều ngày',
    () {
      final oneDay = GoogleCalendarEvent(
        id: 'e1',
        calendarId: 'primary',
        title: 'Nghỉ phép',
        isAllDay: true,
        startUtc: DateTime.utc(2027, 2, 10),
        endUtc: DateTime.utc(2027, 2, 11),
      );
      expect(oneDay.durationDays, 1);
      expect(oneDay.occursOnDate(DateTime.utc(2027, 2, 9)), isFalse);
      expect(oneDay.occursOnDate(DateTime.utc(2027, 2, 10)), isTrue);
      expect(oneDay.occursOnDate(DateTime.utc(2027, 2, 11)), isFalse);
      expect(oneDay.startTimeLabel, isNull);
      expect(oneDay.timeRangeLabel, isNull);

      final multiDay = GoogleCalendarEvent(
        id: 'e2',
        calendarId: 'primary',
        title: 'Công tác Đà Nẵng',
        isAllDay: true,
        startUtc: DateTime.utc(2027, 2, 10),
        endUtc: DateTime.utc(2027, 2, 13),
      );
      expect(multiDay.durationDays, 3);
      expect(multiDay.occursOnDate(DateTime.utc(2027, 2, 10)), isTrue);
      expect(multiDay.occursOnDate(DateTime.utc(2027, 2, 11)), isTrue);
      expect(multiDay.occursOnDate(DateTime.utc(2027, 2, 12)), isTrue);
      expect(multiDay.occursOnDate(DateTime.utc(2027, 2, 13)), isFalse);
    },
  );

  test(
    'sự kiện có giờ: kết thúc đúng 00:00 không tràn ngày, xuyên đêm thì có',
    () {
      // 22:00 → 00:00 ngày hôm sau theo giờ local: chỉ thuộc ngày 10/02.
      final toMidnight = GoogleCalendarEvent(
        id: 't1',
        calendarId: 'primary',
        title: 'Tiệc tối',
        isAllDay: false,
        startUtc: DateTime(2027, 2, 10, 22, 0).toUtc(),
        endUtc: DateTime(2027, 2, 11, 0, 0).toUtc(),
      );
      expect(toMidnight.durationDays, 1);
      expect(toMidnight.occursOnDate(DateTime.utc(2027, 2, 10)), isTrue);
      expect(toMidnight.occursOnDate(DateTime.utc(2027, 2, 11)), isFalse);
      expect(toMidnight.startTimeLabel, '22:00');
      expect(toMidnight.timeRangeLabel, '22:00 – 00:00');

      // 23:00 ngày 10 → 01:30 ngày 11: thuộc cả 2 ngày.
      final overnight = GoogleCalendarEvent(
        id: 't2',
        calendarId: 'primary',
        title: 'Chuyến bay đêm',
        isAllDay: false,
        startUtc: DateTime(2027, 2, 10, 23, 0).toUtc(),
        endUtc: DateTime(2027, 2, 11, 1, 30).toUtc(),
      );
      expect(overnight.durationDays, 2);
      expect(overnight.occursOnDate(DateTime.utc(2027, 2, 10)), isTrue);
      expect(overnight.occursOnDate(DateTime.utc(2027, 2, 11)), isTrue);
      expect(overnight.occursOnDate(DateTime.utc(2027, 2, 12)), isFalse);
    },
  );

  test('googleEventsOn xếp cả ngày trước, rồi theo giờ bắt đầu', () {
    final day = DateTime.utc(2027, 2, 10);
    final events = [
      GoogleCalendarEvent(
        id: 'late',
        calendarId: 'c1',
        title: 'Họp chiều',
        isAllDay: false,
        startUtc: DateTime(2027, 2, 10, 14, 0).toUtc(),
        endUtc: DateTime(2027, 2, 10, 15, 0).toUtc(),
      ),
      GoogleCalendarEvent(
        id: 'early',
        calendarId: 'c1',
        title: 'Họp sáng',
        isAllDay: false,
        startUtc: DateTime(2027, 2, 10, 9, 0).toUtc(),
        endUtc: DateTime(2027, 2, 10, 10, 0).toUtc(),
      ),
      GoogleCalendarEvent(
        id: 'all',
        calendarId: 'c1',
        title: 'Sự kiện cả ngày',
        isAllDay: true,
        startUtc: DateTime.utc(2027, 2, 10),
        endUtc: DateTime.utc(2027, 2, 11),
      ),
    ];
    final sorted = googleEventsOn(day, events);
    expect(sorted.map((e) => e.id).toList(), ['all', 'early', 'late']);
  });

  test(
    'màu gốc 100% hex từ Google Calendar + contrastOn đảm bảo tương phản',
    () {
      final banana = googleHexColor('#F6BF26');
      expect(banana, const Color(0xFFF6BF26));
      expect(contrastOn(banana), Colors.black);

      final blueberry = googleHexColor('#3F51B5');
      expect(blueberry, const Color(0xFF3F51B5));
      expect(contrastOn(blueberry), Colors.white);

      // Fallback khi hex rỗng hoặc lỗi định dạng.
      expect(googleHexColor(null), googleCalendarFallbackColor);
      expect(googleHexColor('not-a-color'), googleCalendarFallbackColor);
    },
  );
}
