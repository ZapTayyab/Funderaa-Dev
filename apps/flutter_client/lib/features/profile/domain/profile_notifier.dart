import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../data/profile_repository.dart';
import '../../auth/domain/auth_notifier.dart';
import '../../../services/storage_service.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/errors/error_handler.dart';
import 'dart:typed_data';

class ProfileState {
  final bool isUpdating;
  final AppException? error;

  const ProfileState({this.isUpdating = false, this.error});

  ProfileState copyWith(
      {bool? isUpdating, AppException? error, bool clearError = false}) {
    return ProfileState(
      isUpdating: isUpdating ?? this.isUpdating,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

final profileRepositoryProvider =
    Provider<ProfileRepository>((ref) => ProfileRepository());

final profileNotifierProvider =
    StateNotifierProvider<ProfileNotifier, ProfileState>((ref) {
  return ProfileNotifier(
    ref.read(profileRepositoryProvider),
    ref,
  );
});

class ProfileNotifier extends StateNotifier<ProfileState> {
  final ProfileRepository _repo;
  final Ref _ref;

  ProfileNotifier(this._repo, this._ref) : super(const ProfileState());

  Future<void> updateProfile({
    required String displayName,
    String? walletAddress,
    String? walletProvider,
    bool updateWallet = false,
  }) async {
    final uid = _ref.read(authNotifierProvider).user?.uid;
    if (uid == null) return;

    state = state.copyWith(isUpdating: true, clearError: true);
    try {
      final data = <String, dynamic>{
        'displayName': displayName,
        if (updateWallet) 'walletAddress': walletAddress,
        if (updateWallet) 'walletProvider': walletProvider,
      };
      await _repo.updateProfile(uid: uid, data: data);
      await _ref.read(authNotifierProvider.notifier).updateProfile(
            displayName: displayName,
            walletAddress: walletAddress,
            walletProvider: walletProvider,
            updateWallet: updateWallet,
          );
      state = state.copyWith(isUpdating: false);
    } catch (e, stack) {
      final err = ErrorHandler.handle(e, stack);
      state = state.copyWith(isUpdating: false, error: err);
      rethrow;
    }
  }

  Future<void> updateProfilePhoto({
    required Uint8List bytes,
    required String extension,
  }) async {
    final uid = _ref.read(authNotifierProvider).user?.uid;
    if (uid == null) return;

    state = state.copyWith(isUpdating: true, clearError: true);
    try {
      final photoUrl = await StorageService.uploadProfilePhoto(
        uid: uid,
        bytes: bytes,
        extension: extension,
      );

      if (photoUrl == null) {
        throw const AppException(
          message: 'Failed to upload profile photo.',
          code: 'upload-failed',
        );
      }

      await _repo.updateProfile(
        uid: uid,
        data: {
          'photoUrl': photoUrl,
        },
      );

      state = state.copyWith(isUpdating: false);
    } catch (e, stack) {
      final err = ErrorHandler.handle(e, stack);
      state = state.copyWith(isUpdating: false, error: err);
      rethrow;
    }
  }

  Future<void> agreeToTerms() async {
    final uid = _ref.read(authNotifierProvider).user?.uid;
    if (uid == null) return;

    state = state.copyWith(isUpdating: true, clearError: true);
    try {
      await _repo.updateProfile(uid: uid, data: {'hasAgreedToTerms': true});
      state = state.copyWith(isUpdating: false);
    } catch (e, stack) {
      final err = ErrorHandler.handle(e, stack);
      state = state.copyWith(isUpdating: false, error: err);
      rethrow;
    }
  }

  Future<void> submitVerification({
    required String idType,
    required Uint8List idBytes,
    required String idExtension,
    Uint8List? idBackBytes,
    String? idBackExtension,
    required Uint8List selfieBytes,
    required String selfieExtension,
  }) async {
    final user = _ref.read(authNotifierProvider).user;
    if (user == null) return;

    state = state.copyWith(isUpdating: true, clearError: true);
    try {
      // 1. Upload ID Front Image
      final idUrl = await StorageService.uploadVerificationDoc(
        uid: user.uid,
        type: 'id_front',
        bytes: idBytes,
        extension: idExtension,
      );

      // 2. Upload ID Back Image (Optional)
      String? idBackUrl;
      if (idBackBytes != null && idBackExtension != null) {
        idBackUrl = await StorageService.uploadVerificationDoc(
          uid: user.uid,
          type: 'id_back',
          bytes: idBackBytes,
          extension: idBackExtension,
        );
      }

      // 3. Upload Selfie Image
      final selfieUrl = await StorageService.uploadVerificationDoc(
        uid: user.uid,
        type: 'selfie',
        bytes: selfieBytes,
        extension: selfieExtension,
      );

      if (idUrl == null || selfieUrl == null) {
        throw const AppException(
          message: 'Failed to upload verification documents.',
          code: 'upload-failed',
        );
      }

      // 4. Update Firestore
      final data = {
        'verificationStatus': 'pending',
        'verificationIdUrl': idUrl,
        'verificationIdBackUrl': idBackUrl,
        'verificationSelfieUrl': selfieUrl,
        'verificationIdType': idType,
        'verificationSubmittedAt': FieldValue.serverTimestamp(),
        'verificationRejectionReason': null,
        'verificationAttempts': user.verificationAttempts + 1,
        'lastVerificationAttemptAt': FieldValue.serverTimestamp(),
      };

      await _repo.updateProfile(uid: user.uid, data: data);

      // Refresh local user state
      await _ref.read(authNotifierProvider.notifier).refreshUser();

      state = state.copyWith(isUpdating: false);
    } catch (e, stack) {
      final err = ErrorHandler.handle(e, stack);
      state = state.copyWith(isUpdating: false, error: err);
      rethrow;
    }
  }
}
