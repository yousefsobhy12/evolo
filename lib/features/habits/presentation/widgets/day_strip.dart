import 'package:evolo/core/extensions/extensions.dart';
import 'package:evolo/core/l10n/app_formatters.dart';
import 'package:evolo/core/l10n/l10n.dart';
import 'package:evolo/core/theme/app_motion.dart';
import 'package:evolo/core/theme/app_spacing.dart';
import 'package:evolo/core/utils/calendar_day.dart';
import 'package:evolo/features/habits/presentation/cubit/today_state.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// The week of the Today screen: seven day cells. Swiping moves between weeks.
///
/// A swipe is invisible to a screen reader, so every cell also offers
/// "previous week" and "next week" as custom accessibility actions.
///
/// The week slides in from the side it came from (the previous week from
/// the start side, the next one from the end side), and the slide mirrors
/// in Arabic.
///
/// It only reads the flags of each [TodayDay]. Which days can be opened and
/// which week comes next are decided by `TodayState`, not here.
class DayStrip extends StatefulWidget {
  const new({
    required this.days,
    required this.canGoPrevious,
    required this.canGoNext,
    required this.onSelectDay,
    required this.onPrevious,
    required this.onNext,
    super.key,
  });

  final List<TodayDay> days;
  final bool canGoPrevious;
  final bool canGoNext;
  final ValueChanged<CalendarDay> onSelectDay;
  final VoidCallback onPrevious;
  final VoidCallback onNext;

  /// Logical pixels per second. A slower drag is treated as an accident.
  static const double _minSwipeVelocity = 200;

  @override
  State<DayStrip> createState() => _DayStripState();
}

class _DayStripState extends State<DayStrip> {
  /// Which way the week moved last: -1 for the previous week, +1 for the
  /// next one. The strip slides in from that side.
  int _direction = 0;

  @override
  void didUpdateWidget(covariant DayStrip oldWidget) {
    super.didUpdateWidget(oldWidget);
    final oldFirst = oldWidget.days.isEmpty ? null : oldWidget.days.first.day;
    final newFirst = widget.days.isEmpty ? null : widget.days.first.day;
    if (oldFirst != null && newFirst != null && oldFirst != newFirst) {
      _direction = newFirst.isAfter(oldFirst) ? 1 : -1;
    }
  }

  void _onSwipeEnd(DragEndDetails details, TextDirection direction) {
    final velocity = details.primaryVelocity ?? 0;
    if (velocity.abs() < DayStrip._minSwipeVelocity) return;

    // The past is on the start side, and dragging toward the end side pulls
    // it into view: to the right in English, to the left in Arabic.
    final towardEnd = direction == TextDirection.ltr
        ? velocity > 0
        : velocity < 0;
    if (towardEnd) {
      if (widget.canGoPrevious) widget.onPrevious();
    } else {
      if (widget.canGoNext) widget.onNext();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final direction = Directionality.of(context);
    final weekActions = <CustomSemanticsAction, VoidCallback>{
      if (widget.canGoPrevious)
        CustomSemanticsAction(label: l10n.previousWeek): widget.onPrevious,
      if (widget.canGoNext)
        CustomSemanticsAction(label: l10n.nextWeek): widget.onNext,
    };
    // "Remove animations" in the system settings: the week swaps at once.
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final isRtl = direction == TextDirection.rtl;
    // The next week comes in from the end side, the previous one from the
    // start side; both flip in Arabic.
    final fromEnd = _direction >= 0;
    final beginX = fromEnd ? (isRtl ? -1.0 : 1.0) : (isRtl ? 1.0 : -1.0);
    final firstDay = widget.days.isEmpty ? null : widget.days.first.day;

    // The arrow keys move a week at a time, like the swipe. In Arabic the
    // arrows mirror: the past is on the right there, as it is on the left
    // in English.
    final previousKey = isRtl
        ? LogicalKeyboardKey.arrowRight
        : LogicalKeyboardKey.arrowLeft;
    final nextKey = isRtl
        ? LogicalKeyboardKey.arrowLeft
        : LogicalKeyboardKey.arrowRight;

    return Shortcuts(
      shortcuts: {
        LogicalKeySet(previousKey): const _PreviousWeekIntent(),
        LogicalKeySet(nextKey): const _NextWeekIntent(),
      },
      child: Actions(
        actions: {
          _PreviousWeekIntent: CallbackAction<_PreviousWeekIntent>(
            onInvoke: (_) {
              if (widget.canGoPrevious) widget.onPrevious();
              return null;
            },
          ),
          _NextWeekIntent: CallbackAction<_NextWeekIntent>(
            onInvoke: (_) {
              if (widget.canGoNext) widget.onNext();
              return null;
            },
          ),
        },
        child: Focus(
          child: GestureDetector(
            // Opaque: a swipe that starts between two circles counts too.
            behavior: HitTestBehavior.opaque,
            onHorizontalDragEnd: (details) => _onSwipeEnd(details, direction),
            child: Padding(
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: AppSpacing.screen,
              ),
              child: AnimatedSwitcher(
                duration: reduceMotion ? Duration.zero : AppMotion.select,
                transitionBuilder: (child, animation) => FadeTransition(
                  opacity: animation,
                  child: SlideTransition(
                    position: Tween<Offset>(
                      begin: Offset(beginX, 0),
                      end: Offset.zero,
                    ).animate(animation),
                    child: child,
                  ),
                ),
                child: Row(
                  key: ValueKey(firstDay),
                  children: [
                    for (final day in widget.days)
                      _DayCell(
                        day: day,
                        weekActions: weekActions,
                        onTap: () => widget.onSelectDay(day.day),
                      ).expanded(),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The arrow key that steps to the week before.
class _PreviousWeekIntent extends Intent {
  const new();
}

/// The arrow key that steps to the week after.
class _NextWeekIntent extends Intent {
  const new();
}

class _DayCell extends StatelessWidget {
  const new({
    required this.day,
    required this.weekActions,
    required this.onTap,
  });

  final TodayDay day;
  final Map<CustomSemanticsAction, VoidCallback> weekActions;
  final VoidCallback onTap;

  /// From the design. At 360 the seven cells get ~45 each, so the circle
  /// shrinks to fit instead of overflowing.
  static const double _maxCircle = 48;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final formatters = context.formatters;
    final date = day.day.toDateTime();
    // Arabic has no three-letter day names, and the full ones do not fit a
    // cell, so Arabic keeps the single letter.
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final dayName = isArabic
        ? formatters.weekdayNarrow(date)
        : formatters.weekdayShort(date);

    final Color background;
    final Color foreground;
    if (day.isSelected) {
      background = colors.ink;
      foreground = colors.onInk;
    } else {
      background = colors.dayPill;
      foreground = colors.textPrimary;
    }

    return Semantics(
      button: true,
      selected: day.isSelected,
      enabled: day.isSelectable,
      label: formatters.fullDate(date),
      excludeSemantics: true,
      onTap: day.isSelectable ? onTap : null,
      customSemanticsActions: weekActions.isEmpty ? null : weekActions,
      child: Opacity(
        opacity: day.isSelectable ? 1 : 0.4,
        child: InkResponse(
          onTap: day.isSelectable ? onTap : null,
          child: Padding(
            padding: const EdgeInsetsDirectional.symmetric(vertical: 4),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Scales down so a big font cannot break "Wed" in two.
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    dayName,
                    maxLines: 1,
                    style: context.textTheme.bodySmall?.copyWith(
                      color: day.isSelected ? colors.textPrimary : null,
                      fontWeight: day.isSelected ? FontWeight.w600 : null,
                    ),
                  ),
                ),
                AppSpacing.s4.vSpace,
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: _maxCircle),
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: background,
                        // The ring shows where today is while another day
                        // is open. On today itself the dark fill is enough.
                        border: day.isToday && !day.isSelected
                            ? Border.all(color: colors.textAccent, width: 1.5)
                            : null,
                      ),
                      // A big system font would not fit the circle, so the
                      // number scales down instead of overflowing.
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Padding(
                          padding: const EdgeInsetsDirectional.all(4),
                          child: Text(
                            formatters.number(day.day.day),
                            style: context.textTheme.titleMedium?.copyWith(
                              color: foreground,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
