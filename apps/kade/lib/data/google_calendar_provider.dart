// Trạng thái & cache offline-first cho Google Calendar (S2).
// Đọc snapshot ngay từ box Hive `google_calendar_cache`, đồng bộ theo cửa sổ
// thời gian, tự bỏ tick lịch Ngày lễ / Sinh nhật mặc định của Google khi kết
// nối lần đầu, giữ nguyên cache cũ khi token 401/hết hạn (T9).
import 'dart:async';
import 'dart:convert';
import 'dart:developer';

import 'package:flutter/foundation.dart' show immutable;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_ce/hive.dart';

import '../core/strings.dart';
import 'models/event_layer.dart';
import 'models/google_calendar_models.dart';
import 'settings_provider.dart';
import 'sync/auth_provider.dart';
import 'sync/google_auth.dart';
import 'sync/google_calendar_store.dart';
import 'sync/sync_trigger.dart';
import 'upcoming_provider.dart';

/// Box `google_calendar_cache` (đã mở) — override trong `main()` và test.
final googleCalendarBoxProvider = Provider<Box<String>>(
  (ref) => throw UnimplementedError(
    'googleCalendarBoxProvider phải được override trong ProviderScope',
  ),
);

/// Trạng thái tích hợp Google Calendar.
@immutable
class GoogleCalendarState {
  const GoogleCalendarState({
    this.enabled = false,
    this.calendars = const [],
    this.events = const [],
    this.syncing = false,
    this.lastSyncedAt,
    this.sessionExpired = false,
    this.lastError,
    this.windowStart,
    this.windowEnd,
  });

  /// Người dùng đã bật kết nối Google Calendar hay chưa.
  final bool enabled;

  /// Danh sách lịch con của người dùng (kèm trạng thái tick chọn).
  final List<GoogleCalendarMeta> calendars;

  /// Sự kiện đã cache từ các lịch đang chọn.
  final List<GoogleCalendarEvent> events;

  /// Đang gọi API làm mới.
  final bool syncing;

  /// Mốc đồng bộ thành công gần nhất (UTC).
  final DateTime? lastSyncedAt;

  /// Token hết hạn / bị thu hồi (vẫn giữ nguyên cache cũ để xem offline — T9).
  final bool sessionExpired;

  /// Thông báo lỗi lần thao tác gần nhất (tiếng Việt).
  final String? lastError;

  /// Biên dưới/trên cửa sổ thời gian đã tải (UTC 0h).
  final DateTime? windowStart;
  final DateTime? windowEnd;

  Set<String> get selectedCalendarIds => {
    for (final c in calendars)
      if (c.selected) c.id,
  };

  /// Các sự kiện thuộc những lịch đang được tick chọn khi tính năng đang bật.
  List<GoogleCalendarEvent> get visibleEvents {
    if (!enabled) return const [];
    final selected = selectedCalendarIds;
    if (selected.isEmpty) return const [];
    return [
      for (final e in events)
        if (selected.contains(e.calendarId)) e,
    ];
  }

  GoogleCalendarState copyWith({
    bool? enabled,
    List<GoogleCalendarMeta>? calendars,
    List<GoogleCalendarEvent>? events,
    bool? syncing,
    DateTime? lastSyncedAt,
    bool clearLastSyncedAt = false,
    bool? sessionExpired,
    String? lastError,
    bool clearLastError = false,
    DateTime? windowStart,
    DateTime? windowEnd,
    bool clearWindow = false,
  }) => GoogleCalendarState(
    enabled: enabled ?? this.enabled,
    calendars: calendars ?? this.calendars,
    events: events ?? this.events,
    syncing: syncing ?? this.syncing,
    lastSyncedAt: clearLastSyncedAt
        ? null
        : (lastSyncedAt ?? this.lastSyncedAt),
    sessionExpired: sessionExpired ?? this.sessionExpired,
    lastError: clearLastError ? null : (lastError ?? this.lastError),
    windowStart: clearWindow ? null : (windowStart ?? this.windowStart),
    windowEnd: clearWindow ? null : (windowEnd ?? this.windowEnd),
  );
}

class GoogleCalendarNotifier extends Notifier<GoogleCalendarState> {
  static const _kEnabled = 'enabled';
  static const _kCalendars = 'calendars';
  static const _kEvents = 'events';
  static const _kLastSyncedAt = 'lastSyncedAt';
  static const _kWindowStart = 'windowStart';
  static const _kWindowEnd = 'windowEnd';

  /// Cửa sổ mặc định quanh ngày hiện tại: -35 ngày đến +125 ngày (phủ lịch
  /// tháng kề, Sắp tới 60 ngày và Widget 95 ngày).
  static const _pastPaddingDays = 35;
  static const _futurePaddingDays = 125;

  Box<String> get _box => ref.read(googleCalendarBoxProvider);
  GoogleCalendarStore get _store => ref.read(googleCalendarStoreProvider);

  @override
  GoogleCalendarState build() {
    final box = ref.watch(googleCalendarBoxProvider);
    ref.listen<AuthState>(authProvider, (prev, next) {
      if ((prev?.signedIn ?? false) && !next.signedIn) {
        unawaited(disconnect());
      }
    });
    return _readSnapshot(box);
  }

  GoogleCalendarState _readSnapshot(Box<String> box) {
    final enabled = box.get(_kEnabled) == 'true';
    final calendars = _decodeList(
      box.get(_kCalendars),
      GoogleCalendarMeta.fromJson,
    );
    final events = _decodeList(box.get(_kEvents), GoogleCalendarEvent.fromJson);
    final lastSyncedAt = _parseDate(box.get(_kLastSyncedAt));
    final windowStart = _parseDate(box.get(_kWindowStart));
    final windowEnd = _parseDate(box.get(_kWindowEnd));
    return GoogleCalendarState(
      enabled: enabled,
      calendars: calendars,
      events: events,
      lastSyncedAt: lastSyncedAt,
      windowStart: windowStart,
      windowEnd: windowEnd,
    );
  }

  List<T> _decodeList<T>(
    String? raw,
    T Function(Map<String, dynamic>) fromJson,
  ) {
    if (raw == null || raw.isEmpty) return const [];
    try {
      final list = jsonDecode(raw);
      if (list is! List) return const [];
      return [
        for (final item in list)
          if (item is Map<String, dynamic>) fromJson(item),
      ];
    } catch (e) {
      log('google_calendar_cache decode lỗi: $e', name: 'kade.gcal');
      return const [];
    }
  }

  DateTime? _parseDate(String? raw) =>
      raw == null || raw.isEmpty ? null : DateTime.tryParse(raw)?.toUtc();

  Future<void> _persist(GoogleCalendarState next) async {
    await _box.putAll({
      _kEnabled: next.enabled ? 'true' : 'false',
      _kCalendars: jsonEncode([for (final c in next.calendars) c.toJson()]),
      _kEvents: jsonEncode([for (final e in next.events) e.toJson()]),
      if (next.lastSyncedAt != null)
        _kLastSyncedAt: next.lastSyncedAt!.toUtc().toIso8601String(),
      if (next.windowStart != null)
        _kWindowStart: next.windowStart!.toUtc().toIso8601String(),
      if (next.windowEnd != null)
        _kWindowEnd: next.windowEnd!.toUtc().toIso8601String(),
    });
  }

  /// Kết nối Google Calendar lần đầu hoặc cấp lại quyền (interactive).
  Future<bool> connect({bool interactive = true}) async {
    if (!ref.read(authProvider).signedIn) {
      state = state.copyWith(lastError: Strings.googleCalendarSignInFirst);
      return false;
    }
    final ok = await refresh(interactive: interactive, enabling: true);
    if (ok && !ref.read(layersProvider).contains(EventLayer.googleCalendar)) {
      await ref.read(layersProvider.notifier).toggle(EventLayer.googleCalendar);
    }
    return ok;
  }

  /// Làm mới danh sách lịch & sự kiện từ Google Calendar.
  /// Xử lý `401`: xóa token cũ + xin lại tối đa 1 lần; nếu thất bại thì đánh
  /// dấu `sessionExpired = true` và **giữ nguyên cache cũ** (T9).
  Future<bool> refresh({
    bool interactive = false,
    bool enabling = false,
    DateTime? center,
  }) async {
    if (!state.enabled && !enabling) return false;
    if (state.syncing) return false;
    if (!ref.read(authProvider).signedIn) {
      if (interactive) {
        state = state.copyWith(lastError: Strings.googleCalendarSignInFirst);
      }
      return false;
    }

    state = state.copyWith(syncing: true, clearLastError: true);
    final auth = ref.read(authProvider.notifier);
    final token = await auth.calendarToken(
      scopes: calendarReadonlyScopes,
      interactive: interactive,
    );
    if (token == null) {
      final authError = ref.read(authProvider).error;
      state = state.copyWith(
        syncing: false,
        sessionExpired: state.enabled && !interactive
            ? true
            : state.sessionExpired,
        lastError: interactive ? authError : state.lastError,
      );
      return false;
    }

    try {
      await _fetchWithToken(token, enabling: enabling, center: center);
      return true;
    } on GoogleCalendarException catch (e) {
      if (e.status == 401) {
        await auth.clearToken(token, forCalendar: true);
        final retryToken = await auth.calendarToken(
          scopes: calendarReadonlyScopes,
          interactive: interactive,
        );
        if (retryToken == null) {
          state = state.copyWith(
            syncing: false,
            sessionExpired: true,
            lastError: interactive ? Strings.googleCalendarExpired : null,
          );
          return false;
        }
        try {
          await _fetchWithToken(retryToken, enabling: enabling, center: center);
          return true;
        } on GoogleCalendarException catch (e2) {
          state = state.copyWith(
            syncing: false,
            sessionExpired: e2.status == 401,
            lastError: Strings.googleCalendarFetchError(e2.status, e2.message),
          );
          return false;
        } catch (e2) {
          state = state.copyWith(
            syncing: false,
            lastError: '${Strings.googleCalendarFailed} ($e2)',
          );
          return false;
        }
      }
      state = state.copyWith(
        syncing: false,
        lastError: Strings.googleCalendarFetchError(e.status, e.message),
      );
      return false;
    } catch (e) {
      state = state.copyWith(
        syncing: false,
        lastError: '${Strings.googleCalendarFailed} ($e)',
      );
      return false;
    }
  }

  Future<void> _fetchWithToken(
    String token, {
    required bool enabling,
    DateTime? center,
  }) async {
    final fetchedCalendars = await _store.listCalendars(token);
    final existingById = {for (final c in state.calendars) c.id: c};
    final mergedCalendars = [
      for (final cal in fetchedCalendars)
        existingById.containsKey(cal.id)
            ? cal.copyWith(selected: existingById[cal.id]!.selected)
            : cal.copyWith(selected: !cal.isDefaultUnchecked),
    ];

    final today = ref.read(todayProvider);
    final baseStart = today.subtract(const Duration(days: _pastPaddingDays));
    final baseEnd = today.add(const Duration(days: _futurePaddingDays));
    var wStart =
        state.windowStart == null || baseStart.isBefore(state.windowStart!)
        ? baseStart
        : state.windowStart!;
    var wEnd = state.windowEnd == null || baseEnd.isAfter(state.windowEnd!)
        ? baseEnd
        : state.windowEnd!;
    if (center != null) {
      final cStart = DateTime.utc(
        center.year,
        center.month,
        1,
      ).subtract(const Duration(days: _pastPaddingDays));
      final cEnd = DateTime.utc(
        center.year,
        center.month + 1,
        1,
      ).add(const Duration(days: 65));
      if (cStart.isBefore(wStart)) wStart = cStart;
      if (cEnd.isAfter(wEnd)) wEnd = cEnd;
    }

    final collected = <GoogleCalendarEvent>[];
    for (final cal in mergedCalendars) {
      if (!cal.selected) continue;
      final list = await _store.listEvents(
        token,
        calendar: cal,
        timeMin: wStart,
        timeMax: wEnd,
      );
      collected.addAll(list);
    }
    collected.sort(compareGoogleEvents);

    final now = ref.read(clockProvider)().toUtc();
    final next = GoogleCalendarState(
      enabled: state.enabled || enabling,
      calendars: mergedCalendars,
      events: collected,
      syncing: false,
      lastSyncedAt: now,
      sessionExpired: false,
      lastError: null,
      windowStart: wStart,
      windowEnd: wEnd,
    );
    await _persist(next);
    state = next;
  }

  /// Đảm bảo cửa sổ cache bao phủ tháng [monthStart]; nếu ngoài vùng đã tải
  /// thì âm thầm gọi làm mới ở nền.
  Future<void> ensureWindow(DateTime monthStart) async {
    if (!state.enabled || state.syncing) return;
    final start = DateTime.utc(monthStart.year, monthStart.month, 1);
    final end = DateTime.utc(monthStart.year, monthStart.month + 1, 1);
    final covered =
        state.windowStart != null &&
        state.windowEnd != null &&
        !start.isBefore(state.windowStart!) &&
        !end.isAfter(state.windowEnd!);
    if (covered) return;
    await refresh(interactive: false, center: start);
  }

  /// Bật/tắt một lịch con trong Calendar Picker và lưu cache ngay.
  Future<void> toggleCalendar(String calendarId) async {
    var turnedOn = false;
    final updated = [
      for (final c in state.calendars)
        if (c.id == calendarId)
          (() {
            turnedOn = !c.selected;
            return c.copyWith(selected: !c.selected);
          })()
        else
          c,
    ];
    final next = state.copyWith(calendars: updated);
    await _persist(next);
    state = next;
    if (turnedOn && state.enabled) {
      final hasCached = state.events.any((e) => e.calendarId == calendarId);
      if (!hasCached) {
        unawaited(refresh(interactive: false));
      }
    }
  }

  /// Ngắt kết nối Google Calendar và xóa toàn bộ cache cục bộ.
  Future<void> disconnect() async {
    await _box.clear();
    state = const GoogleCalendarState();
  }
}

/// Notifier nguồn cho Google Calendar (WidgetUpdater nghe trực tiếp — E019).
final googleCalendarProvider =
    NotifierProvider<GoogleCalendarNotifier, GoogleCalendarState>(
      GoogleCalendarNotifier.new,
    );

/// Danh sách sự kiện Google Calendar đang hiển thị (đã lọc theo lịch tick chọn).
final activeGoogleEventsProvider = Provider<List<GoogleCalendarEvent>>(
  (ref) => ref.watch(googleCalendarProvider).visibleEvents,
);
