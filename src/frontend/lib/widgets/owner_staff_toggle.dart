import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../providers/user_role_provider.dart';

class OwnerStaffToggle extends StatelessWidget {
  const OwnerStaffToggle({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<UserRoleProvider>(
      builder: (context, roleProvider, child) {
        return SegmentedButton<UserRole>(
          segments: const [
            ButtonSegment<UserRole>(
              value: UserRole.owner,
              label: Text('Owner'),
              icon: Icon(Icons.admin_panel_settings_outlined),
            ),
            ButtonSegment<UserRole>(
              value: UserRole.staff,
              label: Text('Staff'),
              icon: Icon(Icons.person_outline),
            ),
          ],
          selected: {roleProvider.currentRole},
          onSelectionChanged: (selectedRoles) {
            if (selectedRoles.isNotEmpty) {
              roleProvider.setRole(selectedRoles.first);
            }
          },
        );
      },
    );
  }
}
