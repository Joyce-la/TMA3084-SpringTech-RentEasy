enum StaffRole { admin, staff }

enum StaffPermission {
  manageFleet,
  manageRentals,
  managePayments,
  manageMaintenance,
  viewReports,
  manageStaffPermissions,
}

class Staff {
  final String id;
  final String name;
  final String email;
  final StaffRole role;
  final Set<StaffPermission> permissions;

  Staff({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    Set<StaffPermission>? permissions,
  }) : permissions = permissions ?? {};

  Staff copyWith({
    String? name,
    String? email,
    StaffRole? role,
    Set<StaffPermission>? permissions,
  }) {
    return Staff(
      id: id,
      name: name ?? this.name,
      email: email ?? this.email,
      role: role ?? this.role,
      permissions: permissions ?? this.permissions,
    );
  }

  bool hasPermission(StaffPermission permission) {
    return permissions.contains(permission);
  }
}
