import 'package:material_ui/material_ui.dart';

import '../models/report_data.dart';
import '../screens/reports/revenue_payment_detail_screen.dart';
import '../theme/rent_easy_theme.dart';

/// Shared record presentation for all report KPI detail pages.
class ReportRecordCard extends StatelessWidget {
  const ReportRecordCard({
    super.key,
    required this.record,
    required this.recordType,
  });

  final ReportRecordDetail record;
  final String recordType;

  String get _primaryLabel => switch (recordType) {
    'Rental' => 'Customer',
    'Recognized revenue' => 'Customer',
    'Outstanding balance' => 'Invoice number',
    'Maintenance cost' => 'Service type',
    _ => '',
  };

  String get _title =>
      record.fields
          .where((field) => field.label == _primaryLabel)
          .map((field) => field.value)
          .firstOrNull ??
      record.reference;

  ReportRecordField? get _statusField => record.fields
      .where(
        (field) => const {
          'Rental status',
          'Payment status',
          'Service status',
        }.contains(field.label),
      )
      .firstOrNull;

  @override
  Widget build(BuildContext context) {
    final statusField = _statusField;
    final visibleFields = record.fields.where((field) {
      return field.label != _primaryLabel &&
          field.label != 'Vehicle' &&
          field != statusField;
    }).toList();
    return Card(
      margin: EdgeInsets.zero,
      elevation: 1,
      color: RentEasyTheme.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: RentEasyTheme.outline),
      ),
      child: InkWell(
        onTap: recordType == 'Recognized revenue'
            ? () => Navigator.of(context).push<void>(
                MaterialPageRoute(
                  builder: (_) => PaymentDetailScreen(record: record),
                ),
              )
            : null,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            _title,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        if (statusField != null) ...[
                          const SizedBox(width: 8),
                          _StatusBadge(label: statusField.value),
                        ],
                        if (recordType == 'Recognized revenue')
                          const Padding(
                            padding: EdgeInsets.only(left: 4),
                            child: Icon(
                              Icons.chevron_right,
                              color: RentEasyTheme.muted,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Text(
                      '${record.vehiclePlate} · ${record.vehicleModel} · ${record.vehicleCategory}',
                      style: TextStyle(
                        fontSize: 13,
                        color: RentEasyTheme.muted,
                      ),
                    ),
                    if (visibleFields.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      ...visibleFields.map(
                        (field) => Padding(
                          padding: const EdgeInsets.only(bottom: 5),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SizedBox(
                                width: 148,
                                child: Text(
                                  field.label,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: RentEasyTheme.muted,
                                  ),
                                ),
                              ),
                              Expanded(
                                child: Text(
                                  field.value,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final normalized = label.toLowerCase();
    final (foreground, background, icon) = switch (normalized) {
      'done' || 'completed' || 'paid' || 'returned' => (
        RentEasyTheme.onSuccessContainer,
        RentEasyTheme.successContainer,
        Icons.check_circle_outline,
      ),
      'overdue' || 'unpaid' || 'cancelled' => (
        RentEasyTheme.onErrorContainer,
        RentEasyTheme.errorContainer,
        Icons.warning_amber_rounded,
      ),
      'partially paid' || 'pending' || 'scheduled' => (
        RentEasyTheme.onWarningContainer,
        RentEasyTheme.warningContainer,
        Icons.schedule_outlined,
      ),
      _ => (
        RentEasyTheme.onInfoContainer,
        RentEasyTheme.infoContainer,
        Icons.info_outline,
      ),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: foreground),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              color: foreground,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
