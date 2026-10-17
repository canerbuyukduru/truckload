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
  static const _kCarrierVerified = 'auth_carrier_verified';
  static const _kPlateNumber = 'auth_plate_number';
  static const _kKDocNumber = 'auth_k_doc_number';
  static const _kSrcDocNumber = 'auth_src_doc_number';
  static const _kCompanyTitle = 'auth_company_title';
  static const _kTaxNumber = 'auth_tax_number';
  static const _kTaxOffice = 'auth_tax_office';
  static const _kReturnAlarms = 'auth_return_alarms';

  List<Account> _accounts = [];
  Account? _currentUser;
  String? _phone;
  bool _isJobSeeking = true;
  bool _notificationsEnabled = true;
  bool _isCarrierVerified = false;
  String? _plateNumber;
  String? _kDocNumber;
  String? _srcDocNumber;
  String? _companyTitle;
  String? _taxNumber;
  String? _taxOffice;
  List<String> _returnAlarms = [];

  Account? get currentUser => _currentUser;
  bool get isLoggedIn => _currentUser != null || (_phone != null && _phone!.isNotEmpty);
  String get currentPhoneNumber => _phone ?? _currentUser?.phone ?? '+90 506 020 62 20';
  bool get isJobSeeking => _isJobSeeking;
  bool get notificationsEnabled => _notificationsEnabled;
  bool get isCarrierVerified => _isCarrierVerified;
  String? get plateNumber => _plateNumber;
  String? get kDocNumber => _kDocNumber;
  String? get srcDocNumber => _srcDocNumber;
  String? get companyTitle => _companyTitle;
  String? get taxNumber => _taxNumber;
  String? get taxOffice => _taxOffice;
  List<String> get returnAlarms => List.unmodifiable(_returnAlarms);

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
    _isCarrierVerified = prefs.getBool(_kCarrierVerified) ?? false;
    _plateNumber = prefs.getString(_kPlateNumber);
    _kDocNumber = prefs.getString(_kKDocNumber);
    _srcDocNumber = prefs.getString(_kSrcDocNumber);
    _companyTitle = prefs.getString(_kCompanyTitle);
    _taxNumber = prefs.getString(_kTaxNumber);
    _taxOffice = prefs.getString(_kTaxOffice);
    _returnAlarms = prefs.getStringList(_kReturnAlarms) ?? [];
  }

  Future<void> saveCarrierVerification({
    required String plate,
    required String kDoc,
    required String srcDoc,
  }) async {
    _isCarrierVerified = true;
    _plateNumber = plate.trim();
    _kDocNumber = kDoc.trim();
    _srcDocNumber = srcDoc.trim();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kCarrierVerified, true);
    await prefs.setString(_kPlateNumber, _plateNumber!);
    await prefs.setString(_kKDocNumber, _kDocNumber!);
    await prefs.setString(_kSrcDocNumber, _srcDocNumber!);
  }

  Future<void> saveShipperVerification({
    required String companyTitle,
    required String taxNumber,
    required String taxOffice,
  }) async {
    _companyTitle = companyTitle.trim();
    _taxNumber = taxNumber.trim();
    _taxOffice = taxOffice.trim();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kCompanyTitle, _companyTitle!);
    await prefs.setString(_kTaxNumber, _taxNumber!);
    await prefs.setString(_kTaxOffice, _taxOffice!);
  }

  Future<bool> addReturnAlarm(String route) async {
    if (_returnAlarms.contains(route)) return false;
    _returnAlarms.add(route);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_kReturnAlarms, _returnAlarms);
    return true;
  }

  Future<void> removeReturnAlarm(String route) async {
    _returnAlarms.remove(route);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_kReturnAlarms, _returnAlarms);
  }

  bool hasReturnAlarm(String route) => _returnAlarms.contains(route);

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
    _isCarrierVerified = false;
    _plateNumber = null;
    _kDocNumber = null;
    _srcDocNumber = null;
    _companyTitle = null;
    _taxNumber = null;
    _taxOffice = null;
    _returnAlarms.clear();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kPhone);
    await prefs.remove(_kCarrierVerified);
    await prefs.remove(_kPlateNumber);
    await prefs.remove(_kKDocNumber);
    await prefs.remove(_kSrcDocNumber);
    await prefs.remove(_kCompanyTitle);
    await prefs.remove(_kTaxNumber);
    await prefs.remove(_kTaxOffice);
    await prefs.remove(_kReturnAlarms);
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
