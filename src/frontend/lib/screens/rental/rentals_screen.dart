import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:src/models/rental.dart';
import 'package:src/providers/fleet_provider.dart';
import 'package:src/providers/rental_provider.dart';
import 'package:src/widgets/app_top_bar.dart';
import 'package:src/widgets/rental_calendar_card.dart';
import 'package:src/widgets/rental_card.dart';
import 'package:src/widgets/status_filter_chip.dart';
import 'package:src/screens/rental/available_car_screen.dart';
import 'package:src/screens/rental/create_rental_screen.dart';
import 'package:src/theme/rent_easy_theme.dart';

class RentalScreen extends StatefulWidget {
  const RentalScreen({super.key});

  @override
  State<RentalScreen> createState() => _RentalScreenState();
}

class _RentalScreenState extends State<RentalScreen> {
  static const Color _cardTint = RentEasyTheme.canvas;

  final TextEditingController _searchController = TextEditingController();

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

  /// "10 Nov" for one day, "10 - 13 Nov" or "28 Nov - 2 Dec" for a range.
  String _formatRange(DateTime start, DateTime? end) {
    if (end == null || end == start) return _formatDateShort(start);
    if (start.month == end.month && start.year == end.year) {
      return '${start.day} - ${_formatDateShort(end)}';
    }
    return '${_formatDateShort(start)} - ${_formatDateShort(end)}';
  }

  String _selectionLabel(RentalProvider provider) => _formatRange(
    provider.rangeStart ?? provider.selectedDate,
    provider.rangeEnd,
  );

  /// First tap picks the start date, second tap picks the end date. Once
  /// the range is complete, open the Available Car screen, or show a
  /// "no vehicles" message when nothing is free (FR-07 / BR-03).
  Future<void> _onDateTapped(BuildContext context, DateTime date) async {
    final rentalProvider = context.read<RentalProvider>();
    final rangeComplete = rentalProvider.selectRangeDate(date);
    if (!rangeComplete) return;

    final start = rentalProvider.rangeStart!;
    final end = rentalProvider.rangeEnd!;

    // The fleet list starts loading the first time any screen asks for it,
    // so if Rentals is opened before Fleet it can still be empty here.
    // Wait for it instead of wrongly showing "No vehicles available".
    final fleet = context.read<FleetProvider>();
    if (fleet.isLoading || fleet.vehicles.isEmpty) {
      await fleet.refresh();
      if (!context.mounted) return;
    }
    if (fleet.errorMessage != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not load vehicles. Please try again.'),
        ),
      );
      return;
    }

    final availableVehicles = rentalProvider.availableVehiclesForRange(
      fleet.vehicles,
    );

    if (availableVehicles.isEmpty) {
      _showUnavailableDialog(context, start, end);
    } else {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => AvailableCarScreen(
            startDate: start,
            endDate: end,
            vehicles: availableVehicles,
          ),
        ),
      );
    }
  }

  void _showUnavailableDialog(
    BuildContext context,
    DateTime startDate,
    DateTime endDate,
  ) {
    final dates = startDate == endDate
        ? _formatDateShort(startDate)
        : '${_formatDateShort(startDate)} - ${_formatDateShort(endDate)}';

    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: RentEasyTheme.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 22, 20, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'No vehicles available on ($dates)',
                textAlign: TextAlign.center,
                style: Theme.of(ctx).textTheme.titleSmall
                    ?.copyWith(color: RentEasyTheme.ink),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: 110,
                height: 34,
                child: FilledButton(
                  onPressed: () => Navigator.pop(ctx),
                  style: FilledButton.styleFrom(
                    backgroundColor: RentEasyTheme.neutralContainer,
                    foregroundColor: RentEasyTheme.ink,
                    minimumSize: Size.zero,
                    shape: const StadiumBorder(),
                  ),
                  child: const Text('Back'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Method 2 of creating a rental: "+ New Rental" opens an empty form.
  void _openCreateRental(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const CreateRentalScreen()),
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
                RentalCalendarCard(
                  provider: provider,
                  onDateTap: (date) => _onDateTapped(context, date),
                ),
                const SizedBox(height: 16),
                _buildSectionHeader(context, provider),
                const SizedBox(height: 10),
                _buildSearchField(provider),
                const SizedBox(height: 12),
                _buildStatusChips(provider),
                const SizedBox(height: 14),
                if (filtered.isEmpty)
                  _buildEmptyState(_selectionLabel(provider))
                else
                  ListView.separated(
                    itemCount: filtered.length,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      return RentalCard(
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

  Widget _buildSectionHeader(BuildContext context, RentalProvider provider) {
    return Row(
      children: [
        Flexible(
          child: Text(
            'Rentals: ${_selectionLabel(provider)}',
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(color: RentEasyTheme.ink),
          ),
        ),
        if (provider.rangeEnd != null)
          IconButton(
            tooltip: 'Clear dates',
            visualDensity: VisualDensity.compact,
            onPressed: provider.clearRange,
            icon: const Icon(Icons.close, size: 18),
          ),
        const Spacer(),
        ElevatedButton.icon(
          onPressed: () => _openCreateRental(context),
          style: ElevatedButton.styleFrom(
            minimumSize: Size.zero,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            textStyle: Theme.of(context).textTheme.labelMedium
                ?.copyWith(fontWeight: FontWeight.w600),
          ),
          icon: const Icon(Icons.add, size: 16),
          label: const Text('New Rental'),
        ),
      ],
    );
  }

  Widget _buildSearchField(RentalProvider provider) {
    return TextField(
      controller: _searchController,
      onChanged: provider.updateSearchQuery,
      decoration: InputDecoration(
        hintText: 'Search by customer, plate, or vehicle',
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

          return StatusFilterChip(
            label: label,
            count: provider.countForStatus(status),
            selected: provider.selectedStatus == status,
            onSelected: () => provider.selectStatus(status),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildEmptyState(String dateLabel) {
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
            color: RentEasyTheme.muted,
          ),
          const SizedBox(height: 8),
          Text(
            'No rentals found for $dateLabel.',
            style: Theme.of(context).textTheme.titleSmall
                ?.copyWith(color: RentEasyTheme.ink),
          ),
          const SizedBox(height: 4),
          Text(
            'Tap "+ New Rental" to create a booking.',
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: RentEasyTheme.muted),
          ),
        ],
      ),
    );
  }
}
