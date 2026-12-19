import 'package:material_ui/material_ui.dart';
import 'package:src/providers/rental_provider.dart';
import 'package:src/theme/rent_easy_theme.dart';

/// Month calendar for the Rentals screen. Supports picking a date range:
/// first tap = start date, second tap = end date (FR-07).
class RentalCalendarCard extends StatelessWidget {
  const RentalCalendarCard({
    super.key,
    required this.provider,
    required this.onDateTap,
  });

  final RentalProvider provider;
  final ValueChanged<DateTime> onDateTap;

  // Navy to match the Login button (login_screen.dart).
  static const Color _background = Color(0xFF071957);
  static const Color _onBackground = RentEasyTheme.onPrimary;

  static const List<String> _monthNames = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  static const List<String> _weekdays = [
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];

  static bool _sameDay(DateTime a, DateTime? b) =>
      b != null && a.year == b.year && a.month == b.month && a.day == b.day;

  @override
  Widget build(BuildContext context) {
    final focusedMonth = provider.focusedMonth;
    final rangeStart = provider.rangeStart;
    final rangeEnd = provider.rangeEnd;
    final daysInMonth = DateTime(
      focusedMonth.year,
      focusedMonth.month + 1,
      0,
    ).day;
    final firstWeekdayIndex =
        DateTime(focusedMonth.year, focusedMonth.month, 1).weekday - 1;

    final text = Theme.of(context).textTheme;
    final softOnBackground = _onBackground.withValues(alpha: 0.7);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _background,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Text(
                '${_monthNames[focusedMonth.month - 1]} ${focusedMonth.year}',
                style: text.headlineSmall?.copyWith(color: _onBackground),
              ),
              const Spacer(),
              IconButton(
                visualDensity: VisualDensity.compact,
                onPressed: () => provider.changeMonth(-1),
                icon: Icon(Icons.chevron_left, color: softOnBackground),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                onPressed: () => provider.changeMonth(1),
                icon: Icon(Icons.chevron_right, color: softOnBackground),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: _weekdays
                .map(
                  (d) => Expanded(
                    child: Center(
                      child: Text(
                        d,
                        style: text.labelSmall?.copyWith(
                          color: _onBackground.withValues(alpha: 0.6),
                        ),
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 8),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: firstWeekdayIndex + daysInMonth,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              mainAxisSpacing: 6,
              crossAxisSpacing: 6,
              childAspectRatio: 1.15,
            ),
            itemBuilder: (context, index) {
              if (index < firstWeekdayIndex) {
                return const SizedBox.shrink();
              }
              final dayNumber = index - firstWeekdayIndex + 1;
              final cellDate = DateTime(
                focusedMonth.year,
                focusedMonth.month,
                dayNumber,
              );

              final isEdge =
                  _sameDay(cellDate, rangeStart) ||
                  _sameDay(cellDate, rangeEnd);
              final isInRange =
                  rangeStart != null &&
                  rangeEnd != null &&
                  cellDate.isAfter(rangeStart) &&
                  cellDate.isBefore(rangeEnd);
              final isHighlighted = isEdge || isInRange;
              final hasRentals = provider.rentals.any(
                (r) => r.isActiveOnDate(cellDate),
              );

              final Color background;
              if (isEdge) {
                background = _onBackground;
              } else if (isInRange) {
                background = _onBackground.withValues(alpha: 0.65);
              } else {
                background = _onBackground.withValues(alpha: 0.1);
              }

              return InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: () => onDateTap(cellDate),
                child: Container(
                  decoration: BoxDecoration(
                    color: background,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        '$dayNumber',
                        style: text.labelMedium?.copyWith(
                          color: isHighlighted ? _background : _onBackground,
                          fontWeight: isHighlighted
                              ? FontWeight.w700
                              : FontWeight.w500,
                        ),
                      ),
                      if (hasRentals)
                        Container(
                          margin: const EdgeInsets.only(top: 2),
                          width: 4,
                          height: 4,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: isHighlighted
                                ? _background
                                : RentEasyTheme.infoContainer,
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
          if (provider.isPickingEndDate) ...[
            const SizedBox(height: 8),
            Text(
              'Now tap the end date',
              style: text.labelSmall?.copyWith(color: softOnBackground),
            ),
          ],
        ],
      ),
    );
  }
}
