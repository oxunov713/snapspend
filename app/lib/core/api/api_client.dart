import 'dart:async';

import 'package:dio/dio.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../config.dart';
import '../storage/token_store.dart';
import 'api_exception.dart';

part 'api_client.g.dart';

/// Fires when the server rejects our token (401). The auth controller listens
/// and signs the user out. A plain stream avoids a circular dependency:
/// the auth controller itself needs [dio].
final unauthorizedEvents = StreamController<void>.broadcast();

@Riverpod(keepAlive: true)
Dio dio(Ref ref) {
  final tokens = ref.watch(tokenStoreProvider);
  final dio = Dio(BaseOptions(
    baseUrl: '${AppConfig.apiUrl}/api/v1',
    connectTimeout: const Duration(seconds: 10),
    receiveTimeout: const Duration(seconds: 90), // AI answers can be slow
    contentType: 'application/json',
  ));

  dio.interceptors.add(InterceptorsWrapper(
    onRequest: (options, handler) async {
      final token = await tokens.read();
      if (token != null) options.headers['Authorization'] = 'Bearer $token';
      handler.next(options);
    },
    onError: (e, handler) {
      final isAuthRoute = e.requestOptions.path.startsWith('/auth/');
      if (e.response?.statusCode == 401 && !isAuthRoute) {
        unauthorizedEvents.add(null);
      }
      handler.next(e);
    },
  ));
  return dio;
}

/// Runs a request and turns Dio errors into [ApiException].
Future<T> apiCall<T>(Future<T> Function() request) async {
  try {
    return await request();
  } on DioException catch (e) {
    throw ApiException.fromDio(e);
  }
}
