import 'package:dio/dio.dart';

import '../constants/api_constants.dart';
import '../errors/app_exception.dart';

/// Thin wrapper around Dio for Binance REST calls.
///
/// Responsibilities:
/// 1. Base URL + timeouts in one place.
/// 2. Convert any [DioException] into an [AppException].
///
/// Note: Dio's default `BackgroundTransformer` decodes large JSON responses
/// (the full 24h ticker is ~1.5 MB) on a background isolate, so the UI
/// thread doesn't freeze while parsing.
class BinanceRestClient {
  BinanceRestClient({Dio? dio})
    : _dio =
          dio ??
          Dio(
            BaseOptions(
              baseUrl: ApiConstants.restBaseUrl,
              connectTimeout: ApiConstants.connectTimeout,
              receiveTimeout: ApiConstants.receiveTimeout,
              responseType: ResponseType.json,
            ),
          );

  final Dio _dio;

  Future<dynamic> get(String path, {Map<String, dynamic>? query}) async {
    try {
      final response = await _dio.get<dynamic>(path, queryParameters: query);
      return response.data;
    } on DioException catch (e) {
      throw AppException.fromDio(e);
    }
  }

  void close() => _dio.close();
}
