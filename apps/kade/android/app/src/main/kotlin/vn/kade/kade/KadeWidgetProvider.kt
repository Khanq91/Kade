package vn.kade.kade

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.content.res.ColorStateList
import android.content.res.Configuration
import android.graphics.Color
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.util.SizeF
import android.util.TypedValue
import android.view.View
import android.widget.RemoteViews
import androidx.core.graphics.ColorUtils
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider
import org.json.JSONObject
import java.time.LocalDate
import kotlin.math.roundToInt

/**
 * Widget "hôm nay" (plan §5.2, §5.3). Native không chạy Dart: Dart ghi `days_json`
 * (35 ngày, schema `TodayCardData.toJson` + `upcoming` + `upcomingLimit` + theme,
 * D033/D036/D045) qua home_widget; ở đây chỉ đọc và chọn ngày == hôm nay theo giờ
 * máy → app không mở cả tháng widget vẫn đúng.
 * Qua ngày: `HomeWidget.scheduleWidgetUpdates` (AlarmManager) + `updatePeriodMillis`.
 * Tap → app mở với `kade://open/d/<ngày>` (HomeWidgetLaunchIntent → go_router).
 */
abstract class KadeWidgetProvider(private val layout: Int, private val wide: Boolean) :
    HomeWidgetProvider() {

  override fun onUpdate(
      context: Context,
      appWidgetManager: AppWidgetManager,
      appWidgetIds: IntArray,
      widgetData: SharedPreferences,
  ) {
    val json = widgetData.getString(KEY_DAYS, null)
    val days = parseDays(json)
    val upcomingPool = parseUpcoming(json)
    val preferredLimit = parseUpcomingLimit(json)
    val showGoogleBadge = parseShowGoogleBadge(json)
    val colors = widgetColors(context, json)
    val todayIso = LocalDate.now().toString()
    val index = days.indexOfFirst { it.date == todayIso }

    fun render(eventLimit: Int): RemoteViews {
      val views = RemoteViews(context.packageName, layout)
      applyColors(views, colors)
      if (index < 0) renderEmpty(context, views, colors, preferredLimit)
      else renderDay(
          context,
          views,
          days,
          upcomingPool,
          index,
          colors,
          preferredLimit,
          eventLimit,
          showGoogleBadge,
      )
      return views
    }

    for (id in appWidgetIds) {
      val views = if (wide && index >= 0) {
        wideViews(context, appWidgetManager.getAppWidgetOptions(id), preferredLimit, ::render)
      } else {
        render(0)
      }
      appWidgetManager.updateAppWidget(id, views)
    }
  }

  override fun onAppWidgetOptionsChanged(
      context: Context,
      appWidgetManager: AppWidgetManager,
      appWidgetId: Int,
      newOptions: Bundle?,
  ) {
    super.onAppWidgetOptionsChanged(context, appWidgetManager, appWidgetId, newOptions)
    if (wide) onUpdate(context, appWidgetManager, intArrayOf(appWidgetId))
  }

  private fun wideViews(
      context: Context,
      options: Bundle,
      preferredLimit: Int,
      render: (Int) -> RemoteViews,
  ): RemoteViews {
    val res = context.resources
    val profile = wideDensity(preferredLimit)
    val fontScale = res.configuration.fontScale.coerceAtLeast(1f)
    val row = profile.rowHeightDp * fontScale
    fun minHeightFor(count: Int): Float =
        2 * profile.verticalPaddingDp + count * row + (count - 1) * profile.gapDp

    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
      val layouts = LinkedHashMap<SizeF, RemoteViews>()
      layouts[SizeF(1f, 1f)] = render(1)
      for (count in 2..preferredLimit) {
        layouts[SizeF(1f, minHeightFor(count))] = render(count)
      }
      return RemoteViews(layouts)
    }
    val height = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_HEIGHT, 0)
    if (height <= 0) return render(preferredLimit)
    for (count in preferredLimit downTo 2) {
      if (height >= minHeightFor(count)) return render(count)
    }
    return render(1)
  }

  private fun applyColors(views: RemoteViews, colors: WidgetColors) {
    views.setInt(R.id.widget_bg_tint, "setColorFilter", colors.accent)
    views.setInt(R.id.widget_disc_tint, "setColorFilter", colors.surface)
    if (wide) views.setInt(R.id.widget_panel_tint, "setColorFilter", colors.surface)
    views.setTextColor(R.id.weekday, colors.onAccent)
    views.setTextColor(R.id.day, colors.text)
    views.setTextColor(R.id.month, colors.muted)
    views.setTextColor(R.id.lunar_label, colors.onAccent)
    views.setTextColor(R.id.lunar_day, colors.onAccent)
    views.setTextColor(R.id.lunar_month, colors.onAccent)
    views.setTextColor(R.id.line5, colors.onAccent)
  }

  private fun renderDay(
      context: Context,
      views: RemoteViews,
      days: List<DayEntry>,
      upcomingPool: List<UpcomingEntry>?,
      index: Int,
      colors: WidgetColors,
      preferredLimit: Int,
      eventLimit: Int,
      showGoogleBadge: Boolean,
  ) {
    val d = days[index]
    val res = context.resources
    views.setTextViewText(R.id.weekday, d.weekday)
    views.setTextViewText(R.id.day, d.solarDay.toString())
    views.setTextColor(R.id.day, if (d.isOffDay) colors.offText else colors.text)
    views.setTextViewText(R.id.month, res.getString(R.string.widget_month, d.solarMonth))
    views.setTextViewText(R.id.lunar_label, res.getString(R.string.widget_lunar_label))
    views.setTextViewText(R.id.lunar_day, d.lunarDay.toString())
    views.setTextViewText(
        R.id.lunar_month,
        res.getString(
            if (d.isLeapMonth) R.string.widget_lunar_month_leap else R.string.widget_month,
            d.lunarMonth,
        ),
    )
    // Hôm nay có sự kiện → dòng can chi thành tên sự kiện, màu theo lớp (§5.3).
    val first = d.events.firstOrNull()
    views.setTextViewText(R.id.line5, first?.title ?: d.canChiDay)
    views.setTextColor(
        R.id.line5,
        first?.color ?: colors.onAccent,
    )
    if (wide) {
      val upcoming = if (upcomingPool != null) {
        upcomingPool.filter { it.date > d.date }.take(eventLimit)
      } else {
        val fallback = ArrayList<UpcomingEntry>()
        for (i in index + 1 until days.size) {
          val day = days[i]
          for (e in day.events) {
            fallback.add(UpcomingEntry(day.date, day.weekday, day.solarDay, day.solarMonth, e))
            if (fallback.size == eventLimit) break
          }
          if (fallback.size == eventLimit) break
        }
        fallback
      }
      renderUpcoming(context, views, upcoming, colors, preferredLimit, showGoogleBadge)
    }
    views.setOnClickPendingIntent(R.id.root, launch(context, "kade://open/d/${d.date}"))
  }

  /** Chưa có dữ liệu (chưa mở app lần nào / JSON quá cũ): số ngày theo giờ máy + nhắc mở app. */
  private fun renderEmpty(
      context: Context,
      views: RemoteViews,
      colors: WidgetColors,
      preferredLimit: Int,
  ) {
    val today = LocalDate.now()
    val res = context.resources
    views.setTextViewText(R.id.weekday, "")
    views.setTextViewText(R.id.day, today.dayOfMonth.toString())
    views.setTextColor(R.id.day, colors.text)
    views.setTextViewText(R.id.month, res.getString(R.string.widget_month, today.monthValue))
    views.setTextViewText(R.id.lunar_label, res.getString(R.string.widget_open_short))
    views.setTextViewText(R.id.lunar_day, "")
    views.setTextViewText(R.id.lunar_month, "")
    views.setTextViewText(R.id.line5, res.getString(R.string.widget_update_short))
    views.setTextColor(R.id.line5, colors.onAccent)
    if (wide) {
      renderUpcoming(context, views, emptyList(), colors, preferredLimit, showGoogleBadge = true)
      views.setTextViewText(R.id.up_title1, res.getString(R.string.widget_open_to_update))
    }
    views.setOnClickPendingIntent(R.id.root, launch(context, "kade://open/"))
  }

  private fun renderUpcoming(
      context: Context,
      views: RemoteViews,
      upcoming: List<UpcomingEntry>,
      colors: WidgetColors,
      preferredLimit: Int,
      showGoogleBadge: Boolean,
  ) {
    val rows = intArrayOf(R.id.up_row1, R.id.up_row2, R.id.up_row3, R.id.up_row4, R.id.up_row5)
    val ggTags = intArrayOf(
        R.id.up_gg_tag1,
        R.id.up_gg_tag2,
        R.id.up_gg_tag3,
        R.id.up_gg_tag4,
        R.id.up_gg_tag5,
    )
    val tags = intArrayOf(R.id.up_tag1, R.id.up_tag2, R.id.up_tag3, R.id.up_tag4, R.id.up_tag5)
    val dates = intArrayOf(R.id.up_date1, R.id.up_date2, R.id.up_date3, R.id.up_date4, R.id.up_date5)
    val dots = intArrayOf(R.id.up_dot1, R.id.up_dot2, R.id.up_dot3, R.id.up_dot4, R.id.up_dot5)
    val titles = intArrayOf(
        R.id.up_title1,
        R.id.up_title2,
        R.id.up_title3,
        R.id.up_title4,
        R.id.up_title5,
    )
    val res = context.resources
    val density = res.displayMetrics.density
    val profile = wideDensity(preferredLimit)
    val hPadPx = (10f * density).roundToInt()
    val vPadPx = (profile.verticalPaddingDp * density).roundToInt()
    val gapPx = (profile.gapDp * density).roundToInt()
    views.setViewPadding(R.id.up_list, hPadPx, vPadPx, hPadPx, vPadPx)

    for (i in rows.indices) {
      views.setViewPadding(rows[i], 0, if (i == 0) 0 else gapPx, 0, 0)
      views.setTextViewTextSize(ggTags[i], TypedValue.COMPLEX_UNIT_SP, profile.tagSp)
      views.setTextViewTextSize(tags[i], TypedValue.COMPLEX_UNIT_SP, profile.tagSp)
      views.setTextViewTextSize(dates[i], TypedValue.COMPLEX_UNIT_SP, profile.dateSp)
      views.setTextViewTextSize(dots[i], TypedValue.COMPLEX_UNIT_SP, profile.dotSp)
      views.setTextViewTextSize(titles[i], TypedValue.COMPLEX_UNIT_SP, profile.titleSp)
      views.setTextColor(titles[i], colors.text)
      views.setViewVisibility(
          rows[i],
          if (i < upcoming.size || (i == 0 && upcoming.isEmpty())) View.VISIBLE else View.GONE,
      )
      if (i >= upcoming.size) {
        if (i == 0) {
          views.setViewVisibility(ggTags[i], View.GONE)
          views.setViewVisibility(tags[i], View.GONE)
          views.setViewVisibility(dates[i], View.GONE)
          views.setViewVisibility(dots[i], View.GONE)
          views.setTextViewText(titles[i], res.getString(R.string.widget_no_upcoming))
        }
        continue
      }
      val entry = upcoming[i]
      val event = entry.event
      val lunar = event.type == "lunar"
      val isGoogle = event.layer == "googleCalendar"
      if (isGoogle && showGoogleBadge) {
        views.setViewVisibility(ggTags[i], View.VISIBLE)
        views.setTextViewText(ggTags[i], "GG")
        val contrast = if (ColorUtils.calculateLuminance(event.color) > 0.179) {
          Color.BLACK
        } else {
          Color.WHITE
        }
        views.setTextColor(ggTags[i], contrast)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
          views.setColorStateList(
              ggTags[i],
              "setBackgroundTintList",
              ColorStateList.valueOf(event.color),
          )
        } else {
          views.setInt(ggTags[i], "setBackgroundColor", event.color)
        }
      } else {
        views.setViewVisibility(ggTags[i], View.GONE)
      }
      views.setViewVisibility(tags[i], View.VISIBLE)
      views.setViewVisibility(dates[i], View.VISIBLE)
      views.setViewVisibility(dots[i], View.VISIBLE)
      views.setTextViewText(
          tags[i],
          res.getString(if (lunar) R.string.widget_tag_lunar else R.string.widget_tag_solar),
      )
      val tagColor = if (lunar) colors.accentText else colors.secondaryText
      views.setTextColor(tags[i], tagColor)
      if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
        views.setColorStateList(tags[i], "setBackgroundTintList", ColorStateList.valueOf(tagColor))
      }
      views.setTextViewText(dates[i], "${entry.weekday} ${entry.solarDay}/${entry.solarMonth}")
      views.setTextColor(dates[i], colors.accentText)
      views.setTextColor(dots[i], event.color)
      views.setTextViewText(titles[i], event.title)
    }
  }

  private fun launch(context: Context, uri: String) =
      HomeWidgetLaunchIntent.getActivity(context, MainActivity::class.java, Uri.parse(uri))

  companion object {
    const val KEY_DAYS = "days_json"
    const val MIN_UPCOMING_LIMIT = 3
    const val DEFAULT_UPCOMING_LIMIT = 4
    const val MAX_UPCOMING_LIMIT = 5

    fun parseUpcomingLimit(json: String?): Int {
      if (json.isNullOrEmpty()) return DEFAULT_UPCOMING_LIMIT
      return try {
        JSONObject(json)
            .optInt("upcomingLimit", DEFAULT_UPCOMING_LIMIT)
            .coerceIn(MIN_UPCOMING_LIMIT, MAX_UPCOMING_LIMIT)
      } catch (e: Exception) {
        DEFAULT_UPCOMING_LIMIT
      }
    }

    fun parseShowGoogleBadge(json: String?): Boolean {
      if (json.isNullOrEmpty()) return true
      return try {
        JSONObject(json).optBoolean("showGoogleBadge", true)
      } catch (e: Exception) {
        true
      }
    }

    fun parseUpcoming(json: String?): List<UpcomingEntry>? {
      if (json.isNullOrEmpty()) return null
      return try {
        val root = JSONObject(json)
        if (!root.has("upcoming")) return null
        val arr = root.getJSONArray("upcoming")
        List(arr.length()) { i ->
          val o = arr.getJSONObject(i)
          UpcomingEntry(
              date = o.getString("date"),
              weekday = o.getString("weekday"),
              solarDay = o.getInt("solarDay"),
              solarMonth = o.getInt("solarMonth"),
              event = EventEntry(
                  title = o.getString("title"),
                  type = o.optString("type", "solar"),
                  color = o.getLong("color").toInt(),
                  layer = o.optString("layer", ""),
              ),
          )
        }
      } catch (e: Exception) {
        null
      }
    }

    fun parseDays(json: String?): List<DayEntry> {
      if (json.isNullOrEmpty()) return emptyList()
      return try {
        val arr = JSONObject(json).getJSONArray("days")
        List(arr.length()) { i ->
          val o = arr.getJSONObject(i)
          val ev = o.optJSONArray("events")
          DayEntry(
              date = o.getString("date"),
              weekday = o.getString("weekday"),
              solarDay = o.getInt("solarDay"),
              solarMonth = o.getInt("solarMonth"),
              lunarDay = o.getInt("lunarDay"),
              lunarMonth = o.getInt("lunarMonth"),
              isLeapMonth = o.optBoolean("isLeapMonth", false),
              canChiDay = o.getString("canChiDay"),
              isOffDay = o.optBoolean("isOffDay", false),
              events =
                  if (ev == null) emptyList()
                  else
                      List(ev.length()) { j ->
                        val e = ev.getJSONObject(j)
                        EventEntry(
                            e.getString("title"),
                            e.optString("type", "solar"),
                            e.getLong("color").toInt(),
                            e.optString("layer", ""),
                        )
                      },
          )
        }
      } catch (e: Exception) {
        emptyList()
      }
    }
  }
}

private data class WideDensity(
    val verticalPaddingDp: Float,
    val gapDp: Float,
    val dateSp: Float,
    val titleSp: Float,
    val tagSp: Float,
    val dotSp: Float,
    val rowHeightDp: Float,
)

private fun wideDensity(preferredLimit: Int): WideDensity =
    when (preferredLimit) {
      3 -> WideDensity(
          verticalPaddingDp = 8f,
          gapDp = 5f,
          dateSp = 11f,
          titleSp = 11f,
          tagSp = 8f,
          dotSp = 8f,
          rowHeightDp = 30f,
      )
      5 -> WideDensity(
          verticalPaddingDp = 6f,
          gapDp = 2f,
          dateSp = 9.5f,
          titleSp = 9.5f,
          tagSp = 7.5f,
          dotSp = 7.5f,
          rowHeightDp = 24f,
      )
      else -> WideDensity(
          verticalPaddingDp = 7f,
          gapDp = 4f,
          dateSp = 10.5f,
          titleSp = 10.5f,
          tagSp = 8f,
          dotSp = 8f,
          rowHeightDp = 27f,
      )
    }

private data class WidgetColors(
    val accent: Int,
    val surface: Int,
    val text: Int,
    val muted: Int,
    val accentText: Int,
    val onAccent: Int,
    val secondaryText: Int,
    val offText: Int,
)

private fun widgetColors(context: Context, json: String?): WidgetColors {
  val res = context.resources
  val fallback = WidgetColors(
      accent = res.getColor(R.color.widget_accent, context.theme),
      surface = res.getColor(R.color.widget_surface, context.theme),
      text = res.getColor(R.color.widget_text, context.theme),
      muted = res.getColor(R.color.widget_text_secondary, context.theme),
      accentText = res.getColor(R.color.widget_accent_text, context.theme),
      onAccent = res.getColor(R.color.widget_on_accent, context.theme),
      secondaryText = res.getColor(R.color.widget_solar_tag_text, context.theme),
      offText = res.getColor(R.color.widget_off, context.theme),
  )
  if (json.isNullOrEmpty()) return fallback
  return try {
    val theme = JSONObject(json).getJSONObject("theme")
    val systemDark =
        res.configuration.uiMode and Configuration.UI_MODE_NIGHT_MASK ==
            Configuration.UI_MODE_NIGHT_YES
    val dark = when (theme.getString("mode")) {
      "dark" -> true
      "light" -> false
      else -> systemDark
    }
    val set = theme.getJSONObject(if (dark) "dark" else "light")
    WidgetColors(
        accent = set.getLong("ac").toInt(),
        surface = set.getLong("sf").toInt(),
        text = set.getLong("tx").toInt(),
        muted = set.getLong("mu").toInt(),
        accentText = set.getLong("acT").toInt(),
        onAccent = set.getLong("on").toInt(),
        secondaryText = set.getLong("bT").toInt(),
        offText = set.getLong("offT").toInt(),
    )
  } catch (e: Exception) {
    fallback
  }
}

data class EventEntry(
    val title: String,
    val type: String,
    val color: Int,
    val layer: String = "",
)

data class UpcomingEntry(
    val date: String,
    val weekday: String,
    val solarDay: Int,
    val solarMonth: Int,
    val event: EventEntry,
)

data class DayEntry(
    val date: String,
    val weekday: String,
    val solarDay: Int,
    val solarMonth: Int,
    val lunarDay: Int,
    val lunarMonth: Int,
    val isLeapMonth: Boolean,
    val canChiDay: String,
    val isOffDay: Boolean,
    val events: List<EventEntry>,
)

/** 2x2: thứ, số ngày, tháng, âm lịch, can chi / sự kiện. */
class KadeWidgetSmallProvider : KadeWidgetProvider(R.layout.widget_2x2, wide = false)

/** 4x2: như 2x2 + cột "Sắp tới" theo cài đặt 3–5 sự kiện (mặc định 4). */
class KadeWidgetWideProvider : KadeWidgetProvider(R.layout.widget_4x2, wide = true)
