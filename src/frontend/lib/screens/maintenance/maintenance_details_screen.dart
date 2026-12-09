import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:src/models/maintenance_record.dart';
import 'package:src/providers/maintenance_provider.dart';
import 'package:src/screens/maintenance/maintenance_form_screen.dart';
import 'package:src/screens/maintenance/maintenance_page_header.dart';
import 'package:src/theme/rent_easy_theme.dart';
import 'package:src/widgets/maintenance_status_badge.dart';

class MaintenanceDetailsScreen extends StatelessWidget {
  const MaintenanceDetailsScreen({super.key, required this.maintenanceId});

  static const _navy = RentEasyTheme.primary;
  static const _panel = RentEasyTheme.surface;

  final int maintenanceId;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<MaintenanceProvider>();
    final record = provider.records
        .where((item) => item.maintenanceId == maintenanceId)
        .firstOrNull;
    // A local delete notifies listeners before the route finishes popping.
    // Render a safe transient state instead of throwing during that rebuild.
    if (record == null) {
      return const Scaffold(
        body: SafeArea(
          child: Center(child: Text('Maintenance record not found.')),
        ),
      );
    }
    final vehicle = provider.vehicleFor(record.vehicleId);
    final status = provider.statusFor(record);

    return Scaffold(
      backgroundColor: RentEasyTheme.canvas,
      body: SafeArea(
        child: Column(
          children: [
            const MaintenancePageHeader(title: 'Maintenance Details'),
            Expanded(
              child: ScrollConfiguration(
                behavior: const MaterialScrollBehavior().copyWith(
                  overscroll: false,
                ),
                child: ListView(
                  physics: const ClampingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            record.serviceType,
                            style: Theme.of(context).textTheme.titleLarge
                                ?.copyWith(color: RentEasyTheme.ink),
                          ),
                        ),
                        MaintenanceStatusBadge(status: status),
                      ],
                    ),
                    const SizedBox(height: 16),
                    _sectionTitle('Maintenance Information'),
                    const SizedBox(height: 8),
                    _panelCard([
                      _labelValue('Category', record.category.label),
                      _labelValue(
                        'Vehicle',
                        '${vehicle?.plateNumber ?? 'Unknown'} · ${vehicle?.name ?? ''}',
                      ),
                    ]),
                    const SizedBox(height: 20),
                    _sectionTitle('Schedule'),
                    const SizedBox(height: 8),
                    _panelCard([
                      _labelValue(
                        record.category.isCompliance
                            ? 'Effective date'
                            : 'Start date',
                        _formatDate(record.startDate),
                      ),
                      _labelValue(
                        record.category.isCompliance
                            ? 'Expiry date'
                            : 'Expected finish date',
                        _formatDate(record.endDate),
                      ),
                      if (status == 'Done' && record.completedDate != null)
                        _labelValue(
                          record.category.isCompliance
                              ? 'Renewed date'
                              : 'Completed date',
                          _formatDate(record.completedDate!),
                        ),
                    ]),
                    const SizedBox(height: 20),
                    _sectionTitle('Service Details'),
                    const SizedBox(height: 8),
                    _panelCard([
                      _labelValue(
                        record.category.isCompliance
                            ? 'Insurer / provider'
                            : 'Workshop',
                        record.workshop,
                      ),
                      _labelValue(
                        'Cost',
                        'RM ${record.cost.toStringAsFixed(2)}',
                      ),
                      _labelValue('Description', record.description),
                    ]),
                  ],
                ),
              ),
            ),
            _actionButtons(
              context,
              provider,
              record,
              status,
              vehicle?.plateNumber ?? 'Unknown vehicle',
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionTitle(String title) => Text(
    title,
    style: const TextStyle(
      fontSize: 16,
      fontWeight: FontWeight.w700,
      color: RentEasyTheme.ink,
    ),
  );

  Widget _panelCard(List<Widget> children) => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    decoration: BoxDecoration(
      color: _panel,
      border: Border.all(color: RentEasyTheme.outline),
      borderRadius: BorderRadius.circular(16),
    ),
    child: Column(children: children),
  );

  Widget _labelValue(String label, String value) => LayoutBuilder(
    builder: (context, constraints) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: constraints.maxWidth * 0.4,
            child: Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 13,
                  color: RentEasyTheme.muted,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Align(
              alignment: Alignment.topRight,
              child: Text(
                value.isEmpty ? '—' : value,
                textAlign: TextAlign.right,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: RentEasyTheme.ink,
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _actionButtons(
    BuildContext context,
    MaintenanceProvider provider,
    MaintenanceRecord record,
    String status,
    String plateNumber,
  ) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (provider.canMarkAsDone(record))
          SizedBox(
            width: double.infinity,
            height: 52,
            child: FilledButton(
              key: const Key('details-mark-done'),
              onPressed: () async {
                final updated = await provider.markAsDoneRemote(
                  record.maintenanceId,
                );
                if (!context.mounted) return;
                if (updated) {
                  Navigator.pop(context);
                } else {
                  _showActionError(context, provider);
                }
              },
              style: FilledButton.styleFrom(
                backgroundColor: _navy,
                foregroundColor: RentEasyTheme.onPrimary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: Text(
                record.category.isCompliance
                    ? 'Mark as renewed'
                    : 'Mark as done',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          )
        else if (status == 'Done')
          SizedBox(
            width: double.infinity,
            height: 52,
            child: FilledButton(
              key: const Key('details-reopen'),
              onPressed: () async {
                final updated = await provider.reopenMaintenanceRemote(
                  record.maintenanceId,
                );
                if (!updated && context.mounted) {
                  _showActionError(context, provider);
                }
              },
              style: FilledButton.styleFrom(
                backgroundColor: _navy,
                foregroundColor: RentEasyTheme.onPrimary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: const Text(
                'Reopen',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
          ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: SizedBox(
                height: 52,
                child: OutlinedButton(
                  onPressed: () => Navigator.push<MaintenanceRecord>(
                    context,
                    MaterialPageRoute(
                      builder: (_) => MaintenanceFormScreen(record: record),
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _navy,
                    side: const BorderSide(color: RentEasyTheme.outline),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: const Text(
                    'Edit',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: SizedBox(
                height: 52,
                child: OutlinedButton(
                  onPressed: () =>
                      _confirmDelete(context, provider, record, plateNumber),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: RentEasyTheme.error,
                    side: const BorderSide(color: RentEasyTheme.error),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: const Text(
                    'Delete',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    ),
  );

  Future<void> _confirmDelete(
    BuildContext context,
    MaintenanceProvider provider,
    MaintenanceRecord record,
    String plateNumber,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        backgroundColor: RentEasyTheme.surface,
        surfaceTintColor: RentEasyTheme.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        titlePadding: const EdgeInsets.fromLTRB(24, 24, 24, 8),
        title: Column(
          children: [
            const Icon(
              Icons.warning_amber_rounded,
              color: RentEasyTheme.error,
              size: 40,
            ),
            const SizedBox(height: 12),
            Text(
              'Delete this maintenance record?',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ],
        ),
        contentPadding: const EdgeInsets.fromLTRB(24, 16, 24, 20),
        content: Text(
          '${record.serviceType} ($plateNumber) will be permanently deleted. '
          'This can\'t be undone.',
          style: Theme.of(context).textTheme.bodyLarge
              ?.copyWith(color: RentEasyTheme.neutralInk, height: 1.4),
        ),
        actionsPadding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        actions: [
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              OutlinedButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(96, 44),
                  foregroundColor: RentEasyTheme.neutralInk,
                  side: const BorderSide(color: RentEasyTheme.outline),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: const Text('Cancel'),
              ),
              const SizedBox(width: 12),
              FilledButton(
                onPressed: () => Navigator.pop(dialogContext, true),
                style: FilledButton.styleFrom(
                  backgroundColor: RentEasyTheme.error,
                  foregroundColor: RentEasyTheme.onPrimary,
                  minimumSize: const Size(96, 44),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: const Text('Delete'),
              ),
            ],
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      final deleted = await provider.removeMaintenanceRemote(maintenanceId);
      if (!context.mounted) return;
      if (deleted) {
        Navigator.pop(context);
      } else {
        _showActionError(context, provider);
      }
    }
  }

  void _showActionError(BuildContext context, MaintenanceProvider provider) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          provider.errorMessage ?? 'Unable to update this maintenance record.',
        ),
      ),
    );
  }

  String _formatDate(DateTime date) => '${date.day}/${date.month}/${date.year}';
}
