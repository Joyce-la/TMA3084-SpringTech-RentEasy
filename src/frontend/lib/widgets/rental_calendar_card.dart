import 'package:material_ui/material_ui.dart';
import 'package:src/providers/rental_provider.dart';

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

  static const Color _navy = Color(0xFF071957);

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

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _navy,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Text(
                '${_monthNames[focusedMonth.month - 1]} ${focusedMonth.year}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const Spacer(),
              IconButton(
                visualDensity: VisualDensity.compact,
                onPressed: () => provider.changeMonth(-1),
                icon: const Icon(Icons.chevron_left, color: Colors.white70),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                onPressed: () => provider.changeMonth(1),
                icon: const Icon(Icons.chevron_right, color: Colors.white70),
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
                        style: const TextStyle(
                          color: Colors.white60,
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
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
                background = Colors.white;
              } else if (isInRange) {
                background = Colors.white.withValues(alpha: 0.65);
              } else {
                background = Colors.white.withValues(alpha: 0.08);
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
                        style: TextStyle(
                          color: isHighlighted ? _navy : Colors.white,
                          fontSize: 12,
                          fontWeight: isHighlighted
                              ? FontWeight.bold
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
                                ? _navy
                                : Colors.lightBlueAccent,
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
            const Text(
              'Now tap the end date',
              style: TextStyle(color: Colors.white70, fontSize: 11),
            ),
          ],
        ],
      ),
    );
  }
}
