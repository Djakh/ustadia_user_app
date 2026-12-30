import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:ustadia_user_app/core/tutorial/guided_tutorial_page.dart';
import 'package:ustadia_user_app/core/tutorial/tutorial_models.dart';
import 'package:ustadia_user_app/core/tutorial/tutorial_presets.dart';
import 'package:ustadia_user_app/features/ask_ai/data/models/ai_chat_topic_model.dart';
import 'package:ustadia_user_app/features/ask_ai/presentation/pages/ask_ai_topics_page.dart';
import 'package:ustadia_user_app/features/ask_ai/presentation/pages/voice_agent_page.dart';
import 'package:ustadia_user_app/features/assignments/data/models/assignment_models.dart';
import 'package:ustadia_user_app/features/assignments/presentation/pages/assignment_details_page.dart';
import 'package:ustadia_user_app/features/assignments/presentation/pages/assignment_sections_page.dart';
import 'package:ustadia_user_app/features/assignments/presentation/pages/assignments_page.dart';
import 'package:ustadia_user_app/features/billing/data/models/billing_order_model.dart';
import 'package:ustadia_user_app/features/billing/presentation/pages/payment_checkout_page.dart';
import 'package:ustadia_user_app/features/billing/presentation/pages/subscription_history_page.dart';
import 'package:ustadia_user_app/features/billing/presentation/pages/subscription_page.dart';
import 'package:ustadia_user_app/features/auth/data/models/otp_verification_params.dart';
import 'package:ustadia_user_app/features/auth/presentation/pages/login_page.dart';
import 'package:ustadia_user_app/features/auth/presentation/pages/otp_page.dart';
import 'package:ustadia_user_app/features/auth/presentation/pages/sign_up_page.dart';
import 'package:ustadia_user_app/features/common/data/models/flash_card_model/flash_card_set_model.dart';
import 'package:ustadia_user_app/features/common/data/models/section_model/section_model.dart';
import 'package:ustadia_user_app/features/common/data/models/user_profile_model.dart';
import 'package:ustadia_user_app/features/common/presentation/pages/flashcard_sprint/flashcard_sprint_page.dart';
import 'package:ustadia_user_app/features/common/presentation/pages/sections_types/grammar_section/grammar_section_page.dart';
import 'package:ustadia_user_app/features/common/presentation/pages/sections_types/listening_section/listening_section_page.dart';
import 'package:ustadia_user_app/features/common/presentation/pages/sections_types/reading_section/reading_section_page.dart';
import 'package:ustadia_user_app/features/common/presentation/pages/sections_types/speaking_section/speaking_section_page.dart';
import 'package:ustadia_user_app/features/common/presentation/pages/sections_types/writing_section/writing_section_page.dart';
import 'package:ustadia_user_app/features/common/presentation/pages/sections_types/article_section/article_section_page.dart';
import 'package:ustadia_user_app/features/dashboard/presentation/pages/dashboard_page.dart';
import 'package:ustadia_user_app/features/home/presentation/home_page.dart';
import 'package:ustadia_user_app/features/intro_survey/presentation/pages/intro_survey_page.dart';
import 'package:ustadia_user_app/features/learn/data/models/learn_lesson_model.dart';
import 'package:ustadia_user_app/features/learn/data/models/learn_sections_params.dart';
import 'package:ustadia_user_app/features/learn/data/models/learn_unit_model.dart';
import 'package:ustadia_user_app/features/learn/presentation/pages/learn_lessons_page.dart';
import 'package:ustadia_user_app/features/learn/presentation/pages/learn_sections_page.dart';
import 'package:ustadia_user_app/features/learn/presentation/pages/learn_units_page.dart';
import 'package:ustadia_user_app/features/meets/presentation/pages/student_meets_page.dart';
import 'package:ustadia_user_app/features/mock_exam/presentation/pages/mock_exam_history_page.dart';
import 'package:ustadia_user_app/features/mock_exam/presentation/pages/mock_exam_list_page.dart';
import 'package:ustadia_user_app/features/mock_exam/presentation/pages/mock_exam_result_page.dart';
import 'package:ustadia_user_app/features/mock_exam/presentation/pages/mock_exam_sections_page.dart';
import 'package:ustadia_user_app/features/mock_exam/data/models/mock_exam_attempt_model.dart';
import 'package:ustadia_user_app/features/mock_exam/data/models/mock_exam_model.dart';
import 'package:ustadia_user_app/features/notifications/presentation/pages/notifications_page.dart';
import 'package:ustadia_user_app/features/onboarding/presentation/pages/onboarding_page.dart';
import 'package:ustadia_user_app/features/practice/data/datasources/practice_remote_data_source.dart';
import 'package:ustadia_user_app/features/practice/data/models/monkey_type_model.dart';
import 'package:ustadia_user_app/features/practice/data/models/practice_listen_tap_set_model.dart';
import 'package:ustadia_user_app/features/practice/data/models/practice_sentence_builder_set_model.dart';
import 'package:ustadia_user_app/features/practice/data/models/practice_word_match_set_model.dart';
import 'package:ustadia_user_app/features/practice/presentation/pages/build_sentence/practice_build_sentence_page.dart';
import 'package:ustadia_user_app/features/practice/presentation/pages/build_sentence/practice_build_sentence_sets_page.dart';
import 'package:ustadia_user_app/features/practice/presentation/pages/flashcards/practice_flashcard_sets_page.dart';
import 'package:ustadia_user_app/features/practice/presentation/pages/listen_tap_pages/practice_listen_tap_page.dart';
import 'package:ustadia_user_app/features/practice/presentation/pages/listen_tap_pages/practice_listen_tap_sets_page.dart';
import 'package:ustadia_user_app/features/practice/presentation/pages/monkey_type/monkey_type_practices_page.dart';
import 'package:ustadia_user_app/features/practice/presentation/pages/monkey_type/monkey_type_session_page.dart';
import 'package:ustadia_user_app/features/practice/presentation/pages/practice_page.dart';
import 'package:ustadia_user_app/features/practice/presentation/pages/speed_mix/practice_speed_mix_page.dart';
import 'package:ustadia_user_app/features/practice/presentation/pages/speed_mix/practice_speed_mix_result_page.dart';
import 'package:ustadia_user_app/features/practice/presentation/pages/speed_mix/practice_speed_mix_start_page.dart';
import 'package:ustadia_user_app/features/practice/presentation/pages/word_match/practice_word_match_page.dart';
import 'package:ustadia_user_app/features/practice/presentation/pages/word_match/practice_word_match_sets_page.dart';
import 'package:ustadia_user_app/features/practice/presentation/pages/writing_assesment/practice_writing_assessment_page.dart';
import 'package:ustadia_user_app/features/practice/data/models/ielts_mock_models.dart';
import 'package:ustadia_user_app/features/practice/presentation/pages/speaking_mock/speaking_mock_task_page.dart';
import 'package:ustadia_user_app/features/practice/presentation/pages/ielts_mock/ielts_mock_result_page.dart';
import 'package:ustadia_user_app/features/practice/presentation/pages/writing_mock/writing_mock_task_page.dart';
import 'package:ustadia_user_app/features/practice/presentation/pages/ielts_mock/ielts_mock_tests_page.dart';
import 'package:ustadia_user_app/features/practice/presentation/widgets/practice_detail_loader.dart';
import 'package:ustadia_user_app/features/profile/presentation/pages/edit_account_page.dart';
import 'package:ustadia_user_app/features/profile/presentation/pages/leaderboard_page.dart';
import 'package:ustadia_user_app/features/profile/presentation/pages/profile_image_view_page.dart';
import 'package:ustadia_user_app/features/profile/presentation/pages/profile_page.dart';
import 'package:ustadia_user_app/features/profile/presentation/pages/settings_language_page.dart';
import 'package:ustadia_user_app/features/profile/presentation/pages/settings_notifications_page.dart';
import 'package:ustadia_user_app/features/profile/presentation/pages/settings_page.dart';
import 'package:ustadia_user_app/features/profile/presentation/pages/family_social_safety_page.dart';
import 'package:ustadia_user_app/features/reels/data/models/reel_post_model.dart';
import 'package:ustadia_user_app/features/reels/presentation/pages/reel_user_profile_page.dart';
import 'package:ustadia_user_app/features/reels/presentation/pages/reels_page.dart';
import 'package:ustadia_user_app/features/practice/data/services/word_rain_engine.dart';
import 'package:ustadia_user_app/features/practice/presentation/pages/word_rain/word_rain_play_page.dart';
import 'package:ustadia_user_app/features/practice/presentation/pages/word_rain/word_rain_result_page.dart';
import 'package:ustadia_user_app/features/practice/presentation/pages/word_rain/word_rain_start_page.dart';
import 'package:ustadia_user_app/features/splash/presentation/pages/splash_page.dart';
import 'package:ustadia_user_app/features/word_forge/word_forge.dart';
import 'package:ustadia_user_app/injection_container.dart';

/// --------------------
/// Authentication (absolute)
/// --------------------
const splashRoute = '/';
const onboardingRoute = '/onboarding';
const introSurveyRoute = '/intro-survey';
const loginRoute = '/login';
const otpRoute = '/otp';
const signUpRoute = '/sign-up';

/// --------------------
/// HOME Shell routes (absolute)
/// --------------------
const homeRoute = '/home';
const dashboardRoute = '$homeRoute/dashboard';
const meetsPath = 'meets';
const meetsRoute = '$dashboardRoute/$meetsPath';
const assignmentsPath = 'assignments';
const assignmentsRoute = '$dashboardRoute/$assignmentsPath';
const assignmentsSectionsPath = 'sections';
const assignmentsSectionsRoute = '$assignmentsRoute/$assignmentsSectionsPath';
const assignmentDetailsPath = 'assignment-details';
const assignmentDetailsRoute = '$assignmentsSectionsRoute/$assignmentDetailsPath';
const learnLessonsRoute = '$homeRoute/learn_lessons';

const learnUnitsPath = 'learn_units';
const learnUnitsRoute = '$learnLessonsRoute/$learnUnitsPath';
const learnSectionsPath = 'sections';
const learnSectionsRoute = '$learnUnitsRoute/$learnSectionsPath';
const learnListeningPath = 'listening';

const learnListeningRoute = '$learnUnitsRoute/$learnListeningPath';
const learnReadingPath = 'reading';
const learnReadingRoute = '$learnUnitsRoute/$learnReadingPath';
const learnSpeakingPath = 'speaking';
const learnSpeakingRoute = '$learnUnitsRoute/$learnSpeakingPath';

const learnGrammarPath = 'grammar';
const learnGrammarRoute = '$learnUnitsRoute/$learnGrammarPath';

const learnWritingPath = 'writing';
const learnWritingRoute = '$learnUnitsRoute/$learnWritingPath';
const learnArticlePath = 'article';
const learnArticleRoute = '$learnUnitsRoute/$learnArticlePath';

const flashcardSprintPath = 'flashcard-sprint';
const mockExamPath = 'mock-exam';
const mockExamHistoryPath = 'history';
const mockExamSectionsPath = ':mockExamId';
const mockExamResultPath = ':mockExamId/result/:attemptId';
const reelsRoute = '/reels';
const reelsUserProfilePath = '/reels/user/:userId';
String reelsUserProfileRoute(String userId) => '/reels/user/$userId';

const practiceRoute = '$homeRoute/practice';
const askAiTopicsRoute = '$homeRoute/ask-ai';
const askAiVoiceAgentPath = 'ask-ai-voice-agent';
const askAiVoiceAgentRoute = '$askAiTopicsRoute/$askAiVoiceAgentPath';
const profileRoute = '$homeRoute/profile';

/// --------------------
/// Relative paths INSIDE branches (no slashes)
/// --------------------

// Practice
const wordMatchPath = 'word-match';
const buildSentencePath = 'build-sentence';
const writingAssessmentPath = 'writing-assessment';
const listenTapSetsPath = 'listen-tap-sets';
const monkeyTypePath = 'monkey-type';
const monkeyTypeSessionPath = 'session';
const wordForgePath = 'word-forge';

const listenTapPath = 'listen-tap';
const vocabularyPath = 'vocabulary';

// SpeedMix (MUST be nested segments, not "speed-mix-play" etc.)
const speedMixPath = 'speed-mix';
const speedMixPlayPath = 'play';
const speedMixResultPath = 'result';

// Word Rain: start -> play -> result
const wordRainPath = 'word-rain';
const wordRainPlayPath = 'play';
const wordRainResultPath = 'result';

// Writing mock: tests -> task -> result
const writingMockPath = 'writing-mock';
const writingMockTaskPath = 'task';
const writingMockResultPath = 'result';

// Speaking mock: tests -> part -> result
const speakingMockPath = 'speaking-mock';
const speakingMockTaskPath = 'part';
const speakingMockResultPath = 'result';

// Profile
const leaderboardPath = 'leaderboard';
const notificationsPath = 'notifications';
const settingsPath = 'settings';
const settingsNotificationsPath = 'notifications';
const settingsLanguagePath = 'language';
const familySocialSafetyPath = 'family-social-safety';
const editAccountPath = 'edit-account';

/// --------------------
/// Absolute helpers for pushing from anywhere (always start with '/')
/// --------------------
const flashcardSprintRoute = '/$flashcardSprintPath';
const mockExamRoute = '/$mockExamPath';
const mockExamHistoryRoute = '$mockExamRoute/$mockExamHistoryPath';
String mockExamSectionsRoute(String mockExamId) => '$mockExamRoute/$mockExamId';
String mockExamResultRoute(String mockExamId, String attemptId) =>
    '$mockExamRoute/$mockExamId/result/$attemptId';
const wordMatchRoute = '$practiceRoute/$wordMatchPath';
const buildSentenceRoute = '$practiceRoute/$buildSentencePath';
const writingAssessmentRoute = '$practiceRoute/$writingAssessmentPath';
const listenTapSetsRoute = '$practiceRoute/$listenTapSetsPath';
const monkeyTypeRoute = '$practiceRoute/$monkeyTypePath';
const monkeyTypeSessionRoute = '$monkeyTypeRoute/$monkeyTypeSessionPath';
const wordForgeRoute = '$practiceRoute/$wordForgePath';

const listenTapRoute = '$practiceRoute/$listenTapPath';

const speedMixRoute = '$practiceRoute/$speedMixPath';
const speedMixPlayRoute = '$speedMixRoute/$speedMixPlayPath';
const speedMixResultRoute = '$speedMixRoute/$speedMixResultPath';
const wordRainRoute = '$practiceRoute/$wordRainPath';
const wordRainPlayRoute = '$wordRainRoute/$wordRainPlayPath';
const wordRainResultRoute = '$wordRainRoute/$wordRainResultPath';
const writingMockRoute = '$practiceRoute/$writingMockPath';
const writingMockTaskRoute = '$writingMockRoute/$writingMockTaskPath';
const writingMockResultRoute = '$writingMockRoute/$writingMockResultPath';
const speakingMockRoute = '$practiceRoute/$speakingMockPath';
const speakingMockTaskRoute = '$speakingMockRoute/$speakingMockTaskPath';
const speakingMockResultRoute = '$speakingMockRoute/$speakingMockResultPath';

const leaderboardRoute = '$profileRoute/$leaderboardPath';
const notificationsRoute = '$profileRoute/$notificationsPath';
const settingsRoute = '$profileRoute/$settingsPath';
const settingsNotificationsRoute = '$settingsRoute/$settingsNotificationsPath';
const settingsLanguageRoute = '$settingsRoute/$settingsLanguagePath';
const familySocialSafetyRoute = '$settingsRoute/$familySocialSafetyPath';
const editAccountRoute = '$settingsRoute/$editAccountPath';
const profileImageViewRoute = '/profile-image-view';

// Subscription (root level: the 402 paywall can be opened from anywhere)
const subscriptionRoute = '/subscription';
const subscriptionHistoryPath = 'history';
const subscriptionHistoryRoute = '$subscriptionRoute/$subscriptionHistoryPath';
const subscriptionCheckoutPath = 'checkout';
const subscriptionCheckoutRoute = '$subscriptionRoute/$subscriptionCheckoutPath';

/// --------------------
/// Navigator keys
/// --------------------
final _rootKey = GlobalKey<NavigatorState>(debugLabel: 'root');
GlobalKey<NavigatorState> get rootNavigatorKey => _rootKey;

final _dashboardKey = GlobalKey<NavigatorState>(debugLabel: 'dashboard');
final _learnKey = GlobalKey<NavigatorState>(debugLabel: 'learn');
final _practiceKey = GlobalKey<NavigatorState>(debugLabel: 'practice');
final _askAiKey = GlobalKey<NavigatorState>(debugLabel: 'askAi');
final _profileKey = GlobalKey<NavigatorState>(debugLabel: 'profile');

final Map<String, SectionModel> _sectionRouteCache = {};

SectionModel _placeholderSectionModel(SectionType type) => SectionModel(
    id: '',
    unitId: '',
    lessonId: '',
    title: switch (type) {
      SectionType.listening => 'Listening'.tr(),
      SectionType.reading => 'Reading'.tr(),
      SectionType.speaking => 'Speaking'.tr(),
      SectionType.grammar => 'Grammar'.tr(),
      SectionType.writing => 'Writing'.tr(),
      SectionType.vocabulary => 'Vocabulary'.tr(),
      SectionType.article => 'Article'.tr(),
    },
    content: type == SectionType.reading ? 'No data found'.tr() : '',
    orderIndex: 0,
    totalQuestions: 0,
    answeredQuestions: 0,
    assignmentId: null,
    audioFileId: null,
    audioFile: null,
    flashCardSetId: null,
    flashCardSet: null,
    unitIsPublished: null,
    lessonIsPublic: null,
    questions: const [],
    iconAsset: type.iconAsset,
    progressState: SectionProgressState.inProgress,
    sectionType: type,
    sectionStringType: type.name,
    isLocked: false,
    source: SectionSource.learn);

SectionModel _resolveSectionModel(GoRouterState state, SectionType type) {
  final extra = state.extra;
  if (extra is SectionModel) {
    _sectionRouteCache[state.fullPath ?? state.matchedLocation] = extra;
    return extra;
  }
  return _sectionRouteCache[state.fullPath ?? state.matchedLocation] ??
      _placeholderSectionModel(type);
}

Widget _tutorialPage({
  required String pageId,
  required List<TutorialStepModel> steps,
  required Widget child,
}) =>
    GuidedTutorialPage(pageId: pageId, steps: steps, child: child);

/// Path of the page on screen. `currentConfiguration.uri` alone ignores pages
/// opened with `push`.
String currentRoutePath() {
  final configuration = appRouter.routerDelegate.currentConfiguration;
  final match = configuration.lastOrNull;
  return match is ImperativeRouteMatch ? match.matches.uri.path : configuration.uri.path;
}

final appRouter = GoRouter(
  navigatorKey: _rootKey,
  initialLocation: splashRoute,
  routes: [
    /// ----------- NO-SHELL PAGES -----------
    GoRoute(path: splashRoute, builder: (_, __) => const SplashPage()),
    GoRoute(path: onboardingRoute, builder: (_, __) => const OnboardingPage()),
    GoRoute(path: introSurveyRoute, builder: (_, __) => const IntroSurveyPage()),
    GoRoute(path: loginRoute, builder: (_, __) => const LoginPage()),
    GoRoute(
      path: otpRoute,
      builder: (context, state) {
        final extra = state.extra;
        if (extra is OtpVerificationParams) {
          return OtpPage(contact: extra.contact, verificationParams: extra);
        }
        return OtpPage(contact: (extra as String?) ?? '');
      },
    ),
    GoRoute(path: signUpRoute, builder: (_, __) => const SignUpPage()),
    GoRoute(
        path: reelsRoute,
        parentNavigatorKey: _rootKey,
        builder: (context, state) {
          final extra = state.extra;
          return ReelsPage(params: extra is ReelsPageParams ? extra : null);
        }),
    GoRoute(
        path: reelsUserProfilePath,
        parentNavigatorKey: _rootKey,
        builder: (context, state) {
          final extra = state.extra;
          return ReelUserProfilePage(
              userId: state.pathParameters['userId'] ?? '',
              initialAuthor: extra is ReelAuthorModel ? extra : null);
        }),
    GoRoute(
      path: mockExamRoute,
      parentNavigatorKey: _rootKey,
      builder: (context, state) => const MockExamListPage(),
      routes: [
        GoRoute(
            path: mockExamHistoryPath,
            parentNavigatorKey: _rootKey,
            builder: (context, state) => const MockExamHistoryPage()),
        GoRoute(
            path: mockExamResultPath,
            parentNavigatorKey: _rootKey,
            builder: (context, state) {
              final extra = state.extra;
              return MockExamResultPage(
                  mockExamId: state.pathParameters['mockExamId'] ?? '',
                  attemptId: state.pathParameters['attemptId'] ?? '',
                  exam: extra is MockExamModel ? extra : null,
                  titleOverride: extra is MockExamHistoryModel ? extra.mockExamTitle : null);
            }),
        GoRoute(
            path: mockExamSectionsPath,
            parentNavigatorKey: _rootKey,
            builder: (context, state) {
              final extra = state.extra;
              return MockExamSectionsPage(
                  mockExamId: state.pathParameters['mockExamId'] ?? '',
                  exam: extra is MockExamModel ? extra : null);
            })
      ],
    ),
    GoRoute(
        path: subscriptionRoute,
        parentNavigatorKey: _rootKey,
        builder: (context, state) {
          final extra = state.extra;
          return SubscriptionPage(
              params: extra is SubscriptionPageParams ? extra : const SubscriptionPageParams());
        },
        routes: [
          GoRoute(
              path: subscriptionHistoryPath,
              parentNavigatorKey: _rootKey,
              builder: (_, __) => const SubscriptionHistoryPage()),
          GoRoute(
              path: subscriptionCheckoutPath,
              parentNavigatorKey: _rootKey,
              redirect: (_, state) => state.extra is BillingPurchaseModel ? null : subscriptionRoute,
              pageBuilder: (_, state) => MaterialPage(
                  key: state.pageKey,
                  fullscreenDialog: true,
                  child: PaymentCheckoutPage(purchase: state.extra as BillingPurchaseModel))),
        ]),
    GoRoute(
        path: profileImageViewRoute,
        parentNavigatorKey: _rootKey,
        builder: (context, state) {
          final extra = state.extra;
          final params = extra is ProfileImageViewParams ? extra : const ProfileImageViewParams();
          return ProfileImageViewPage(params: params);
        }),
    GoRoute(
        path: flashcardSprintRoute,
        parentNavigatorKey: _rootKey,
        builder: (context, state) {
          final extra = state.extra;
          if (extra is FlashcardSprintParams) {
            if (extra.isPractice && extra.set.id.isNotEmpty) {
              return PracticeDetailLoader<LearnFlashcardSetModel>(
                  title: extra.set.title,
                  load: () => sl<PracticeRemoteDataSource>().fetchFlashcardSet(extra.set.id),
                  builder: (set) => FlashcardSprintPage(flashcardSetModel: set, isPractice: true));
            }
            return FlashcardSprintPage(
                flashcardSetModel: extra.set,
                isPractice: extra.isPractice,
                sectionModel: extra.sectionModel);
          }
          if (extra is SectionModel && extra.sectionType == SectionType.vocabulary) {
            return FlashcardSprintPage(
                flashcardSetModel: extra.flashCardSet ?? const LearnFlashcardSetModel.empty(),
                sectionModel: extra);
          }
          if (extra is LearnFlashcardSetModel) {
            return FlashcardSprintPage(flashcardSetModel: extra);
          }
          return _tutorialPage(
              pageId: TutorialPageIds.practiceSets,
              steps: TutorialPresets.genericPracticeSets(),
              child: const PracticeFlashcardSetsPage());
        }),

    /// ----------- SHELL (BOTTOM NAV) -----------
    StatefulShellRoute.indexedStack(
      parentNavigatorKey: _rootKey,
      builder: (context, state, navigationShell) => HomePage(navigationShell: navigationShell),
      branches: [
        /// 0) Dashboard
        StatefulShellBranch(
          navigatorKey: _dashboardKey,
          routes: [
            GoRoute(
              path: dashboardRoute,
              pageBuilder: (_, __) => const NoTransitionPage(child: DashboardPage()),
              routes: [
                GoRoute(
                    path: meetsPath,
                    parentNavigatorKey: _rootKey,
                    builder: (_, __) => const StudentMeetsPage()),
                GoRoute(
                    path: assignmentsPath,
                    parentNavigatorKey: _rootKey,
                    builder: (_, __) => const AssignmentsPage(),
                    routes: [
                      GoRoute(
                          path: assignmentsSectionsPath,
                          parentNavigatorKey: _rootKey,
                          builder: (context, state) {
                            final extra = state.extra;
                            final params = extra is AssignmentSectionsParams
                                ? extra
                                : AssignmentSectionsParams(
                                    assignment: AssignmentModel(
                                        id: '',
                                        title: 'Assignment'.tr(),
                                        description: 'Practice',
                                        status: 'active',
                                        timeLimit: 0,
                                        deadline: null,
                                        progress: 0,
                                        sections: [],
                                        createdAt: null,
                                        updatedAt: null,
                                        sectionCount: 0,
                                        taskCount: 0,
                                        completedTaskCount: 0,
                                        pendingTaskCount: 0,
                                        completedTaskPercentage: 0,
                                        isCompleted: false));
                            return _tutorialPage(
                                pageId: TutorialPageIds.assignmentSections,
                                steps: TutorialPresets.assignmentSections(),
                                child: AssignmentSectionsPage(params: params));
                          },
                          routes: [
                            GoRoute(
                                path: assignmentDetailsPath,
                                parentNavigatorKey: _rootKey,
                                builder: (context, state) {
                                  final extra = state.extra;
                                  final params = extra is AssignmentDetailsParams
                                      ? extra
                                      : AssignmentDetailsParams(
                                          title: 'Assignment'.tr(),
                                          subtitle: 'Practice'.tr(),
                                          type: AssignmentDetailType.listening,
                                          theme: AssignmentThemeCatalog.listening);
                                  return _tutorialPage(
                                      pageId: TutorialPageIds.assignmentDetails,
                                      steps: TutorialPresets.assignmentDetails(),
                                      child: AssignmentDetailsPage(params: params));
                                })
                          ])
                    ])
              ],
            ),
          ],
        ),

        /// 1) Learn
        StatefulShellBranch(
          navigatorKey: _learnKey,
          routes: [
            GoRoute(
                path: learnLessonsRoute,
                pageBuilder: (_, __) => const NoTransitionPage(child: LearnLessonsPage()),
                routes: [
                  GoRoute(
                      path: learnUnitsPath,
                      parentNavigatorKey: _rootKey,
                      builder: (context, state) {
                        final extra = state.extra;
                        final lesson =
                            extra is LearnLessonModel ? extra : const LearnLessonModel.empty();
                        return LearnUnitsPage(learnLessonModel: lesson);
                      },
                      routes: [
                        GoRoute(
                            path: learnSectionsPath,
                            parentNavigatorKey: _rootKey,
                            builder: (context, state) {
                              final extra = state.extra;
                              final params = extra is LearnSectionsParams
                                  ? extra
                                  : LearnSectionsParams(
                                      unit: (extra as LearnUnitModel?) ??
                                          const LearnUnitModel.empty(),
                                      lessonId: '');
                              return LearnSectionsPage(params: params);
                            }),
                        GoRoute(
                            path: learnListeningPath,
                            parentNavigatorKey: _rootKey,
                            builder: (context, state) => ListeningSectionPage(
                                sectionModel: _resolveSectionModel(state, SectionType.listening))),
                        GoRoute(
                            path: learnReadingPath,
                            parentNavigatorKey: _rootKey,
                            builder: (context, state) => ReadingSectionPage(
                                sectionModel: _resolveSectionModel(state, SectionType.reading))),
                        GoRoute(
                            path: learnSpeakingPath,
                            parentNavigatorKey: _rootKey,
                            builder: (context, state) => SpeakingSectionPage(
                                sectionModel: _resolveSectionModel(state, SectionType.speaking))),
                        GoRoute(
                            path: learnGrammarPath,
                            parentNavigatorKey: _rootKey,
                            builder: (context, state) => GrammarSectionPage(
                                sectionModel: _resolveSectionModel(state, SectionType.grammar))),
                        GoRoute(
                            path: learnWritingPath,
                            parentNavigatorKey: _rootKey,
                            builder: (context, state) => WritingSectionPage(
                                sectionModel: _resolveSectionModel(state, SectionType.writing))),
                        GoRoute(
                            path: learnArticlePath,
                            parentNavigatorKey: _rootKey,
                            builder: (context, state) => ArticleSectionPage(
                                sectionModel: _resolveSectionModel(state, SectionType.article))),
                      ]),
                ]),
          ],
        ),

        /// 2) Practice (root has bottom bar; children open on root -> no bottom bar)
        StatefulShellBranch(
          navigatorKey: _practiceKey,
          routes: [
            GoRoute(
              path: practiceRoute,
              pageBuilder: (_, __) => const NoTransitionPage(child: PracticePage()),
              routes: [
                GoRoute(
                  path: wordMatchPath,
                  parentNavigatorKey: _rootKey,
                  builder: (context, state) {
                    final extra = state.extra;
                    if (extra is PracticeWordMatchSetModel) {
                      return PracticeDetailLoader<PracticeWordMatchSetModel>(
                          title: extra.title,
                          load: () => sl<PracticeRemoteDataSource>().fetchWordMatchSet(extra.id),
                          builder: (set) => PracticeWordMatchPage(set: set));
                    }
                    return _tutorialPage(
                        pageId: TutorialPageIds.practiceSets,
                        steps: TutorialPresets.genericPracticeSets(),
                        child: const PracticeWordMatchSetsPage());
                  },
                ),
                GoRoute(
                  path: buildSentencePath,
                  parentNavigatorKey: _rootKey,
                  builder: (context, state) {
                    final extra = state.extra;
                    if (extra is PracticeSentenceBuilderSetModel) {
                      return PracticeDetailLoader<PracticeSentenceBuilderSetModel>(
                          title: extra.title,
                          load: () =>
                              sl<PracticeRemoteDataSource>().fetchSentenceBuilderSet(extra.id),
                          builder: (set) => PracticeBuildSentencePage(set: set));
                    }
                    return _tutorialPage(
                        pageId: TutorialPageIds.practiceSets,
                        steps: TutorialPresets.genericPracticeSets(),
                        child: const PracticeBuildSentenceSetsPage());
                  },
                ),
                GoRoute(
                  path: writingAssessmentPath,
                  parentNavigatorKey: _rootKey,
                  builder: (_, __) => _tutorialPage(
                      pageId: '${TutorialPageIds.practiceSession}.writing_assessment',
                      steps: TutorialPresets.genericPracticeSession(),
                      child: const PracticeWritingAssessmentPage()),
                ),
                GoRoute(
                  path: listenTapSetsPath,
                  parentNavigatorKey: _rootKey,
                  builder: (context, state) {
                    return _tutorialPage(
                        pageId: TutorialPageIds.practiceSets,
                        steps: TutorialPresets.genericPracticeSets(),
                        child: const PracticeListenTapSetsPage());
                  },
                ),
                GoRoute(
                  path: listenTapPath,
                  parentNavigatorKey: _rootKey,
                  builder: (context, state) {
                    final set = state.extra as PracticeListenTapSetModel;
                    return PracticeDetailLoader<PracticeListenTapSetModel>(
                        title: set.title,
                        load: () => sl<PracticeRemoteDataSource>().fetchListenTapSet(set.id),
                        builder: (detail) => PracticeListenTapPage(set: detail));
                  },
                ),
                GoRoute(
                    path: monkeyTypePath,
                    parentNavigatorKey: _rootKey,
                    builder: (_, __) => _tutorialPage(
                        pageId: TutorialPageIds.practiceSets,
                        steps: TutorialPresets.genericPracticeSets(),
                        child: const MonkeyTypePracticesPage()),
                    routes: [
                      GoRoute(
                          path: monkeyTypeSessionPath,
                          parentNavigatorKey: _rootKey,
                          builder: (context, state) => MonkeyTypeSessionPage(
                              practice: state.extra as MonkeyTypePracticeModel))
                    ]),

                GoRoute(
                  path: wordForgePath,
                  parentNavigatorKey: _rootKey,
                  pageBuilder: (_, state) => CustomTransitionPage(
                    key: state.pageKey,
                    transitionDuration: WordForgeFadeTransition.duration,
                    reverseTransitionDuration: WordForgeFadeTransition.duration,
                    child: WordForgeEntryPage(dependencies: sl<WordForgeDependencies>(), playerId: wordForgePlayerId()),
                    transitionsBuilder: (_, animation, __, child) =>
                        WordForgeFadeTransition(animation: animation, child: child),
                  ),
                ),

                /// Word Rain: start -> play -> result
                GoRoute(
                  path: wordRainPath,
                  parentNavigatorKey: _rootKey,
                  builder: (_, __) => const WordRainStartPage(),
                  routes: [
                    GoRoute(
                      path: wordRainPlayPath,
                      parentNavigatorKey: _rootKey,
                      builder: (_, state) => WordRainPlayPage(
                          level: state.extra is WordRainLevel
                              ? state.extra as WordRainLevel
                              : WordRainLevel.a1),
                    ),
                    GoRoute(
                      path: wordRainResultPath,
                      parentNavigatorKey: _rootKey,
                      redirect: (_, state) =>
                          state.extra is WordRainResultParams ? null : wordRainRoute,
                      builder: (_, state) =>
                          WordRainResultPage(params: state.extra as WordRainResultParams),
                    ),
                  ],
                ),

                /// Writing mock: tests -> task -> result
                GoRoute(
                  path: writingMockPath,
                  parentNavigatorKey: _rootKey,
                  builder: (_, __) => const IeltsMockTestsPage(part: IeltsMockPart.writing),
                  routes: [
                    GoRoute(
                      path: writingMockTaskPath,
                      parentNavigatorKey: _rootKey,
                      redirect: (_, state) =>
                          state.extra is IeltsMockTaskRef ? null : writingMockRoute,
                      builder: (_, state) =>
                          WritingMockTaskPage(taskRef: state.extra as IeltsMockTaskRef),
                    ),
                    GoRoute(
                      path: writingMockResultPath,
                      parentNavigatorKey: _rootKey,
                      redirect: (_, state) =>
                          state.extra is IeltsMockSubmission ? null : writingMockRoute,
                      builder: (_, state) =>
                          IeltsMockResultPage(
                          part: IeltsMockPart.writing,
                          submission: state.extra as IeltsMockSubmission),
                    ),
                  ],
                ),

                /// Speaking mock: tests -> part -> result
                GoRoute(
                  path: speakingMockPath,
                  parentNavigatorKey: _rootKey,
                  builder: (_, __) => const IeltsMockTestsPage(part: IeltsMockPart.speaking),
                  routes: [
                    GoRoute(
                      path: speakingMockTaskPath,
                      parentNavigatorKey: _rootKey,
                      redirect: (_, state) =>
                          state.extra is IeltsMockTaskRef ? null : speakingMockRoute,
                      builder: (_, state) =>
                          SpeakingMockTaskPage(taskRef: state.extra as IeltsMockTaskRef),
                    ),
                    GoRoute(
                      path: speakingMockResultPath,
                      parentNavigatorKey: _rootKey,
                      redirect: (_, state) =>
                          state.extra is IeltsMockSubmission ? null : speakingMockRoute,
                      builder: (_, state) => IeltsMockResultPage(
                          part: IeltsMockPart.speaking,
                          submission: state.extra as IeltsMockSubmission),
                    ),
                  ],
                ),

                /// SpeedMix: start -> play/result
                GoRoute(
                  path: speedMixPath,
                  parentNavigatorKey: _rootKey,
                  builder: (_, __) => _tutorialPage(
                      pageId: TutorialPageIds.practiceSets,
                      steps: TutorialPresets.genericPracticeSets(),
                      child: const PracticeSpeedMixStartPage()),
                  routes: [
                    GoRoute(
                      path: speedMixPlayPath,
                      parentNavigatorKey: _rootKey,
                      builder: (_, __) => _tutorialPage(
                          pageId: '${TutorialPageIds.practiceSession}.speed_mix',
                          steps: TutorialPresets.genericPracticeSession(),
                          child: const PracticeSpeedMixPlayPage()),
                    ),
                    GoRoute(
                      path: speedMixResultPath,
                      parentNavigatorKey: _rootKey,
                      builder: (context, state) => PracticeSpeedMixResultPage(
                          stats: state.extra as PracticeSpeedMixResultStats),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),

        /// 3) Ask AI
        StatefulShellBranch(
          navigatorKey: _askAiKey,
          routes: [
            GoRoute(
              path: askAiTopicsRoute,
              pageBuilder: (_, __) => const NoTransitionPage(child: AskAiTopicsPage()),
              routes: [
                GoRoute(
                  path: askAiVoiceAgentPath,
                  parentNavigatorKey: _rootKey,
                  builder: (_, state) => VoiceAgentPage(topic: state.extra as AiChatTopicModel),
                ),
              ],
            ),
          ],
        ),

        /// 4) Profile (root has bottom bar; children open on root -> no bottom bar)
        StatefulShellBranch(
          navigatorKey: _profileKey,
          routes: [
            GoRoute(
              path: profileRoute,
              pageBuilder: (_, __) => const NoTransitionPage(child: ProfilePage()),
              routes: [
                GoRoute(
                  path: leaderboardPath,
                  parentNavigatorKey: _rootKey,
                  builder: (_, __) => _tutorialPage(
                      pageId: TutorialPageIds.leaderboard,
                      steps: TutorialPresets.leaderboard(),
                      child: const LeaderboardPage()),
                ),
                GoRoute(
                  path: notificationsPath,
                  parentNavigatorKey: _rootKey,
                  builder: (_, __) => _tutorialPage(
                      pageId: TutorialPageIds.notifications,
                      steps: TutorialPresets.notifications(),
                      child: const NotificationsPage()),
                ),
                GoRoute(
                  path: settingsPath,
                  parentNavigatorKey: _rootKey,
                  builder: (_, __) => const SettingsPage(),
                  routes: [
                    GoRoute(
                      path: editAccountPath,
                      parentNavigatorKey: _rootKey,
                      builder: (_, __) => _tutorialPage(
                          pageId: TutorialPageIds.editAccount,
                          steps: TutorialPresets.editAccount(),
                          child: const EditAccountPage()),
                    ),
                    GoRoute(
                      path: settingsNotificationsPath,
                      parentNavigatorKey: _rootKey,
                      builder: (_, __) => _tutorialPage(
                          pageId: '${TutorialPageIds.settings}.notifications',
                          steps: TutorialPresets.notifications(),
                          child: const SettingsNotificationsPage()),
                    ),
                    GoRoute(
                      path: settingsLanguagePath,
                      parentNavigatorKey: _rootKey,
                      builder: (_, state) =>
                          SettingsLanguagePage(userProfileModel: state.extra as UserProfileModel),
                    ),
                    GoRoute(
                      path: familySocialSafetyPath,
                      parentNavigatorKey: _rootKey,
                      builder: (_, __) => const FamilySocialSafetyPage(),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ],
    ),
  ],
);
