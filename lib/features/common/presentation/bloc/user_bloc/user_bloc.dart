import 'package:dio/dio.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:ustadia_user_app/core/enums/status.dart';
import 'package:ustadia_user_app/core/network/dio_error_message.dart';
import 'package:ustadia_user_app/features/common/data/datasources/user_remote_data_source.dart';
import 'package:ustadia_user_app/features/common/presentation/bloc/user_bloc/user_event.dart';
import 'package:ustadia_user_app/features/common/presentation/bloc/user_bloc/user_state.dart';

class UserBloc extends Bloc<UserEvent, UserState> {
  final UserRemoteDataSource userRemoteDataSource;

  UserBloc({required this.userRemoteDataSource}) : super(const UserState()) {
    on<UserProfileRequested>(handleProfileRequested);
    on<UserProfileRefreshed>(handleProfileRefreshed);
    on<UserProfileReset>(handleProfileReset);
    on<UserProfileUpdated>(handleProfileUpdated);
    on<UserProfileDelete>(handleProfileDelete);
  }

  void handleProfileReset(UserProfileReset event, Emitter<UserState> emit) {
    emit(const UserState());
  }

  Future<void> handleProfileRequested(UserProfileRequested event, Emitter<UserState> emit) async {
    emit(state.copyWith(status: Status.loading, errorMessage: null));
    try {
      var profile = await userRemoteDataSource.fetchProfile();
      final preferredLanguage = normalizedLanguage(event.preferredLanguage);
      if (preferredLanguage != null && profile.language != preferredLanguage) {
        profile = await userRemoteDataSource.updateProfile(
            firstName: profile.firstName,
            lastName: profile.lastName,
            language: preferredLanguage,
            profilePictureId: profile.profilePictureId);
      }
      emit(state.copyWith(status: Status.success, profile: profile, errorMessage: null));
    } on DioException catch (error) {
      emit(state.copyWith(status: Status.error, errorMessage: DioErrorMessage.from(error)));
    } catch (error) {
      emit(state.copyWith(status: Status.error, errorMessage: 'Request failed.'));
    }
  }

  Future<void> handleProfileRefreshed(UserProfileRefreshed event, Emitter<UserState> emit) async {
    if (state.profile == null || state.status == Status.loading) return;
    try {
      final profile = await userRemoteDataSource.fetchProfile();
      // Signed out, or a save or load started meanwhile: that one wins.
      if (state.profile == null || state.status == Status.loading) return;
      emit(state.copyWith(status: Status.success, profile: profile, errorMessage: null));
    } catch (_) {
      // Keep showing the profile already loaded.
    }
  }

  Future<void> handleProfileUpdated(UserProfileUpdated event, Emitter<UserState> emit) async {
    emit(state.copyWith(status: Status.loading, errorMessage: null));
    try {
      if (state.profile == null) return;
      final profile = await userRemoteDataSource.updateProfile(
          firstName: event.firstName ?? state.profile!.firstName,
          lastName: event.lastName ?? state.profile!.lastName,
          language: event.language ?? state.profile!.language,
          profilePictureId: event.profilePictureId ?? state.profile!.profilePictureId);
      emit(state.copyWith(status: Status.success, profile: profile, errorMessage: null));
    } on DioException catch (error) {
      emit(state.copyWith(status: Status.error, errorMessage: DioErrorMessage.from(error)));
    } catch (error) {
      emit(state.copyWith(status: Status.error, errorMessage: 'Request failed.'));
    }
  }

  Future<void> handleProfileDelete(UserProfileDelete event, Emitter<UserState> emit) async {
    emit(state.copyWith(status: Status.loading, errorMessage: null));
    try {
      await userRemoteDataSource.deleteProfile();
      emit(state.copyWith(status: Status.success, profile: null, errorMessage: null));
    } on DioException catch (error) {
      emit(state.copyWith(status: Status.error, errorMessage: DioErrorMessage.from(error)));
    } catch (error) {
      emit(state.copyWith(status: Status.error, errorMessage: 'Request failed.'));
    }
  }

  String? normalizedLanguage(String? value) {
    final language = value?.trim().toLowerCase();
    if (language == null || language.isEmpty) return null;
    if (language.startsWith('en')) return 'en';
    if (language.startsWith('ru')) return 'ru';
    if (language.startsWith('uz')) return 'uz';
    return null;
  }
}
