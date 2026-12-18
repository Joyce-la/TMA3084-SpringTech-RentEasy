import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:src/providers/fleet_provider.dart';
import 'package:src/widgets/app_top_bar.dart';
import 'package:src/widgets/vehicle_photo.dart';

import '../../theme/rent_easy_theme.dart';
import '../../theme/rent_easy_typography.dart';
import '../ai_assistant/ai_assistant_screen.dart';
import 'edit_vehicle_screen.dart';

import '../../mock_data/vehicles.dart';

class VehicleDetailsScreen extends StatelessWidget {
  const VehicleDetailsScreen({super.key, required this.vehicle});

  final VehicleData vehicle;

  static const Color _red = RentEasyTheme.error;
  static const Color _orange = Color(0xFFD88935);

  @override
  Widget build(BuildContext context) {
    final current = context.watch<FleetProvider>().vehicles.firstWhere(
      (v) => v.plateNumber == vehicle.plateNumber,
      orElse: () => vehicle,
    );
    final (make, model) = _splitName(current.name);

    return Scaffold(
      backgroundColor: RentEasyTheme.canvas,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 16, 8),
              child: Row(
                children: [
                  IconButton(
                    tooltip: 'Back',
                    icon: const Icon(Icons.chevron_left, size: 28),
                    onPressed: () => Navigator.pop(context),
                  ),
                  Expanded(
                    child: AppTopBar(
                      title: current.plateNumber,
                      onAssistantTap: () => AiAssistantScreen.open(context),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                child: Column(
                  children: [
                    if (current.photoPath != null) ...[
                      AspectRatio(
                        aspectRatio: 16 / 9,
                        child: VehiclePhoto(
                          path: current.photoPath,
                          radius: 12,
                          iconSize: 48,
                          enlargeable: true,
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
                    _section('Vehicle Info', [
                      _row('Plate Number', current.plateNumber),
                      _row('Vehicle Type', current.type),
                      _row('Make', make),
                      _row('Model', model),
                    ], trailing: _statusPill(current.status)),
                    const SizedBox(height: 16),
                    _section('Insurance and Road Tax', [
                      _row(
                        'Insurance Policy No.',
                        current.insuranceNumber.isEmpty
                            ? '-'
                            : current.insuranceNumber,
                      ),
                      _expiryRow('Insurance Expiry', current.insuranceExpiry),
                      _expiryRow('Road Tax Expiry', current.roadTaxExpiry),
                    ]),
                    const SizedBox(height: 16),
                    _buildButtons(context, current),
                    const SizedBox(height: 16),
                    _buildMaintenance(current),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _statusPill(VehicleStatus status) {
    final (color, icon) = switch (status) {
      VehicleStatus.available => (
        const Color(0xFF419766),
        Icons.check_circle_outline,
      ),
      VehicleStatus.rented => (const Color(0xFF4B83B9), Icons.key_outlined),
      VehicleStatus.maintenance => (
        const Color(0xFFD88935),
        Icons.build_outlined,
      ),
      VehicleStatus.unavailable => (Colors.grey, Icons.block),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withAlpha(31),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 4),
          Text(
            _statusText(status),
            style: RentEasyTypography.textTheme.labelMedium?.copyWith(
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildButtons(BuildContext context, VehicleData current) {
    return Row(
      children: [
        Expanded(
          child: SizedBox(
            height: 48,
            child: FilledButton(
              onPressed: () => _edit(context, current),
              child: const Text('Edit'),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: SizedBox(
            height: 48,
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(
                foregroundColor: _red,
                side: const BorderSide(color: _red),
              ),
              onPressed: () => _confirmRemove(context, current),
              child: const Text('Delete'),
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _edit(BuildContext context, VehicleData current) async {
    final updated = await Navigator.push<VehicleData>(
      context,
      MaterialPageRoute(builder: (_) => EditVehicleScreen(vehicle: current)),
    );
    if (updated == null || !context.mounted) return;

    try {
      await context.read<FleetProvider>().updateVehicle(updated);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${updated.plateNumber} updated.')),
      );
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }

  Future<void> _confirmRemove(BuildContext context, VehicleData current) async {
    if (current.status == VehicleStatus.rented) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('A rented vehicle cannot be deleted.')),
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete vehicle?'),
        content: Text(
          '${current.plateNumber} and its service records will be deleted. '
          "This can't be undone.",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: TextButton.styleFrom(foregroundColor: _red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    try {
      await context.read<FleetProvider>().removeVehicle(current.plateNumber);
    } catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(error.toString())));
      return;
    }
    if (!context.mounted) return;
    Navigator.pop(context);
    messenger.showSnackBar(
      SnackBar(content: Text('${current.plateNumber} deleted.')),
    );
  }

  Widget _buildMaintenance(VehicleData current) {
    final records = [...current.maintenanceRecords]
      ..sort((a, b) {
        final dateA = _parseMaintenanceDate(a.startDate);
        final dateB = _parseMaintenanceDate(b.startDate);
        if (dateA == null) return dateB == null ? 0 : 1;
        if (dateB == null) return -1;
        return dateB.compareTo(dateA);
      });

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _heading('Service & Component Maintenance'),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: RentEasyTheme.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: RentEasyTheme.outline),
          ),
          child: records.isEmpty
              ? Text(
                  'No service records yet.',
                  style: RentEasyTypography.textTheme.bodyMedium?.copyWith(
                    color: RentEasyTheme.muted,
                  ),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (var i = 0; i < records.length; i++) ...[
                      if (i > 0) const Divider(height: 24),
                      _maintenanceItem(records[i]),
                    ],
                  ],
                ),
        ),
      ],
    );
  }

  Widget _maintenanceItem(MaintenanceData record) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                record.serviceType,
                style: RentEasyTypography.textTheme.titleSmall,
              ),
              const SizedBox(height: 4),
              Text(
                '${record.startDate} · ${record.workshop}',
                style: RentEasyTypography.textTheme.bodySmall?.copyWith(
                  color: RentEasyTheme.muted,
                ),
              ),
            ],
          ),
        ),
        Text(
          'RM ${record.cost.toStringAsFixed(2)}',
          style: RentEasyTypography.textTheme.bodySmall?.copyWith(
            color: RentEasyTheme.muted,
          ),
        ),
      ],
    );
  }

  Widget _heading(String title, {Widget? trailing}) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
      child: Row(
        children: [
          Expanded(
            child: Text(title, style: RentEasyTypography.textTheme.titleSmall),
          ),
          ?trailing,
        ],
      ),
    );
  }

  Widget _section(String title, List<Widget> rows, {Widget? trailing}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _heading(title, trailing: trailing),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: RentEasyTheme.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: RentEasyTheme.outline),
          ),
          child: Column(children: rows),
        ),
      ],
    );
  }

  Widget _row(String label, String value) {
    return _rowWidget(
      label,
      Text(
        value,
        textAlign: TextAlign.right,
        style: RentEasyTypography.textTheme.labelLarge?.copyWith(
          color: RentEasyTheme.ink,
        ),
      ),
    );
  }

  Widget _rowWidget(String label, Widget value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: RentEasyTypography.textTheme.bodyMedium?.copyWith(
              color: RentEasyTheme.muted,
            ),
          ),
          const SizedBox(width: 16),
          Flexible(child: value),
        ],
      ),
    );
  }

  // Expiry date, with a coloured reminder when it is within 30 days.
  Widget _expiryRow(String label, DateTime? date) {
    if (date == null) {
      return _rowWidget(
        label,
        Text(
          '-',
          style: RentEasyTypography.textTheme.labelLarge?.copyWith(
            color: RentEasyTheme.ink,
          ),
        ),
      );
    }
    final days = _daysUntil(date);
    final color = days <= 7 ? _red : _orange;
    final reminder = days > 30
        ? null
        : days < 0
        ? 'expired'
        : days == 0
        ? 'today'
        : days == 1
        ? 'tomorrow'
        : 'in $days days';

    return _rowWidget(
      label,
      Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: _formatDate(date),
              style: RentEasyTypography.textTheme.labelLarge?.copyWith(
                color: RentEasyTheme.ink,
              ),
            ),
            if (reminder != null)
              TextSpan(
                text: ' · $reminder',
                style: TextStyle(color: color, fontWeight: FontWeight.w600),
              ),
          ],
        ),
        textAlign: TextAlign.right,
      ),
    );
  }

  static int _daysUntil(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(date.year, date.month, date.day);
    return target.difference(today).inDays;
  }

  static DateTime? _parseMaintenanceDate(String value) {
    final match = RegExp(r'^(\d{1,2}) ([A-Za-z]{3}) (\d{4})$')
        .firstMatch(value);
    if (match == null) return null;

    const months = {
      'jan': 1,
      'feb': 2,
      'mar': 3,
      'apr': 4,
      'may': 5,
      'jun': 6,
      'jul': 7,
      'aug': 8,
      'sep': 9,
      'oct': 10,
      'nov': 11,
      'dec': 12,
    };
    final month = months[match.group(2)!.toLowerCase()];
    if (month == null) return null;

    return DateTime(
      int.parse(match.group(3)!),
      month,
      int.parse(match.group(1)!),
    );
  }

  static (String, String) _splitName(String name) {
    final trimmed = name.trim();
    final index = trimmed.indexOf(' ');
    if (index == -1) return (trimmed, '-');
    return (trimmed.substring(0, index), trimmed.substring(index + 1));
  }

  static String _statusText(VehicleStatus status) {
    switch (status) {
      case VehicleStatus.available:
        return 'Available';
      case VehicleStatus.rented:
        return 'Rented';
      case VehicleStatus.maintenance:
        return 'Maintenance';
      case VehicleStatus.unavailable:
        return 'Unavailable';
    }
  }

  static String _formatDate(DateTime date) {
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
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }
}
