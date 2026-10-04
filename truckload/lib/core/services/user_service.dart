// lib/core/services/user_service.dart
// Kullanıcı rolü (yük veren / taşıyıcı) yönetimi.
// Hesap ve oturum işlemleri AuthService'te.

import 'package:shared_preferences/shared_preferences.dart';

enum UserRole { shipper, carrier }

class UserService {
  static final UserService _instance = UserService._internal();
  factory UserService() => _instance;
  UserService._internal();

  static const _kRole = 'user_role';

  UserRole? _role;
  UserRole? get role => _role;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final s = prefs.getString(_kRole);
    if (s == 'shipper') _role = UserRole.shipper;
    if (s == 'carrier') _role = UserRole.carrier;
  }

  Future<void> setRole(UserRole role) async {
    _role = role;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kRole, role == UserRole.shipper ? 'shipper' : 'carrier');
  }

  Future<void> resetRole() async {
    _role = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kRole);
  }
}
