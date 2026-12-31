// Cách phân biệt sự kiện trên UI (D021 + T1/T2/T8): kind → màu (sự kiện app),
// màu tự chọn (sự kiện cá nhân), màu hex gốc 100% (Google Calendar + contrastOn);
// type → nhãn ÂL/DL, Google Calendar → [GG] (ô lịch) / [GG] [DL] (chi tiết & danh sách).
import 'package:calendar_data/calendar_data.dart';
import 'package:flutter/material.dart';

import '../data/models/event_layer.dart';
import '../data/models/google_calendar_models.dart';
import '../data/models/user_event.dart';
import 'strings.dart';

/// Màu mặc định khi sự kiện/lịch Google Calendar không trả mã hex.
const Color googleCalendarFallbackColor = Color(0xFF1A73E8);

/// Tên lớp (chip "Sắp tới").
String layerLabel(EventLayer layer) => switch (layer) {
  EventLayer.vnHoliday => Strings.kindHoliday,
  EventLayer.vnMemorial => Strings.kindMemorial,
  EventLayer.international => Strings.kindInternational,
  EventLayer.personal => Strings.layerPersonal,
  EventLayer.googleCalendar => Strings.googleCalendarSection,
};

/// Màu đại diện lớp: 3 lớp app theo kind, cá nhân lấy màu đầu bảng, Google lấy xanh Google.
Color layerColor(EventLayer layer) => switch (layer) {
  EventLayer.vnHoliday => kindColor(EventKind.vnHoliday),
  EventLayer.vnMemorial => kindColor(EventKind.vnMemorial),
  EventLayer.international => kindColor(EventKind.international),
  EventLayer.personal => userEventColors.first,
  EventLayer.googleCalendar => googleCalendarFallbackColor,
};

/// Màu theo [EventKind]: nghỉ lễ đỏ, kỷ niệm cam, quốc tế xanh.
Color kindColor(EventKind kind) => switch (kind) {
  EventKind.vnHoliday => const Color(0xFFC62828),
  EventKind.vnMemorial => const Color(0xFFEF6C00),
  EventKind.international => const Color(0xFF1565C0),
};

/// Tên nhóm theo [EventKind].
String kindLabel(EventKind kind) => switch (kind) {
  EventKind.vnHoliday => Strings.kindHoliday,
  EventKind.vnMemorial => Strings.kindMemorial,
  EventKind.international => Strings.kindInternational,
};

/// Bảng màu sự kiện cá nhân; `UserEvent.colorIndex` là chỉ số trong bảng.
const List<Color> userEventColors = [
  Color(0xFF6A1B9A), // tím
  Color(0xFF00838F), // xanh ngọc
  Color(0xFF2E7D32), // xanh lá
  Color(0xFFAD1457), // hồng đậm
  Color(0xFF4527A0), // chàm
  Color(0xFF00695C), // lục lam
  Color(0xFF9E9D24), // ô liu
  Color(0xFF5D4037), // nâu
];

/// Màu của sự kiện cá nhân (chỉ số ngoài bảng → quay vòng).
Color userEventColor(UserEvent e) =>
    userEventColors[e.colorIndex % userEventColors.length];

/// Parse mã hex gốc 100% từ Google Calendar (`#RRGGBB` / `#AARRGGBB`) (T2).
/// Trả về [fallback] nếu null hoặc sai định dạng.
Color googleHexColor(
  String? hex, [
  Color fallback = googleCalendarFallbackColor,
]) {
  if (hex == null) return fallback;
  var cleaned = hex.trim();
  if (cleaned.startsWith('#')) cleaned = cleaned.substring(1);
  if (cleaned.length == 6) cleaned = 'FF$cleaned';
  if (cleaned.length != 8) return fallback;
  final value = int.tryParse(cleaned, radix: 16);
  if (value == null) return fallback;
  return Color(value);
}

/// Màu gốc 100% của một sự kiện Google Calendar.
Color googleEventColor(
  GoogleCalendarEvent event, [
  Color fallback = googleCalendarFallbackColor,
]) => googleHexColor(event.colorHex, fallback);

/// Tự tính màu chữ trắng/đen đảm bảo tương phản trên nền [bg] ở cả Light & Dark
/// mode (T2).
Color contrastOn(Color bg) =>
    bg.computeLuminance() > 0.179 ? Colors.black : Colors.white;

/// "ÂL" / "DL" theo [CalendarType].
String typeTag(CalendarType type) =>
    type == CalendarType.lunar ? Strings.lunarTag : Strings.solarTag;

/// Nhãn nhỏ "ÂL"/"DL" nền [color].
class TypeTag extends StatelessWidget {
  const TypeTag({
    super.key,
    required this.type,
    required this.color,
    this.foreground,
  });

  final CalendarType type;
  final Color color;
  final Color? foreground;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 1),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(3),
      ),
      child: Text(
        typeTag(type),
        style: TextStyle(
          color: foreground ?? Colors.white,
          fontSize: 9,
          fontWeight: FontWeight.bold,
          height: 1.2,
        ),
      ),
    );
  }
}

/// Nhãn của sự kiện app: màu theo kind.
class EventTag extends StatelessWidget {
  const EventTag({super.key, required this.event});

  final Event event;

  @override
  Widget build(BuildContext context) =>
      TypeTag(type: event.type, color: kindColor(event.kind));
}

/// Nhãn của sự kiện cá nhân: màu tự chọn.
class UserEventTag extends StatelessWidget {
  const UserEventTag({super.key, required this.event});

  final UserEvent event;

  @override
  Widget build(BuildContext context) =>
      TypeTag(type: event.type, color: userEventColor(event));
}

/// Nhãn cho sự kiện Google Calendar (T1, T2, T8):
/// - [compactTile] = true (ô lịch tháng): hiện `[GG]` khi [showGgBadge], ngược lại `[DL]`.
/// - [compactTile] = false (Chi tiết ngày / Sắp tới / Sự kiện của tôi): hiện
///   cặp kế nhau `[GG] [DL]` (`[GG]` bên trái, `[DL]` bên phải) khi [showGgBadge],
///   ngược lại chỉ `[DL]`.
class GoogleEventBadges extends StatelessWidget {
  const GoogleEventBadges({
    super.key,
    required this.color,
    required this.showGgBadge,
    this.compactTile = false,
  });

  final Color color;
  final bool showGgBadge;
  final bool compactTile;

  @override
  Widget build(BuildContext context) {
    final fg = contrastOn(color);
    Widget pill(String text) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 1),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(3),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: fg,
          fontSize: 9,
          fontWeight: FontWeight.bold,
          height: 1.2,
        ),
      ),
    );
    if (!showGgBadge) return pill(Strings.solarTag);
    if (compactTile) return pill(Strings.googleCalendarTag);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        pill(Strings.googleCalendarTag),
        const SizedBox(width: 2),
        pill(Strings.solarTag),
      ],
    );
  }
}

/// Nhãn "+N" cho số sự kiện còn lại trong ô lịch tháng.
class MoreEventsTag extends StatelessWidget {
  const MoreEventsTag({
    super.key,
    required this.count,
    required this.background,
    required this.foreground,
  });

  final int count;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 1),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(3),
      ),
      child: Text(
        '+$count',
        style: TextStyle(
          color: foreground,
          fontSize: 9,
          fontWeight: FontWeight.bold,
          height: 1.2,
        ),
      ),
    );
  }
}
