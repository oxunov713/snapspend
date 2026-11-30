import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../core/api/api_client.dart';
import '../../core/api/api_exception.dart';
import '../../core/api/sse.dart';
import '../../core/timezone.dart';
import '../expenses/expense.dart';

part 'ai_repository.g.dart';

/// An expense filled in by AI but not saved yet.
class Draft {
  const Draft({
    required this.merchant,
    required this.note,
    required this.amountMinor,
    required this.currency,
    required this.categoryId,
    required this.paymentMethod,
    required this.spentAt,
    required this.source,
    required this.items,
    required this.uncertain,
  });

  final String merchant;
  final String note;
  final int amountMinor;
  final String currency;
  final String? categoryId;
  final String paymentMethod;
  final DateTime spentAt;
  final String source;
  final List<DraftItem> items;
  final Set<String> uncertain; // "amount", "spent_at"

  factory Draft.fromJson(Map json) => Draft(
        merchant: json['merchant'] as String? ?? '',
        note: json['note'] as String? ?? '',
        amountMinor: json['amount_minor'] as int,
        currency: json['currency'] as String,
        categoryId: json['category_id'] as String?,
        paymentMethod: json['payment_method'] as String? ?? 'card',
        spentAt: DateTime.parse(json['spent_at'] as String).toLocal(),
        source: json['source'] as String? ?? 'manual',
        items: [for (final i in (json['items'] as List? ?? const [])) DraftItem.fromJson(i as Map)],
        uncertain: {...(json['uncertain'] as List? ?? const []).cast<String>()},
      );
}

class DraftItem {
  const DraftItem(this.name, this.amountMinor, this.uncertain);

  final String name;
  final int amountMinor;
  final bool uncertain;

  factory DraftItem.fromJson(Map json) =>
      DraftItem(json['name'] as String, json['amount_minor'] as int, json['uncertain'] as bool? ?? false);
}

class Highlight {
  const Highlight(this.kind, this.title, this.detail);

  final String kind; // up, down, info, tip
  final String title;
  final String detail;
}

class Insight {
  const Insight({required this.summary, required this.highlights, required this.generatedAt, required this.empty});

  final String summary;
  final List<Highlight> highlights;
  final DateTime generatedAt;
  final bool empty;

  factory Insight.fromJson(Map json) => Insight(
        summary: json['summary'] as String? ?? '',
        highlights: [
          for (final h in (json['highlights'] as List? ?? const []))
            Highlight(h['kind'] as String, h['title'] as String, h['detail'] as String),
        ],
        generatedAt: DateTime.parse(json['generated_at'] as String).toLocal(),
        empty: json['empty'] as bool? ?? false,
      );
}

class AiRepository {
  AiRepository(this._dio);

  final Dio _dio;

  Future<Draft> parseText(String text) async {
    final res = await apiCall(() async => _dio.post<Map<String, dynamic>>(
          '/expenses/parse',
          data: {'text': text, 'tz': await deviceTimezone()},
        ));
    return Draft.fromJson(res.data!);
  }

  /// [jpeg] should already be compressed — see the scan screen.
  Future<Draft> scanReceipt(Uint8List jpeg) async {
    final form = FormData.fromMap({
      'tz': await deviceTimezone(),
      'image': MultipartFile.fromBytes(jpeg, filename: 'receipt.jpg', contentType: DioMediaType('image', 'jpeg')),
    });
    final res = await apiCall(() => _dio.post<Map<String, dynamic>>('/receipts/scan', data: form));
    return Draft.fromJson(res.data!);
  }

  Future<Insight> insights(Month month, String lang, {bool refresh = false}) async {
    final res = await apiCall(() async => _dio.get<Map<String, dynamic>>('/insights', queryParameters: {
          'month': month.key,
          'tz': await deviceTimezone(),
          'lang': lang,
          if (refresh) 'refresh': 'true',
        }));
    return Insight.fromJson(res.data!);
  }

  /// Streams the assistant's answer as Server-Sent Events.
  Stream<SseEvent> chat(List<Map<String, String>> messages, String lang) async* {
    final Response<ResponseBody> res;
    try {
      res = await _dio.post<ResponseBody>(
        '/chat',
        data: {'messages': messages, 'tz': await deviceTimezone(), 'lang': lang},
        options: Options(responseType: ResponseType.stream, receiveTimeout: const Duration(minutes: 3)),
      );
    } on DioException catch (e) {
      throw await _errorFromStream(e);
    }
    yield* parseSse(res.data!.stream);
  }

  /// With responseType.stream, an error body (e.g. 503 ai_disabled) arrives as a
  /// stream too, so read it to get the error code.
  Future<ApiException> _errorFromStream(DioException e) async {
    final body = e.response?.data;
    if (body is ResponseBody) {
      try {
        final text = await utf8.decodeStream(body.stream);
        final json = jsonDecode(text);
        if (json is Map && json['error'] is Map) {
          return ApiException(json['error']['code'] as String, json['error']['message'] as String? ?? '',
              status: e.response?.statusCode);
        }
      } catch (_) {}
    }
    return ApiException.fromDio(e);
  }
}

@Riverpod(keepAlive: true)
AiRepository aiRepository(Ref ref) => AiRepository(ref.watch(dioProvider));
