import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/auth_local_data_source.dart';
import '../data/auth_repository.dart';
import '../domain/user.dart';

class AuthState {
  final UserProfile? user;
  final bool isLoading;
  final String? error;
  final bool isInitialized;

  const AuthState({
    this.user,
    this.isLoading = false,
    this.error,
    this.isInitialized = false,
  });

  AuthState copyWith({
    UserProfile? user,
    bool? isLoading,
    String? error,
    bool? isInitialized,
    bool clearUser = false,
  }) {
    return AuthState(
      user: clearUser ? null : (user ?? this.user),
      isLoading: isLoading ?? this.isLoading,
      error: error,
      isInitialized: isInitialized ?? this.isInitialized,
    );
  }
}

class AuthController extends StateNotifier<AuthState> {
  final AuthRepository repository;
  final StreamController<AuthState> _controller = StreamController.broadcast();

  @override
  Stream<AuthState> get stream => _controller.stream;

  AuthController(this.repository) : super(const AuthState(isLoading: true, isInitialized: false)) {
    _loadCurrentUser();
  }

  Future<void> _loadCurrentUser() async {
    try {
      final user = await repository.currentUser();
      state = state.copyWith(user: user, isLoading: false, error: null, isInitialized: true);
    } catch (e) {
      state = state.copyWith(
        clearUser: true,
        isLoading: false,
        error: e.toString().replaceFirst('Exception: ', ''),
        isInitialized: true,
      );
    }
    _controller.add(state);
  }

  Future<void> login({required String email, required String password}) async {
    state = state.copyWith(isLoading: true, error: null, isInitialized: true);
    _controller.add(state);
    try {
      final user = await repository.login(email: email, password: password);
      state = state.copyWith(user: user, isLoading: false, error: null, isInitialized: true);
      _controller.add(state);
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: e.toString().replaceFirst('Exception: ', ''),
        isInitialized: true,
      );
      _controller.add(state);
    }
  }

  Future<void> signup({
    required String name,
    required String email,
    required String phone,
    required String password,
  }) async {
    state = state.copyWith(isLoading: true, error: null, isInitialized: true);
    _controller.add(state);
    try {
      final user = await repository.signup(
        name: name,
        email: email,
        phone: phone,
        password: password,
      );
      state = state.copyWith(user: user, isLoading: false, error: null, isInitialized: true);
      _controller.add(state);
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: e.toString().replaceFirst('Exception: ', ''),
        isInitialized: true,
      );
      _controller.add(state);
    }
  }

  Future<void> logout() async {
    state = state.copyWith(isLoading: true, error: null, isInitialized: true);
    _controller.add(state);
    await repository.logout();
    state = state.copyWith(clearUser: true, isLoading: false, error: null, isInitialized: true);
    _controller.add(state);
  }

  void clearError() {
    if (state.error == null) return;
    state = state.copyWith(
      user: state.user,
      isLoading: state.isLoading,
      error: null,
      isInitialized: state.isInitialized,
    );
    _controller.add(state);
  }

  @override
  void dispose() {
    _controller.close();
    super.dispose();
  }
}

final authLocalDataSourceProvider = Provider<AuthLocalDataSource>((ref) => AuthLocalDataSource());

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepository(ref.watch(authLocalDataSourceProvider)),
);

final authControllerProvider = StateNotifierProvider<AuthController, AuthState>(
  (ref) => AuthController(ref.watch(authRepositoryProvider)),
);

final isAuthenticatedProvider = Provider<bool>(
  (ref) => ref.watch(authControllerProvider).user != null,
);

final isAdminProvider = Provider<bool>(
  (ref) => ref.watch(authControllerProvider).user?.isAdmin ?? false,
);
