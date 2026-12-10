import 'package:material_ui/material_ui.dart';

import '../theme/rent_easy_theme.dart';
import 'maintenance_status_badge.dart';

class MaintenanceCard extends StatelessWidget {
  const MaintenanceCard({
    super.key,
    required this.serviceName,
    required this.plateNumber,
    required this.vehicleName,
    required this.dateLabel,
    required this.status,
    this.actionLabel = 'Mark as done',
    this.onTap,
    this.onMarkDone,
  });

  final String serviceName;
  final String plateNumber;
  final String vehicleName;
  final String dateLabel;
  final String status;
  final String actionLabel;
  final VoidCallback? onTap;
  final VoidCallback? onMarkDone;

  @override
  Widget build(BuildContext context) {
    final overdue = status == 'Overdue';
    return Card(
      margin: EdgeInsets.zero,
      color: RentEasyTheme.surface,
      elevation: 1,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: RentEasyTheme.outline),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      serviceName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: RentEasyTheme.ink,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  MaintenanceStatusBadge(status: status),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                '$plateNumber · $vehicleName',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: RentEasyTheme.neutralInk,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                dateLabel,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: overdue ? RentEasyTheme.error : RentEasyTheme.muted,
                  fontWeight: overdue ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
              if (onMarkDone != null) ...[
                const SizedBox(height: 10),
                SizedBox(
                  height: 40,
                  child: FilledButton(
                    onPressed: onMarkDone,
                    style: FilledButton.styleFrom(
                      backgroundColor: RentEasyTheme.infoContainer,
                      foregroundColor: RentEasyTheme.onInfoContainer,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      visualDensity: VisualDensity.compact,
                      shape: const StadiumBorder(),
                    ),
                    child: Text(actionLabel),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
