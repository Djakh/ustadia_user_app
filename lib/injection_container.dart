import 'package:dio/dio.dart';
import 'package:get_it/get_it.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ustadia_user_app/core/services/device_token_sync.dart';
import 'package:ustadia_user_app/core/services/firebase_messaging_service.dart';
import 'package:ustadia_user_app/core/services/session_logout_service.dart';
import 'package:ustadia_user_app/core/services/subscription_expired_handler.dart';
import 'package:ustadia_user_app/core/compliance/social_feature_settings_service.dart';
import 'package:ustadia_user_app/core/tutorial/tutorial_storage_service.dart';
import 'package:ustadia_user_app/features/ask_ai/data/datasources/ai_chat_remote_data_source.dart';
import 'package:ustadia_user_app/features/ask_ai/data/repositories/auth_repository.dart';
import 'package:ustadia_user_app/features/ask_ai/presentation/bloc/ask_ai_bloc/ask_ai_bloc.dart';
import 'package:ustadia_user_app/features/assignments/data/datasources/assignments_remote_data_source.dart';
import 'package:ustadia_user_app/features/assignments/data/services/assignment_sections_store.dart';
import 'package:ustadia_user_app/features/assignments/presentation/bloc/assignments_bloc/assignments_bloc.dart';
import 'package:ustadia_user_app/features/auth/data/datasources/auth_local_data_source.dart';
import 'package:ustadia_user_app/features/billing/data/datasources/billing_remote_data_source.dart';
import 'package:ustadia_user_app/features/billing/data/services/payment_order_poller.dart';
import 'package:ustadia_user_app/features/billing/data/services/subscription_store.dart';
import 'package:ustadia_user_app/features/billing/presentation/bloc/subscription_bloc/subscription_bloc.dart';
import 'package:ustadia_user_app/features/billing/presentation/bloc/subscription_history_bloc/subscription_history_bloc.dart';
import 'package:ustadia_user_app/features/billing/presentation/pages/subscription_page.dart';
import 'package:ustadia_user_app/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:ustadia_user_app/features/auth/presentation/bloc/auth_login_bloc.dart';
import 'package:ustadia_user_app/features/auth/presentation/bloc/auth_password_bloc.dart';
import 'package:ustadia_user_app/features/auth/presentation/bloc/auth_register_bloc.dart';
import 'package:ustadia_user_app/features/auth/presentation/bloc/auth_verify_bloc.dart';
import 'package:ustadia_user_app/features/common/data/datasources/upload_remote_data_source.dart';
import 'package:ustadia_user_app/features/common/data/datasources/user_remote_data_source.dart';
import 'package:ustadia_user_app/features/common/data/repositories/flashcard_repository.dart';
import 'package:ustadia_user_app/features/common/presentation/bloc/file_upload_bloc/file_upload_bloc.dart';
import 'package:ustadia_user_app/features/common/presentation/bloc/flashcard_status_bloc/flashcard_status_bloc.dart';
import 'package:ustadia_user_app/features/common/presentation/bloc/section_detail_bloc/section_detail_bloc.dart';
import 'package:ustadia_user_app/features/common/presentation/bloc/section_question_answer_bloc/section_question_answer_bloc.dart';
import 'package:ustadia_user_app/features/common/presentation/bloc/teacher_bloc/teacher_bloc.dart';
import 'package:ustadia_user_app/features/common/presentation/bloc/user_bloc/user_bloc.dart';
import 'package:ustadia_user_app/features/common/presentation/bloc/user_bloc/user_event.dart';
import 'package:ustadia_user_app/features/dashboard/data/services/current_unit_store.dart';
import 'package:ustadia_user_app/features/dashboard/presentation/bloc/current_unit_bloc/current_unit_bloc.dart';
import 'package:ustadia_user_app/features/intro_survey/data/datasources/intro_survey_remote_data_source.dart';
import 'package:ustadia_user_app/features/intro_survey/presentation/bloc/intro_survey_bloc.dart';
import 'package:ustadia_user_app/features/learn/data/datasources/learn_remote_data_source.dart';
import 'package:ustadia_user_app/features/learn/data/repositories/audio_repository.dart';
import 'package:ustadia_user_app/features/learn/presentation/bloc/audio_bloc/audio_bloc.dart';
import 'package:ustadia_user_app/features/learn/presentation/bloc/learn_lessons_bloc/learn_lessons_bloc.dart';
import 'package:ustadia_user_app/features/learn/presentation/bloc/learn_sections_bloc/learn_sections_bloc.dart';
import 'package:ustadia_user_app/features/learn/presentation/bloc/learn_units_bloc/learn_units_bloc.dart';
import 'package:ustadia_user_app/features/meets/data/datasources/student_meets_remote_data_source.dart';
import 'package:ustadia_user_app/features/meets/presentation/bloc/student_meets_bloc/student_meets_bloc.dart';
import 'package:ustadia_user_app/features/mock_exam/data/datasources/mock_exam_remote_data_source.dart';
import 'package:ustadia_user_app/features/mock_exam/presentation/bloc/mock_exam_list_bloc/mock_exam_list_bloc.dart';
import 'package:ustadia_user_app/features/mock_exam/presentation/bloc/mock_exam_sections_bloc/mock_exam_sections_bloc.dart';
import 'package:ustadia_user_app/features/notifications/data/datasources/notifications_remote_data_source.dart';
import 'package:ustadia_user_app/features/notifications/data/services/notification_badge_store.dart';
import 'package:ustadia_user_app/features/notifications/presentation/bloc/notifications_bloc/notifications_bloc.dart';
import 'package:ustadia_user_app/features/practice/data/datasources/practice_remote_data_source.dart';
import 'package:ustadia_user_app/features/practice/data/datasources/word_rain_remote_data_source.dart';
import 'package:ustadia_user_app/features/practice/data/datasources/word_rain_words_source.dart';
import 'package:ustadia_user_app/features/practice/data/datasources/ielts_mock_remote_data_source.dart';
import 'package:ustadia_user_app/features/practice/data/models/ielts_mock_models.dart';
import 'package:ustadia_user_app/features/practice/data/services/speaking_mock_audio.dart';
import 'package:ustadia_user_app/features/practice/data/services/word_rain_sync.dart';
import 'package:ustadia_user_app/features/practice/presentation/cubit/ielts_mock/ielts_mock_result_cubit.dart';
import 'package:ustadia_user_app/features/practice/presentation/cubit/speaking_mock/speaking_mock_task_cubit.dart';
import 'package:ustadia_user_app/features/practice/presentation/cubit/writing_mock/writing_mock_task_cubit.dart';
import 'package:ustadia_user_app/features/practice/presentation/cubit/ielts_mock/ielts_mock_tests_cubit.dart';
import 'package:ustadia_user_app/features/practice/presentation/bloc/monkey_type_practices_bloc/monkey_type_practices_bloc.dart';
import 'package:ustadia_user_app/features/practice/presentation/bloc/monkey_type_session_bloc/monkey_type_session_bloc.dart';
import 'package:ustadia_user_app/features/practice/presentation/bloc/practice_flashcard_sets_bloc/practice_flashcard_sets_bloc.dart';
import 'package:ustadia_user_app/features/practice/presentation/bloc/practice_listen_tap_sets_bloc/practice_listen_tap_sets_bloc.dart';
import 'package:ustadia_user_app/features/practice/presentation/bloc/practice_listen_tap_status_bloc/practice_listen_tap_status_bloc.dart';
import 'package:ustadia_user_app/features/practice/presentation/bloc/practice_sentence_builder_sets_bloc/practice_sentence_builder_sets_bloc.dart';
import 'package:ustadia_user_app/features/practice/presentation/bloc/practice_sentence_builder_status_bloc/practice_sentence_builder_status_bloc.dart';
import 'package:ustadia_user_app/features/practice/presentation/bloc/practice_word_match_sets_bloc/practice_word_match_sets_bloc.dart';
import 'package:ustadia_user_app/features/practice/presentation/bloc/practice_word_match_status_bloc/practice_word_match_status_bloc.dart';
import 'package:ustadia_user_app/features/profile/data/datasources/leaderboard_remote_data_source.dart';
import 'package:ustadia_user_app/features/profile/data/services/profile_statistics_store.dart';
import 'package:ustadia_user_app/features/profile/data/services/public_levels_store.dart';
import 'package:ustadia_user_app/features/profile/presentation/bloc/leaderboard_bloc/leaderboard_bloc.dart';
import 'package:ustadia_user_app/features/reels/data/datasources/reels_remote_data_source.dart';
import 'package:ustadia_user_app/features/reels/presentation/bloc/reel_user_profile_bloc/reel_user_profile_bloc.dart';
import 'package:ustadia_user_app/features/reels/presentation/bloc/reels_bloc/reels_bloc.dart';
import 'package:ustadia_user_app/core/services/firebase_word_forge_analytics.dart';
import 'package:ustadia_user_app/features/word_forge/word_forge.dart';
import 'package:ustadia_user_app/router.dart';
import 'package:crypto/crypto.dart';
import 'dart:convert';

import 'core/network/dio_client.dart';

final sl = GetIt.instance;

// Override for local runs: --dart-define=API_BASE_URL=http://10.0.2.2:3000
const apiBaseUrl = String.fromEnvironment('API_BASE_URL', defaultValue: 'https://backend.ustadia.com');
//const apiBaseUrl ='https://dev.backend.ustadia.com';

Future<void> initDependencies() async {
  // Core
  final prefs = await SharedPreferences.getInstance();
  sl.registerLazySingleton<SharedPreferences>(() => prefs);
  sl.registerLazySingleton<SocialFeatureSettingsService>(
      () => SocialFeatureSettingsService(preferences: sl()));
  sl.registerLazySingleton<TutorialStorageService>(() => TutorialStorageService(prefs: sl()));
  sl.registerLazySingleton<AuthLocalDataSource>(() => AuthLocalDataSource(prefs: sl()));
  sl.registerLazySingleton<SubscriptionExpiredHandler>(() => SubscriptionExpiredHandler(
      openPaywall: (expired) => appRouter.push(subscriptionRoute,
          extra: SubscriptionPageParams(isExpired: expired)),
      currentPath: currentRoutePath,
      ignoredPaths: const {splashRoute, onboardingRoute, loginRoute, otpRoute, signUpRoute}));
  sl.registerLazySingleton<Dio>(createApiDio);

  // Features - Auth
  sl.registerLazySingleton<AuthRemoteDataSource>(() => AuthRemoteDataSource(dio: createApiDio()));
  sl.registerFactory(() => AuthLoginBloc(
      authRemoteDataSource: sl(), authLocalDataSource: sl(), userRemoteDataSource: sl()));
  sl.registerFactory(() => AuthPasswordBloc(authRemoteDataSource: sl()));
  sl.registerFactory(() => AuthRegisterBloc(authRemoteDataSource: sl()));
  sl.registerFactory(() => AuthVerifyBloc(
      authRemoteDataSource: sl(), authLocalDataSource: sl(), userRemoteDataSource: sl()));

  // Features - Common (User)
  sl.registerLazySingleton<UserRemoteDataSource>(
      () => UserRemoteDataSource(dio: sl<AuthRemoteDataSource>().dio));
  sl.registerLazySingleton<ProfileStatisticsStore>(
      () => ProfileStatisticsStore(userRemoteDataSource: sl()));
  sl.registerLazySingleton<PublicLevelsStore>(() => PublicLevelsStore(userRemoteDataSource: sl()));
  sl.registerLazySingleton<LeaderboardRemoteDataSource>(
      () => LeaderboardRemoteDataSource(dio: sl<AuthRemoteDataSource>().dio));
  sl.registerLazySingleton<UserBloc>(() => UserBloc(userRemoteDataSource: sl()));
  sl.registerLazySingleton<DeviceTokenSync>(() => DeviceTokenSync(
      currentToken: FirebaseMessagingService.getToken,
      tokenRefreshes: FirebaseMessagingService.tokenRefreshes,
      deviceType: FirebaseMessagingService.deviceType,
      isSignedIn: () => sl<AuthLocalDataSource>().hasAccessToken(),
      register: (token, deviceType) =>
          sl<UserRemoteDataSource>().registerDevice(token: token, deviceType: deviceType))
    ..start());
  sl.registerFactory(() => LeaderboardBloc(leaderboardRemoteDataSource: sl(), userBloc: sl()));
  sl.registerLazySingleton<UploadRemoteDataSource>(
      () => UploadRemoteDataSource(dio: sl<AuthRemoteDataSource>().dio));
  sl.registerFactory(() => FileUploadBloc(uploadRemoteDataSource: sl()));
  sl.registerLazySingleton<FlashcardRepository>(
      () => FlashcardRepositoryImpl(dio: sl<AuthRemoteDataSource>().dio));
  sl.registerFactory(() => FlashcardStatusBloc(
      flashcardRepository: sl(), profileStatisticsStore: sl(), currentUnitStore: sl()));
  sl.registerFactory(() => TeacherBloc(userRemoteDataSource: sl(), authLocalDataSource: sl()));

  // Features - Intro Survey
  sl.registerLazySingleton<IntroSurveyRemoteDataSource>(
      () => IntroSurveyRemoteDataSource(dio: sl<AuthRemoteDataSource>().dio));
  sl.registerFactory(() => IntroSurveyBloc(introSurveyRemoteDataSource: sl()));

  // Features - Learn
  sl.registerLazySingleton<LearnRemoteDataSource>(
      () => LearnRemoteDataSource(dio: sl<AuthRemoteDataSource>().dio));
  sl.registerLazySingleton(() => LearnLessonsBloc(learnRemoteDataSource: sl()));
  sl.registerLazySingleton(() => LearnUnitsBloc(learnRemoteDataSource: sl()));
  sl.registerLazySingleton(() => LearnSectionsBloc(learnRemoteDataSource: sl()));
  sl.registerFactory(() => SectionDetailBloc(
      learnRemoteDataSource: sl(),
      assignmentsRemoteDataSource: sl(),
      mockExamRemoteDataSource: sl()));
  sl.registerFactory(() => QuestionAnswerBloc(
      learnRemoteDataSource: sl(),
      assignmentsRemoteDataSource: sl(),
      mockExamRemoteDataSource: sl(),
      profileStatisticsStore: sl(),
      currentUnitStore: sl()));
  sl.registerLazySingleton<AudioRepository>(
      () => AudioRepositoryImpl(dio: sl<AuthRemoteDataSource>().dio));
  sl.registerFactory(() => AudioBloc(audioRepository: sl()));

  // Features - Dashboard
  sl.registerLazySingleton<CurrentUnitStore>(() => CurrentUnitStore(learnRemoteDataSource: sl()));
  sl.registerFactory(() => CurrentUnitBloc(learnRemoteDataSource: sl()));
  sl.registerLazySingleton<StudentMeetsRemoteDataSource>(
      () => StudentMeetsRemoteDataSource(dio: sl<AuthRemoteDataSource>().dio));
  sl.registerFactory(() => StudentMeetsBloc(studentMeetsRemoteDataSource: sl()));

  // Features - Practice
  sl.registerLazySingleton<PracticeRemoteDataSource>(
      () => PracticeRemoteDataSource(dio: sl<AuthRemoteDataSource>().dio));
  sl.registerLazySingleton(() => PracticeFlashcardSetsBloc(practiceRemoteDataSource: sl()));
  sl.registerLazySingleton(() => PracticeListenTapSetsBloc(practiceRemoteDataSource: sl()));
  sl.registerFactory(() =>
      PracticeListenTapStatusBloc(practiceRemoteDataSource: sl(), profileStatisticsStore: sl()));
  sl.registerLazySingleton(() => PracticeSentenceBuilderSetsBloc(practiceRemoteDataSource: sl()));
  sl.registerFactory(() => PracticeSentenceBuilderStatusBloc(
      practiceRemoteDataSource: sl(), profileStatisticsStore: sl()));
  sl.registerLazySingleton(() => PracticeWordMatchSetsBloc(practiceRemoteDataSource: sl()));
  sl.registerFactory(() =>
      PracticeWordMatchStatusBloc(practiceRemoteDataSource: sl(), profileStatisticsStore: sl()));
  sl.registerFactory(() => MonkeyTypePracticesBloc(practiceRemoteDataSource: sl()));
  sl.registerFactory(
      () => MonkeyTypeSessionBloc(practiceRemoteDataSource: sl(), profileStatisticsStore: sl()));

  // Features - Writing mock and Speaking mock (IELTS system practice)
  sl.registerLazySingleton<IeltsMockRemoteDataSource>(
      () => IeltsMockRemoteDataSource(dio: sl<AuthRemoteDataSource>().dio));
  sl.registerFactoryParam<IeltsMockTestsCubit, IeltsMockPart, void>(
      (part, _) => IeltsMockTestsCubit(remote: sl(), part: part));
  sl.registerFactory<SpeakingMockExaminer>(() => DeviceSpeakingMockExaminer());
  sl.registerFactory<SpeakingMockRecorder>(() => DeviceSpeakingMockRecorder());
  sl.registerFactoryParam<SpeakingMockTaskCubit, IeltsMockTaskRef, void>((ref, _) =>
      SpeakingMockTaskCubit(remote: sl(), examiner: sl(), recorder: sl(), ref: ref));
  sl.registerFactoryParam<WritingMockTaskCubit, IeltsMockTaskRef, void>(
      (ref, _) => WritingMockTaskCubit(remote: sl(), ref: ref));
  sl.registerFactoryParam<IeltsMockResultCubit, IeltsMockSubmission, void>(
      (submission, _) => IeltsMockResultCubit(remote: sl(), submission: submission));

  // Features - Word Rain (offline game; words come from the shipped word bank)
  sl.registerLazySingleton<WordRainWordsSource>(() => WordRainWordsSource(
      preferences: sl(), fetchRemote: () => sl<WordRainRemoteDataSource>().fetchWords()));
  sl.registerLazySingleton<WordRainRemoteDataSource>(
      () => WordRainRemoteDataSource(dio: sl<AuthRemoteDataSource>().dio));
  sl.registerLazySingleton<WordRainSync>(() => WordRainSync(
      remote: sl(),
      preferences: sl(),
      isSignedIn: () => sl<AuthLocalDataSource>().hasAccessToken()));

  // Features - Word Forge (self-contained game module; only its ports are wired here)
  // Saves: local first, synced to /students/word-forge/saves per student.
  sl.registerLazySingleton<WordForgeDependencies>(() {
    final content = AssetWordForgeContentRepository();
    return WordForgeDependencies(
        contentRepository: content,
        saveRepository: SyncedWordForgeSaveRepository(
            local: LocalWordForgeSaveRepository(preferences: sl()),
            cloud: DioWordForgeCloud(
                dio: sl<Dio>(), deviceId: DioWordForgeCloud.deviceIdFrom(sl<SharedPreferences>())),
            preferences: sl(),
            canSync: (profileId) =>
                profileId != 'guest' &&
                !profileId.startsWith('local_') &&
                sl<AuthLocalDataSource>().hasAccessToken(),
            content: content.load),
        analytics: FirebaseWordForgeAnalytics(),
        audioFactory: AudioplayersWordForgeAudio.new);
  });

  // Features - Notifications
  sl.registerLazySingleton<NotificationsRemoteDataSource>(
      () => NotificationsRemoteDataSource(dio: sl<AuthRemoteDataSource>().dio));
  sl.registerLazySingleton<NotificationBadgeStore>(
      () => NotificationBadgeStore(notificationsRemoteDataSource: sl()));
  sl.registerFactory(
      () => NotificationsBloc(notificationsRemoteDataSource: sl(), notificationBadgeStore: sl()));

  sl.registerLazySingleton<AssignmentsRemoteDataSource>(
      () => AssignmentsRemoteDataSource(dio: sl<AuthRemoteDataSource>().dio));
  sl.registerLazySingleton(() => AssignmentSectionsStore(remoteDataSource: sl()));
  sl.registerLazySingleton(() => AssignmentsBloc(assignmentsRemoteDataSource: sl()));

  // Features - Ask AI
  sl.registerLazySingleton<AiChatRemoteDataSource>(
      () => AiChatRemoteDataSource(dio: sl<AuthRemoteDataSource>().dio));
  sl.registerLazySingleton<AuthRepository>(() => DynamicAuthRepository(
      jwtTokenGetter: () => sl<AuthLocalDataSource>().getAccessToken(),
      userIdGetter: () => sl<UserBloc>().state.profile?.id ?? ''));
  sl.registerFactory(
      () => AskAiBloc(aiChatRemoteDataSource: sl<AiChatRemoteDataSource>(), authRepository: sl()));

  // Features - Mock Exam
  sl.registerLazySingleton<MockExamRemoteDataSource>(
      () => MockExamRemoteDataSource(dio: sl<AuthRemoteDataSource>().dio));
  sl.registerLazySingleton(() => MockExamListBloc(mockExamRemoteDataSource: sl()));
  sl.registerFactory(() => MockExamSectionsBloc(mockExamRemoteDataSource: sl()));

  // Features - Billing
  sl.registerLazySingleton<BillingRemoteDataSource>(
      () => BillingRemoteDataSource(dio: sl<AuthRemoteDataSource>().dio));
  sl.registerLazySingleton<SubscriptionStore>(
      () => SubscriptionStore(billingRemoteDataSource: sl()));
  sl.registerFactory(() => PaymentOrderPoller(billingRemoteDataSource: sl()));
  sl.registerFactory(() => SubscriptionBloc(
      billingRemoteDataSource: sl(), subscriptionStore: sl(), paymentOrderPoller: sl()));
  sl.registerFactory(() => SubscriptionHistoryBloc(billingRemoteDataSource: sl()));

  // Features - Reels
  sl.registerLazySingleton<ReelsRemoteDataSource>(
      () => ReelsRemoteDataSource(dio: sl<AuthRemoteDataSource>().dio));
  sl.registerFactory(() => ReelsBloc(reelsRemoteDataSource: sl()));
  sl.registerFactory(() => ReelUserProfileBloc(reelsRemoteDataSource: sl()));
}

Dio createApiDio() => DioClient.create(
    baseUrl: apiBaseUrl,
    // Backend API v2: requests go to /v2/... (see core/network/api_v2.dart).
    apiV2: true,
    accessTokenGetter: () => sl<AuthLocalDataSource>().getAccessToken(),
    onUnauthorized: () => SessionLogoutService.logout(
        authLocalDataSource: sl<AuthLocalDataSource>(),
        userRemoteDataSource:
            sl.isRegistered<UserRemoteDataSource>() ? sl<UserRemoteDataSource>() : null,
        unregisterDevice: false,
        resetSessionData: resetTeacherScopedData),
    onSubscriptionExpired: (expired) => sl<SubscriptionExpiredHandler>().handle(expired));

Future<void> resetTeacherScopedData() async {
  await DioClient.clearCache();
  if (sl.isRegistered<UserBloc>()) {
    final userBloc = sl<UserBloc>();
    if (!userBloc.isClosed) {
      userBloc.add(const UserProfileReset());
    }
  }
  await sl.resetLazySingleton<ProfileStatisticsStore>();
  await sl.resetLazySingleton<AssignmentsBloc>();
  await sl.resetLazySingleton<AssignmentSectionsStore>();
  await sl.resetLazySingleton<LearnLessonsBloc>();
  await sl.resetLazySingleton<LearnUnitsBloc>();
  await sl.resetLazySingleton<LearnSectionsBloc>();
  await sl.resetLazySingleton<CurrentUnitStore>();
  await sl.resetLazySingleton<PracticeFlashcardSetsBloc>();
  await sl.resetLazySingleton<PracticeListenTapSetsBloc>();
  await sl.resetLazySingleton<PracticeSentenceBuilderSetsBloc>();
  await sl.resetLazySingleton<PracticeWordMatchSetsBloc>();
  await sl.resetLazySingleton<MockExamListBloc>();
  await sl.resetLazySingleton<SubscriptionStore>();
}

/// Stable id for Word Forge saves: the signed-in profile id. While the
/// profile is still loading (e.g. offline start) the last known id is reused,
/// so progress is never split between two save slots.
String wordForgePlayerId() {
  const lastIdKey = 'word_forge.last_player_id';
  final prefs = sl<SharedPreferences>();
  final profileId = sl.isRegistered<UserBloc>() ? sl<UserBloc>().state.profile?.id : null;
  if (profileId != null && profileId.isNotEmpty) {
    prefs.setString(lastIdKey, profileId);
    return profileId;
  }
  final lastId = prefs.getString(lastIdKey);
  if (lastId != null && lastId.isNotEmpty) return lastId;
  final auth = sl<AuthLocalDataSource>();
  final identifier = auth.getLastEmail().isNotEmpty ? auth.getLastEmail() : auth.getLastPhone();
  if (identifier.isEmpty) return 'guest';
  return 'local_${sha1.convert(utf8.encode(identifier)).toString().substring(0, 16)}';
}
