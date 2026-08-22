import 'dart:async';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:jwt_decoder/jwt_decoder.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'auth_provider.g.dart';

const _secureStorage = FlutterSecureStorage();
const _accessTokenKey = 'access_token';
const _refreshTokenKey = 'refresh_token';

class AuthState {
  final bool isAuthenticated;
  final String? role;
  final String? userId;
  final bool isLocked; // For biometric lock

  AuthState({
    this.isAuthenticated = false,
    this.role,
    this.userId,
    this.isLocked = false,
  });

  AuthState copyWith({
    bool? isAuthenticated,
    String? role,
    String? userId,
    bool? isLocked,
  }) {
    return AuthState(
      isAuthenticated: isAuthenticated ?? this.isAuthenticated,
      role: role ?? this.role,
      userId: userId ?? this.userId,
      isLocked: isLocked ?? this.isLocked,
    );
  }
}

@Riverpod(keepAlive: true)
class AuthController extends _$AuthController {
  @override
  FutureOr<AuthState> build() async {
    return _checkToken();
  }

  Future<AuthState> _checkToken() async {
    final token = await _secureStorage.read(key: _accessTokenKey);
    if (token != null && !JwtDecoder.isExpired(token)) {
      final decodedToken = JwtDecoder.decode(token);
      return AuthState(
        isAuthenticated: true,
        role: decodedToken['role'] as String?,
        userId: decodedToken['sub'] as String?,
        isLocked: false,
      );
    }
    return AuthState();
  }

  Future<void> login(String accessToken, String refreshToken) async {
    await _secureStorage.write(key: _accessTokenKey, value: accessToken);
    await _secureStorage.write(key: _refreshTokenKey, value: refreshToken);
    
    final decodedToken = JwtDecoder.decode(accessToken);
    state = AsyncData(AuthState(
      isAuthenticated: true,
      role: decodedToken['role'] as String?,
      userId: decodedToken['sub'] as String?,
      isLocked: false,
    ));
  }

  Future<void> logout() async {
    await _secureStorage.delete(key: _accessTokenKey);
    await _secureStorage.delete(key: _refreshTokenKey);
    state = AsyncData(AuthState());
  }

  void lockApp() {
    if (state.value?.isAuthenticated == true) {
      state = AsyncData(state.value!.copyWith(isLocked: true));
    }
  }

  void unlockApp() {
    if (state.value?.isAuthenticated == true) {
      state = AsyncData(state.value!.copyWith(isLocked: false));
    }
  }

  Future<String?> getAccessToken() async {
    return await _secureStorage.read(key: _accessTokenKey);
  }
  
  Future<String?> getRefreshToken() async {
    return await _secureStorage.read(key: _refreshTokenKey);
  }
}
