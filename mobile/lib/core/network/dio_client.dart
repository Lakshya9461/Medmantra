import 'package:dio/dio.dart';

import '../constants.dart';
import 'auth_interceptor.dart';

/// Singleton [Dio] client pre-configured for the MedMantra API.
///
/// Features:
/// - Base URL from [kApiBaseUrl]
/// - JSON content-type headers
/// - 30-second timeout
/// - [AuthInterceptor] for JWT attachment (token logic wired later)
/// - Request/response/error logging in debug mode
class DioClient {
  DioClient._();

  static final DioClient _instance = DioClient._();

  /// Access the singleton instance.
  static DioClient get instance => _instance;

  late final Dio _dio = _buildDio();

  /// The underlying [Dio] instance — use via [DioClient.instance.dio].
  Dio get dio => _dio;

  Dio _buildDio() {
    final dio = Dio(
      BaseOptions(
        baseUrl: kApiBaseUrl,
        connectTimeout: const Duration(seconds: 30),
        receiveTimeout: const Duration(seconds: 30),
        sendTimeout: const Duration(seconds: 30),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      ),
    );

    // ── Interceptors ────────────────────────────────────────────────────────
    dio.interceptors.addAll([
      AuthInterceptor(dio),
      LogInterceptor(
        requestBody: true,
        responseBody: true,
        logPrint: (log) => debugDioPrint(log.toString()),
      ),
    ]);

    return dio;
  }
}

/// Simple debug printer for Dio logs (no-op in release builds).
void debugDioPrint(String message) {
  // ignore: avoid_print
  assert(() {
    // Only prints in debug mode
    print('[DioClient] $message');
    return true;
  }());
}
