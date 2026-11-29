import 'package:material_ui/material_ui.dart';
import 'package:src/widgets/vehicle_photo.dart';

class VehicleCard extends StatelessWidget {
  const VehicleCard({
    super.key,
    required this.plate,
    required this.name,
    required this.type,
    required this.services,
    required this.statusLabel,
    this.taxExpiryDays,
    this.insuranceExpiryDays,
    this.photoPath,
    this.onTap,
  });

  final String plate;
  final String name;
  final String type;
  final int services;
  final String statusLabel;
  final int? taxExpiryDays;
  final int? insuranceExpiryDays;
  final String? photoPath;
  final VoidCallback? onTap;

  static const Color _green = Color(0xFF419766);
  static const Color _blue = Color(0xFF4B83B9);
  static const Color _orange = Color(0xFFD88935);
  static const Color _red = Color(0xFFC94F4F);
  static const Color _grey = Color(0xFF6B6C76);

  String get _statusKey => statusLabel.trim().toLowerCase();

  Color get _statusColor => switch (_statusKey) {
    'available' => _green,
    'rented' => _blue,
    'maintenance' => _orange,
    _ => _grey,
  };

  IconData get _statusIcon => switch (_statusKey) {
    'available' => Icons.check_circle_outline,
    'rented' => Icons.key_outlined,
    'maintenance' => Icons.build_outlined,
    'unavailable' => Icons.block,
    _ => Icons.info_outline,
  };

  static String _expiryText(String label, int days) {
    if (days < 0) return '$label expired';
    if (days == 0) return '$label expires today';
    if (days == 1) return '$label expires tomorrow';
    return '$label expires in $days days';
  }

  @override
  Widget build(BuildContext context) {
    final tax = taxExpiryDays;
    final insurance = insuranceExpiryDays;

    String? alertLabel;
    int? alertDays;
    if (tax != null && tax <= 30) {
      alertLabel = 'Road tax';
      alertDays = tax;
    }
    if (insurance != null &&
        insurance <= 30 &&
        (alertDays == null || insurance < alertDays)) {
      alertLabel = 'Insurance';
      alertDays = insurance;
    }

    final label = alertLabel;
    final days = alertDays;
    final showTax = label != null && days != null;
    final taxUrgent = days != null && days <= 7;

    final infoColor = taxUrgent ? _red : (showTax ? _orange : Colors.black87);
    final iconColor = taxUrgent
        ? _red
        : (showTax ? _orange : Colors.grey.shade600);
    final infoText = (label != null && days != null)
        ? _expiryText(label, days)
        : (services == 0
              ? 'No services recorded'
              : '$services service${services > 1 ? 's' : ''} recorded');

    return Card(
      margin: EdgeInsets.zero,
      color: Colors.white,
      elevation: 1,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: Color(0xFFE7E8EC)),
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Container(
                width: 5,
                decoration: BoxDecoration(
                  color: _statusColor,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 0, 12),
              child: VehiclePhoto(
                path: photoPath,
                width: 96,
                height: 54,
                enlargeable: true,
              ),
            ),
            Expanded(
              child: InkWell(
                onTap: onTap,
                borderRadius: BorderRadius.circular(10),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              plate,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          _StatusPill(
                            label: statusLabel,
                            color: _statusColor,
                            icon: _statusIcon,
                          ),
                        ],
                      ),
                      const SizedBox(height: 5),
                      Text(
                        '$name · $type',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey.shade800,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Row(
                        children: [
                          Icon(
                            showTax
                                ? Icons.event_outlined
                                : Icons.build_outlined,
                            size: 14,
                            color: iconColor,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              infoText,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13,
                                color: infoColor,
                                fontWeight: showTax ? FontWeight.w600 : null,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({
    required this.label,
    required this.color,
    required this.icon,
  });

  final String label;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withAlpha(31),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
