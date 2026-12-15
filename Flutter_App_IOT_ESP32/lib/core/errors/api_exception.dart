import 'package:dio/dio.dart';

/// Categorized network/API errors with human-readable messaging.
class ApiException implements Exception {
  final String message;
  final int? statusCode;
  final bool isNetworkError;
  final bool isUnauthorized;
  final bool isCancelled;

  const ApiException({
    required this.message,
    this.statusCode,
    this.isNetworkError = false,
    this.isUnauthorized = false,
    this.isCancelled = false,
  });

  factory ApiException.fromDioException(DioException error) {
    if (error.type == DioExceptionType.cancel) {
      return const ApiException(
        message: 'Request cancelled.',
        isCancelled: true,
      );
    }

    if (error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.sendTimeout ||
        error.type == DioExceptionType.receiveTimeout) {
      return const ApiException(
        message:
            'Connection timed out. Check that the backend server is running and reachable.',
        isNetworkError: true,
      );
    }

    if (error.type == DioExceptionType.connectionError) {
      final raw = error.message ?? '';
      final isRefused = raw.toLowerCase().contains('refused');
      return ApiException(
        message: isRefused
            ? 'Connection refused by backend server. Verify the IP, port, and server status.'
            : 'Unable to reach backend server. Check your Wi-Fi / LAN or tunnel connection.',
        isNetworkError: true,
      );
    }

    if (error.type == DioExceptionType.badCertificate) {
      return const ApiException(
        message:
            'TLS certificate validation failed. Ensure the HTTPS backend uses a valid certificate.',
        isNetworkError: true,
      );
    }

    final statusCode = error.response?.statusCode;
    final serverError = _extractServerMessage(error.response?.data);

    switch (statusCode) {
      case 400:
        return ApiException(
          message: serverError ?? 'Bad request. Please verify your input.',
          statusCode: 400,
        );
      case 401:
        return ApiException(
          message: serverError != null
              ? 'Unauthorized (401): $serverError. Check Admin API Key in Settings.'
              : 'Unauthorized (401). Configure a valid Admin API Key in Settings.',
          statusCode: 401,
          isUnauthorized: true,
        );
      case 403:
        return ApiException(
          message: serverError ?? 'Access forbidden (403). Check permissions.',
          statusCode: 403,
          isUnauthorized: true,
        );
      case 404:
        return ApiException(
          message: serverError ?? 'Requested resource or device not found (404).',
          statusCode: 404,
        );
      case 409:
        return ApiException(
          message: serverError ?? 'Conflict (409): Resource already exists.',
          statusCode: 409,
        );
      case 422:
        return ApiException(
          message: serverError ?? 'Validation failed (422).',
          statusCode: 422,
        );
      case 500:
      case 502:
      case 503:
        return ApiException(
          message:
              serverError ?? 'Backend server error ($statusCode). Try again shortly.',
          statusCode: statusCode,
        );
      default:
        return ApiException(
          message: serverError ??
              (error.message?.isNotEmpty == true
                  ? 'Network error: ${error.message}'
                  : 'Unexpected communication error occurred.'),
          statusCode: statusCode,
          isNetworkError: statusCode == null,
        );
    }
  }

  static String? _extractServerMessage(dynamic data) {
    if (data is Map<String, dynamic>) {
      final err = data['error'] ?? data['message'];
      if (err is String && err.trim().isNotEmpty) {
        return err.trim();
      }
    }
    return null;
  }

  @override
  String toString() => message;
}
