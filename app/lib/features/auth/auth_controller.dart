import 'dart:async';

import 'package:dio/dio.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../core/api/api_client.dart';
import '../../core/storage/local_db.dart';
import '../../core/storage/token_store.dart';

part 'auth_controller.g.dart';

class User {
  const User({required this.id, required this.email, required this.name});

  final String id;
  final String email;
  final String name;

  factory User.fromMap(Map map) => User(
        id: map['id'] as String,
        email: map['email'] as String,
        name: map['name'] as String? ?? '',
      );

  Map<String, dynamic> toMap() => {'id': id, 'email': email, 'name': name};
}

class AuthRepository {
  AuthRepository(this._dio);

  final Dio _dio;

  Future<(String, User)> login(String email, String password) => _auth('/auth/login', {
        'email': email,
        'password': password,
      });

  Future<(String, User)> register(String email, String password, String name) => _auth('/auth/register', {
        'email': email,
        'password': password,
        'name': name,
      });

  Future<User> me() async {
    final res = await apiCall(() => _dio.get<Map<String, dynamic>>('/me'));
    return User.fromMap(res.data!);
  }

  Future<(String, User)> _auth(String path, Map<String, String> body) async {
    final res = await apiCall(() => _dio.post<Map<String, dynamic>>(path, data: body));
    return (res.data!['token'] as String, User.fromMap(res.data!['user'] as Map));
  }
}

@Riverpod(keepAlive: true)
AuthRepository authRepository(Ref ref) => AuthRepository(ref.watch(dioProvider));

/// The signed-in user, or null. While it's loading, the router shows a splash.
///
/// The user is cached in Hive, so the app opens signed in even without internet.
@Riverpod(keepAlive: true)
class Auth extends _$Auth {
  @override
  Future<User?> build() async {
    final sub = unauthorizedEvents.stream.listen((_) => signOut());
    ref.onDispose(sub.cancel);

    final token = await ref.read(tokenStoreProvider).read();
    if (token == null) return null;

    final cached = LocalDb.settings.get('user');
    if (cached is Map) {
      unawaited(_refreshProfile());
      return User.fromMap(cached);
    }
    // token but no cached profile (e.g. app data cleared): ask the server
    try {
      final user = await ref.read(authRepositoryProvider).me();
      await LocalDb.settings.put('user', user.toMap());
      return user;
    } catch (_) {
      return null;
    }
  }

  Future<void> signIn(String email, String password) async {
    final (token, user) = await ref.read(authRepositoryProvider).login(email, password);
    await _signedIn(token, user);
  }

  Future<void> register(String email, String password, String name) async {
    final (token, user) = await ref.read(authRepositoryProvider).register(email, password, name);
    await _signedIn(token, user);
  }

  Future<void> signOut() async {
    await ref.read(tokenStoreProvider).clear();
    await LocalDb.clearUserData();
    state = const AsyncData(null);
  }

  Future<void> _signedIn(String token, User user) async {
    await ref.read(tokenStoreProvider).save(token);
    await LocalDb.settings.put('user', user.toMap());
    state = AsyncData(user);
  }

  Future<void> _refreshProfile() async {
    try {
      final user = await ref.read(authRepositoryProvider).me();
      await LocalDb.settings.put('user', user.toMap());
      if (ref.mounted) state = AsyncData(user);
    } catch (_) {
      // offline: keep the cached profile; a 401 already signed us out via the interceptor
    }
  }
}
