// Cài đặt người dùng trong box `settings` (key-value). Bước 8: lớp hiển thị
// của "Sắp tới" (plan §3.6); bước 14: cảnh báo lưu trữ web. Các cài đặt sau
// (nhắc trước N ngày) thêm ở đây.
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_ce/hive.dart';
import 'package:uuid/uuid.dart';

import '../core/android_interface.dart';
import '../core/env.dart';
import 'models/event_layer.dart';

/// Đang chạy trên web; test override để bật phần chỉ có trên web.
final platformIsWebProvider = Provider<bool>((_) => kIsWeb);

/// Cờ tính năng Google Calendar (S-T5, mặc định đọc từ `Env.enableGoogleCalendar`).
/// Test override để bật/tắt UI Google Calendar trong cùng phiên test.
final enableGoogleCalendarProvider = Provider<bool>(
  (_) => Env.enableGoogleCalendar,
);

/// Cảnh báo một lần trên web "Dữ liệu lưu trên trình duyệt này…" (plan §4.4):
/// `true` = còn phải hiện. [dismiss] ghi cờ vào box settings.
class WebNoticeNotifier extends Notifier<bool> {
  static const key = 'webNoticeDismissed';

  @override
  bool build() =>
      ref.watch(platformIsWebProvider) &&
      ref.watch(settingsBoxProvider).get(key) != true;

  Future<void> dismiss() async {
    state = false;
    await ref.read(settingsBoxProvider).put(key, true);
  }
}

/// Có hiện cảnh báo lưu trữ web không.
final webNoticeProvider = NotifierProvider<WebNoticeNotifier, bool>(
  WebNoticeNotifier.new,
);

/// "Nhắc lễ trước N ngày" (plan §3.8, §5.1): 0 = không nhắc; mặc định 7.
class HolidayRemindDaysNotifier extends Notifier<int> {
  static const key = 'holidayRemindDays';
  static const defaultDays = 7;
  static const options = [0, 1, 3, 7, 14];

  @override
  int build() {
    final raw = ref.watch(settingsBoxProvider).get(key);
    return raw is int ? raw : defaultDays;
  }

  Future<void> set(int days) async {
    state = days;
    await ref.read(settingsBoxProvider).put(key, days);
  }
}

/// Số ngày nhắc trước ngày nghỉ lễ.
final holidayRemindDaysProvider =
    NotifierProvider<HolidayRemindDaysNotifier, int>(
      HolidayRemindDaysNotifier.new,
    );

/// Bộ màu pastel đang chọn (redesign Phase 0, D039): lưu key `themeId`
/// trong box settings; mặc định `'hong'` (Hồng phấn — người dùng chốt
/// trong REDESIGN_PLAN.md).
class ThemeIdNotifier extends Notifier<String> {
  static const key = 'themeId';
  static const defaultId = 'hong';

  @override
  String build() {
    final raw = ref.watch(settingsBoxProvider).get(key);
    return raw is String ? raw : defaultId;
  }

  Future<void> set(String id) async {
    state = id;
    await ref.read(settingsBoxProvider).put(key, id);
  }
}

/// Bộ màu pastel đang chọn (id trong `kadePalettes`, `core/theme/kade_palette.dart`).
final themeIdProvider = NotifierProvider<ThemeIdNotifier, String>(
  ThemeIdNotifier.new,
);

/// Ép Sáng/Tối (redesign Phase 0, D039): `true`/`false` = ép, `null` =
/// theo hệ thống (mặc định). Lưu key `darkMode` trong box settings; `null`
/// xóa key thay vì ghi giá trị null (Hive không phân biệt tốt kiểu null).
class DarkModeNotifier extends Notifier<bool?> {
  static const key = 'darkMode';

  @override
  bool? build() {
    final raw = ref.watch(settingsBoxProvider).get(key);
    return raw is bool ? raw : null;
  }

  Future<void> set(bool? dark) async {
    state = dark;
    final box = ref.read(settingsBoxProvider);
    if (dark == null) {
      await box.delete(key);
    } else {
      await box.put(key, dark);
    }
  }
}

/// Ép Sáng/Tối; `null` = theo hệ thống.
final darkModeProvider = NotifierProvider<DarkModeNotifier, bool?>(
  DarkModeNotifier.new,
);

/// Mức đồ họa của giao diện. `fancy` bật particle toàn app và liquid glass
/// cho bottom nav; mặc định `normal` để ưu tiên pin/hiệu năng.
enum GraphicsMode { normal, fancy }

class GraphicsModeNotifier extends Notifier<GraphicsMode> {
  static const key = 'graphicsMode';

  @override
  GraphicsMode build() {
    final raw = ref.watch(settingsBoxProvider).get(key);
    return GraphicsMode.values.firstWhere(
      (mode) => mode.name == raw,
      orElse: () => GraphicsMode.normal,
    );
  }

  Future<void> set(GraphicsMode mode) async {
    state = mode;
    await ref.read(settingsBoxProvider).put(key, mode.name);
  }
}

final graphicsModeProvider =
    NotifierProvider<GraphicsModeNotifier, GraphicsMode>(
      GraphicsModeNotifier.new,
    );

/// Box `settings` (đã mở) — override trong `main()`; test dùng box in-memory.
enum DockStyle { full, compact }

class DockStyleNotifier extends Notifier<DockStyle> {
  static const key = 'dockStyle';

  @override
  DockStyle build() => ref.watch(settingsBoxProvider).get(key) == 'compact'
      ? DockStyle.compact
      : DockStyle.full;

  Future<void> set(DockStyle style) async {
    state = style;
    await ref.read(settingsBoxProvider).put(key, style.name);
  }
}

final dockStyleProvider = NotifierProvider<DockStyleNotifier, DockStyle>(
  DockStyleNotifier.new,
);

/// Số sự kiện tiếp theo hiển thị trên widget 4×2 Android (3, 4 hoặc 5);
/// mặc định 4.
class WidgetUpcomingCountNotifier extends Notifier<int> {
  static const key = 'widgetUpcomingCount';
  static const defaultCount = 4;
  static const options = [3, 4, 5];

  @override
  int build() {
    final raw = ref.watch(settingsBoxProvider).get(key);
    return raw is int && options.contains(raw) ? raw : defaultCount;
  }

  Future<void> set(int count) async {
    if (!options.contains(count)) return;
    state = count;
    await ref.read(settingsBoxProvider).put(key, count);
  }
}

/// Số sự kiện tiếp theo trên widget 4×2 Android.
final widgetUpcomingCountProvider =
    NotifierProvider<WidgetUpcomingCountNotifier, int>(
      WidgetUpcomingCountNotifier.new,
    );

/// Thứ tự ưu tiên 3 nhóm sự kiện lớn (T3 / S-T2 / S-T4):
/// mặc định `app → personal → google`. Chỉ tùy biến trên Android (màn Tiện ích);
/// Web luôn dùng mặc định [defaultOrder]. Auto-save ngay khi kéo thả.
class EventPriorityOrderNotifier extends Notifier<List<EventPriorityGroup>> {
  static const key = 'eventPriorityOrder';
  static const defaultOrder = [
    EventPriorityGroup.app,
    EventPriorityGroup.personal,
    EventPriorityGroup.google,
  ];

  @override
  List<EventPriorityGroup> build() {
    final raw = ref.watch(settingsBoxProvider).get(key);
    if (raw is! List) return List<EventPriorityGroup>.of(defaultOrder);
    final parsed = <EventPriorityGroup>[];
    for (final item in raw) {
      for (final g in EventPriorityGroup.values) {
        if (g.name == item && !parsed.contains(g)) {
          parsed.add(g);
        }
      }
    }
    for (final g in defaultOrder) {
      if (!parsed.contains(g)) parsed.add(g);
    }
    return parsed;
  }

  /// Ghi thẳng thứ tự mới (Auto-save ngay vào box `settings`).
  Future<void> setOrder(List<EventPriorityGroup> order) async {
    final normalized = <EventPriorityGroup>[
      for (final g in order)
        if (EventPriorityGroup.values.contains(g)) g,
    ];
    for (final g in defaultOrder) {
      if (!normalized.contains(g)) normalized.add(g);
    }
    state = normalized;
    await ref.read(settingsBoxProvider).put(key, [
      for (final g in normalized) g.name,
    ]);
  }

  /// Đổi vị trí trên tập con hiển thị (vd. chỉ 2 nhóm khi chưa bật Google
  /// Calendar) rồi ánh xạ lại về đủ 3 nhóm và Auto-save ngay.
  /// [newIndex] theo quy ước `ReorderableListView.onReorderItem` (đã trừ phần
  /// tử bị rút ở [oldIndex]).
  Future<void> reorderVisible(
    List<EventPriorityGroup> visible,
    int oldIndex,
    int newIndex,
  ) async {
    if (oldIndex < 0 || oldIndex >= visible.length) return;
    if (newIndex < 0 || newIndex >= visible.length || newIndex == oldIndex) {
      return;
    }
    final moved = List<EventPriorityGroup>.of(visible);
    final item = moved.removeAt(oldIndex);
    moved.insert(newIndex, item);
    final hidden = [
      for (final g in state)
        if (!moved.contains(g)) g,
    ];
    await setOrder([...moved, ...hidden]);
  }
}

/// Thứ tự ưu tiên 3 nhóm lớn (Notifier nguồn cho WidgetUpdater — E019).
final eventPriorityOrderProvider =
    NotifierProvider<EventPriorityOrderNotifier, List<EventPriorityGroup>>(
      EventPriorityOrderNotifier.new,
    );

/// Thứ tự ưu tiên thực tế áp dụng trên UI/Widget: Android dùng thứ tự người
/// dùng đã kéo thả; Web luôn giữ mặc định `app → personal → google` (S-T1).
final effectiveEventPriorityOrderProvider = Provider<List<EventPriorityGroup>>(
  (ref) => ref.watch(androidInterfaceProvider)
      ? ref.watch(eventPriorityOrderProvider)
      : EventPriorityOrderNotifier.defaultOrder,
);

/// Bật/tắt nhãn `[GG]` toàn cục (T1 / T8): mặc định `true` (Hiện nhãn `[GG]`).
class ShowGoogleBadgeNotifier extends Notifier<bool> {
  static const key = 'showGoogleBadge';

  @override
  bool build() {
    final raw = ref.watch(settingsBoxProvider).get(key);
    return raw is bool ? raw : true;
  }

  Future<void> set(bool show) async {
    state = show;
    await ref.read(settingsBoxProvider).put(key, show);
  }
}

/// Có hiển thị nhãn `[GG]` cho sự kiện Google Calendar hay không (Notifier nguồn).
final showGoogleBadgeProvider = NotifierProvider<ShowGoogleBadgeNotifier, bool>(
  ShowGoogleBadgeNotifier.new,
);

final settingsBoxProvider = Provider<Box<dynamic>>(
  (ref) => throw UnimplementedError(
    'settingsBoxProvider phải được override trong ProviderScope',
  ),
);

/// Lớp đang bật; lưu key `layers` = danh sách tên enum. Mặc định bật hết.
class LayersNotifier extends Notifier<Set<EventLayer>> {
  static const key = 'layers';

  @override
  Set<EventLayer> build() {
    final raw = ref.watch(settingsBoxProvider).get(key);
    if (raw is! List) return EventLayer.values.toSet();
    return {
      for (final v in raw)
        for (final l in EventLayer.values)
          if (l.name == v) l,
    };
  }

  /// Bật ↔ tắt một lớp, ghi ngay vào box.
  Future<void> toggle(EventLayer layer) async {
    final next = {...state};
    if (!next.remove(layer)) next.add(layer);
    state = next;
    await ref.read(settingsBoxProvider).put(key, [
      for (final l in next) l.name,
    ]);
  }
}

/// Lớp sự kiện đang bật ở "Sắp tới".
final layersProvider = NotifierProvider<LayersNotifier, Set<EventLayer>>(
  LayersNotifier.new,
);

/// Mã thiết bị cho `SyncEnvelope.deviceId` (bước 9/12): uuid v4 sinh một lần,
/// lưu key `deviceId` trong box settings.
final deviceIdProvider = Provider<String>((ref) {
  final box = ref.watch(settingsBoxProvider);
  final saved = box.get('deviceId');
  if (saved is String && saved.isNotEmpty) return saved;
  final id = const Uuid().v4();
  box.put('deviceId', id);
  return id;
});
