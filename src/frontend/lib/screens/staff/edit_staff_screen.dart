import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/staff.dart';
import '../../providers/staff_provider.dart';
import '../../widgets/app_top_bar.dart';

class EditStaffScreen extends StatefulWidget {
  const EditStaffScreen({super.key, required this.staffId});

  final String staffId;

  @override
  State<EditStaffScreen> createState() => _EditStaffScreenState();
}

class _EditStaffScreenState extends State<EditStaffScreen> {
  StaffRole _selectedRole = StaffRole.staff;
  Set<StaffPermission> _selectedPermissions = {};
  bool _initialized = false;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<StaffProvider>();
    final member = provider.staffById(widget.staffId);

    if (member == null) {
      return const Scaffold(
        body: Center(child: Text('Staff member not found.')),
      );
    }

    if (!_initialized) {
      _selectedRole = member.role;
      _selectedPermissions = Set<StaffPermission>.from(member.permissions);
      _initialized = true;
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF6F7F9),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 700),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const AppTopBar(title: 'Edit Staff'),
                  const SizedBox(height: 24),

                  Card(
                    color: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                      side: const BorderSide(color: Color(0xFFE2E5EB)),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            member.name,
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            member.email,
                            style: const TextStyle(color: Color(0xFF666C7A)),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 24),

                  Text(
                    'Staff Role',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),

                  DropdownButtonFormField<StaffRole>(
                    initialValue: _selectedRole,
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: StaffRole.admin,
                        child: Text('Admin'),
                      ),
                      DropdownMenuItem(
                        value: StaffRole.staff,
                        child: Text('Staff'),
                      ),
                    ],
                    onChanged: (role) {
                      if (role == null) return;

                      setState(() {
                        _selectedRole = role;
                      });
                    },
                  ),

                  const SizedBox(height: 24),

                  Text(
                    'Manage Permissions',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),

                  Expanded(
                    child: ListView(
                      children: StaffPermission.values.map((permission) {
                        return Card(
                          color: Colors.white,
                          elevation: 0,
                          margin: const EdgeInsets.only(bottom: 8),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: const BorderSide(color: Color(0xFFE2E5EB)),
                          ),
                          child: CheckboxListTile(
                            value: _selectedPermissions.contains(permission),
                            title: Text(_permissionLabel(permission)),
                            activeColor: const Color(0xFF004AC6),
                            controlAffinity: ListTileControlAffinity.leading,
                            onChanged: (checked) {
                              setState(() {
                                if (checked == true) {
                                  _selectedPermissions.add(permission);
                                } else {
                                  _selectedPermissions.remove(permission);
                                }
                              });
                            },
                          ),
                        );
                      }).toList(),
                    ),
                  ),

                  const SizedBox(height: 16),

                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text('Cancel'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: FilledButton(
                          onPressed: () {
                            final updatedStaff = member.copyWith(
                              role: _selectedRole,
                              permissions: _selectedPermissions,
                            );

                            final success = context
                                .read<StaffProvider>()
                                .updateStaff(updatedStaff);

                            if (!success) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Unable to update staff information.',
                                  ),
                                ),
                              );
                              return;
                            }

                            Navigator.pop(context, true);
                          },
                          child: const Text('Save Changes'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _permissionLabel(StaffPermission permission) {
    switch (permission) {
      case StaffPermission.manageFleet:
        return 'Manage Fleet';
      case StaffPermission.manageRentals:
        return 'Manage Rentals';
      case StaffPermission.managePayments:
        return 'Manage Payments';
      case StaffPermission.manageMaintenance:
        return 'Manage Maintenance';
      case StaffPermission.viewReports:
        return 'View Reports';
      case StaffPermission.manageStaffPermissions:
        return 'Manage Staff Permissions';
    }
  }
}
