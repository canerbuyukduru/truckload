// lib/core/services/auth_service.dart
// Mock kimlik doğrulama — hesap listesi + oturum yönetimi + SHA-256 şifre hash.
// Uyarı: Bu tarayıcı/cihaz üzerinde saklanan lokal bir mock'tur.
// Gerçek prodüksiyonda backend (Supabase Auth / Firebase Auth) kullan.

import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:shared_preferences/shared_preferences.dart';

class Account {
  final String id;
  final String name;
  final String phone;
  final String email;
  final String? company;
  final String passwordHash;
  final String salt;
  final DateTime createdAt;

  const Account({
    required this.id,
    required this.name,
    required this.phone,
    required this.email,
    this.company,
    required this.passwordHash,
    required this.salt,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'phone': phone,
        'email': email,
        'company': company,
        'passwordHash': passwordHash,
        'salt': salt,
        'createdAt': createdAt.toIso8601String(),
      };

  factory Account.fromJson(Map<String, dynamic> j) => Account(
        id: j['id'] as String,
        name: j['name'] as String,
        phone: j['phone'] as String,
        email: j['email'] as String,
        company: j['company'] as String?,
        passwordHash: j['passwordHash'] as String,
        salt: j['salt'] as String,
        createdAt: DateTime.parse(j['createdAt'] as String),
      );
}

class PasswordStrength {
  final bool hasMinLength;
  final bool hasUpper;
  final bool hasLower;
  final bool hasDigit;
  final bool hasSpecial;

  const PasswordStrength({
    required this.hasMinLength,
    required this.hasUpper,
    required this.hasLower,
    required this.hasDigit,
    required this.hasSpecial,
  });

  bool get isStrong => hasMinLength && hasUpper && hasLower && hasDigit && hasSpecial;

  int get score {
    var s = 0;
    if (hasMinLength) s++;
    if (hasUpper) s++;
    if (hasLower) s++;
    if (hasDigit) s++;
    if (hasSpecial) s++;
    return s;
  }
}

class AuthService {
  static final AuthService _instance = AuthService._internal();
  factory AuthService() => _instance;
  AuthService._internal();

  static const _kAccounts = 'auth_accounts';
  static const _kSessionId = 'auth_session_id';
  static const _kPhone = 'auth_user_phone';
  static const _kJobSeeking = 'app_job_seeking';
  static const _kNotifications = 'app_notifications';

  List<Account> _accounts = [];
  Account? _currentUser;
  String? _phone;
  bool _isJobSeeking = true;
  bool _notificationsEnabled = true;

  Account? get currentUser => _currentUser;
  bool get isLoggedIn => _currentUser != null || (_phone != null && _phone!.isNotEmpty);
  String get currentPhoneNumber => _phone ?? _currentUser?.phone ?? '+90 506 020 62 20';
  bool get isJobSeeking => _isJobSeeking;
  bool get notificationsEnabled => _notificationsEnabled;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kAccounts);
    if (raw != null && raw.isNotEmpty) {
      final list = (jsonDecode(raw) as List).cast<Map<String, dynamic>>();
      _accounts = list.map(Account.fromJson).toList();
    }
    final sessionId = prefs.getString(_kSessionId);
    if (sessionId != null) {
      _currentUser = _accounts.where((a) => a.id == sessionId).firstOrNull;
    }
    _phone = prefs.getString(_kPhone);
    _isJobSeeking = prefs.getBool(_kJobSeeking) ?? true;
    _notificationsEnabled = prefs.getBool(_kNotifications) ?? true;
  }

  Future<void> setJobSeeking(bool val) async {
    _isJobSeeking = val;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kJobSeeking, val);
  }

  Future<void> setNotificationsEnabled(bool val) async {
    _notificationsEnabled = val;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kNotifications, val);
  }

  Future<void> loginWithPhone(String phone, {String? name}) async {
    _phone = phone.trim();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kPhone, _phone!);
    final normalized = _normalize(phone);
    var acc = _accounts.where((a) => _normalize(a.phone) == normalized).firstOrNull;
    if (acc == null) {
      final salt = _newSalt();
      acc = Account(
        id: 'u-${DateTime.now().microsecondsSinceEpoch}',
        name: name ?? 'Kullanıcı',
        phone: phone.trim(),
        email: '${normalized.isNotEmpty ? normalized : "user"}@yukbul.app',
        passwordHash: _hash('Demo123!', salt),
        salt: salt,
        createdAt: DateTime.now(),
      );
      _accounts.add(acc);
      await _persistAccounts();
    }
    await _startSession(acc);
  }

  Future<void> deleteAccount() async {
    if (_currentUser != null) {
      _accounts.removeWhere((a) => a.id == _currentUser!.id);
      await _persistAccounts();
    }
    _phone = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kPhone);
    await logout();
  }

  Future<void> _persistAccounts() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _kAccounts,
      jsonEncode(_accounts.map((a) => a.toJson()).toList()),
    );
  }

  // ── Şifre Güvenliği ─────────────────────────────────────────────────────────

  static PasswordStrength evaluatePassword(String password) {
    return PasswordStrength(
      hasMinLength: password.length >= 8,
      hasUpper: RegExp(r'[A-ZÇĞİÖŞÜ]').hasMatch(password),
      hasLower: RegExp(r'[a-zçğıöşü]').hasMatch(password),
      hasDigit: RegExp(r'[0-9]').hasMatch(password),
      hasSpecial: RegExp(r'[!@#\$%^&*()_\-+=\[\]{};:,.<>?/|~`]').hasMatch(password),
    );
  }

  String _hash(String password, String salt) {
    return sha256.convert(utf8.encode('$salt::$password')).toString();
  }

  String _newSalt() {
    final now = DateTime.now().microsecondsSinceEpoch;
    return sha256.convert(utf8.encode('$now-${_accounts.length}')).toString().substring(0, 16);
  }

  // ── Register / Login ────────────────────────────────────────────────────────

  bool phoneExists(String phone) {
    final n = _normalize(phone);
    return _accounts.any((a) => _normalize(a.phone) == n);
  }

  bool emailExists(String email) {
    final n = email.trim().toLowerCase();
    return _accounts.any((a) => a.email.toLowerCase() == n);
  }

  /// Yeni hesap oluşturur. [identifier] telefon veya email olabilir.
  Future<Account> register({
    required String name,
    required String phone,
    required String email,
    String? company,
    required String password,
  }) async {
    if (phoneExists(phone)) {
      throw AuthException('Bu telefon numarası zaten kayıtlı.');
    }
    if (emailExists(email)) {
      throw AuthException('Bu e-posta adresi zaten kayıtlı.');
    }
    final strength = evaluatePassword(password);
    if (!strength.isStrong) {
      throw AuthException(
        'Şifre yeterince güçlü değil. En az 8 karakter; büyük harf, küçük harf, rakam ve özel karakter içermeli.',
      );
    }
    final salt = _newSalt();
    final account = Account(
      id: 'u-${DateTime.now().microsecondsSinceEpoch}',
      name: name.trim(),
      phone: phone.trim(),
      email: email.trim().toLowerCase(),
      company: (company == null || company.trim().isEmpty) ? null : company.trim(),
      passwordHash: _hash(password, salt),
      salt: salt,
      createdAt: DateTime.now(),
    );
    _accounts.add(account);
    await _persistAccounts();
    await _startSession(account);
    return account;
  }

  /// Telefon veya email + şifre ile giriş.
  Future<Account> login({required String identifier, required String password}) async {
    final id = identifier.trim();
    final isEmail = id.contains('@');
    final acc = _accounts.where((a) {
      if (isEmail) return a.email.toLowerCase() == id.toLowerCase();
      return _normalize(a.phone) == _normalize(id);
    }).firstOrNull;

    if (acc == null) {
      throw AuthException('Kullanıcı bulunamadı. Önce kayıt olmalısın.');
    }
    final hash = _hash(password, acc.salt);
    if (hash != acc.passwordHash) {
      throw AuthException('Şifre hatalı.');
    }
    await _startSession(acc);
    return acc;
  }

  Future<void> _startSession(Account acc) async {
    _currentUser = acc;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kSessionId, acc.id);
  }

  Future<void> logout() async {
    _currentUser = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kSessionId);
  }

  String _normalize(String phone) => phone.replaceAll(RegExp(r'\D'), '');
}

class AuthException implements Exception {
  final String message;
  const AuthException(this.message);
  @override
  String toString() => message;
}
