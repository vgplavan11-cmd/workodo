import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../core/network/dio_client.dart';
import '../models/user.dart';
import '../repositories/auth_repository.dart';

final secureStorageProvider = Provider<FlutterSecureStorage>(
  (ref) => const FlutterSecureStorage(),
);

final Provider<DioClient> dioClientProvider = Provider<DioClient>((ref) {
  final storage = ref.watch(secureStorageProvider);
  final client = DioClient(storage: storage);
  client.onUnauthorized = () {
    ref.read(authStateProvider.notifier).handleUnauthorized();
  };
  return client;
});

final Provider<AuthRepository> authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(
    client: ref.watch(dioClientProvider),
    storage: ref.watch(secureStorageProvider),
  );
});

class AuthState {
  const AuthState({
    this.user,
    this.isInitializing = true,
    this.isLoading = false,
    this.error,
  });

  final AppUser? user;
  final bool isInitializing;
  final bool isLoading;
  final String? error;

  bool get isAuthenticated => user != null;
  bool get isTeamLead => user?.isTeamLead ?? false;

  AuthState copyWith({
    AppUser? user,
    bool clearUser = false,
    bool? isInitializing,
    bool? isLoading,
    String? error,
    bool clearError = false,
  }) {
    return AuthState(
      user: clearUser ? null : (user ?? this.user),
      isInitializing: isInitializing ?? this.isInitializing,
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class AuthNotifier extends StateNotifier<AuthState> {
  AuthNotifier(this._repo) : super(const AuthState()) {
    restoreSession();
  }

  final AuthRepository _repo;
  final ChangeNotifier routerRefreshNotifier = ChangeNotifier();

  Future<void> restoreSession() async {
    state = state.copyWith(isInitializing: true, clearError: true);
    final user = await _repo.restoreSession();
    state = state.copyWith(
      user: user,
      clearUser: user == null,
      isInitializing: false,
    );
    // ignore: invalid_use_of_protected_member, invalid_use_of_visible_for_testing_member
    routerRefreshNotifier.notifyListeners();
  }

  Future<bool> login({required String email, required String password}) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final user = await _repo.login(email: email, password: password);
      state = state.copyWith(user: user, isLoading: false, clearError: true);
      // ignore: invalid_use_of_protected_member, invalid_use_of_visible_for_testing_member
      routerRefreshNotifier.notifyListeners();
      return true;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: e.toString(),
      );
      return false;
    }
  }

  Future<bool> registerLead({
    required String name,
    required String email,
    required String password,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final user = await _repo.registerLead(name: name, email: email, password: password);
      state = state.copyWith(user: user, isLoading: false, clearError: true);
      // ignore: invalid_use_of_protected_member, invalid_use_of_visible_for_testing_member
      routerRefreshNotifier.notifyListeners();
      return true;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: e.toString(),
      );
      return false;
    }
  }

  Future<void> logout() async {
    await _repo.logout();
    state = state.copyWith(clearUser: true, clearError: true, isLoading: false);
    // ignore: invalid_use_of_protected_member, invalid_use_of_visible_for_testing_member
    routerRefreshNotifier.notifyListeners();
  }

  void handleUnauthorized() {
    if (!state.isAuthenticated) return;
    state = state.copyWith(
      clearUser: true,
      error: 'Your session has expired. Please log in again.',
    );
    // ignore: invalid_use_of_protected_member, invalid_use_of_visible_for_testing_member
    routerRefreshNotifier.notifyListeners();
  }

  void clearError() {
    if (state.error != null) {
      state = state.copyWith(clearError: true);
    }
  }

  void updateCurrentUser(AppUser updatedUser) {
    state = state.copyWith(user: updatedUser);
  }
}

final StateNotifierProvider<AuthNotifier, AuthState> authStateProvider =
    StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier(ref.watch(authRepositoryProvider));
});
