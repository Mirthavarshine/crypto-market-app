import 'package:dio/dio.dart';

/// The only error type the UI ever sees.
///
/// The data layer converts every low-level failure (no internet, timeout,
/// HTTP 500, broken JSON) into an [AppException] with a message that can be
/// shown to the user directly. Widgets never need to know about Dio.
class AppException implements Exception {
  const AppException(this.message, {this.details});

  /// Friendly text for the UI.
  final String message;

  /// Extra technical info (status code, endpoint) for the error screen/logs.
  final String? details;

  factory AppException.fromDio(DioException e) {
    final path = e.requestOptions.path;
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.transformTimeout:
        return AppException(
          'Binance is taking too long to respond. Please try again.',
          details: 'Timeout · $path',
        );
      case DioExceptionType.connectionError:
        return AppException(
          'No internet connection. Check your connection, then try again.',
          details: 'Connection error · $path',
        );
      case DioExceptionType.badResponse:
        final status = e.response?.statusCode;
        // Binance error bodies look like {"code": -1121, "msg": "Invalid symbol."}
        final data = e.response?.data;
        final binanceMsg = data is Map ? data['msg'] as String? : null;
        return AppException(
          status == 429
              ? 'Too many requests. Please wait a moment and try again.'
              : "Binance didn't respond correctly. Please try again.",
          details:
              'Error $status · $path${binanceMsg != null ? ' · $binanceMsg' : ''}',
        );
      case DioExceptionType.cancel:
        return const AppException('Request cancelled.');
      case DioExceptionType.badCertificate:
      case DioExceptionType.unknown:
        return AppException(
          'Something went wrong while loading market data.',
          details: path,
        );
    }
  }

  @override
  String toString() => 'AppException($message, $details)';
}
