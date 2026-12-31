// Đọc danh sách lịch & sự kiện từ Google Calendar REST API v3 qua package
// `googleapis` và `BearerClient` dùng chung (S2). Chỉ đọc ở bước Setup;
// ghi/sửa (2 chiều) sẽ bổ sung ở hướng 🟣 sau.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:googleapis/calendar/v3.dart' as gcal;
import 'package:http/http.dart' as http;

import '../../core/strings.dart';
import '../models/google_calendar_models.dart';
import 'bearer_client.dart';

/// Bảng màu event `colorId` chuẩn của Google Calendar API v3 (T2: màu gốc 100%).
const _googleEventColorHex = <String, String>{
  '1': '#7986CB',
  '2': '#33B679',
  '3': '#8E24AA',
  '4': '#E67C73',
  '5': '#F6BF26',
  '6': '#F4511E',
  '7': '#039BE5',
  '8': '#616161',
  '9': '#3F51B5',
  '10': '#0B8043',
  '11': '#D50000',
};

/// Lỗi Google Calendar API kèm HTTP [status] và [reason] (vd. `insufficientPermissions`,
/// `rateLimitExceeded`).
class GoogleCalendarException implements Exception {
  GoogleCalendarException(this.status, this.message, {this.reason});

  final int? status;
  final String message;
  final String? reason;

  @override
  String toString() =>
      'GoogleCalendarException($status, $message${reason == null ? '' : ', $reason'})';
}

/// Giao diện đọc Google Calendar; bản thật [GoogleCalendarApiStore], test dùng fake.
abstract class GoogleCalendarStore {
  /// Danh sách lịch của tài khoản (đã phân trang hết `nextPageToken`).
  Future<List<GoogleCalendarMeta>> listCalendars(String token);

  /// Sự kiện đã bung lặp (`singleEvents: true`) của [calendar] trong
  /// `[timeMin, timeMax]`.
  Future<List<GoogleCalendarEvent>> listEvents(
    String token, {
    required GoogleCalendarMeta calendar,
    required DateTime timeMin,
    required DateTime timeMax,
  });
}

/// Bản thật trên `googleapis/calendar/v3.dart` + [BearerClient].
class GoogleCalendarApiStore implements GoogleCalendarStore {
  GoogleCalendarApiStore({http.Client? client})
    : _client = client ?? http.Client();

  final http.Client _client;

  gcal.CalendarApi _api(String token) =>
      gcal.CalendarApi(BearerClient(_client, token));

  @override
  Future<List<GoogleCalendarMeta>> listCalendars(String token) =>
      _guard(() async {
        final api = _api(token);
        final out = <GoogleCalendarMeta>[];
        String? pageToken;
        do {
          final resp = await api.calendarList.list(
            pageToken: pageToken,
            showDeleted: false,
          );
          for (final item in resp.items ?? const <gcal.CalendarListEntry>[]) {
            final id = item.id;
            if (id == null || id.isEmpty) continue;
            final summary = (item.summaryOverride?.trim().isNotEmpty ?? false)
                ? item.summaryOverride!.trim()
                : (item.summary?.trim().isNotEmpty ?? false)
                ? item.summary!.trim()
                : id;
            final meta = GoogleCalendarMeta(
              id: id,
              summary: summary,
              backgroundColor: item.backgroundColor,
              primary: item.primary ?? false,
              accessRole: item.accessRole ?? 'reader',
            );
            out.add(meta.copyWith(selected: !meta.isDefaultUnchecked));
          }
          pageToken = resp.nextPageToken;
        } while (pageToken != null && pageToken.isNotEmpty);
        return out;
      });

  @override
  Future<List<GoogleCalendarEvent>> listEvents(
    String token, {
    required GoogleCalendarMeta calendar,
    required DateTime timeMin,
    required DateTime timeMax,
  }) => _guard(() async {
    final api = _api(token);
    final out = <GoogleCalendarEvent>[];
    String? pageToken;
    do {
      final resp = await api.events.list(
        calendar.id,
        singleEvents: true,
        orderBy: 'startTime',
        timeMin: timeMin.toUtc(),
        timeMax: timeMax.toUtc(),
        maxResults: 250,
        pageToken: pageToken,
      );
      for (final item in resp.items ?? const <gcal.Event>[]) {
        if (item.status == 'cancelled') continue;
        final id = item.id;
        final start = item.start;
        if (id == null || start == null) continue;
        final bool isAllDay;
        final DateTime startUtc;
        final DateTime endUtc;
        if (start.date != null) {
          isAllDay = true;
          final s = start.date!;
          startUtc = DateTime.utc(s.year, s.month, s.day);
          final e = item.end?.date;
          endUtc = e != null
              ? DateTime.utc(e.year, e.month, e.day)
              : startUtc.add(const Duration(days: 1));
        } else if (start.dateTime != null) {
          isAllDay = false;
          startUtc = start.dateTime!.toUtc();
          endUtc = (item.end?.dateTime ?? start.dateTime!).toUtc();
        } else {
          continue;
        }
        final title = (item.summary?.trim().isNotEmpty ?? false)
            ? item.summary!.trim()
            : Strings.googleCalendarUntitled;
        final colorHex =
            _googleEventColorHex[item.colorId] ?? calendar.backgroundColor;
        out.add(
          GoogleCalendarEvent(
            id: id,
            calendarId: calendar.id,
            title: title,
            description: item.description,
            location: item.location,
            htmlLink: item.htmlLink,
            calendarSummary: calendar.summary,
            colorHex: colorHex,
            isAllDay: isAllDay,
            startUtc: startUtc,
            endUtc: endUtc,
            etag: item.etag,
            recurringEventId: item.recurringEventId,
          ),
        );
      }
      pageToken = resp.nextPageToken;
    } while (pageToken != null && pageToken.isNotEmpty);
    return out;
  });

  Future<T> _guard<T>(Future<T> Function() body) async {
    try {
      return await body();
    } on gcal.DetailedApiRequestError catch (e) {
      final reason = e.errors.isNotEmpty ? e.errors.first.reason : null;
      throw GoogleCalendarException(
        e.status,
        e.message ?? 'HTTP ${e.status}',
        reason: reason,
      );
    } on gcal.ApiRequestError catch (e) {
      throw GoogleCalendarException(null, e.message ?? 'Calendar');
    }
  }
}

/// Mặc định bản thật (http.Client chạy cả web lẫn Android); test override.
final googleCalendarStoreProvider = Provider<GoogleCalendarStore>(
  (ref) => GoogleCalendarApiStore(),
);
