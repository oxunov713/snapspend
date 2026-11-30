import 'package:dio/dio.dart';

import '../../l10n/app_localizations.dart';

/// Every API failure becomes one of these. [code] comes from the server's
/// {"error": {"code": ...}} body, or is "network" when the server wasn't reached.
class ApiException implements Exception {
  const ApiException(this.code, this.message, {this.status});

  final String code;
  final String message;
  final int? status;

  bool get isNetwork => code == 'network';

  factory ApiException.fromDio(DioException e) {
    final data = e.response?.data;
    if (data is Map && data['error'] is Map) {
      final err = data['error'] as Map;
      return ApiException(
        err['code'] as String? ?? 'unknown',
        err['message'] as String? ?? '',
        status: e.response?.statusCode,
      );
    }
    if (e.response == null) {
      return ApiException('network', e.message ?? 'no connection');
    }
    return ApiException('http_${e.response!.statusCode}', e.message ?? '', status: e.response!.statusCode);
  }

  /// A sentence the user can read, in their language.
  String describe(AppLocalizations l10n) {
    return switch (code) {
      'network' => l10n.errorNetwork,
      'ai_disabled' => l10n.errorAiDisabled,
      'not_recognized' => l10n.errorNotRecognized,
      'rate_limited' => l10n.errorRateLimited,
      'ai_busy' || 'ai_timeout' => l10n.errorAiBusy,
      'email_taken' => l10n.errorEmailTaken,
      'invalid_credentials' => l10n.errorInvalidCredentials,
      'name_taken' => l10n.errorNameTaken,
      _ => l10n.errorGeneric,
    };
  }

  @override
  String toString() => 'ApiException($code, $status): $message';
}

/// Shortcut for UI code: any error → a readable sentence.
String describeError(Object error, AppLocalizations l10n) {
  if (error is ApiException) return error.describe(l10n);
  if (error is DioException) return ApiException.fromDio(error).describe(l10n);
  return l10n.errorGeneric;
}
