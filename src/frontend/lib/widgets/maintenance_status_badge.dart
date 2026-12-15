import 'package:material_ui/material_ui.dart';

import '../theme/rent_easy_theme.dart';

class MaintenanceStatusBadge extends StatelessWidget {
  const MaintenanceStatusBadge({super.key, required this.status});

  final String status;

  (Color, Color) get _colors => switch (status) {
    'Overdue' => (RentEasyTheme.onErrorContainer, RentEasyTheme.errorContainer),
    'Scheduled' => (
      RentEasyTheme.onWarningContainer,
      RentEasyTheme.warningContainer,
    ),
    'In Progress' => (
      RentEasyTheme.onInfoContainer,
      RentEasyTheme.infoContainer,
    ),
    'Done' => (
      RentEasyTheme.onSuccessContainer,
      RentEasyTheme.successContainer,
    ),
    _ => (RentEasyTheme.muted, RentEasyTheme.neutralContainer),
  };

  @override
  Widget build(BuildContext context) {
    final (color, background) = _colors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(_icon, size: 14, color: color),
          const SizedBox(width: 4),
          Text(
            status,
            style: TextStyle(
              color: color,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  IconData get _icon => switch (status) {
    'Overdue' => Icons.warning_amber_rounded,
    'Scheduled' => Icons.event_available_outlined,
    'In Progress' => Icons.build_circle_outlined,
    'Done' => Icons.check_circle_outline,
    _ => Icons.help_outline,
  };
}
