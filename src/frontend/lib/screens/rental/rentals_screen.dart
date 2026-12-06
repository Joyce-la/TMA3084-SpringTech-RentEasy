import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:src/models/rental.dart';
import 'package:src/providers/fleet_provider.dart';
import 'package:src/providers/rental_provider.dart';
import 'package:src/widgets/app_top_bar.dart';

class RentalScreen extends StatefulWidget {
  const RentalScreen({super.key});

  @override
  State<RentalScreen> createState() => _RentalScreenState();
}

class _RentalScreenState extends State<RentalScreen> {
  static const Color _navy = Color(0xFF071957);
  static const Color _cardTint = Color(0xFFF3F4F8);

  final TextEditingController _searchController = TextEditingController();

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

  static const List<String> _shortMonths = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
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

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String _formatDateShort(DateTime date) {
    return '${date.day} ${_shortMonths[date.month - 1]}';
  }

  String _formatDateSlash(DateTime date) {
    final dd = date.day.toString().padLeft(2, '0');
    final mm = date.month.toString().padLeft(2, '0');
    return '$dd/$mm/${date.year}';
  }

  String _formatCurrency(double amount) {
    return 'RM${amount.toStringAsFixed(2)}';
  }

  void _onDateTapped(BuildContext context, DateTime date) {
    final rentalProvider = context.read<RentalProvider>();
    rentalProvider.selectDate(date);

    final fleetProvider = context.read<FleetProvider>();
    final vehicles = fleetProvider.vehicles;

    if (vehicles.isEmpty) return;

    final pickup = DateTime(date.year, date.month, date.day, 9, 0);
    final returnDate = pickup.add(const Duration(days: 1));

    final availableVehicles = vehicles
        .where(
          (v) => rentalProvider.isVehicleAvailable(
            plateNumber: v.plateNumber,
            pickupDateTime: pickup,
            returnDateTime: returnDate,
          ),
        )
        .toList();

    if (availableVehicles.isEmpty) {
      _showUnavailableDialog(context, date, returnDate);
    } else {
      _showAvailableVehiclesSheet(context, date, availableVehicles);
    }
  }

  void _showUnavailableDialog(
    BuildContext context,
    DateTime startDate,
    DateTime endDate,
  ) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('No Car Available'),
        content: Text(
          'No car available on ${_formatDateShort(startDate)} - ${_formatDateShort(endDate)}.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Back'),
          ),
        ],
      ),
    );
  }

  void _showAvailableVehiclesSheet(
    BuildContext context,
    DateTime date,
    List<dynamic> availableVehicles,
  ) {
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Available Car (${_formatDateShort(date)})',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: availableVehicles.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (_, index) {
                  final v = availableVehicles[index];
                  return ListTile(
                    tileColor: _cardTint,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    leading: const Icon(Icons.directions_car, color: _navy),
                    title: Text(
                      '${v.name} (${v.plateNumber})',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(v.type),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () {
                      Navigator.pop(ctx);
                      _openCreateRental(context);
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openCreateRental(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Create New Rental screen coming next.')),
    );
  }

  void _openRentalDetails(BuildContext context, RentalData rental) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Rental Details for ${rental.rentalId}')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<RentalProvider>(
      builder: (context, provider, _) {
        final selectedDate = provider.selectedDate;
        final filtered = provider.filteredRentals;

        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppTopBar(
                  title: 'Rentals',
                  onAssistantTap: () {
                    // Wire up AI assistant navigation or sheet here if needed
                  },
                  onProfileTap: () {
                    // Wire up profile navigation or sheet here if needed
                  },
                ),
                const SizedBox(height: 14),
                _buildCalendarCard(context, provider),
                const SizedBox(height: 16),
                _buildSectionHeader(context, selectedDate),
                const SizedBox(height: 10),
                _buildSearchField(provider),
                const SizedBox(height: 12),
                _buildStatusChips(provider),
                const SizedBox(height: 14),
                if (filtered.isEmpty)
                  _buildEmptyState(selectedDate)
                else
                  ListView.separated(
                    itemCount: filtered.length,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      return _RentalCard(
                        rental: filtered[index],
                        formattedDates:
                            '${_formatDateSlash(filtered[index].pickupDateTime)} - ${_formatDateSlash(filtered[index].returnDateTime)}',
                        formattedTotal: _formatCurrency(
                          filtered[index].totalRentalFee,
                        ),
                        onTap: () =>
                            _openRentalDetails(context, filtered[index]),
                        onInvoiceTap: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'Opening invoice for ${filtered[index].rentalId}',
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildCalendarCard(BuildContext context, RentalProvider provider) {
    final focusedMonth = provider.focusedMonth;
    final selectedDate = provider.selectedDate;
    final daysInMonth = DateTime(
      focusedMonth.year,
      focusedMonth.month + 1,
      0,
    ).day;
    final firstWeekdayIndex =
        DateTime(focusedMonth.year, focusedMonth.month, 1).weekday -
        1; // Mon = 0 .. Sun = 6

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
              final isSelected =
                  cellDate.year == selectedDate.year &&
                  cellDate.month == selectedDate.month &&
                  cellDate.day == selectedDate.day;
              final hasRentals = provider.rentals.any(
                (r) => r.isActiveOnDate(cellDate),
              );

              return InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: () => _onDateTapped(context, cellDate),
                child: Container(
                  decoration: BoxDecoration(
                    color: isSelected
                        ? Colors.white
                        : Colors.white.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        '$dayNumber',
                        style: TextStyle(
                          color: isSelected ? _navy : Colors.white,
                          fontSize: 12,
                          fontWeight: isSelected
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
                            color: isSelected ? _navy : Colors.lightBlueAccent,
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(BuildContext context, DateTime selectedDate) {
    return Row(
      children: [
        Text(
          'Rentals: ${_formatDateShort(selectedDate)}',
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
        ),
        const Spacer(),
        ElevatedButton.icon(
          onPressed: () => _openCreateRental(context),
          style: ElevatedButton.styleFrom(
            backgroundColor: _navy,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
          ),
          icon: const Icon(Icons.add, size: 16),
          label: const Text(
            'New Rental',
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }

  Widget _buildSearchField(RentalProvider provider) {
    return TextField(
      controller: _searchController,
      onChanged: provider.updateSearchQuery,
      decoration: InputDecoration(
        hintText: 'Search',
        prefixIcon: const Icon(Icons.search, size: 20),
        suffixIcon: provider.searchQuery.isNotEmpty
            ? IconButton(
                icon: const Icon(Icons.clear, size: 18),
                onPressed: () {
                  _searchController.clear();
                  provider.updateSearchQuery('');
                },
              )
            : null,
        filled: true,
        fillColor: _cardTint,
        contentPadding: const EdgeInsets.symmetric(vertical: 10),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }

  Widget _buildStatusChips(RentalProvider provider) {
    final filters = <(String, RentalStatus?)>[
      ('All', null),
      ('Active', RentalStatus.active),
      ('On Rental', RentalStatus.onRental),
      ('Returned', RentalStatus.returned),
      ('Overdue', RentalStatus.overdue),
      ('Done', RentalStatus.done),
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: filters.map((entry) {
          final label = entry.$1;
          final status = entry.$2;
          final isSelected = provider.selectedStatus == status;
          final count = provider.countForStatus(status);

          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              selected: isSelected,
              onSelected: (_) => provider.selectStatus(status),
              selectedColor: _navy,
              backgroundColor: Colors.grey.shade200,
              labelStyle: TextStyle(
                color: isSelected ? Colors.white : Colors.black87,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
              label: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(label),
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 1,
                    ),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? Colors.white.withValues(alpha: 0.22)
                          : Colors.white,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '$count',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: isSelected ? Colors.white : Colors.black87,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildEmptyState(DateTime selectedDate) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 16),
      decoration: BoxDecoration(
        color: _cardTint,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.event_available_outlined,
            size: 36,
            color: Colors.grey,
          ),
          const SizedBox(height: 8),
          Text(
            'No rentals found for ${_formatDateShort(selectedDate)}.',
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 4),
          const Text(
            'Tap "+ New Rental" to create a booking.',
            style: TextStyle(fontSize: 12, color: Colors.black54),
          ),
        ],
      ),
    );
  }
}

class _RentalCard extends StatelessWidget {
  const _RentalCard({
    required this.rental,
    required this.formattedDates,
    required this.formattedTotal,
    required this.onTap,
    required this.onInvoiceTap,
  });

  final RentalData rental;
  final String formattedDates;
  final String formattedTotal;
  final VoidCallback onTap;
  final VoidCallback onInvoiceTap;

  static const Color _cardTint = Color(0xFFF3F4F8);

  String get _rentalStatusText {
    return switch (rental.status) {
      RentalStatus.active => 'Active',
      RentalStatus.onRental => 'On Rental',
      RentalStatus.returned => 'Returned',
      RentalStatus.overdue => 'Overdue',
      RentalStatus.done => 'Done',
    };
  }

  String get _paymentStatusText {
    return switch (rental.paymentStatus) {
      PaymentStatus.unpaid => 'Unpaid',
      PaymentStatus.halfPay => 'Half Pay',
      PaymentStatus.paidFull => 'Paid Full',
    };
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: _cardTint,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.directions_car_outlined,
                    color: Colors.black54,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        rental.rentalId,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: Colors.blue,
                        ),
                      ),
                      Text(
                        rental.customerName,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        _rentalStatusText,
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.orange.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        _paymentStatusText,
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: Colors.deepOrange,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Vehicle',
                        style: TextStyle(fontSize: 10, color: Colors.black54),
                      ),
                      Text(
                        '${rental.vehicleName} (${rental.plateNumber})',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      const Text(
                        'Duration',
                        style: TextStyle(fontSize: 10, color: Colors.black54),
                      ),
                      Text(
                        formattedDates,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                const Text(
                  'Total Rental: ',
                  style: TextStyle(fontSize: 12, color: Colors.black54),
                ),
                Text(
                  formattedTotal,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: Colors.green,
                  ),
                ),
                const Spacer(),
                GestureDetector(
                  onTap: onInvoiceTap,
                  child: const Text(
                    'View Invoice',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: Colors.blue,
                      decoration: TextDecoration.underline,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
