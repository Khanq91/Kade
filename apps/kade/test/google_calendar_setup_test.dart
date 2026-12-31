// Kiểm tra tích hợp nền tảng Google Calendar (S1/S2/S5/S6):
// - FakeGoogleCalendarStore, tự bỏ tick lịch Holidays VN & Contacts khi kết nối lần đầu
// - Giữ cache Hive cũ và bật sessionExpired khi 401
// - Cờ KADE_ENABLE_GCAL=false ẩn hoàn toàn UI Google Calendar; =true hiện đủ 5 chip & card
// - SyncTrigger tự refresh Google Calendar im lặng khi resume ≥ 15 phút
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kade/core/strings.dart';
import 'package:kade/data/google_calendar_provider.dart';
import 'package:kade/data/models/google_calendar_models.dart';
import 'package:kade/data/sync/auth_provider.dart';
import 'package:kade/data/sync/sync_trigger.dart';

import 'test_app.dart';

void main() {
  final today = DateTime.utc(2027, 2, 6);

  GoogleCalendarMeta primaryCal() => const GoogleCalendarMeta(
    id: 'a@gmail.com',
    summary: 'Lịch chính',
    backgroundColor: '#039BE5',
    primary: true,
    accessRole: 'owner',
  );

  GoogleCalendarMeta vnHolidayCal() => const GoogleCalendarMeta(
    id: 'vi.vietnamese#holiday@group.v.calendar.google.com',
    summary: 'Ngày lễ tại Việt Nam',
    backgroundColor: '#0B8043',
  );

  GoogleCalendarMeta contactsCal() => const GoogleCalendarMeta(
    id: 'addressbook#contacts@group.v.calendar.google.com',
    summary: 'Sinh nhật',
    backgroundColor: '#8E24AA',
  );

  GoogleCalendarEvent sampleEvent() => GoogleCalendarEvent(
    id: 'g1',
    calendarId: 'a@gmail.com',
    title: 'Họp Sprint',
    calendarSummary: 'Lịch chính',
    colorHex: '#039BE5',
    isAllDay: false,
    startUtc: DateTime(2027, 2, 6, 9, 0).toUtc(),
    endUtc: DateTime(2027, 2, 6, 10, 30).toUtc(),
    htmlLink: 'https://calendar.google.com/event?eid=g1',
  );

  test(
    'connect tự bỏ tick Holidays VN & Contacts, lưu cache Hive offline-first và giữ cache khi 401',
    () async {
      final auth = FakeGoogleAuth()..calendarSilentToken = 'gcal-tok-1';
      final store = FakeGoogleCalendarStore()
        ..calendars = [primaryCal(), vnHolidayCal(), contactsCal()]
        ..eventsByCalendar = {
          'a@gmail.com': [sampleEvent()],
        };
      final gcalBox = await memoryGoogleCalendarBox();
      final settingsBox = await memorySettingsBox();

      final c = ProviderContainer.test(
        overrides: await testOverrides(
          googleAuth: auth,
          googleCalendarStore: store,
          googleCalendarBox: gcalBox,
          settingsBox: settingsBox,
          today: today,
          enableGoogleCalendar: true,
        ),
      );
      await c.read(authProvider.notifier).signIn();
      final ok = await c.read(googleCalendarProvider.notifier).connect();
      expect(ok, isTrue);

      final st = c.read(googleCalendarProvider);
      expect(st.enabled, isTrue);
      expect(st.sessionExpired, isFalse);
      expect(st.calendars.length, 3);
      expect(st.calendars[0].selected, isTrue);
      expect(st.calendars[1].selected, isFalse); // Holidays VN tự bỏ tick
      expect(st.calendars[2].selected, isFalse); // Contacts tự bỏ tick
      expect(st.visibleEvents.map((e) => e.title), ['Họp Sprint']);

      // Container mới cùng box Hive đọc được ngay snapshot offline (không gọi API).
      final cOffline = ProviderContainer.test(
        overrides: await testOverrides(
          googleAuth: FakeGoogleAuth(),
          googleCalendarStore: FakeGoogleCalendarStore(),
          googleCalendarBox: gcalBox,
          settingsBox: settingsBox,
          today: today,
          enableGoogleCalendar: true,
        ),
      );
      final offlineState = cOffline.read(googleCalendarProvider);
      expect(offlineState.enabled, isTrue);
      expect(offlineState.visibleEvents.map((e) => e.title), ['Họp Sprint']);

      // Token hết hạn (401) khi refresh im lặng → clearToken, sessionExpired = true,
      // và GIỮ NGUYÊN cache cũ (T9).
      store.badTokens.add('gcal-tok-1');
      auth.tokenAfterClear = null;
      final refreshed = await c
          .read(googleCalendarProvider.notifier)
          .refresh(interactive: false);
      expect(refreshed, isFalse);
      expect(auth.clearedTokens, contains('gcal-tok-1'));
      final after401 = c.read(googleCalendarProvider);
      expect(after401.sessionExpired, isTrue);
      expect(after401.visibleEvents.map((e) => e.title), ['Họp Sprint']);
    },
  );

  testTall(
    'KADE_ENABLE_GCAL=false ẩn hoàn toàn UI Google Calendar ở Settings & Upcoming',
    (tester) async {
      await tester.pumpWidget(
        await testApp(
          '/settings',
          isWeb: true,
          enableGoogleCalendar: false,
          today: today,
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('google-calendar-section')),
        findsNothing,
      );
      expect(find.text(Strings.googleCalendarSection), findsNothing);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        await testApp(
          '/upcoming',
          isWeb: true,
          enableGoogleCalendar: false,
          today: today,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(FilterChip), findsNWidgets(4));
      expect(
        find.widgetWithText(FilterChip, Strings.googleCalendarSection),
        findsNothing,
      );
    },
  );

  testTall(
    'KADE_ENABLE_GCAL=true hiện card Settings + đủ 5 chip ở Sắp tới (bấm khi chưa kết nối → gợi ý kết nối)',
    (tester) async {
      await tester.pumpWidget(
        await testApp(
          '/upcoming',
          isWeb: true,
          enableGoogleCalendar: true,
          today: today,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(FilterChip), findsNWidgets(5));
      final gcalChip = find.widgetWithText(
        FilterChip,
        Strings.googleCalendarSection,
      );
      expect(gcalChip, findsOneWidget);

      // Chưa kết nối → bấm chip Google Calendar mở dialog gợi ý kết nối.
      await tester.tap(gcalChip);
      await tester.pumpAndSettle();
      expect(
        find.text(Strings.googleCalendarPromptConnectTitle),
        findsOneWidget,
      );
      await tester.tap(find.text(Strings.googleCalendarGoToSettings));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('google-calendar-section')),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'SyncTrigger resume ≥ 15 phút tự gọi refresh Google Calendar im lặng',
    (tester) async {
      var now = DateTime(2027, 2, 6, 10, 0);
      final auth = FakeGoogleAuth()..calendarSilentToken = 'gcal-tok';
      final store = FakeGoogleCalendarStore()
        ..calendars = [primaryCal()]
        ..eventsByCalendar = {
          'a@gmail.com': [sampleEvent()],
        };
      await tester.pumpWidget(
        await testApp(
          '/2027/02',
          googleAuth: auth,
          googleCalendarStore: store,
          today: today,
          clock: () => now,
          enableGoogleCalendar: true,
        ),
      );
      await tester.pumpAndSettle();
      final c = ProviderScope.containerOf(
        tester.element(find.byType(Scaffold).first),
      );
      await c.read(authProvider.notifier).signIn();
      await c.read(googleCalendarProvider.notifier).connect();
      await tester.pumpAndSettle();
      final callsBefore = store.calls.length;

      await sendLifecycle(tester, AppLifecycleState.paused);
      now = now.add(const Duration(minutes: 20));
      await sendLifecycle(tester, AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(store.calls.length, greaterThan(callsBefore));
      // Đảm bảo không còn pending debounce timer.
      expect(c.read(syncTriggerProvider).pending, isFalse);
    },
  );
}
