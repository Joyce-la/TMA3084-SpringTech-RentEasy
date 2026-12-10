import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:src/providers/maintenance_provider.dart';
import 'package:src/models/maintenance_record.dart';
import 'package:src/screens/maintenance/maintenance_details_screen.dart';
import 'package:src/screens/maintenance/maintenance_form_screen.dart';
import 'package:src/theme/rent_easy_theme.dart';
import 'package:src/widgets/maintenance_card.dart';
import 'package:src/widgets/status_filter_chip.dart';

class MaintenanceScreen extends StatelessWidget {
  const MaintenanceScreen({super.key});

  static const _statuses = ['Overdue', 'Scheduled', 'In Progress', 'Done'];

  @override
  Widget build(BuildContext context) {
    final maintenance = context.watch<MaintenanceProvider>();
    final records = maintenance.visibleRecords;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
          child: SizedBox(
            height: 48,
            child: TextField(
              key: const Key('maintenance-search'),
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: RentEasyTheme.ink),
              onChanged: maintenance.setSearchQuery,
              decoration: InputDecoration(
                hintText: 'Search service, plate or model',
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: RentEasyTheme.surface,
                contentPadding: EdgeInsets.zero,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(999),
                  borderSide: const BorderSide(color: RentEasyTheme.outline),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(999),
                  borderSide: const BorderSide(color: RentEasyTheme.outline),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(999),
                  borderSide: const BorderSide(
                    color: RentEasyTheme.primary,
                    width: 1.5,
                  ),
                ),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: SizedBox(
            height: 48,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                _filterChip(maintenance, 'All'),
                ..._statuses.map((status) => _filterChip(maintenance, status)),
              ],
            ),
          ),
        ),
        Expanded(
          child: Stack(
            children: [
              Positioned.fill(
                child: _recordsContent(context, maintenance, records),
              ),
              Positioned(right: 16, bottom: 14, child: _addButton(context)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _recordsContent(
    BuildContext context,
    MaintenanceProvider maintenance,
    List<MaintenanceRecord> records,
  ) {
    if (records.isEmpty && maintenance.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (records.isEmpty && maintenance.errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Unable to load maintenance records. ${maintenance.errorMessage}',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(color: RentEasyTheme.muted),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: maintenance.isLoading ? null : maintenance.refresh,
                icon: const Icon(Icons.refresh),
                label: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }
    if (records.isEmpty) {
      return Center(
        child: Text(
          'No maintenance records found.',
          style: Theme.of(context).textTheme.bodyMedium
              ?.copyWith(color: RentEasyTheme.muted),
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: maintenance.refresh,
      child: ListView.separated(
        // Leave room for the floating Add button so the final card can scroll
        // completely above it.
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 96),
        itemCount: records.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final record = records[index];
          final status = maintenance.statusFor(record);
          final vehicle = maintenance.vehicleFor(record.vehicleId);
          return MaintenanceCard(
            key: ValueKey(record.maintenanceId),
            serviceName: record.serviceType,
            plateNumber: vehicle?.plateNumber ?? 'Unknown vehicle',
            vehicleName: vehicle?.name ?? '',
            dateLabel: _dateLabel(record, status),
            status: status,
            actionLabel: record.category.isCompliance
                ? 'Mark as renewed'
                : 'Mark as done',
            onTap: () => Navigator.push<void>(
              context,
              MaterialPageRoute(
                builder: (_) => MaintenanceDetailsScreen(
                  maintenanceId: record.maintenanceId,
                ),
              ),
            ),
            onMarkDone: maintenance.canMarkAsDone(record)
                ? () => _markAsDone(context, maintenance, record.maintenanceId)
                : null,
          );
        },
      ),
    );
  }

  Future<void> _markAsDone(
    BuildContext context,
    MaintenanceProvider maintenance,
    int maintenanceId,
  ) async {
    final saved = await maintenance.markAsDoneRemote(maintenanceId);
    if (!saved && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            maintenance.errorMessage ?? 'Unable to update this record.',
          ),
        ),
      );
    }
  }

  Widget _addButton(BuildContext context) => FloatingActionButton(
    onPressed: () => Navigator.push<MaintenanceRecord>(
      context,
      MaterialPageRoute(builder: (_) => const MaintenanceFormScreen()),
    ),
    backgroundColor: RentEasyTheme.primary,
    foregroundColor: RentEasyTheme.onPrimary,
    tooltip: 'Add maintenance record',
    child: const Icon(Icons.add),
  );

  Widget _filterChip(MaintenanceProvider provider, String label) {
    return StatusFilterChip(
      label: label,
      count: provider.countFor(label),
      selected: provider.selectedStatus == label,
      onSelected: () => provider.setSelectedStatus(label),
    );
  }

  String _dateLabel(MaintenanceRecord record, String status) {
    final startDays = _daysFromToday(record.startDate);
    final endDays = _daysFromToday(record.endDate);
    if (record.category.isCompliance) {
      return switch (status) {
        'Done' =>
          'Renewed ${_formatDate(record.completedDate ?? record.endDate)}',
        'Overdue' => 'Expired ${_formatDate(record.endDate)}',
        _ => 'Expires ${_formatDate(record.endDate)} - in $endDays days',
      };
    }
    return switch (status) {
      'Done' =>
        'Completed ${_formatDate(record.completedDate ?? record.endDate)}',
      'Overdue' =>
        'Was due ${_formatDate(record.endDate)} - ${-endDays} days late',
      'Scheduled' =>
        'Due ${_formatDate(record.startDate)} - in $startDays days',
      _ => 'Started ${_formatDate(record.startDate)}',
    };
  }

  int _daysFromToday(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return DateTime(date.year, date.month, date.day).difference(today).inDays;
  }

  String _formatDate(DateTime date) {
    const months = [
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
    return '${date.day} ${months[date.month - 1]}';
  }
}
