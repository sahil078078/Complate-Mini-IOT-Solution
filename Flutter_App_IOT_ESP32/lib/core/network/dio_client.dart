import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../constants/api_constants.dart';
import '../errors/api_exception.dart';
import '../utils/url_validator.dart';
import 'network_info.dart';

/// Configurable Dio HTTP client supporting dynamic base URL and Admin API Key updates.
class DioClient {
  DioClient({
    required String baseUrl,
    String adminApiKey = '',
    NetworkInfo? networkInfo,
  })  : _baseUrl = UrlValidator.normalize(baseUrl),
        _adminApiKey = adminApiKey.trim(),
        _networkInfo = networkInfo ?? NetworkInfo() {
    _dio = _buildDio();
  }

  late Dio _dio;
  String _baseUrl;
  String _adminApiKey;
  final NetworkInfo _networkInfo;

  String get baseUrl => _baseUrl;
  bool get hasAdminApiKey => _adminApiKey.isNotEmpty;

  /// Recreates the underlying Dio instance when backend URL or credentials change.
  void reconfigure({
    required String baseUrl,
    String? adminApiKey,
  }) {
    _baseUrl = UrlValidator.normalize(baseUrl);
    if (adminApiKey != null) {
      _adminApiKey = adminApiKey.trim();
    }
    _dio.close(force: false);
    _dio = _buildDio();
  }

  Dio _buildDio() {
    final dio = Dio(
      BaseOptions(
        baseUrl: _baseUrl,
        connectTimeout: ApiConstants.connectTimeout,
        receiveTimeout: ApiConstants.receiveTimeout,
        sendTimeout: ApiConstants.sendTimeout,
        headers: const {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
        responseType: ResponseType.json,
      ),
    );

    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          // Inject configured X-Admin-Key only when non-empty and never log its value.
          if (_adminApiKey.isNotEmpty &&
              !options.headers.containsKey(ApiConstants.adminKeyHeader)) {
            options.headers[ApiConstants.adminKeyHeader] = _adminApiKey;
          } else if (options.headers[ApiConstants.adminKeyHeader] == null) {
            options.headers.remove(ApiConstants.adminKeyHeader);
          }
          if (kDebugMode) {
            debugPrint('[API] ${options.method} ${options.uri}');
          }
          handler.next(options);
        },
        onResponse: (response, handler) {
          if (kDebugMode) {
            debugPrint(
              '[API] ${response.statusCode} ${response.requestOptions.path}',
            );
          }
          handler.next(response);
        },
        onError: (error, handler) {
          if (kDebugMode) {
            debugPrint(
              '[API ERROR] ${error.response?.statusCode ?? error.type.name} '
              '${error.requestOptions.path}',
            );
          }
          handler.next(error);
        },
      ),
    );

    return dio;
  }

  Future<Response<dynamic>> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    CancelToken? cancelToken,
    bool skipAuth = false,
    ResponseType? responseType,
  }) {
    return _send(
      () => _dio.get<dynamic>(
        path,
        queryParameters: queryParameters,
        cancelToken: cancelToken,
        options: Options(
          responseType: responseType,
          headers: skipAuth ? {ApiConstants.adminKeyHeader: null} : null,
        ),
      ),
    );
  }

  Future<Response<dynamic>> post(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    CancelToken? cancelToken,
  }) {
    return _send(
      () => _dio.post<dynamic>(
        path,
        data: data,
        queryParameters: queryParameters,
        cancelToken: cancelToken,
      ),
    );
  }

  Future<Response<dynamic>> patch(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    CancelToken? cancelToken,
  }) {
    return _send(
      () => _dio.patch<dynamic>(
        path,
        data: data,
        queryParameters: queryParameters,
        cancelToken: cancelToken,
      ),
    );
  }

  Future<Response<dynamic>> delete(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    CancelToken? cancelToken,
  }) {
    return _send(
      () => _dio.delete<dynamic>(
        path,
        data: data,
        queryParameters: queryParameters,
        cancelToken: cancelToken,
      ),
    );
  }

  Future<Response<dynamic>> _send(
    Future<Response<dynamic>> Function() request,
  ) async {
    await _ensureNetworkAvailable();
    try {
      return await request();
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<void> _ensureNetworkAvailable() async {
    final hasNetwork = await _networkInfo.isConnected;
    if (!hasNetwork) {
      throw const ApiException(
        message: 'No internet or local network connection available.',
        isNetworkError: true,
      );
    }
  }
}
