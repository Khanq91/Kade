import 'package:calendar_data/calendar_data.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kade/core/effects/depth_page_transition.dart';
import 'package:kade/core/strings.dart';
import 'package:kade/data/local/user_event_repository.dart';
import 'package:kade/data/models/user_event.dart';
import 'package:kade/features/day_detail/day_detail_screen.dart';
import 'package:kade/features/settings/theme_screen.dart';
import 'package:kade/features/shell/muzicz_dock.dart';
import 'package:kade/features/shell/snap_rail_navigation_bar.dart';
import 'package:kade/features/upcoming/upcoming_screen.dart';

import 'test_app.dart';

void main() {
  testWidgets(
    'Android mở các nhóm Cài đặt bằng Depth và giữ Nhắc nhở khi danh sách trống',
    (tester) async {
      setViewport(tester, const Size(360, 720));
      await tester.pumpWidget(
        await testApp(
          '/settings',
          androidInterface: true,
          today: DateTime.utc(2027, 2, 6),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(Strings.syncSection), findsNothing);
      expect(find.text(Strings.remindSection), findsNothing);
      await tester.tap(find.text(Strings.dataSyncTitle));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));
      final depth = tester.widgetList<DepthPageTransition>(
        find.byType(DepthPageTransition),
      );
      expect(depth.any((view) => view.animation.isAnimating), isTrue);
      expect(depth.any((view) => view.secondaryAnimation.isAnimating), isTrue);
      await tester.pumpAndSettle();
      expect(find.text(Strings.syncSection), findsOneWidget);
      expect(find.text(Strings.backupSection), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      await tester.tap(find.text(Strings.myEvents));
      await tester.pumpAndSettle();
      expect(find.text(Strings.remindSection), findsOneWidget);
      expect(find.text(Strings.noUserEvents), findsOneWidget);
      expect(
        tester.getTopLeft(find.text(Strings.remindSection)).dy,
        lessThan(tester.getTopLeft(find.text(Strings.noUserEvents)).dy),
      );
    },
  );

  testWidgets('Android ghép xem trước, lan màu từ nút Tối và lưu kiểu dock', (
    tester,
  ) async {
    setViewport(tester, const Size(360, 740));
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    final settings = await memorySettingsBox();
    await tester.pumpWidget(
      await testApp(
        '/settings',
        androidInterface: true,
        settingsBox: settings,
        today: DateTime.utc(2027, 2, 6),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(Strings.themeTitle));
    await tester.pumpAndSettle();

    final card = find.byKey(const ValueKey('palette-preview-card'));
    expect(
      find.descendant(
        of: card,
        matching: find.byKey(const ValueKey('theme-mint')),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: card,
        matching: find.text(Strings.themePreview.toUpperCase()),
      ),
      findsOneWidget,
    );
    await tester.ensureVisible(find.text(Strings.themeDark));
    await tester.tap(find.text(Strings.themeDark));
    await tester.pump();
    expect(find.byType(RawImage), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.byType(RawImage), findsNothing);
    expect(settings.get('darkMode'), true);
    expect(
      Theme.of(tester.element(find.byType(ThemeScreen))).brightness,
      Brightness.dark,
    );

    final compact = find.text(Strings.navigationCompact);
    await tester.ensureVisible(compact);
    await tester.tap(compact);
    await tester.pumpAndSettle();
    expect(settings.get('dockStyle'), 'compact');

    final fancy = find.text(Strings.graphicsFancy);
    await tester.ensureVisible(fancy);
    await tester.tap(fancy);
    await tester.pump();
    expect(settings.get('graphicsMode'), 'fancy');
    await tester.binding.handlePopRoute();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump();
    expect(find.byType(MuziczCompactBar), findsOneWidget);
    expect(find.byType(TodayDockCard), findsOneWidget);
    expect(
      tester.widget<TodayDockCard>(find.byType(TodayDockCard)).glass,
      isTrue,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Android mở thẻ ở dock Đầy đủ, vuốt qua mục cá nhân và mở đúng tab/trang',
    (tester) async {
      setViewport(tester, const Size(360, 640));
      final date = DateTime.utc(2027, 2, 6);
      final events = await memoryUserEventsBox();
      await UserEventRepository(events).put(
        UserEvent(
          id: 'today-personal',
          title: 'Hẹn cá nhân',
          type: CalendarType.solar,
          day: date.day,
          month: date.month,
          year: date.year,
          createdAt: date,
          updatedAt: date,
        ),
      );
      await tester.pumpWidget(
        await testApp(
          '/2027/02',
          androidInterface: true,
          today: date,
          userEventsBox: events,
        ),
      );
      expect(find.byType(TodayDockCard), findsNothing);
      await tester.pumpAndSettle();
      final dock = find.byType(TodayDockCard);
      final card = tester.widget<TodayDockCard>(dock);
      expect(find.byType(SnapRailNavigationBar), findsOneWidget);
      expect(card.items.first.type, CalendarType.lunar);
      expect(card.items.last.title, 'Hẹn cá nhân');
      expect(
        find.descendant(of: dock, matching: find.text('${card.items.length}')),
        findsOneWidget,
      );
      final swipe = find.descendant(of: dock, matching: find.byType(PageView));
      for (var i = 1; i < card.items.length; i++) {
        await tester.fling(swipe, const Offset(-180, 0), 600);
        await tester.pumpAndSettle();
      }
      final personal = find.descendant(
        of: dock,
        matching: find.text('Hẹn cá nhân'),
      );
      expect(personal.hitTestable(), findsOneWidget);
      await tester.tap(personal);
      await tester.pumpAndSettle();
      expect(
        tester.widget<DayDetailScreen>(find.byType(DayDetailScreen)).date,
        date,
      );
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip(Strings.openUpcoming));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 80));
      expect(tester.getTopLeft(find.byType(UpcomingScreen)).dx, greaterThan(0));
      await tester.pumpAndSettle();
      expect(find.byType(UpcomingScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
