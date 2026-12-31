// Đẩy dữ liệu widget (plan §5.2, bước 17 + S3): lúc start, khi các Notifier
// nguồn đổi (sự kiện, Google Calendar, lớp hiển thị, theme, số sự kiện, thứ tự
// ưu tiên, cờ nhãn [GG], overrides), khi resume. Hẹn native vẽ lại lúc 00:00:05
// mỗi ngày trong 35 ngày. Chạm widget → mở route trong URI `kade://open/<route>`.
import 'dart:async';
import 'dart:convert';
import 'dart:developer';

import 'package:calendar_data/calendar_data.dart' show YearOverrides;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme/kade_palette.dart';
import '../platform/home_widgets.dart';
import 'google_calendar_provider.dart';
import 'models/event_layer.dart';
import 'models/user_event.dart';
import 'remote/remote_config_provider.dart';
import 'settings_provider.dart';
import 'sync/sync_trigger.dart';
import 'upcoming_provider.dart';
import 'user_events_provider.dart';
import 'widget_data.dart';

/// Độ trễ debounce khi kéo thả thứ tự ưu tiên trên màn Tiện ích (~400ms, T3).
const widgetOrderDebounce = Duration(milliseconds: 400);

/// Route trong URI widget (`kade://open/d/2027-02-06` → `/d/2027-02-06`);
/// null nếu không có URI / không có path.
String? widgetRouteOf(Uri? uri) {
  if (uri == null) return null;
  final path = uri.path;
  return path.isEmpty || path == '/' ? null : path;
}

/// 00:00:05 giờ máy của [count] ngày kế tiếp sau [now].
List<DateTime> nextMidnights(DateTime now, int count) => [
  for (var i = 1; i <= count; i++)
    DateTime(now.year, now.month, now.day + i, 0, 0, 5),
];

class WidgetUpdater {
  WidgetUpdater(this._ref) {
    // Nghe trực tiếp các Notifier nguồn (KHÔNG nghe provider dẫn xuất — E019).
    _ref.listen<List<UserEvent>>(userEventsProvider, (_, _) => push());
    _ref.listen<GoogleCalendarState>(googleCalendarProvider, (_, _) => push());
    _ref.listen<Set<EventLayer>>(layersProvider, (_, _) => push());
    _ref.listen<String>(themeIdProvider, (_, _) => push());
    _ref.listen<bool?>(darkModeProvider, (_, _) => push());
    _ref.listen<int>(widgetUpcomingCountProvider, (_, _) => push());
    _ref.listen<List<EventPriorityGroup>>(
      eventPriorityOrderProvider,
      (_, _) => _scheduleOrderPush(),
    );
    _ref.listen<bool>(showGoogleBadgeProvider, (_, _) => push());
    _ref.listen<YearOverrides?>(
      remoteConfigProvider.select((s) => s.value?.overrides),
      (_, _) => push(),
    );
    _ref.onDispose(() {
      _orderDebounce?.cancel();
      _clicks?.cancel();
    });
  }

  final Ref _ref;
  StreamSubscription<Uri?>? _clicks;
  Timer? _orderDebounce;
  Future<void> _chain = Future.value();

  /// Số lần đẩy và dữ liệu gần nhất (test).
  int pushes = 0;
  WidgetData? last;

  HomeWidgets get _hw => _ref.read(homeWidgetsProvider);

  void _scheduleOrderPush() {
    _orderDebounce?.cancel();
    _orderDebounce = Timer(widgetOrderDebounce, () {
      unawaited(push());
    });
  }

  /// Lúc app start: nghe chạm widget, mở route nếu app được mở từ widget,
  /// đẩy dữ liệu lần đầu.
  Future<void> start(void Function(String route) open) async {
    _clicks = _hw.clicks.listen((uri) {
      final route = widgetRouteOf(uri);
      if (route != null) open(route);
    });
    try {
      final route = widgetRouteOf(await _hw.initialLaunch());
      if (route != null) open(route);
    } catch (e) {
      log('initialLaunch lỗi: $e', name: 'kade.widget');
    }
    await push();
  }

  /// Ghi dữ liệu hiện tại + hẹn vẽ lại; các lần đẩy chạy tuần tự.
  Future<void> push() {
    _orderDebounce?.cancel();
    _chain = _chain.then((_) => _run());
    return _chain;
  }

  Future<void> _run() async {
    final now = _ref.read(clockProvider)();
    // Tính thẳng từ nguồn (không đọc widgetDataProvider — E019).
    final data = computeWidgetData(
      today: _ref.read(todayProvider),
      events: _ref.read(userEventsProvider),
      overrides:
          _ref.read(remoteConfigProvider).value?.overrides ??
          YearOverrides.empty,
      layers: _ref.read(layersProvider),
      googleEvents: _ref.read(googleCalendarProvider).visibleEvents,
      priorityOrder: _ref.read(effectiveEventPriorityOrderProvider),
      showGoogleBadge: _ref.read(showGoogleBadgeProvider),
      generatedAt: now,
    );
    last = data;
    pushes++;
    try {
      final palette = kadePaletteById(_ref.read(themeIdProvider));
      final darkOverride = _ref.read(darkModeProvider);
      final payload = data.toJson()
        ..['upcomingLimit'] = _ref.read(widgetUpcomingCountProvider)
        ..['theme'] = {
          'mode': switch (darkOverride) {
            true => 'dark',
            false => 'light',
            null => 'system',
          },
          'light': _widgetColors(palette.light),
          'dark': _widgetColors(palette.dark),
        };
      await _hw.push(jsonEncode(payload), nextMidnights(now, data.days.length));
    } catch (e) {
      log('đẩy widget lỗi: $e', name: 'kade.widget');
    }
  }
}

Map<String, int> _widgetColors(KadeColorSet colors) => {
  'ac': colors.ac.toARGB32(),
  'sf': colors.sf.toARGB32(),
  'tx': colors.tx.toARGB32(),
  'mu': colors.mu.toARGB32(),
  'acT': colors.acT.toARGB32(),
  'on': colors.on.toARGB32(),
  'bT': colors.bT.toARGB32(),
  'offT': colors.offT.toARGB32(),
};

/// Tạo lúc app start (`AppLifecycle`), giữ sống.
final widgetUpdaterProvider = Provider<WidgetUpdater>(WidgetUpdater.new);
