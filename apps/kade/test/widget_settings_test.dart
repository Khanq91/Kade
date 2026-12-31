// Kiểm tra màn Cài đặt "Tiện ích" (Android-only, S4), quy tắc dữ liệu preview
// (S-T3), Auto-save kéo thả 3 nhóm lớn + đồng bộ DayDetail (S-T2/S-T4), ẩn hoàn
// toàn trên Web (S-T1), và Radio bật/tắt nhãn [GG] đồng bộ toàn app + Widget 4×2 (T1/T8).
import 'dart:convert';

import 'package:calendar_data/calendar_data.dart' show CalendarType;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kade/core/strings.dart';
import 'package:kade/data/google_calendar_provider.dart';
import 'package:kade/data/local/user_event_repository.dart';
import 'package:kade/data/models/event_layer.dart';
import 'package:kade/data/models/google_calendar_models.dart';
import 'package:kade/data/models/user_event.dart';
import 'package:kade/data/settings_provider.dart';
import 'package:kade/data/sync/auth_provider.dart';
import 'package:kade/data/widget_updater.dart';
import 'package:kade/features/day_detail/day_detail_screen.dart';
import 'package:kade/features/month_view/month_view_screen.dart';
import 'package:kade/features/settings/widget_settings_screen.dart';
import 'package:kade/features/shell/muzicz_dock.dart';
import 'package:kade/features/upcoming/upcoming_screen.dart';

import 'test_app.dart';

void main() {
  final today = DateTime.utc(2027, 2, 6); // Mùng 1 Tết Đinh Mùi

  GoogleCalendarMeta primaryCal() => const GoogleCalendarMeta(
    id: 'a@gmail.com',
    summary: 'Công việc',
    backgroundColor: '#039BE5',
    primary: true,
    accessRole: 'owner',
  );

  GoogleCalendarEvent googleEvent() => GoogleCalendarEvent(
    id: 'g-today',
    calendarId: 'a@gmail.com',
    title: 'Họp đầu năm',
    calendarSummary: 'Công việc',
    colorHex: '#039BE5',
    isAllDay: false,
    startUtc: DateTime(2027, 2, 6, 9, 0).toUtc(),
    endUtc: DateTime(2027, 2, 6, 10, 0).toUtc(),
    htmlLink: 'https://calendar.google.com/event?eid=g-today',
  );

  testWidgets(
    'Android màn Tiện ích: đủ 3 block, mặc định 4×2, preview theo S-T3, đổi 2×2 → kéo thả Auto-save nhảy lại 4×2 + Đã cập nhật + chọn 3/4/5',
    (tester) async {
      setViewport(tester, const Size(390, 920));
      final settingsBox = await memorySettingsBox();
      final hw = FakeHomeWidgets();
      await tester.pumpWidget(
        await testApp(
          '/settings',
          androidInterface: true,
          settingsBox: settingsBox,
          homeWidgets: hw,
          today: today,
          enableGoogleCalendar: true,
        ),
      );
      await tester.pumpAndSettle();

      // Vào màn Tiện ích từ Cài đặt Android.
      final widgetTile = find.byKey(const ValueKey('settings-widget-tile'));
      expect(widgetTile, findsOneWidget);
      await tester.tap(widgetTile);
      await tester.pumpAndSettle();

      expect(find.byType(WidgetSettingsScreen), findsOneWidget);
      expect(
        find.byKey(const ValueKey('widget-block-visualize')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('widget-block-count')), findsOneWidget);
      expect(find.byKey(const ValueKey('widget-block-order')), findsOneWidget);

      // Mặc định Visualize là 4×2.
      expect(find.byKey(const ValueKey('widget-preview-4x2')), findsOneWidget);
      expect(find.byKey(const ValueKey('widget-preview-2x2')), findsNothing);

      // Chưa bật Google Calendar → KHÔNG hiện nhóm Google trong kéo thả & preview;
      // chưa có sự kiện cá nhân thật → chèn 1 mẫu cá nhân + hiện tag "Có dữ liệu minh họa".
      expect(find.byKey(const ValueKey('priority-group-app')), findsOneWidget);
      expect(
        find.byKey(const ValueKey('priority-group-personal')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('priority-group-google')), findsNothing);
      expect(
        find.textContaining(Strings.widgetSampleGoogleTitle),
        findsNothing,
      );
      expect(find.byKey(const ValueKey('widget-sample-badge')), findsOneWidget);
      expect(find.text(Strings.widgetSamplePersonalTitle), findsOneWidget);

      // Đổi Block 2: chọn 5 rồi 3 sự kiện.
      await tester.tap(find.text(Strings.widgetUpcomingOption(5)));
      await tester.pumpAndSettle();
      expect(settingsBox.get('widgetUpcomingCount'), 5);
      await tester.tap(find.text(Strings.widgetUpcomingOption(3)));
      await tester.pumpAndSettle();
      expect(settingsBox.get('widgetUpcomingCount'), 3);

      // Đổi dropdown sang 2×2.
      await tester.tap(
        find.byKey(const ValueKey('widget-preview-size-dropdown')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text(Strings.widgetSize2x2).last);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('widget-preview-2x2')), findsOneWidget);

      // Kéo thả: đẩy nhóm "personal" lên trước "app" bằng callback onReorder
      // (tương đương thả tay trong ReorderableListView).
      final pushesBefore = hw.pushed.length;
      final reorder = tester.widget<ReorderableListView>(
        find.byKey(const ValueKey('widget-priority-reorder-list')),
      );
      reorder.onReorderItem!(1, 0);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));

      // Auto-save ngay vào Hive, Visualize tự chuyển sang 4×2 và hiện "Đã cập nhật".
      expect(settingsBox.get(EventPriorityOrderNotifier.key), [
        'personal',
        'app',
        'google',
      ]);
      expect(find.byKey(const ValueKey('widget-preview-4x2')), findsOneWidget);
      final badgeOpacity = tester.widget<AnimatedOpacity>(
        find.byKey(const ValueKey('widget-updated-badge')),
      );
      expect(badgeOpacity.opacity, 1.0);

      // Đợi debounce WidgetUpdater (~400ms) và timer badge 1.5s xong sạch.
      await tester.pump(
        widgetOrderDebounce + const Duration(milliseconds: 100),
      );
      expect(hw.pushed.length, greaterThan(pushesBefore));
      await tester.pump(const Duration(milliseconds: 1500));
      await tester.pumpAndSettle();
    },
  );

  testWidgets(
    'preview S-T3: đủ 3 nhóm thật → 100% dữ liệu thật (không hiện tag minh họa) + đồng bộ thứ tự 3 mục trong DayDetailScreen',
    (tester) async {
      setViewport(tester, const Size(390, 960));
      final eventsBox = await memoryUserEventsBox();
      await UserEventRepository(eventsBox).put(
        UserEvent(
          id: 'u-tet',
          title: 'Họp mặt gia đình',
          type: CalendarType.solar,
          day: 6,
          month: 2,
          year: 2027,
          createdAt: today,
          updatedAt: today,
        ),
      );
      final auth = FakeGoogleAuth()..calendarSilentToken = 'gcal-tok';
      final store = FakeGoogleCalendarStore()
        ..calendars = [primaryCal()]
        ..eventsByCalendar = {
          'a@gmail.com': [googleEvent()],
        };
      final settingsBox = await memorySettingsBox();
      await tester.pumpWidget(
        await testApp(
          '/settings/widget',
          androidInterface: true,
          userEventsBox: eventsBox,
          settingsBox: settingsBox,
          googleAuth: auth,
          googleCalendarStore: store,
          today: today,
          enableGoogleCalendar: true,
        ),
      );
      await tester.pumpAndSettle();
      final c = ProviderScope.containerOf(
        tester.element(find.byType(WidgetSettingsScreen)),
      );
      await c.read(authProvider.notifier).signIn();
      await c.read(googleCalendarProvider.notifier).connect();
      await tester.pumpAndSettle();

      // Cả 3 nhóm (app, personal, google) đều có dữ liệu thật → không hiện tag minh họa.
      expect(
        find.byKey(const ValueKey('priority-group-google')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('widget-sample-badge')), findsNothing);
      expect(find.textContaining('Họp mặt gia đình'), findsOneWidget);
      expect(find.textContaining('Họp đầu năm'), findsOneWidget);

      // Đổi thứ tự sang google → personal → app và kiểm tra đồng bộ DayDetailScreen.
      await c.read(eventPriorityOrderProvider.notifier).setOrder(const [
        EventPriorityGroup.google,
        EventPriorityGroup.personal,
        EventPriorityGroup.app,
      ]);
      await tester.pump(
        widgetOrderDebounce + const Duration(milliseconds: 100),
      );
      await tester.pumpAndSettle();

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        await testApp(
          '/d/2027-02-06',
          androidInterface: true,
          userEventsBox: eventsBox,
          settingsBox: settingsBox,
          googleAuth: auth,
          googleCalendarStore: store,
          today: today,
          enableGoogleCalendar: true,
        ),
      );
      await tester.pumpAndSettle();
      final c2 = ProviderScope.containerOf(
        tester.element(find.byType(DayDetailScreen)),
      );
      await c2.read(authProvider.notifier).signIn();
      await c2.read(googleCalendarProvider.notifier).connect();
      await tester.pumpAndSettle();

      final googleY = tester
          .getTopLeft(find.byKey(const ValueKey('day-detail-google-section')))
          .dy;
      final personalY = tester
          .getTopLeft(find.byKey(const ValueKey('day-detail-personal-section')))
          .dy;
      final appY = tester
          .getTopLeft(find.byKey(const ValueKey('day-detail-app-section')))
          .dy;
      expect(googleY, lessThan(personalY));
      expect(personalY, lessThan(appY));
    },
  );

  testTall('Web ẩn hoàn toàn mục Tiện ích và không có kéo thả thứ tự widget', (
    tester,
  ) async {
    await tester.pumpWidget(
      await testApp(
        '/settings',
        isWeb: true,
        androidInterface: false,
        enableGoogleCalendar: true,
        today: today,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('settings-widget-tile')), findsNothing);
    expect(find.text(Strings.widgetSettingsTitle), findsNothing);
    expect(
      find.byKey(const ValueKey('widget-priority-reorder-list')),
      findsNothing,
    );
  });

  testWidgets(
    'Radio bật/tắt nhãn [GG] đồng bộ DayTile, DayDetail, Upcoming, MuziczDock và days_json gửi Kotlin',
    (tester) async {
      setViewport(tester, const Size(390, 840));
      final settingsBox = await memorySettingsBox();
      final gcalBox = await memoryGoogleCalendarBox();
      final auth = FakeGoogleAuth()..calendarSilentToken = 'gcal-tok';
      final store = FakeGoogleCalendarStore()
        ..calendars = [primaryCal()]
        ..eventsByCalendar = {
          'a@gmail.com': [googleEvent()],
        };
      final hw = FakeHomeWidgets();

      // Đặt google ưu tiên đầu để TodayDockCard hiển thị ngay sự kiện Google.
      await settingsBox.put(EventPriorityOrderNotifier.key, [
        'google',
        'app',
        'personal',
      ]);

      Future<Widget> buildAt(String route) => testApp(
        route,
        androidInterface: true,
        settingsBox: settingsBox,
        googleCalendarBox: gcalBox,
        googleAuth: auth,
        googleCalendarStore: store,
        homeWidgets: hw,
        today: today,
        enableGoogleCalendar: true,
      );

      // Kết nối trên MonthView để nạp cache vào gcalBox.
      await tester.pumpWidget(await buildAt('/2027/02'));
      await tester.pumpAndSettle();
      final c = ProviderScope.containerOf(
        tester.element(find.byType(MonthViewScreen)),
      );
      await c.read(authProvider.notifier).signIn();
      await c.read(googleCalendarProvider.notifier).connect();
      await tester.pumpAndSettle();

      // Mặc định bật [GG]: DayTile có GG, MuziczDock có GG, days_json showGoogleBadge=true.
      final tile6 = find.byKey(const ValueKey('day-2027-02-06'));
      expect(
        find.descendant(of: tile6, matching: find.text('GG')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byType(TodayDockCard),
          matching: find.text('GG'),
        ),
        findsOneWidget,
      );
      expect(
        (jsonDecode(hw.pushed.last) as Map<String, dynamic>)['showGoogleBadge'],
        isTrue,
      );

      // Kiểm tra DayDetail hiện cặp [GG] [DL].
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(await buildAt('/d/2027-02-06'));
      await tester.pumpAndSettle();
      final gSection = find.byKey(const ValueKey('day-detail-google-section'));
      expect(
        find.descendant(of: gSection, matching: find.text('GG')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: gSection, matching: find.text('DL')),
        findsOneWidget,
      );

      // Kiểm tra Upcoming hiện cặp [GG] [DL].
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(await buildAt('/upcoming'));
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byType(UpcomingScreen),
          matching: find.text('GG'),
        ),
        findsOneWidget,
      );

      // Vào Cài đặt → Dữ liệu và đồng bộ → bấm Radio "Ẩn nhãn [GG]".
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(await buildAt('/settings/data'));
      await tester.pumpAndSettle();
      final cData = ProviderScope.containerOf(
        tester.element(find.byType(Scaffold).first),
      );
      await cData.read(authProvider.notifier).signIn();
      await tester.pumpAndSettle();

      final hideRadio = find.byKey(const ValueKey('gcal-badge-hide'));
      await tester.drag(find.byType(ListView), const Offset(0, -350));
      await tester.pumpAndSettle();
      await tester.ensureVisible(hideRadio);
      await tester.pumpAndSettle();
      await tester.tap(hideRadio);
      await tester.pumpAndSettle();
      expect(settingsBox.get(ShowGoogleBadgeNotifier.key), isFalse);
      expect(
        (jsonDecode(hw.pushed.last) as Map<String, dynamic>)['showGoogleBadge'],
        isFalse,
      );

      // Quay lại MonthView, DayDetail, Upcoming: không còn nhãn GG nữa!
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(await buildAt('/2027/02'));
      await tester.pumpAndSettle();
      expect(
        find.descendant(of: tile6, matching: find.text('GG')),
        findsNothing,
      );
      expect(
        find.descendant(
          of: find.byType(TodayDockCard),
          matching: find.text('GG'),
        ),
        findsNothing,
      );
      expect(
        find.descendant(
          of: find.byType(TodayDockCard),
          matching: find.text('DL'),
        ),
        findsOneWidget,
      );

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(await buildAt('/d/2027-02-06'));
      await tester.pumpAndSettle();
      expect(
        find.descendant(of: gSection, matching: find.text('GG')),
        findsNothing,
      );
      expect(
        find.descendant(of: gSection, matching: find.text('DL')),
        findsOneWidget,
      );

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(await buildAt('/upcoming'));
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byType(UpcomingScreen),
          matching: find.text('GG'),
        ),
        findsNothing,
      );
    },
  );
}
