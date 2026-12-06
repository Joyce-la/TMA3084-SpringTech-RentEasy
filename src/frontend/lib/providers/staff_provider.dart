import 'dart:collection';

import 'package:flutter/foundation.dart';

import '../models/staff.dart';

class StaffProvider extends ChangeNotifier {
  StaffProvider({List<Staff>? initialStaff})
    : _staff = List<Staff>.from(initialStaff ?? _demoStaff);

  final List<Staff> _staff;

  String _searchQuery = '';

  List<Staff> get staff => UnmodifiableListView<Staff>(_staff);

  String get searchQuery => _searchQuery;

  List<Staff> get visibleStaff {
    final query = _searchQuery.trim().toLowerCase();

    if (query.isEmpty) {
      return staff;
    }

    return _staff.where((member) {
      return member.name.toLowerCase().contains(query) ||
          member.email.toLowerCase().contains(query);
    }).toList();
  }

  void setSearchQuery(String value) {
    if (_searchQuery == value) return;

    _searchQuery = value;
    notifyListeners();
  }

  Staff? staffById(String id) {
    for (final member in _staff) {
      if (member.id == id) return member;
    }

    return null;
  }

  bool addStaff(Staff newStaff) {
    final email = newStaff.email.trim().toLowerCase();

    if (_staff.any((member) => member.email.trim().toLowerCase() == email)) {
      return false;
    }

    _staff.add(newStaff);
    notifyListeners();
    return true;
  }

  bool updateStaff(Staff updatedStaff) {
    final index = _staff.indexWhere((member) => member.id == updatedStaff.id);

    if (index == -1) return false;

    final email = updatedStaff.email.trim().toLowerCase();

    final duplicateEmail = _staff.any(
      (member) =>
          member.id != updatedStaff.id &&
          member.email.trim().toLowerCase() == email,
    );

    if (duplicateEmail) return false;

    _staff[index] = updatedStaff;
    notifyListeners();
    return true;
  }

  bool removeStaff(String id) {
    final exists = _staff.any((member) => member.id == id);

    if (!exists) return false;

    _staff.removeWhere((member) => member.id == id);
    notifyListeners();
    return true;
  }

  static final List<Staff> _demoStaff = [
    Staff(
      id: 'ST001',
      name: 'Jason Liu',
      email: 'jason@renteasy.com',
      role: StaffRole.admin,
      permissions: StaffPermission.values.toSet(),
    ),
    Staff(
      id: 'ST002',
      name: 'Chloe Tan',
      email: 'chloe@renteasy.com',
      role: StaffRole.staff,
      permissions: {StaffPermission.manageFleet, StaffPermission.manageRentals},
    ),
    Staff(
      id: 'ST003',
      name: 'Bryan Khoo',
      email: 'bryan@renteasy.com',
      role: StaffRole.staff,
      permissions: {
        StaffPermission.managePayments,
        StaffPermission.viewReports,
      },
    ),
    Staff(
      id: 'ST004',
      name: 'Sarah Lim',
      email: 'sarah@renteasy.com',
      role: StaffRole.staff,
      permissions: {
        StaffPermission.manageMaintenance,
        StaffPermission.manageFleet,
      },
    ),
  ];
}
