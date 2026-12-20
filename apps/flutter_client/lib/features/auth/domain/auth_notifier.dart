import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/auth_repository.dart';
import '../../../shared/enums/user_role.dart';
import '../../../core/errors/error_handler.dart';
import 'auth_state.dart';
import '../../../shared/models/user_model.dart';

final authRepositoryProvider =
    Provider<AuthRepository>((ref) => AuthRepository());

final authNotifierProvider =
    StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier(ref.read(authRepositoryProvider));
});

class AuthNotifier extends StateNotifier<AuthState> {
  final AuthRepository _repo;

  AuthNotifier(this._repo, {bool initialize = true}) : super(const AuthState.initial()) {
    if (initialize) _init();
  }

  void _init() {
    // Safety net — never stay loading forever
    Future.delayed(const Duration(seconds: 4), () {
      if (mounted && state.isLoading) {
        state = state.copyWith(isLoading: false, clearUser: true);
      }
    });

    _repo.authStateChanges.listen(
      (firebaseUser) async {
        if (firebaseUser == null) {
          state = state.copyWith(isLoading: false, clearUser: true);
          return;
        }

        try {
          // Get user immediately — do NOT wait for stream
          final userModel = await _repo.getCurrentUserModel();

          if (!mounted) return;

          if (userModel != null) {
            // Set authenticated immediately — no delay
            state = state.copyWith(
              user: userModel,
              isLoading: false,
              clearError: true,
            );
          } else {
            // Create basic profile if Firestore doc missing
            final now = DateTime.now();
            final basicUser = UserModel(
              uid: firebaseUser.uid,
              email: firebaseUser.email ?? '',
              displayName: firebaseUser.displayName ??
                  firebaseUser.email?.split('@').first ??
                  'User',
              role: UserRole.investor,
              isVerified: false,
              createdAt: now,
              updatedAt: now,
            );

            // Save to Firestore
            await _repo.createUserDocument(basicUser);

            if (!mounted) return;
            state = state.copyWith(
              user: basicUser,
              isLoading: false,
              clearError: true,
            );
          }

          // Then listen for real-time profile updates silently
          _repo.userStream(firebaseUser.uid).listen(
            (updatedUser) async {
              if (mounted && updatedUser != null) {
                // Force token refresh if role changed to prevent permission denied
                if (state.user != null &&
                    state.user!.role != updatedUser.role) {
                  try {
                    await firebaseUser.getIdToken(true);
                  } catch (_) {}
                }
                state = state.copyWith(user: updatedUser);
              }
            },
            onError: (_) {}, // silent — we already have the user
          );
        } catch (e) {
          if (mounted) {
            state = state.copyWith(isLoading: false, clearUser: true);
          }
        }
      },
      onError: (e) {
        if (mounted) {
          state = state.copyWith(isLoading: false, clearUser: true);
        }
      },
    );
  }

  Future<void> register({
    required String email,
    required String password,
    required String displayName,
    required UserRole role,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      await _repo.register(
        email: email,
        password: password,
        displayName: displayName,
        role: role,
      );
    } catch (e, stack) {
      final err = ErrorHandler.handle(e, stack);
      state = state.copyWith(isLoading: false, error: err);
      rethrow;
    }
  }

  Future<void> signInWithGoogle({UserRole role = UserRole.investor}) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final userModel = await _repo.signInWithGoogle(role: role);
      if (mounted) {
        state = state.copyWith(
          user: userModel,
          isLoading: false,
          clearError: true,
        );
      }
    } catch (e, stack) {
      final err = ErrorHandler.handle(e, stack);
      if (mounted) {
        state = state.copyWith(isLoading: false, error: err);
      }
      rethrow;
    }
  }

  Future<void> sendEmailVerification() => _repo.sendEmailVerification();

  Future<void> login({
    required String email,
    required String password,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final userModel = await _repo.login(email: email, password: password);
      if (mounted) {
        state = state.copyWith(
          user: userModel,
          isLoading: false,
          clearError: true,
        );
      }
    } catch (e, stack) {
      final err = ErrorHandler.handle(e, stack);
      if (mounted) {
        state = state.copyWith(isLoading: false, error: err);
      }
      rethrow;
    }
  }

  Future<void> logout() async {
    await _repo.logout();
    state = state.copyWith(clearUser: true, isLoading: false);
  }

  Future<void> sendPasswordReset(String email) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      await _repo.sendPasswordResetEmail(email);
      state = state.copyWith(isLoading: false);
    } catch (e, stack) {
      final err = ErrorHandler.handle(e, stack);
      state = state.copyWith(isLoading: false, error: err);
      rethrow;
    }
  }

  Future<void> updateProfile({
    required String displayName,
    String? walletAddress,
    String? walletProvider,
    bool updateWallet = false,
  }) async {
    final uid = state.user?.uid;
    if (uid == null) return;
    try {
      await _repo.updateProfile(uid: uid, displayName: displayName);
      if (mounted && state.user != null) {
        state = state.copyWith(
          user: state.user!.copyWith(
            displayName: displayName,
            walletAddress:
                updateWallet ? walletAddress : state.user!.walletAddress,
            walletProvider:
                updateWallet ? walletProvider : state.user!.walletProvider,
          ),
        );
      }
    } catch (e, stack) {
      final err = ErrorHandler.handle(e, stack);
      state = state.copyWith(error: err);
      rethrow;
    }
  }

  Future<void> refreshUser() async {
    if (state.user == null) return;
    try {
      final updatedUser = await _repo.getCurrentUserModel();
      if (updatedUser != null && mounted) {
        state = state.copyWith(user: updatedUser);
      }
    } catch (e) {
      ErrorHandler.log('refreshUser', error: e);
    }
  }
}
