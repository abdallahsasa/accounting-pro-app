import 'dart:convert';

import 'package:cryptography/cryptography.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

typedef Json = Map<String, dynamic>;

const defaultServer = 'https://accounting.threedigitsoftware.com';

Json jsonObject(Object? value) {
  if (value is Json) return value;
  throw const FormatException('Expected an object');
}

List<Json> jsonRows(Object? value) => value is List
    ? value.map(jsonObject).toList(growable: false)
    : throw const FormatException('Expected a list');

Uri serverUri(String input) {
  final uri = Uri.tryParse(input.trim());
  if (uri == null ||
      !uri.hasAuthority ||
      uri.host.isEmpty ||
      uri.userInfo.isNotEmpty ||
      uri.hasQuery ||
      uri.hasFragment ||
      (uri.path.isNotEmpty && uri.path != '/') ||
      (uri.scheme != 'https' && (kReleaseMode || uri.scheme != 'http'))) {
    throw const FormatException('Invalid server URL');
  }
  return uri.replace(path: '');
}

class OwnerSession {
  OwnerSession({
    required this.server,
    required this.token,
    required this.owner,
    required this.organization,
  }) {
    if (token.isEmpty || owner['id'] is! int || organization['id'] is! int) {
      throw const FormatException('Invalid session');
    }
  }

  factory OwnerSession.fromJson(Json json) => OwnerSession(
    server: serverUri(json['server'] as String),
    token: json['token'] as String,
    owner: jsonObject(json['owner']),
    organization: jsonObject(json['organization']),
  );

  final Uri server;
  final String token;
  final Json owner;
  final Json organization;

  Json toJson() => {
    'server': server.toString(),
    'token': token,
    'owner': owner,
    'organization': organization,
  };

  List<Object?> get scope => [
    server.toString(),
    owner['id'],
    organization['id'],
  ];
}

class OwnerApi {
  OwnerApi({Dio? dio})
    : _dio =
          dio ?? Dio(BaseOptions(connectTimeout: const Duration(seconds: 15)));
  final Dio _dio;

  Future<Json> _request(
    Uri server,
    String endpoint,
    String language, {
    String? token,
    Json? query,
    Json? body,
  }) async {
    final url = server.resolve('/api/v1/owner/$endpoint');
    final response = await _dio.request<Json>(
      url.toString(),
      queryParameters: query,
      data: body,
      options: Options(
        method: body == null ? 'GET' : 'POST',
        followRedirects: false,
        receiveTimeout: const Duration(seconds: 20),
        sendTimeout: const Duration(seconds: 20),
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
          'Accept-Language': language,
          if (token != null) 'Authorization': 'Bearer $token',
        },
      ),
    );
    final data = jsonObject(response.data);
    if (data['ok'] != true) {
      throw const FormatException('Unsuccessful response');
    }
    return data;
  }

  Future<OwnerSession> login(
    Uri server,
    String identifier,
    String password,
    String language,
  ) async {
    final data = await _request(
      server,
      'login',
      language,
      body: {'identifier': identifier, 'password': password},
    );
    return OwnerSession.fromJson({...data, 'server': server.toString()});
  }

  Future<Json> read(
    OwnerSession session,
    String endpoint,
    String language, [
    Json? query,
  ]) => _request(
    session.server,
    endpoint,
    language,
    token: session.token,
    query: query,
  );
}

class OwnerVault {
  OwnerVault([this._storage = const FlutterSecureStorage()]);
  final FlutterSecureStorage _storage;
  final _cipher = AesGcm.with256bits();
  Future<void> _pendingWrite = Future.value();

  Future<void> _write(Future<void> Function() operation) {
    final next = _pendingWrite.then((_) => operation());
    _pendingWrite = next.then<void>(
      (_) {},
      onError: (Object _, StackTrace _) {},
    );
    return next;
  }

  static const _session = 'owner.session';
  static const _snapshot = 'owner.dashboard';
  static const _snapshotKey = 'owner.dashboard.key';
  static const _lockMarker = 'owner.lock';
  static const _protectedSession = 'owner.protected_session';
  SecretKey? _protectedSnapshotKey;

  FlutterSecureStorage _biometrics(String language) {
    final arabic = language == 'ar';
    return FlutterSecureStorage(
      aOptions: AndroidOptions.biometric(
        storageNamespace: 'owner_biometrics',
        enforceBiometrics: true,
        requireBiometricsPerOperation: true,
        biometricType: AndroidBiometricType.strongBiometricOnly,
        migrateOnAlgorithmChange: false,
        resetOnError: false,
        biometricPromptTitle: arabic
            ? 'فتح بوابة المالك'
            : 'Unlock Owner Portal',
        biometricPromptSubtitle: arabic
            ? 'تحقّق من هويتك'
            : 'Verify your identity',
        biometricPromptNegativeButton: arabic ? 'إلغاء' : 'Cancel',
      ),
      iOptions: const IOSOptions(
        accountName: 'owner_biometrics',
        accessibility: KeychainAccessibility.passcode,
        accessControlFlags: [AccessControlFlag.biometryCurrentSet],
      ),
    );
  }

  Future<String?> lockedServer() => _storage.read(key: _lockMarker);

  Future<void> protect(OwnerSession session, String language) => _write(
    () async {
      final key = await _cipher.newSecretKey();
      await _biometrics(language).write(
        key: _protectedSession,
        value: jsonEncode({
          'session': session.toJson(),
          'key': base64Encode(await key.extractBytes()),
        }),
      );
      await _storage.write(key: _lockMarker, value: session.server.toString());
      await _storage.delete(key: _session);
      await _storage.delete(key: _snapshotKey);
      await _storage.delete(key: _snapshot);
      _protectedSnapshotKey = key;
    },
  );

  Future<OwnerSession?> unlock(String language) async {
    await _pendingWrite;
    final value = await _biometrics(language).read(key: _protectedSession);
    if (value == null) return null;
    final payload = jsonObject(jsonDecode(value));
    final session = OwnerSession.fromJson(jsonObject(payload['session']));
    if (session.server.toString() != await lockedServer()) return null;
    _protectedSnapshotKey = SecretKey(base64Decode(payload['key'] as String));
    return session;
  }

  void forgetUnlockedKey() => _protectedSnapshotKey = null;

  Future<OwnerSession?> restore() async {
    if (await lockedServer() != null) return null;
    final value = await _storage.read(key: _session);
    return value == null
        ? null
        : OwnerSession.fromJson(jsonObject(jsonDecode(value)));
  }

  Future<void> save(OwnerSession session) => _write(
    () => _storage.write(key: _session, value: jsonEncode(session.toJson())),
  );

  Future<void> clear() => _write(() async {
    await _storage.delete(key: _session);
    await _storage.delete(key: _snapshotKey);
    await _storage.delete(key: _snapshot);
    if (await lockedServer() != null) {
      await _biometrics('en').delete(key: _protectedSession);
      await _storage.delete(key: _lockMarker);
    }
    forgetUnlockedKey();
  });

  List<int> _associatedData(OwnerSession session, Json query) =>
      utf8.encode(jsonEncode([session.scope, query]));

  Future<void> saveSnapshot(OwnerSession session, Json query, Json data) =>
      _write(() async {
        final protected = await lockedServer() != null;
        final key = protected
            ? _protectedSnapshotKey
            : await _cipher.newSecretKey();
        if (key == null) return;
        final sealed = await _cipher.encrypt(
          utf8.encode(
            jsonEncode({
              'savedAt': DateTime.now().toUtc().toIso8601String(),
              'data': data,
            }),
          ),
          secretKey: key,
          aad: _associatedData(session, query),
        );
        if (!protected) {
          await _storage.write(
            key: _snapshotKey,
            value: base64Encode(await key.extractBytes()),
          );
        }
        await _storage.write(
          key: _snapshot,
          value: base64Encode(sealed.concatenation()),
        );
      });

  Future<Json?> readSnapshot(OwnerSession session, Json query) async {
    await _pendingWrite;
    final encrypted = await _storage.read(key: _snapshot);
    final protected = await lockedServer() != null;
    final encodedKey = protected
        ? null
        : await _storage.read(key: _snapshotKey);
    final key = protected
        ? _protectedSnapshotKey
        : encodedKey == null
        ? null
        : SecretKey(base64Decode(encodedKey));
    if (encrypted == null || key == null) return null;
    try {
      final bytes = await _cipher.decrypt(
        SecretBox.fromConcatenation(
          base64Decode(encrypted),
          nonceLength: 12,
          macLength: 16,
        ),
        secretKey: key,
        aad: _associatedData(session, query),
      );
      return jsonObject(jsonDecode(utf8.decode(bytes)));
    } on SecretBoxAuthenticationError {
      return null;
    }
  }
}
