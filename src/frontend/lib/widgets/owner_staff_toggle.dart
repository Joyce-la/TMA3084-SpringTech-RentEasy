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
          showSelectedIcon: true,
          segments: const [
            ButtonSegment<UserRole>(
              value: UserRole.owner,
              label: Text('Owner'),
            ),
            ButtonSegment<UserRole>(
              value: UserRole.staff,
              label: Text('Staff'),
              icon: Icon(Icons.person_outline, size: 18),
            ),
          ],
          selected: {roleProvider.currentRole},
          onSelectionChanged: (selectedRoles) {
            if (selectedRoles.isNotEmpty) {
              roleProvider.setRole(selectedRoles.first);
            }
          },
          style: ButtonStyle(
            visualDensity: VisualDensity.compact,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            padding: const WidgetStatePropertyAll(
              EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            ),
            minimumSize: const WidgetStatePropertyAll(Size(0, 40)),
            textStyle: const WidgetStatePropertyAll(
              TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
            ),
            foregroundColor: const WidgetStatePropertyAll(Color(0xFF263247)),
            backgroundColor: WidgetStateProperty.resolveWith((states) {
              if (states.contains(WidgetState.selected)) {
                return const Color(0xFFE7E9FA);
              }
              return Colors.white;
            }),
            side: const WidgetStatePropertyAll(
              BorderSide(color: Color(0xFF9296A0), width: 1),
            ),
            shape: const WidgetStatePropertyAll(
              RoundedRectangleBorder(
                borderRadius: BorderRadius.all(Radius.circular(24)),
              ),
            ),
          ),
        );
      },
    );
  }
}
