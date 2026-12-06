import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/staff.dart';
import '../../providers/staff_provider.dart';
import '../../widgets/app_top_bar.dart';

class AddStaffScreen extends StatefulWidget {
  const AddStaffScreen({super.key});

  @override
  State<AddStaffScreen> createState() => _AddStaffScreenState();
}

class _AddStaffScreenState extends State<AddStaffScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();

  StaffRole _selectedRole = StaffRole.staff;

  final Set<StaffPermission> _selectedPermissions = {};

  final Map<StaffPermission, String> _permissionLabels = {
    StaffPermission.manageFleet: 'Manage Fleet',
    StaffPermission.manageRentals: 'Manage Rentals',
    StaffPermission.managePayments: 'Manage Payments',
    StaffPermission.manageMaintenance: 'Manage Maintenance',
    StaffPermission.viewReports: 'View Reports',
    StaffPermission.manageStaffPermissions: 'Manage Staff Permissions',
  };

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  void _saveStaff() {
    if (!_formKey.currentState!.validate()) return;

    final newStaff = Staff(
      id: 'ST${DateTime.now().millisecondsSinceEpoch}',
      name: _nameController.text.trim(),
      email: _emailController.text.trim(),
      role: _selectedRole,
      permissions: Set<StaffPermission>.from(_selectedPermissions),
    );

    final success = context.read<StaffProvider>().addStaff(newStaff);

    if (!success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('This email address is already registered.'),
        ),
      );
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Staff member added successfully.')),
    );

    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F7F9),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const AppTopBar(title: 'Add Staff'),
                    const SizedBox(height: 24),

                    Expanded(
                      child: SingleChildScrollView(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Staff Information',
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                            const SizedBox(height: 16),

                            TextFormField(
                              controller: _nameController,
                              decoration: const InputDecoration(
                                labelText: 'Full Name',
                                border: OutlineInputBorder(),
                                filled: true,
                                fillColor: Colors.white,
                              ),
                              validator: (value) {
                                if (value == null || value.trim().isEmpty) {
                                  return 'Please enter the staff name.';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 16),

                            TextFormField(
                              controller: _emailController,
                              keyboardType: TextInputType.emailAddress,
                              decoration: const InputDecoration(
                                labelText: 'Email Address',
                                border: OutlineInputBorder(),
                                filled: true,
                                fillColor: Colors.white,
                              ),
                              validator: (value) {
                                final email = value?.trim() ?? '';

                                if (email.isEmpty) {
                                  return 'Please enter an email address.';
                                }

                                if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                                    .hasMatch(email)) {
                                  return 'Please enter a valid email address.';
                                }

                                return null;
                              },
                            ),
                            const SizedBox(height: 24),

                            Text(
                              'Staff Role',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const SizedBox(height: 12),

                            DropdownButtonFormField<StaffRole>(
                              initialValue: _selectedRole,
                              decoration: const InputDecoration(
                                border: OutlineInputBorder(),
                                filled: true,
                                fillColor: Colors.white,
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
                              onChanged: (value) {
                                if (value != null) {
                                  setState(() {
                                    _selectedRole = value;
                                  });
                                }
                              },
                            ),
                            const SizedBox(height: 24),

                            Text(
                              'Assign Permissions',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const SizedBox(height: 8),

                            const Text(
                              'Select the permissions this staff member '
                              'is allowed to access.',
                              style: TextStyle(color: Color(0xFF666C7A)),
                            ),
                            const SizedBox(height: 12),

                            Card(
                              color: Colors.white,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                                side: const BorderSide(
                                  color: Color(0xFFE2E5EB),
                                ),
                              ),
                              child: Column(
                                children: StaffPermission.values.map((
                                  permission,
                                ) {
                                  return CheckboxListTile(
                                    title: Text(_permissionLabels[permission]!),
                                    value: _selectedPermissions.contains(
                                      permission,
                                    ),
                                    onChanged: (checked) {
                                      setState(() {
                                        if (checked == true) {
                                          _selectedPermissions.add(permission);
                                        } else {
                                          _selectedPermissions.remove(
                                            permission,
                                          );
                                        }
                                      });
                                    },
                                    controlAffinity:
                                        ListTileControlAffinity.leading,
                                  );
                                }).toList(),
                              ),
                            ),
                            const SizedBox(height: 24),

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
                                    onPressed: _saveStaff,
                                    child: const Text('Add Staff'),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
