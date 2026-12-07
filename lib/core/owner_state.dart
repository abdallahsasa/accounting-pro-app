import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show defaultTargetPlatform, kIsWeb;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'design.dart';
import 'owner_api.dart';

final ownerProvider = Provider<OwnerState>((ref) {
  final state = OwnerState(OwnerApi(), OwnerVault());
  ref.onDispose(state.dispose);
  return state;
});

class OwnerState extends ChangeNotifier {
  OwnerState(this.api, this.vault);

  final OwnerApi api;
  final OwnerVault vault;
  late final preferences = SharedPreferencesAsync();
  OwnerSession? session;
  String language = 'ar';
  bool initializing = true;
  bool authenticating = false;
  String loginServer = defaultServer;
  bool biometricEnabled = false;
  bool privacyCover = false;
  int lockMinutes = 5;
  int _sessionGeneration = 0;
  Timer? _lockTimer;
  DateTime? _lastActivity;
  DateTime? _backgroundAt;
  bool _interactive = true;
  final _localAuth = LocalAuthentication();

  bool get locked => biometricEnabled && session == null;

  Future<bool> biometricAvailable() async {
    if (kIsWeb ||
        ![
          TargetPlatform.android,
          TargetPlatform.iOS,
        ].contains(defaultTargetPlatform)) {
      return false;
    }
    try {
      final enrolled = await _localAuth.getAvailableBiometrics();
      return enrolled.contains(BiometricType.strong) ||
          (defaultTargetPlatform == TargetPlatform.iOS &&
              enrolled.any(
                (type) =>
                    type == BiometricType.face ||
                    type == BiometricType.fingerprint,
              ));
    } catch (_) {
      return false;
    }
  }

  Future<void> initialize() async {
    try {
      language = await preferences.getString('language') == 'en' ? 'en' : 'ar';
      final saved = await preferences.getInt('lockMinutes');
      if (const [0, 1, 5, 15].contains(saved)) lockMinutes = saved!;
      final server = await vault.lockedServer();
      biometricEnabled = server != null;
      loginServer = server ?? defaultServer;
      if (!biometricEnabled) session = await vault.restore();
    } catch (_) {
      session = null;
    } finally {
      initializing = false;
      notifyListeners();
    }
  }

  Future<void> toggleLanguage() async {
    language = language == 'ar' ? 'en' : 'ar';
    notifyListeners();
    await preferences.setString('language', language);
  }

  Future<void> login(String server, String identifier, String password) async {
    if (authenticating) return;
    authenticating = true;
    notifyListeners();
    try {
      final result = await api.login(
        serverUri(server),
        identifier,
        password,
        language,
      );
      await vault.clear();
      await vault.save(result);
      _sessionGeneration++;
      biometricEnabled = false;
      loginServer = result.server.toString();
      session = result;
    } finally {
      authenticating = false;
      notifyListeners();
    }
  }

  Future<void> logout() async {
    authenticating = true;
    _sessionGeneration++;
    biometricEnabled = false;
    session = null;
    _lockTimer?.cancel();
    vault.forgetUnlockedKey();
    final clearing = vault.clear();
    notifyListeners();
    try {
      await clearing;
    } finally {
      authenticating = false;
      notifyListeners();
    }
  }

  Future<void> enrollBiometrics() async {
    final active = session;
    if (active == null || authenticating || biometricEnabled) return;
    authenticating = true;
    notifyListeners();
    try {
      if (!await biometricAvailable() || active != session) {
        throw StateError('Biometrics unavailable');
      }
      await vault.protect(active, language);
      if (session != active) return;
      biometricEnabled = true;
      loginServer = active.server.toString();
      _lastActivity = DateTime.now();
    } finally {
      authenticating = false;
      if (!_interactive) {
        lock();
      } else {
        activity();
      }
      notifyListeners();
    }
  }

  Future<bool> unlock() async {
    if (!locked || authenticating || !_interactive) return false;
    final generation = _sessionGeneration;
    authenticating = true;
    notifyListeners();
    try {
      if (!await biometricAvailable()) return false;
      final restored = await vault.unlock(language);
      if (restored == null ||
          !locked ||
          generation != _sessionGeneration ||
          _backgroundAt != null) {
        vault.forgetUnlockedKey();
        return false;
      }
      session = restored;
      _lastActivity = DateTime.now();
      return true;
    } catch (_) {
      vault.forgetUnlockedKey();
      return false;
    } finally {
      authenticating = false;
      activity();
      notifyListeners();
    }
  }

  Future<void> setLockMinutes(int minutes) async {
    lockMinutes = minutes;
    activity();
    notifyListeners();
    await preferences.setInt('lockMinutes', minutes);
  }

  void activity() {
    if (!biometricEnabled || session == null || !_interactive) return;
    _lastActivity = DateTime.now();
    _lockTimer?.cancel();
    if (lockMinutes > 0) {
      _lockTimer = Timer(Duration(minutes: lockMinutes), lock);
    }
  }

  void lock() {
    if (!biometricEnabled || session == null) return;
    _lockTimer?.cancel();
    session = null;
    vault.forgetUnlockedKey();
    notifyListeners();
  }

  void lifecycle(AppLifecycleState state) {
    _interactive = state == AppLifecycleState.resumed;
    privacyCover = !_interactive;
    if (state == AppLifecycleState.hidden ||
        state == AppLifecycleState.paused) {
      _backgroundAt ??= DateTime.now();
      if (lockMinutes == 0) lock();
    } else if (_interactive) {
      final last = _lastActivity ?? _backgroundAt;
      if (last != null &&
          lockMinutes > 0 &&
          DateTime.now().difference(last) >= Duration(minutes: lockMinutes)) {
        lock();
      }
      _backgroundAt = null;
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _lockTimer?.cancel();
    super.dispose();
  }

  Future<Json> read(String endpoint, [Json? query]) async {
    final active = session;
    final generation = _sessionGeneration;
    if (active == null) throw StateError('No session');
    try {
      final response = await api.read(active, endpoint, language, query);
      if (session != active) throw StateError('Session changed');
      return response;
    } on DioException catch (error) {
      if (error.response?.statusCode == 401 &&
          generation == _sessionGeneration) {
        await logout();
      }
      rethrow;
    }
  }
}

class ReportFilter {
  ReportFilter({required this.from, required this.to, this.branch});
  final DateTime from;
  final DateTime to;
  final int? branch;

  Json get period => {
    'from': dayKey(from),
    'to': dayKey(to),
    if (branch != null) 'branch_id': branch,
  };

  Json inventory(String search, bool lowStock) => {
    if (branch != null) 'branch_id': branch,
    'low_stock_only': lowStock ? 1 : 0,
    if (search.trim().isNotEmpty) 'q': search.trim(),
  };
}

bool isOfflineError(Object error) =>
    error is DioException &&
    const {
      DioExceptionType.connectionError,
      DioExceptionType.connectionTimeout,
      DioExceptionType.receiveTimeout,
      DioExceptionType.sendTimeout,
    }.contains(error.type);
