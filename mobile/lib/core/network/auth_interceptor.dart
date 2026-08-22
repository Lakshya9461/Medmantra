import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../constants.dart';

class AuthInterceptor extends Interceptor {
  AuthInterceptor(this.dio);
  
  final Dio dio;
  final _secureStorage = const FlutterSecureStorage();
  final _accessTokenKey = 'access_token';
  final _refreshTokenKey = 'refresh_token';

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final token = await _secureStorage.read(key: _accessTokenKey);
    if (token != null) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    handler.next(options);
  }

  @override
  Future<void> onError(DioException err, ErrorInterceptorHandler handler) async {
    // If it's not a 401, or it's a request to login/refresh itself, pass it down
    if (err.response?.statusCode != 401 || err.requestOptions.path.contains('/auth/')) {
      return handler.next(err);
    }

    // Attempt token refresh
    final refreshToken = await _secureStorage.read(key: _refreshTokenKey);
    if (refreshToken == null) {
      return handler.next(err);
    }

    try {
      // Create a new Dio instance to avoid interceptor loops
      final refreshDio = Dio(BaseOptions(baseUrl: kApiBaseUrl));
      final response = await refreshDio.post('/auth/refresh', queryParameters: {
        'refresh_token': refreshToken,
      });

      if (response.statusCode == 200) {
        final newAccessToken = response.data['access_token'];
        final newRefreshToken = response.data['refresh_token'];

        await _secureStorage.write(key: _accessTokenKey, value: newAccessToken);
        await _secureStorage.write(key: _refreshTokenKey, value: newRefreshToken);

        // Update the original request's headers and retry
        err.requestOptions.headers['Authorization'] = 'Bearer $newAccessToken';
        final opts = Options(
          method: err.requestOptions.method,
          headers: err.requestOptions.headers,
        );
        
        final retryResponse = await dio.request(
          err.requestOptions.path,
          options: opts,
          data: err.requestOptions.data,
          queryParameters: err.requestOptions.queryParameters,
        );
        
        return handler.resolve(retryResponse);
      }
    } catch (_) {
      // Refresh failed, probably expired. Clear tokens to force logout.
      await _secureStorage.delete(key: _accessTokenKey);
      await _secureStorage.delete(key: _refreshTokenKey);
    }

    // If refresh failed, return the original 401 error
    handler.next(err);
  }
}

