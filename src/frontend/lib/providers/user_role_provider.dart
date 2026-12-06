import 'package:flutter/foundation.dart';

enum UserRole { owner, staff }

class UserRoleProvider extends ChangeNotifier {
  UserRole _currentRole = UserRole.owner;

  UserRole get currentRole => _currentRole;

  bool get isOwner => _currentRole == UserRole.owner;

  bool get isStaff => _currentRole == UserRole.staff;

  void setRole(UserRole role) {
    if (_currentRole == role) return;

    _currentRole = role;
    notifyListeners();
  }
}
