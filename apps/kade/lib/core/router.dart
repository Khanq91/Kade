// go_router (plan §4.1): `/` → tháng hiện tại, `/YYYY/MM` (`?lunar=1` = đang
// duyệt theo tháng âm, D033), `/d/YYYY-MM-DD` (dialog khi ≥ 1024 và mở từ
// trong app; trang riêng khi < 1024 hoặc mở thẳng URL vì dưới dialog không có
// gì), `/upcoming`, `/convert`, `/settings`, `/events`. Giữ hash URL (D033).
import 'package:calendar_data/calendar_data.dart' show parseIsoDate;
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../features/converter/converter_screen.dart';
import '../features/day_detail/day_detail_screen.dart';
import '../features/day_detail/dock_day_transition.dart';
import '../features/month_view/month_view_screen.dart';
import '../features/settings/settings_screen.dart';
import '../features/settings/theme_screen.dart';
import '../features/settings/widget_settings_screen.dart';
import '../features/shell/app_shell.dart';
import '../features/upcoming/upcoming_screen.dart';
import '../features/user_events/user_event_form_screen.dart';
import '../features/user_events/user_events_screen.dart';
import 'android_interface.dart';
import 'breakpoints.dart';
import 'effects/depth_page_transition.dart';
import 'formats.dart';
import 'theme/kade_theme_extension.dart';

/// `/2027/02`, hoặc `/2027/02?lunar=1` khi duyệt theo tháng âm.
String monthPath(int year, int month, {bool lunar = false}) =>
    '/$year/${month.toString().padLeft(2, '0')}${lunar ? '?lunar=1' : ''}';

/// `/d/2027-02-06`.
String dayPath(DateTime d) => '/d/${isoDate(d)}';

/// `extra` khi mở DayDetail từ trong app: cho phép hiện dạng dialog (≥ 1024).
/// Mở thẳng URL không có extra → trang riêng.
const dayDetailFromApp = 'from-app';
const dayDetailReplacement = 'replace-day';

/// Mở chi tiết ngày [date] từ trong app (push, giữ stack về tháng).
void openDay(BuildContext context, DateTime date) =>
    context.push(dayPath(date), extra: dayDetailFromApp);

/// Mở chi tiết hôm nay từ dock với hình học và thao tác đóng riêng.
void openDockDay(
  BuildContext context,
  DateTime date,
  DockDayEntrance entrance,
) => context.push(dayPath(date), extra: entrance);

String _currentMonthPath() {
  final n = DateTime.now();
  return monthPath(n.year, n.month);
}

(int, int)? _parseMonth(GoRouterState state) {
  final y = int.tryParse(state.pathParameters['year'] ?? '');
  final m = int.tryParse(state.pathParameters['month'] ?? '');
  if (y == null || m == null || y < 1 || y > 9999 || m < 1 || m > 12) {
    return null;
  }
  return (y, m);
}

/// Page bọc [DialogRoute] để go_router hiện một route dạng dialog.
class DialogPage<T> extends Page<T> {
  const DialogPage({required this.builder, super.key});

  final WidgetBuilder builder;

  @override
  Route<T> createRoute(BuildContext context) =>
      DialogRoute<T>(context: context, settings: this, builder: builder);
}

/// Tạo router; [initialLocation] để test mở thẳng một route.
GoRouter createRouter({String? initialLocation, bool? androidInterface}) {
  final android = androidInterface ?? isKadeAndroid;
  final rootKey = GlobalKey<NavigatorState>();

  Page<void> fullPage(
    GoRouterState state,
    Widget child, {
    bool animate = true,
  }) {
    return android
        ? _depthPage(state, child, animate: animate, coverBackground: true)
        : MaterialPage<void>(key: state.pageKey, child: child);
  }

  final branches = [
    StatefulShellBranch(
      initialLocation: _currentMonthPath(),
      routes: [
        GoRoute(
          path: '/:year/:month',
          redirect: (_, state) =>
              _parseMonth(state) == null ? _currentMonthPath() : null,
          builder: (_, state) {
            final (y, m) = _parseMonth(state)!;
            return MonthViewScreen(
              year: y,
              month: m,
              lunar: state.uri.queryParameters['lunar'] == '1',
            );
          },
        ),
      ],
    ),
    StatefulShellBranch(
      routes: [
        GoRoute(path: '/upcoming', builder: (_, _) => const UpcomingScreen()),
      ],
    ),
    StatefulShellBranch(
      routes: [
        GoRoute(path: '/convert', builder: (_, _) => const ConverterScreen()),
      ],
    ),
    StatefulShellBranch(
      routes: [
        GoRoute(path: '/settings', builder: (_, _) => const SettingsScreen()),
      ],
    ),
  ];
  return GoRouter(
    navigatorKey: rootKey,
    initialLocation: initialLocation,
    routes: [
      GoRoute(path: '/', redirect: (_, _) => _currentMonthPath()),
      // Khai báo trước shell để `/d/…` không bị `/:year/:month` bắt.
      GoRoute(
        path: '/d/:date',
        parentNavigatorKey: rootKey,
        redirect: (_, state) =>
            parseIsoDate(state.pathParameters['date'] ?? '') == null
            ? _currentMonthPath()
            : null,
        pageBuilder: (context, state) {
          final date = parseIsoDate(state.pathParameters['date']!)!;
          final extra = state.extra;
          if (android && extra is DockDayEntrance) {
            return DockDayPage(
              key: state.pageKey,
              entrance: extra,
              reduceMotion: MediaQuery.disableAnimationsOf(context),
              child: DayDetailScreen(date: date, dockEntrance: extra),
            );
          }
          final asDialog =
              (state.extra == dayDetailFromApp ||
                  state.extra == dayDetailReplacement) &&
              layoutOf(MediaQuery.sizeOf(context).width) == AppLayout.wide;
          if (!asDialog) {
            return fullPage(
              state,
              DayDetailScreen(date: date),
              animate: state.extra == dayDetailFromApp,
            );
          }
          return DialogPage(
            key: state.pageKey,
            builder: (_) => Dialog(
              clipBehavior: Clip.antiAlias,
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: 720,
                  maxHeight: 820,
                ),
                child: DayDetailScreen(date: date, asDialog: true),
              ),
            ),
          );
        },
      ),
      if (android) ...[
        GoRoute(
          path: '/settings/appearance',
          parentNavigatorKey: rootKey,
          pageBuilder: (_, state) => fullPage(state, const ThemeScreen()),
        ),
        GoRoute(
          path: '/settings/widget',
          parentNavigatorKey: rootKey,
          pageBuilder: (_, state) =>
              fullPage(state, const WidgetSettingsScreen()),
        ),
        GoRoute(
          path: '/settings/data',
          parentNavigatorKey: rootKey,
          pageBuilder: (_, state) => fullPage(state, const DataSyncScreen()),
        ),
      ],
      // Sự kiện cá nhân (bước 7): danh sách, tạo mới (`?date=YYYY-MM-DD` điền
      // sẵn), sửa theo id. Đều là trang gốc đè lên shell.
      GoRoute(
        path: '/events',
        parentNavigatorKey: rootKey,
        pageBuilder: (_, state) => fullPage(state, const UserEventsScreen()),
        routes: [
          GoRoute(
            path: 'new',
            parentNavigatorKey: rootKey,
            pageBuilder: (_, state) => fullPage(
              state,
              UserEventFormScreen(
                initialDate: parseIsoDate(
                  state.uri.queryParameters['date'] ?? '',
                ),
              ),
            ),
          ),
          GoRoute(
            path: ':id',
            parentNavigatorKey: rootKey,
            pageBuilder: (_, state) => fullPage(
              state,
              UserEventEditScreen(id: state.pathParameters['id']!),
            ),
          ),
        ],
      ),
      if (android)
        StatefulShellRoute(
          branches: branches,
          navigatorContainerBuilder: (_, shell, children) =>
              AndroidTabViewport(index: shell.currentIndex, children: children),
          pageBuilder: (_, state, shell) =>
              _depthPage(state, AppShell(shell: shell), animate: false),
        )
      else
        StatefulShellRoute.indexedStack(
          builder: (_, _, shell) => AppShell(shell: shell),
          branches: branches,
        ),
    ],
  );
}

Page<void> _depthPage(
  GoRouterState state,
  Widget child, {
  required bool animate,
  bool coverBackground = false,
}) => CustomTransitionPage<void>(
  key: state.pageKey,
  child: child,
  transitionDuration: animate
      ? const Duration(milliseconds: 450)
      : Duration.zero,
  reverseTransitionDuration: const Duration(milliseconds: 350),
  transitionsBuilder: (context, animation, secondary, child) =>
      DepthPageTransition(
        animation: animation,
        secondaryAnimation: secondary,
        foregroundBackground: coverBackground
            ? Theme.of(context).extension<KadeColors>()!.bg
            : null,
        child: child,
      ),
);

/// Router của app thật (tạo một lần).
final appRouter = createRouter();
