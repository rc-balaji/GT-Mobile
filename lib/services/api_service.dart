import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

const String apiBaseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'https://YOUR-VERCEL-DOMAIN.vercel.app',
);

class ApiException implements Exception {
  const ApiException(this.message);
  final String message;
  @override
  String toString() => message;
}

class AppUser {
  const AppUser({required this.uid, required this.email, required this.displayName});
  final String uid;
  final String email;
  final String displayName;
}

class WorkoutEntry {
  const WorkoutEntry({
    required this.id,
    required this.dateKey,
    required this.title,
    required this.exercises,
    required this.durationMinutes,
    required this.notes,
  });
  final String id;
  final String dateKey;
  final String title;
  final String exercises;
  final int durationMinutes;
  final String notes;

  factory WorkoutEntry.fromJson(Map<String, dynamic> json) => WorkoutEntry(
        id: json['id'] as String,
        dateKey: json['dateKey'] as String,
        title: (json['title'] ?? '') as String,
        exercises: (json['exercises'] ?? '') as String,
        durationMinutes: (json['durationMinutes'] as num?)?.toInt() ?? 0,
        notes: (json['notes'] ?? '') as String,
      );

  Map<String, dynamic> toJson() => {
        'dateKey': dateKey,
        'title': title,
        'exercises': exercises,
        'durationMinutes': durationMinutes,
        'notes': notes,
      };
}

class WeightEntry {
  const WeightEntry({
    required this.id,
    required this.dateKey,
    required this.weightKg,
    required this.note,
  });
  final String id;
  final String dateKey;
  final double weightKg;
  final String note;

  factory WeightEntry.fromJson(Map<String, dynamic> json) => WeightEntry(
        id: json['id'] as String,
        dateKey: json['dateKey'] as String,
        weightKg: (json['weightKg'] as num).toDouble(),
        note: (json['note'] ?? '') as String,
      );

  Map<String, dynamic> toJson() => {
        'dateKey': dateKey,
        'weightKg': weightKg,
        'note': note,
      };
}

class ApiService {
  ApiService._();
  static final ApiService instance = ApiService._();

  static const _storage = FlutterSecureStorage();
  String? _idToken;
  String? _refreshToken;
  DateTime? _expiresAt;
  AppUser? currentUser;
  Future<void>? _refreshInFlight;

  bool get configured =>
      apiBaseUrl.startsWith('https://') &&
      !apiBaseUrl.contains('YOUR-VERCEL-DOMAIN');

  Future<AppUser?> restoreSession() async {
    _idToken = await _storage.read(key: 'idToken');
    _refreshToken = await _storage.read(key: 'refreshToken');
    final expiry = await _storage.read(key: 'expiresAt');
    final uid = await _storage.read(key: 'uid');
    final email = await _storage.read(key: 'email');
    final displayName = await _storage.read(key: 'displayName');
    if (_idToken == null || _refreshToken == null || uid == null || email == null) {
      await signOut();
      return null;
    }
    _expiresAt = DateTime.tryParse(expiry ?? '');
    currentUser = AppUser(uid: uid, email: email, displayName: displayName ?? '');
    return currentUser;
  }

  Uri _uri(String path) {
    if (!configured) {
      throw const ApiException(
        'Set API_BASE_URL to your deployed Next.js URL before building the app.',
      );
    }
    return Uri.parse('${apiBaseUrl.replaceFirst(RegExp(r'/$'), '')}$path');
  }

  Future<Map<String, dynamic>> _postPublic(String path, Map<String, dynamic> body) async {
    final response = await http
        .post(_uri(path), headers: {'content-type': 'application/json'}, body: jsonEncode(body))
        .timeout(const Duration(seconds: 20));
    return _decode(response);
  }

  Future<void> signIn(String email, String password) async {
    final data = await _postPublic('/api/auth/login', {'email': email.trim(), 'password': password});
    await _saveSession(data);
  }

  Future<void> register(String name, String email, String password) async {
    final data = await _postPublic('/api/auth/register', {
      'displayName': name.trim(),
      'email': email.trim(),
      'password': password,
    });
    await _saveSession(data);
  }

  Future<void> _saveSession(Map<String, dynamic> data) async {
    final user = Map<String, dynamic>.from(data['user'] as Map);
    _idToken = data['idToken'] as String?;
    _refreshToken = data['refreshToken'] as String?;
    final seconds = int.tryParse('${data['expiresIn']}') ?? 3600;
    _expiresAt = DateTime.now().add(Duration(seconds: seconds - 60));
    currentUser = AppUser(
      uid: user['uid'] as String,
      email: (user['email'] ?? '') as String,
      displayName: (user['displayName'] ?? '') as String,
    );
    await _storage.write(key: 'idToken', value: _idToken);
    await _storage.write(key: 'refreshToken', value: _refreshToken);
    await _storage.write(key: 'expiresAt', value: _expiresAt!.toIso8601String());
    await _storage.write(key: 'uid', value: currentUser!.uid);
    await _storage.write(key: 'email', value: currentUser!.email);
    await _storage.write(key: 'displayName', value: currentUser!.displayName);
  }

  Future<void> _refresh() {
    if (_refreshInFlight != null) return _refreshInFlight!;
    final future = _performRefresh();
    _refreshInFlight = future;
    return future.whenComplete(() => _refreshInFlight = null);
  }

  Future<void> _performRefresh() async {
    if (_refreshToken == null) throw const ApiException('Your session expired. Please sign in again.');
    try {
      final data = await _postPublic('/api/auth/refresh', {'refreshToken': _refreshToken});
      final previousUser = currentUser;
      final refreshedUser = Map<String, dynamic>.from(data['user'] as Map);
      if (previousUser != null && (refreshedUser['displayName'] as String? ?? '').isEmpty) {
        refreshedUser['displayName'] = previousUser.displayName;
      }
      data['user'] = refreshedUser;
      await _saveSession(data);
    } catch (_) {
      await signOut();
      throw const ApiException('Your session expired. Please sign in again.');
    }
  }

  Future<Map<String, dynamic>> request(
    String path, {
    String method = 'GET',
    Map<String, dynamic>? body,
  }) async {
    if (_idToken == null) throw const ApiException('Please sign in to continue.');
    if (_expiresAt == null || _expiresAt!.isBefore(DateTime.now())) await _refresh();

    var response = await _send(method, path, _idToken!, body);
    if (response.statusCode == 401) {
      await _refresh();
      response = await _send(method, path, _idToken!, body);
    }
    return _decode(response);
  }

  Future<http.Response> _send(String method, String path, String token, Map<String, dynamic>? body) async {
    final request = http.Request(method, _uri(path));
    request.headers.addAll({'authorization': 'Bearer $token', 'content-type': 'application/json'});
    if (body != null) request.body = jsonEncode(body);
    final streamed = await request.send().timeout(const Duration(seconds: 20));
    return http.Response.fromStream(streamed);
  }

  Future<List<WorkoutEntry>> getWorkouts() async {
    final data = await request('/api/workouts');
    return (data['items'] as List).map((item) => WorkoutEntry.fromJson(Map<String, dynamic>.from(item as Map))).toList();
  }

  Future<List<WeightEntry>> getWeights() async {
    final data = await request('/api/weights');
    return (data['items'] as List).map((item) => WeightEntry.fromJson(Map<String, dynamic>.from(item as Map))).toList();
  }

  Future<void> saveWorkout(WorkoutEntry entry, {bool isNew = false}) async {
    await request(isNew ? '/api/workouts' : '/api/workouts/${entry.id}',
        method: isNew ? 'POST' : 'PATCH', body: entry.toJson());
  }

  Future<void> deleteWorkout(String id) async { await request('/api/workouts/$id', method: 'DELETE'); }

  Future<void> saveWeight(WeightEntry entry, {bool isNew = false}) async {
    await request(isNew ? '/api/weights' : '/api/weights/${entry.id}',
        method: isNew ? 'POST' : 'PATCH', body: entry.toJson());
  }

  Future<void> deleteWeight(String id) async { await request('/api/weights/$id', method: 'DELETE'); }

  Future<void> logout() async {
    if (_idToken != null) {
      try { await request('/api/auth/logout', method: 'POST'); } catch (_) { /* Always clear local credentials. */ }
    }
    await signOut();
  }

  Future<void> signOut() async {
    _idToken = null;
    _refreshToken = null;
    _expiresAt = null;
    currentUser = null;
    await _storage.deleteAll();
  }

  Map<String, dynamic> _decode(http.Response response) {
    Map<String, dynamic> body;
    try {
      body = Map<String, dynamic>.from(jsonDecode(response.body) as Map);
    } catch (_) {
      throw const ApiException('The server returned an unreadable response.');
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException((body['error'] ?? 'Request failed (${response.statusCode}).').toString());
    }
    return body;
  }
}
