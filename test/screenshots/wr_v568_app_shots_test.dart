// Chụp đủ 45 màn / tấm trượt v568 ở cả chế độ Sáng và Tối để đặt cạnh
// `docs/spec-13-12-2026/reference/shots/{light,dark}/` đối chiếu.
//
// Chạy opt-in (bỏ qua trong `flutter test` thường ngày):
//   WR_APP_SHOTS=1 fvm flutter test --no-pub \
//     test/screenshots/wr_v568_app_shots_test.dart --update-goldens
//
// Ảnh xuất ra `docs/spec-13-12-2026/reference/app-shots/{light,dark}/`.

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show FontLoader;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:workreflection_mobile/core/data/workshop_repository.dart';
import 'package:workreflection_mobile/core/data/wr_ai_consent_repository.dart';
import 'package:workreflection_mobile/core/data/wr_chat_repository.dart';
import 'package:workreflection_mobile/core/data/wr_content_repository.dart';
import 'package:workreflection_mobile/core/data/wr_episode_repository.dart';
import 'package:workreflection_mobile/core/data/wr_iap_repository.dart';
import 'package:workreflection_mobile/core/data/wr_intelligence_repository.dart';
import 'package:workreflection_mobile/core/data/wr_learning_repository.dart';
import 'package:workreflection_mobile/core/data/wr_mood_content_repository.dart';
import 'package:workreflection_mobile/core/data/wr_org_survey_repository.dart';
import 'package:workreflection_mobile/core/data/wr_owned_skill_repository.dart';
import 'package:workreflection_mobile/core/data/wr_repository.dart';
import 'package:workreflection_mobile/core/data/wr_work_context_repository.dart';
import 'package:workreflection_mobile/core/logic/wr_ai_disclosure.dart'
    show kWrAiDisclosureVersion;
import 'package:workreflection_mobile/core/data/wr_canonical_catalog.dart';
import 'package:workreflection_mobile/core/logic/wr_iap_catalog.dart';
import 'package:workreflection_mobile/core/logic/wr_store_policy.dart';
import 'package:workreflection_mobile/core/models/checkin.dart';
import 'package:workreflection_mobile/core/models/mobile_profile.dart';
import 'package:workreflection_mobile/core/models/workshop_models.dart';
import 'package:workreflection_mobile/core/models/wr_chat.dart';
import 'package:workreflection_mobile/core/models/wr_content.dart';
import 'package:workreflection_mobile/core/models/wr_episode.dart';
import 'package:workreflection_mobile/core/models/wr_intelligence.dart';
import 'package:workreflection_mobile/core/models/wr_learning_resource.dart';
import 'package:workreflection_mobile/core/models/wr_mood_content.dart';
import 'package:workreflection_mobile/core/router/app_router.dart' show wrRoute;
import 'package:workreflection_mobile/core/theme/wr_text.dart';
import 'package:workreflection_mobile/core/theme/wr_text_scale.dart';
import 'package:workreflection_mobile/core/theme/wr_theme.dart'
    show wrColorScheme;
import 'package:workreflection_mobile/core/theme/wr_tokens.dart';
import 'package:workreflection_mobile/core/widgets/wr_ai_consent_sheet.dart';
import 'package:workreflection_mobile/core/widgets/wr_app_background.dart';
import 'package:workreflection_mobile/features/auth/data/auth_repository.dart';
import 'package:workreflection_mobile/features/auth/guest_session.dart'
    show isGuestProvider;
import 'package:workreflection_mobile/features/auth/presentation/auth_screen.dart';
import 'package:workreflection_mobile/features/profile/presentation/guide_screen.dart';
import 'package:workreflection_mobile/features/profile/presentation/my_info_screen.dart';
import 'package:workreflection_mobile/features/profile/presentation/profile_screen.dart';
import 'package:workreflection_mobile/features/shell/shell_screen.dart';
import 'package:workreflection_mobile/features/wr/ai_consent_providers.dart';
import 'package:workreflection_mobile/features/wr/presentation/flow/wr_step_screen.dart';
import 'package:workreflection_mobile/features/wr/presentation/wr_add_practice_theme_screen.dart';
import 'package:workreflection_mobile/features/wr/presentation/wr_ai_consent_screen.dart';
import 'package:workreflection_mobile/features/wr/presentation/wr_ask_screen.dart';
import 'package:workreflection_mobile/features/wr/presentation/wr_context_doc_screen.dart';
import 'package:workreflection_mobile/features/wr/presentation/wr_discover_screen.dart';
import 'package:workreflection_mobile/features/wr/presentation/wr_episode_detail_screen.dart';
import 'package:workreflection_mobile/features/wr/presentation/wr_experience_interpret_screen.dart';
import 'package:workreflection_mobile/features/wr/presentation/wr_growth_journey_screen.dart';
import 'package:workreflection_mobile/features/wr/presentation/wr_growth_screen.dart';
import 'package:workreflection_mobile/features/wr/presentation/wr_growth_themes_screen.dart';
import 'package:workreflection_mobile/features/wr/presentation/wr_home_screen.dart';
import 'package:workreflection_mobile/features/wr/presentation/wr_journey_screen.dart';
import 'package:workreflection_mobile/features/wr/presentation/wr_learning_library_screen.dart';
import 'package:workreflection_mobile/features/wr/presentation/wr_mood_library_screen.dart';
import 'package:workreflection_mobile/features/wr/presentation/wr_org_survey_intro_screen.dart';
import 'package:workreflection_mobile/features/wr/presentation/wr_pattern_detail_screen.dart';
import 'package:workreflection_mobile/features/wr/presentation/wr_patterns_screen.dart';
import 'package:workreflection_mobile/features/wr/presentation/wr_paywall_screen.dart';
import 'package:workreflection_mobile/features/wr/presentation/wr_practice_theme_screen.dart';
import 'package:workreflection_mobile/features/wr/presentation/wr_sca_deep_dive_screen.dart';
import 'package:workreflection_mobile/features/wr/presentation/wr_self_check_screen.dart';
import 'package:workreflection_mobile/features/wr/presentation/wr_step_options_screen.dart';
import 'package:workreflection_mobile/features/wr/presentation/wr_timeline_read_screen.dart';
import 'package:workreflection_mobile/features/wr/presentation/wr_tra_chieu_screen.dart';
import 'package:workreflection_mobile/features/wr/wr_providers.dart';
import 'package:workreflection_mobile/l10n/app_localizations.dart';

import '../support/fake_repository.dart';
import '../support/fake_workshop_repository.dart';
import '../support/fake_wr_chat_repository.dart';
import '../support/fake_wr_content_repository.dart';
import '../support/fake_wr_episode_repository.dart';
import '../support/fake_wr_intelligence_repository.dart';
import '../support/fake_wr_mood_content_repository.dart';
import '../support/fake_wr_org_survey_repository.dart';
import '../support/fake_wr_owned_skill_repository.dart';
import '../support/fake_wr_work_context_repository.dart';
import '../support/resume_open_episode.dart';

final bool _enabled = Platform.environment['WR_APP_SHOTS'] == '1';

const _size = Size(430, 932);
const _userId = 'u1';

// ---------------------------------------------------------------------------
// Font loading
// ---------------------------------------------------------------------------

Future<void> _loadFonts() async {
  Future<void> load(String family, String path) async {
    final file = File(path);
    if (!file.existsSync()) return;
    final loader = FontLoader(family)
      ..addFont(Future.value(file.readAsBytesSync().buffer.asByteData()));
    await loader.load();
  }

  await load('NotoSans', 'assets/fonts/NotoSans-Regular.ttf');
  await load('NotoSans', 'assets/fonts/NotoSans-Bold.ttf');
  await load(WrText.serifFamily, 'assets/fonts/Lora-Regular.ttf');
  await load(WrText.serifFamily, 'assets/fonts/Lora-Italic.ttf');

  await load(
    'NotoSansSymbols2',
    '/usr/share/fonts/truetype/noto/NotoSansSymbols2-Regular.ttf',
  );
  await load(
    'NotoSansMath',
    '/usr/share/fonts/truetype/noto/NotoSansMath-Regular.ttf',
  );

  for (final candidate in _materialIconCandidates()) {
    if (File(candidate).existsSync()) {
      await load('MaterialIcons', candidate);
      break;
    }
  }
}

List<String> _materialIconCandidates() {
  const relative =
      'bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf';
  final roots = <String>[
    if (Platform.environment['FLUTTER_ROOT'] != null)
      Platform.environment['FLUTTER_ROOT']!,
    '.fvm/flutter_sdk',
    '${Platform.environment['HOME']}/flutter-3.41.4',
    '${Platform.environment['HOME']}/fvm/versions/3.41.4',
    '${Platform.environment['HOME']}/snap/flutter/common/flutter',
    '${Platform.environment['HOME']}/flutter',
    '/opt/flutter',
    '/usr/local/flutter',
  ];
  return [for (final r in roots) '$r/$relative'];
}

// ---------------------------------------------------------------------------
// Fakes
// ---------------------------------------------------------------------------

class _FakeLearningRepo implements WrLearningRepository {
  _FakeLearningRepo(this.items);
  final List<LearningResource> items;

  @override
  Future<List<LearningResource>> fetchActive() async => items;
}

class _FakeAuthRepo implements AuthRepository {
  @override
  Future<bool> attachEmail(
    String email,
    String password,
    String displayName,
  ) async => true;

  @override
  Future<void> changePassword(String newPassword) async {}

  @override
  Future<void> deleteAccount() async {}

  @override
  Future<void> resetPassword(String email) async {}

  @override
  Future<void> signIn(String email, String password) async {}

  @override
  Future<void> signInAnonymously() async {}

  @override
  Future<void> signInWithGoogle() async {}

  @override
  Future<void> signOut() async {}

  @override
  Future<void> signUp(
    String email,
    String password,
    String displayName,
  ) async {}
}

class _FakeIapRepo implements WrIapRepository {
  static WrIapOffer _offer(String id, String price, double raw) {
    final p = wrIapProductById(id)!;
    return WrIapOffer(
      id: p.id,
      title: p.title,
      description: p.blurb,
      priceLabel: price,
      rawPrice: raw,
      currencyCode: 'VND',
      durationDays: p.durationDays,
    );
  }

  @override
  Future<bool> isStoreAvailable() async => true;

  @override
  Future<List<WrIapOffer>> fetchOffers() async => [
    _offer(kIapYearlyProductId, '499.000 ₫', 499000),
    _offer(kIapMonthlyProductId, '70.000 ₫', 70000),
  ];

  @override
  Stream<WrIapPurchase> get purchaseUpdates => const Stream.empty();

  @override
  Future<void> buy({required String productId, required String userId}) async {}

  @override
  Future<void> restore({required String userId}) async {}

  @override
  Future<void> finish(WrIapPurchase purchase) async {}

  @override
  Future<WrEntitlementRecord> verify(WrIapPurchase purchase) =>
      throw UnimplementedError();
}

// ---------------------------------------------------------------------------
// Fixture data
// ---------------------------------------------------------------------------

final _moodItems = <MoodContent>[
  fakeMoodContent(
    id: 'm-stress-1',
    mood: Mood.stressed,
    sortOrder: 1,
    title: 'Ba nhịp thở trước khi phản hồi',
    kind: 'BÀI ĐỌC',
    duration: '3 phút đọc',
    body:
        'Khi nhịp họp dồn dập, một khoảng lặng ba giây trước khi trả lời giúp '
        'bạn không bị cuốn theo phản xạ phòng thủ.',
    placeholder: true,
  ),
  fakeMoodContent(
    id: 'm-tired-1',
    mood: Mood.tired,
    sortOrder: 1,
    title: 'Khi năng lượng cạn trước cuối ngày',
    kind: 'AUDIO',
    duration: '4 phút nghe',
    body: 'Tách điều cấp bách thật sự khỏi những việc chỉ đang ồn ào.',
    placeholder: true,
  ),
  fakeMoodContent(
    id: 'm-ok-1',
    mood: Mood.okay,
    sortOrder: 1,
    title: 'Điều gì đang vận hành tốt trong bạn?',
    kind: 'BÀI ĐỌC',
    duration: '4 phút đọc',
    body: 'Những ngày ổn định là lúc tốt nhất để nhận diện nhịp phù hợp.',
    placeholder: true,
  ),
];

final _episodes = <ReflectionEpisode>[
  for (var i = 0; i < 4; i++)
    ReflectionEpisode(
      id: 'ep-noi-$i',
      userId: _userId,
      humanMoment: HumanMoment.confusion,
      state: ExperienceState.integrated,
      situationCode: 'C2-01',
      scaDimension: ScaDimension.c2,
      humanNeed: HumanNeed.ketNoi,
      notes: const {
        'story_note':
            'Mình vừa nói đến phương án thứ hai thì bị chuyển chủ đề. Sau đó '
            'mình không quay lại nữa.',
      },
      draftMeaning:
          'Tôi thường im lặng không phải vì thiếu ý, mà vì không muốn tạo '
          'căng thẳng.',
      reflectChoice: 'observe_more',
      closedAt: DateTime(2026, 8, 10 - i * 2),
      updatedAt: DateTime(2026, 8, 10 - i * 2),
    ),
  for (var i = 0; i < 3; i++)
    ReflectionEpisode(
      id: 'ep-lap-$i',
      userId: _userId,
      humanMoment: HumanMoment.decision,
      state: ExperienceState.integrated,
      situationCode: 'A3-02',
      scaDimension: ScaDimension.a3,
      humanNeed: HumanNeed.thichNghi,
      notes: const {
        'story_note': 'Hai bên cùng chờ nhau quyết, việc đứng lại mấy hôm.',
      },
      draftMeaning: 'Chưa rõ người chốt khiến cả nhóm ngập ngừng.',
      reflectChoice: 'observe_more',
      closedAt: DateTime(2026, 8, 9 - i * 3),
      updatedAt: DateTime(2026, 8, 9 - i * 3),
    ),
];

final _memoryEvents = <CareerMemoryEvent>[
  CareerMemoryEvent(
    id: 'me-1',
    userId: _userId,
    situationCode: 'C2-01',
    scaDimension: ScaDimension.c2,
    humanNeed: HumanNeed.ketNoi,
    reflectionText:
        'Ý tưởng của tôi bị gạt qua trong cuộc họp kế hoạch tuần.',
    createdAt: DateTime(2026, 8, 10),
  ),
  CareerMemoryEvent(
    id: 'me-2',
    userId: _userId,
    situationCode: 'C2-01',
    scaDimension: ScaDimension.c2,
    humanNeed: HumanNeed.ketNoi,
    reflectionText:
        'Lần đầu quay lại ý của mình sau khi đợi hết lượt trong buổi review.',
    behavior: 'milestone',
    createdAt: DateTime(2026, 8, 6),
  ),
  CareerMemoryEvent(
    id: 'me-3',
    userId: _userId,
    situationCode: 'A3-02',
    scaDimension: ScaDimension.a3,
    humanNeed: HumanNeed.thichNghi,
    reflectionText:
        'Không rõ ai là người chốt cuối cùng cho đầu việc giao tiếp khách hàng.',
    createdAt: DateTime(2026, 8, 2),
  ),
];

final _selfCheckAnswers = <String, int>{
  for (final d in ['S1', 'S2', 'S3', 'S4', 'S5', 'C1', 'C2', 'C3', 'C4', 'C5'])
    d: 3,
  for (final d in ['A1', 'A2', 'A3', 'A4', 'A5']) d: 4,
};

final _themes = <PracticeTheme>[
  const PracticeTheme(
    themeId: 't1',
    title: 'Dám lên tiếng trong cuộc họp',
    description: 'Giữ mạch ý kiến của mình mà không cần căng thẳng.',
  ),
  const PracticeTheme(
    themeId: 't2',
    title: 'Hỏi rõ phạm vi trước khi bắt đầu',
    description: 'Thống nhất người chốt và ranh giới ngay từ đầu.',
  ),
];

final _stepsT1 = <PracticeStep>[
  const PracticeStep(
    stepId: 's1',
    themeId: 't1',
    stepOrder: 1,
    title: 'Nhận ra lúc mình định rút ý kiến',
    isPremium: false,
  ),
  const PracticeStep(
    stepId: 's2',
    themeId: 't1',
    stepOrder: 2,
    title: 'Chuẩn bị một câu ngắn trước giờ họp',
    isPremium: false,
  ),
  const PracticeStep(
    stepId: 's3',
    themeId: 't1',
    stepOrder: 3,
    title: 'Nói hết ý trong 20 giây đầu',
    isPremium: true,
  ),
  const PracticeStep(
    stepId: 's4',
    themeId: 't1',
    stepOrder: 4,
    title: 'Nhìn lại phản ứng sau cuộc họp',
    isPremium: true,
  ),
];

final _stepsT2 = <PracticeStep>[
  const PracticeStep(
    stepId: 't2-s1',
    themeId: 't2',
    stepOrder: 1,
    title: 'Hỏi lại ai là người chốt cuối',
    isPremium: false,
  ),
];

final _learningItems = <LearningResource>[
  LearningResource.fromJson({
    'id': 'lr1',
    'title':
        'Đi làm, mình có lựa chọn || Tập 1: Tôi thấy vấn đề nhưng nghĩ không phải việc của mình',
    'description': 'Tình huống thực tế ở nơi làm việc.',
    'category': 'Giao tiếp',
    'resource_type': 'video',
    'file_url': null,
    'external_url': 'https://youtu.be/example1',
    'thumbnail_url': null,
    'duration_minutes': 9,
    'created_at': '2026-08-01T00:00:00Z',
  }),
  LearningResource.fromJson({
    'id': 'lr2',
    'title':
        'Đi làm, mình có lựa chọn || Tập 2: Việc nào cũng có vẻ cần làm',
    'description': 'Xếp thứ tự ưu tiên khi mọi thứ đều gấp.',
    'category': 'Quản lý',
    'resource_type': 'video',
    'file_url': null,
    'external_url': 'https://youtu.be/example2',
    'thumbnail_url': null,
    'duration_minutes': 9,
    'created_at': '2026-07-28T00:00:00Z',
  }),
];

final _workshops = <WorkshopDetail>[
  WorkshopDetail(
    id: 'w1',
    slug: 'ban-ca-tuan',
    title: 'Bận cả tuần, nhưng mình đang đi về đâu?',
    description: 'Một câu hỏi duy nhất cho cả bàn.',
    category: 'Trà chiều Nghề nghiệp',
    date: DateTime(2026, 8, 22),
    startsAt: DateTime(2026, 8, 22, 15, 30),
    location: 'TP.HCM',
    price: 99000,
    currency: 'VND',
    currentParticipants: 4,
    status: 'published',
    isActive: true,
  ),
  WorkshopDetail(
    id: 'w2',
    slug: 'noi-khong-voi-sep',
    title: 'Nói không với sếp mà không thấy có lỗi',
    description: 'Giữ ranh giới công việc rõ ràng.',
    category: 'Trà chiều Nghề nghiệp',
    date: DateTime(2026, 9, 5),
    startsAt: DateTime(2026, 9, 5, 15, 30),
    location: 'TP.HCM',
    price: 99000,
    currency: 'VND',
    currentParticipants: 2,
    status: 'published',
    isActive: true,
  ),
];

// ---------------------------------------------------------------------------
// Stage harness
// ---------------------------------------------------------------------------

class _Stage {
  _Stage(WrCanonicalCatalog canonical, {bool emptyGrowth = false})
    : content = FakeWrContentRepository(),
      intel = FakeWrIntelligenceRepository(),
      moodContent = FakeWrMoodContentRepository(),
      episodes = FakeWrEpisodeRepository(),
      wr = FakeWrRepository(),
      chat = FakeWrChatRepository(),
      workshops = FakeWorkshopRepository(),
      orgSurvey = FakeWrOrgSurveyRepository(),
      workContext = FakeWrWorkContextRepository(),
      ownedSkill = FakeWrOwnedSkillRepository(),
      learning = _FakeLearningRepo(_learningItems),
      auth = _FakeAuthRepo(),
      iap = _FakeIapRepo() {
    content
      ..seedSituations(canonical.situations)
      ..seedStories(canonical.stories)
      ..seedMemoryEvents(_memoryEvents);
    moodContent.seedContent(_moodItems);
    episodes.seed(_episodes);
    workshops.seedWorkshops(_workshops);
    wr.seedProfile(
      MobileProfile(
        userId: _userId,
        displayName: 'Minh Anh',
        reminderEnabled: false,
        language: 'vi',
        createdAt: DateTime(2026, 7, 1),
        updatedAt: DateTime(2026, 8, 1),
        roleText: 'Product Designer',
        orgIndustry: 'Công nghệ',
      ),
    );
    intel
      ..seedEntitlement(
        const WrEntitlementRecord(userId: _userId, plan: WrPlan.free),
      )
      ..seedPatternNarratives([
        PatternNarrative(
          id: 'pn1',
          userId: _userId,
          narrative:
              'Gần đây bạn gặp lặp lại các tình huống xoay quanh việc giữ ý '
              'kiến trong cuộc họp.\n\nKhi được chuẩn bị trước một câu ngắn, '
              'bạn chủ động quay lại chủ đề của mình nhiều hơn.',
          periodStart: DateTime(2026, 7, 20),
          periodEnd: DateTime(2026, 8, 10),
          createdAt: DateTime(2026, 8, 11),
        ),
      ]);
    if (!emptyGrowth) {
      intel
        ..seedPracticeThemes(_themes)
        ..seedPracticeSteps('t1', _stepsT1)
        ..seedPracticeSteps('t2', _stepsT2)
        ..seedEnrollments([
          const PracticeEnrollment(
            userId: _userId,
            themeId: 't1',
            completedSteps: ['s1'],
          ),
          const PracticeEnrollment(
            userId: _userId,
            themeId: 't2',
            completedSteps: [],
          ),
        ])
        ..seedContextDocuments([
          WrContextDocument(
            id: 'doc-jd-1',
            userId: _userId,
            docType: 'jd',
            filePath: 'u1/JD_Senior_Product_Designer.pdf',
            uploadedAt: DateTime(2026, 8, 1),
          ),
        ]);
    }
  }

  final FakeWrContentRepository content;
  final FakeWrIntelligenceRepository intel;
  final FakeWrMoodContentRepository moodContent;
  final FakeWrEpisodeRepository episodes;
  final FakeWrRepository wr;
  final FakeWrChatRepository chat;
  final FakeWorkshopRepository workshops;
  final FakeWrOrgSurveyRepository orgSurvey;
  final FakeWrWorkContextRepository workContext;
  final FakeWrOwnedSkillRepository ownedSkill;
  final WrLearningRepository learning;
  final AuthRepository auth;
  final WrIapRepository iap;

  late GoRouter router;

  Widget buildApp(
    String initialLocation, {
    required Brightness brightness,
    bool premium = false,
    bool consented = true,
  }) {
    WrTokens.setBrightness(brightness);
    if (premium) {
      intel.seedEntitlement(
        const WrEntitlementRecord(userId: _userId, plan: WrPlan.premium),
      );
    }

    router = GoRouter(
      initialLocation: initialLocation,
      routes: [
        StatefulShellRoute.indexedStack(
          builder: (_, __, shell) => ShellScreen(navigationShell: shell),
          branches: [
            StatefulShellBranch(
              routes: [wrRoute(path: '/home', builder: (_, __) => const WrHomeScreen())],
            ),
            StatefulShellBranch(
              routes: [
                wrRoute(
                  path: '/wr/discover',
                  builder: (_, __) => const WrDiscoverScreen(),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                wrRoute(
                  path: '/wr/growth',
                  builder: (_, __) => const WrGrowthScreen(),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                wrRoute(
                  path: '/wr/journey',
                  builder: (_, __) => const WrJourneyScreen(),
                ),
              ],
            ),
          ],
        ),
        wrRoute(
          path: '/auth',
          builder: (_, state) => AuthScreen(
            initialIsLogin: state.uri.queryParameters['mode'] != 'signup',
          ),
        ),
        wrRoute(
          path: '/wr/mood-library',
          builder: (_, __) => const WrMoodLibraryScreen(),
        ),
        wrRoute(
          path: '/wr/flow/step',
          sheet: true,
          builder: (_, __) => const WrStepScreen(),
        ),
        wrRoute(
          path: '/wr/patterns',
          builder: (_, __) => const WrPatternsScreen(),
        ),
        wrRoute(
          path: '/wr/pattern/:code',
          builder: (_, state) => WrPatternDetailScreen(
            situationCode: state.pathParameters['code'] ?? 'C2-01',
          ),
        ),
        wrRoute(
          path: '/wr/experience-interpret',
          builder: (_, state) => WrExperienceInterpretScreen(
            initialTab:
                int.tryParse(state.uri.queryParameters['tab'] ?? '') ?? 0,
          ),
        ),
        wrRoute(
          path: '/wr/sca-deep-dive',
          builder: (_, __) => const WrScaDeepDiveScreen(),
        ),
        wrRoute(
          path: '/wr/self-check',
          sheet: true,
          builder: (_, __) => const WrSelfCheckScreen(),
        ),
        wrRoute(
          path: '/wr/growth/themes',
          builder: (_, __) => const WrGrowthThemesScreen(),
        ),
        wrRoute(
          path: '/wr/practice-options',
          builder: (_, __) => const WrStepOptionsScreen(themeId: ''),
        ),
        wrRoute(
          path: '/wr/growth/theme/:id',
          sheet: true,
          builder: (_, state) =>
              WrPracticeThemeScreen(themeId: state.pathParameters['id'] ?? 't1'),
        ),
        wrRoute(
          path: '/wr/growth/journey',
          builder: (_, __) => const WrGrowthJourneyScreen(),
        ),
        wrRoute(
          path: '/wr/growth/expand',
          builder: (_, __) => const WrExpandScreen(),
        ),
        wrRoute(
          path: '/wr/learning-library',
          builder: (_, __) => const WrLearningLibraryScreen(),
        ),
        wrRoute(
          path: '/wr/tra-chieu',
          builder: (_, __) => const WrTraChieuScreen(),
        ),
        wrRoute(
          path: '/wr/context-docs',
          sheet: true,
          builder: (_, __) => const WrContextDocScreen(),
        ),
        wrRoute(
          path: '/wr/growth/add-theme',
          sheet: true,
          builder: (_, __) => const WrAddPracticeThemeScreen(),
        ),
        wrRoute(
          path: '/wr/career-memory',
          builder: (_, state) => WrCareerMemoryScreen(
            initialType: state.uri.queryParameters['type'],
          ),
        ),
        wrRoute(
          path: '/wr/episode/:id',
          sheet: true,
          builder: (_, state) => WrEpisodeDetailScreen(
            episodeId: state.pathParameters['id'] ?? 'ep-noi-0',
          ),
        ),
        wrRoute(
          path: '/wr/journey/narrative',
          sheet: true,
          builder: (_, __) => const WrTimelineReadScreen(),
        ),
        wrRoute(
          path: '/wr/ask',
          sheet: true,
          builder: (_, __) => const WrAskScreen(),
        ),
        wrRoute(
          path: '/profile',
          sheet: true,
          builder: (_, __) => const ProfileScreen(),
        ),
        wrRoute(
          path: '/profile/my-info',
          sheet: true,
          builder: (_, __) => const MyInfoScreen(),
        ),
        wrRoute(
          path: '/wr/ai-consent',
          sheet: true,
          builder: (_, __) => const WrAiConsentScreen(),
        ),
        wrRoute(
          path: '/wr/paywall',
          sheet: true,
          builder: (_, __) => const WrPaywallScreen(),
        ),
        wrRoute(
          path: '/wr/org-survey',
          sheet: true,
          builder: (_, __) => const WrOrgSurveyIntroScreen(),
        ),
        wrRoute(
          path: '/profile/guide',
          sheet: true,
          builder: (_, __) => const GuideScreen(),
        ),
      ],
    );

    return ProviderScope(
      overrides: [
        wrContentRepositoryProvider.overrideWithValue(content),
        wrIntelligenceRepositoryProvider.overrideWithValue(intel),
        wrMoodContentRepositoryProvider.overrideWithValue(moodContent),
        wrEpisodeRepositoryProvider.overrideWithValue(episodes),
        wrRepositoryProvider.overrideWithValue(wr),
        wrChatRepositoryProvider.overrideWithValue(chat),
        workshopRepositoryProvider.overrideWithValue(workshops),
        wrOrgSurveyRepositoryProvider.overrideWithValue(orgSurvey),
        wrWorkContextRepositoryProvider.overrideWithValue(workContext),
        wrOwnedSkillRepositoryProvider.overrideWithValue(ownedSkill),
        wrLearningRepositoryProvider.overrideWithValue(learning),
        authRepositoryProvider.overrideWithValue(auth),
        wrIapRepositoryProvider.overrideWithValue(iap),
        wrStorePolicyProvider.overrideWithValue(WrStorePolicy.appStore),
        currentUserIdProvider.overrideWithValue(_userId),
        currentUserEmailProvider.overrideWithValue('minhanh@example.com'),
        isGuestProvider.overrideWith((ref) => false),
        wrAiConsentProvider.overrideWith(
          (ref) async => consented
              ? WrAiConsent(
                  version: kWrAiDisclosureVersion,
                  grantedAt: DateTime(2026, 8, 1),
                )
              : WrAiConsent.unknown,
        ),
      ],
      child: MaterialApp.router(
        builder: (context, child) => WrAppBackground(
          mode: AppBackgroundMode.watercolor,
          child: wrTextScaleBuilder(context, child),
        ),
        debugShowCheckedModeBanner: false,
        themeMode: brightness == Brightness.dark
            ? ThemeMode.dark
            : ThemeMode.light,
        theme: ThemeData(
          useMaterial3: true,
          brightness: Brightness.light,
          colorScheme: wrColorScheme(brightness: Brightness.light),
          scaffoldBackgroundColor: Colors.transparent,
          appBarTheme: const AppBarTheme(
            backgroundColor: Colors.transparent,
            elevation: 0,
            scrolledUnderElevation: 0,
          ),
          fontFamily: 'NotoSans',
          fontFamilyFallback: const [
            'NotoSans',
            'NotoSansSymbols2',
            'NotoSansMath',
          ],
        ),
        darkTheme: ThemeData(
          useMaterial3: true,
          brightness: Brightness.dark,
          colorScheme: wrColorScheme(brightness: Brightness.dark),
          scaffoldBackgroundColor: Colors.transparent,
          appBarTheme: const AppBarTheme(
            backgroundColor: Colors.transparent,
            elevation: 0,
            scrolledUnderElevation: 0,
          ),
          fontFamily: 'NotoSans',
          fontFamilyFallback: const [
            'NotoSans',
            'NotoSansSymbols2',
            'NotoSansMath',
          ],
        ),
        routerConfig: router,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('vi'),
      ),
    );
  }
}

Future<void> _precacheImages(WidgetTester tester) async {
  for (var round = 0; round < 2; round++) {
    final providers = <ImageProvider, Element>{};
    for (final e in find.byType(Image).evaluate()) {
      providers[(e.widget as Image).image] = e;
    }
    for (final e in find.byType(DecoratedBox).evaluate()) {
      final d = (e.widget as DecoratedBox).decoration;
      if (d is BoxDecoration && d.image != null) providers[d.image!.image] = e;
    }
    await tester.runAsync(() async {
      for (final entry in providers.entries) {
        await precacheImage(entry.key, entry.value);
      }
    });
    await tester.pumpAndSettle(
      const Duration(milliseconds: 100),
      EnginePhase.sendSemanticsUpdate,
      const Duration(seconds: 5),
    );
  }
}

Future<void> _capture(
  WidgetTester tester,
  _Stage stage,
  String route,
  String shotName, {
  required Brightness brightness,
  bool premium = false,
  bool consented = true,
  Future<void> Function(WidgetTester, _Stage)? act,
}) async {
  tester.view.physicalSize = _size * 2;
  tester.view.devicePixelRatio = 2.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    stage.buildApp(
      route,
      brightness: brightness,
      premium: premium,
      consented: consented,
    ),
  );
  await tester.pumpAndSettle(
    const Duration(milliseconds: 100),
    EnginePhase.sendSemanticsUpdate,
    const Duration(seconds: 5),
  );
  await _precacheImages(tester);

  if (act != null) {
    await act(tester, stage);
    await tester.pumpAndSettle(
      const Duration(milliseconds: 100),
      EnginePhase.sendSemanticsUpdate,
      const Duration(seconds: 5),
    );
    await _precacheImages(tester);
  }

  final folder = brightness == Brightness.dark ? 'dark' : 'light';
  await expectLater(
    find.byType(MaterialApp),
    matchesGoldenFile(
      '../../docs/spec-13-12-2026/reference/app-shots/$folder/$shotName.png',
    ),
  );
}

void main() {
  late final WrCanonicalCatalog canonical;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await _loadFonts();
    canonical = await loadWrCanonicalCatalog();
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  tearDown(() => WrTokens.setBrightness(Brightness.light));

  for (final brightness in [Brightness.light, Brightness.dark]) {
    final modeTag = brightness == Brightness.dark ? 'dark' : 'light';

    group('app-shots [$modeTag]', () {
      Future<void> snap(
        WidgetTester tester,
        String shotName,
        String route, {
        void Function(_Stage)? seed,
        bool emptyGrowth = false,
        bool premium = false,
        bool consented = true,
        Future<void> Function(WidgetTester, _Stage)? act,
      }) async {
        final s = _Stage(canonical, emptyGrowth: emptyGrowth);
        seed?.call(s);
        await _capture(
          tester,
          s,
          route,
          shotName,
          brightness: brightness,
          premium: premium,
          consented: consented,
          act: act,
        );
      }

      testWidgets('01_hom-nay', skip: !_enabled, (t) async {
        await snap(t, '01_hom-nay', '/home');
      });

      testWidgets('02_hom-nay_da-chon-cam-xuc', skip: !_enabled, (t) async {
        await snap(
          t,
          '02_hom-nay_da-chon-cam-xuc',
          '/home',
          seed: (s) => s.wr.seedTodayCheckin(
            Checkin(
              id: 'ck-1',
              userId: _userId,
              mood: Mood.stressed,
              checkinDate: DateTime.now(),
              createdAt: DateTime.now(),
            ),
          ),
        );
      });

      testWidgets('03_thu-vien-cam-xuc', skip: !_enabled, (t) async {
        await snap(t, '03_thu-vien-cam-xuc', '/wr/mood-library');
      });

      testWidgets('04_sheet_luu-lai-khoanh-khac', skip: !_enabled, (t) async {
        await snap(
          t,
          '04_sheet_luu-lai-khoanh-khac',
          '/home',
          act: (t, _) async {
            final btn = find.byKey(const Key('wr_home_save_moment'));
            await t.ensureVisible(btn);
            await t.tap(btn);
          },
        );
      });

      testWidgets('05_sheet_ghi-nhanh', skip: !_enabled, (t) async {
        await snap(
          t,
          '05_sheet_ghi-nhanh',
          '/home',
          act: (t, _) async {
            final btn = find.byKey(const Key('wr_home_quick_note'));
            await t.ensureVisible(btn);
            await t.tap(btn);
          },
        );
      });

      testWidgets('06_sheet_chiem-nghiem-sau', skip: !_enabled, (t) async {
        await snap(
          t,
          '06_sheet_chiem-nghiem-sau',
          '/home',
          seed: (s) => s.episodes.seed([
            ..._episodes,
            const ReflectionEpisode(
              id: 'ep-open',
              userId: _userId,
              humanMoment: HumanMoment.confusion,
              state: ExperienceState.exploring,
              energy: CheckinEnergy.low,
            ),
          ]),
          act: (t, _) => resumeOpenEpisode(t),
        );
      });

      testWidgets('07_hieu-minh', skip: !_enabled, (t) async {
        await snap(t, '07_hieu-minh', '/wr/discover');
      });

      testWidgets('08_diem-lap-lai', skip: !_enabled, (t) async {
        await snap(t, '08_diem-lap-lai', '/wr/patterns');
      });

      testWidgets('09_diem-lap-lai_chi-tiet', skip: !_enabled, (t) async {
        await snap(t, '09_diem-lap-lai_chi-tiet', '/wr/pattern/C2-01');
      });

      testWidgets('10_dieu-nhan-ra', skip: !_enabled, (t) async {
        await snap(t, '10_dieu-nhan-ra', '/wr/experience-interpret');
      });

      testWidgets('11_dieu-nhan-ra_chi-tiet', skip: !_enabled, (t) async {
        await snap(
          t,
          '11_dieu-nhan-ra_chi-tiet',
          '/wr/experience-interpret?tab=1',
        );
      });

      testWidgets('12_goc-nhin-tong-the_chua-khao-sat', skip: !_enabled, (
        t,
      ) async {
        await snap(
          t,
          '12_goc-nhin-tong-the_chua-khao-sat',
          '/wr/sca-deep-dive',
          premium: true,
        );
      });

      testWidgets('13_sheet_khao-sat-dieu-kien', skip: !_enabled, (t) async {
        await snap(
          t,
          '13_sheet_khao-sat-dieu-kien',
          '/wr/discover',
          act: (_, s) async {
            // ignore: unawaited_futures
            s.router.push('/wr/self-check');
          },
        );
      });

      testWidgets('14_goc-nhin-tong-the_da-khao-sat', skip: !_enabled, (
        t,
      ) async {
        await snap(
          t,
          '14_goc-nhin-tong-the_da-khao-sat',
          '/wr/sca-deep-dive',
          premium: true,
          seed: (s) => s.intel.seedSelfCheckHistory([
            ScaSelfCheckResponse(
              id: 'sc1',
              userId: _userId,
              answers: _selfCheckAnswers,
              structureScore: 3.0,
              cultureScore: 3.0,
              activityScore: 4.0,
              takenAt: DateTime(2026, 8, 8),
            ),
          ]),
        );
      });

      testWidgets('15_hieu-minh_da-khao-sat', skip: !_enabled, (t) async {
        await snap(
          t,
          '15_hieu-minh_da-khao-sat',
          '/wr/discover',
          seed: (s) => s.intel.seedSelfCheckHistory([
            ScaSelfCheckResponse(
              id: 'sc1',
              userId: _userId,
              answers: _selfCheckAnswers,
              structureScore: 3.0,
              cultureScore: 3.0,
              activityScore: 4.0,
              takenAt: DateTime(2026, 8, 8),
            ),
          ]),
        );
      });

      testWidgets('16_phat-trien', skip: !_enabled, (t) async {
        await snap(t, '16_phat-trien', '/wr/growth');
      });

      testWidgets('17_chu-de-thuc-hanh', skip: !_enabled, (t) async {
        await snap(t, '17_chu-de-thuc-hanh', '/wr/growth/themes');
      });

      testWidgets('18_lua-chon', skip: !_enabled, (t) async {
        await snap(t, '18_lua-chon', '/wr/practice-options');
      });

      testWidgets('19_lua-chon_mo-chu-de', skip: !_enabled, (t) async {
        await snap(
          t,
          '19_lua-chon_mo-chu-de',
          '/wr/practice-options',
          act: (t, _) async {
            await t.tap(find.text('Dám lên tiếng trong cuộc họp').first);
          },
        );
      });

      testWidgets('20_sheet_thuc-hanh-4-buoc', skip: !_enabled, (t) async {
        await snap(
          t,
          '20_sheet_thuc-hanh-4-buoc',
          '/wr/growth',
          act: (_, s) async {
            // ignore: unawaited_futures
            s.router.push('/wr/growth/theme/t1');
          },
        );
      });

      testWidgets('21_nhat-ky-thuc-hanh', skip: !_enabled, (t) async {
        await snap(t, '21_nhat-ky-thuc-hanh', '/wr/growth/journey');
      });

      testWidgets('22_nhat-ky-thuc-hanh_mo-the', skip: !_enabled, (t) async {
        await snap(
          t,
          '22_nhat-ky-thuc-hanh_mo-the',
          '/wr/growth/journey',
          act: (t, _) async {
            await t.tap(find.text('Dám lên tiếng trong cuộc họp').first);
          },
        );
      });

      testWidgets('23_mo-rong', skip: !_enabled, (t) async {
        await snap(t, '23_mo-rong', '/wr/growth/expand');
      });

      testWidgets('24_mo-rong_khoa-hoc', skip: !_enabled, (t) async {
        await snap(t, '24_mo-rong_khoa-hoc', '/wr/learning-library');
      });

      testWidgets('25_mo-rong_workshop', skip: !_enabled, (t) async {
        await snap(t, '25_mo-rong_workshop', '/wr/tra-chieu');
      });

      testWidgets('26_sheet_tai-jd', skip: !_enabled, (t) async {
        await snap(
          t,
          '26_sheet_tai-jd',
          '/wr/growth',
          act: (_, s) async {
            // ignore: unawaited_futures
            s.router.push('/wr/context-docs');
          },
        );
      });

      testWidgets('27_sheet_them-chu-de', skip: !_enabled, (t) async {
        await snap(
          t,
          '27_sheet_them-chu-de',
          '/wr/growth',
          act: (_, s) async {
            // ignore: unawaited_futures
            s.router.push('/wr/growth/add-theme');
          },
        );
      });

      testWidgets('28_hanh-trinh', skip: !_enabled, (t) async {
        await snap(t, '28_hanh-trinh', '/wr/journey');
      });

      testWidgets('29_cau-chuyen', skip: !_enabled, (t) async {
        await snap(t, '29_cau-chuyen', '/wr/career-memory?type=story');
      });

      testWidgets('30_cot-moc', skip: !_enabled, (t) async {
        await snap(t, '30_cot-moc', '/wr/career-memory?type=milestone');
      });

      testWidgets('31_ky-uc-nghe-nghiep', skip: !_enabled, (t) async {
        await snap(t, '31_ky-uc-nghe-nghiep', '/wr/career-memory');
      });

      testWidgets('32_sheet_chi-tiet-ghi-nhan', skip: !_enabled, (t) async {
        await snap(
          t,
          '32_sheet_chi-tiet-ghi-nhan',
          '/wr/journey',
          act: (_, s) async {
            // ignore: unawaited_futures
            s.router.push('/wr/episode/ep-noi-0');
          },
        );
      });

      testWidgets('33_sheet_nhin-lai-dong-thoi-gian', skip: !_enabled, (
        t,
      ) async {
        await snap(
          t,
          '33_sheet_nhin-lai-dong-thoi-gian',
          '/wr/journey',
          act: (_, s) async {
            // ignore: unawaited_futures
            s.router.push('/wr/journey/narrative');
          },
        );
      });

      testWidgets('34_sheet_nguoi-dong-hanh_gioi-thieu', skip: !_enabled, (
        t,
      ) async {
        await snap(
          t,
          '34_sheet_nguoi-dong-hanh_gioi-thieu',
          '/home',
          consented: false,
          act: (t, _) async {
            final ctx = t.element(find.byType(WrHomeScreen));
            // Mở không await vì hộp thoại chờ người dùng chọn.
            // ignore: unawaited_futures
            showWrAiConsentSheet(ctx);
          },
        );
      });

      testWidgets('35_sheet_nguoi-dong-hanh_tro-chuyen', skip: !_enabled, (
        t,
      ) async {
        await snap(
          t,
          '35_sheet_nguoi-dong-hanh_tro-chuyen',
          '/home',
          seed: (s) => s.chat.seedConversation('conv-1', [
            WrChatMessage(
              id: 'm1',
              role: WrChatRole.user,
              content:
                  'Vì sao dạo này tôi cứ ngại phát biểu trong cuộc họp tuần?',
              createdAt: DateTime(2026, 8, 11, 9, 0),
            ),
            WrChatMessage(
              id: 'm2',
              role: WrChatRole.assistant,
              content:
                  'Trong các lần nhìn lại gần đây, bạn có 4 lần nhắc tới việc '
                  'bị chuyển chủ đề khi đang trình bày. Bạn muốn xem lại tình '
                  'huống gần nhất không?',
              createdAt: DateTime(2026, 8, 11, 9, 1),
              action: WrChatAction.reflect,
            ),
          ]),
          act: (_, s) async {
            // ignore: unawaited_futures
            s.router.push('/wr/ask');
          },
        );
      });

      testWidgets('36_sheet_ho-so', skip: !_enabled, (t) async {
        await snap(
          t,
          '36_sheet_ho-so',
          '/home',
          act: (_, s) async {
            // ignore: unawaited_futures
            s.router.push('/profile');
          },
        );
      });

      testWidgets('37_sheet_thong-tin-cua-ban', skip: !_enabled, (t) async {
        await snap(
          t,
          '37_sheet_thong-tin-cua-ban',
          '/home',
          act: (_, s) async {
            // ignore: unawaited_futures
            s.router.push('/profile/my-info');
          },
        );
      });

      testWidgets('38_sheet_quyen-du-lieu', skip: !_enabled, (t) async {
        await snap(
          t,
          '38_sheet_quyen-du-lieu',
          '/home',
          act: (_, s) async {
            // ignore: unawaited_futures
            s.router.push('/wr/ai-consent');
          },
        );
      });

      testWidgets('39_sheet_premium', skip: !_enabled, (t) async {
        await snap(
          t,
          '39_sheet_premium',
          '/home',
          act: (_, s) async {
            // ignore: unawaited_futures
            s.router.push('/wr/paywall');
          },
        );
      });

      testWidgets('40_sheet_khao-sat-to-chuc', skip: !_enabled, (t) async {
        await snap(
          t,
          '40_sheet_khao-sat-to-chuc',
          '/wr/discover',
          act: (_, s) async {
            // ignore: unawaited_futures
            s.router.push('/wr/org-survey');
          },
        );
      });

      testWidgets('41_sheet_huong-dan', skip: !_enabled, (t) async {
        await snap(
          t,
          '41_sheet_huong-dan',
          '/home',
          act: (_, s) async {
            // ignore: unawaited_futures
            s.router.push('/profile/guide');
          },
        );
      });

      testWidgets('42_lua-chon_chua-co-chu-de', skip: !_enabled, (t) async {
        await snap(
          t,
          '42_lua-chon_chua-co-chu-de',
          '/wr/practice-options',
          emptyGrowth: true,
        );
      });

      testWidgets('43_nhat-ky_chua-co-chu-de', skip: !_enabled, (t) async {
        await snap(
          t,
          '43_nhat-ky_chua-co-chu-de',
          '/wr/growth/journey',
          emptyGrowth: true,
        );
      });

      testWidgets('44_dang-nhap', skip: !_enabled, (t) async {
        await snap(t, '44_dang-nhap', '/auth?mode=login');
      });

      testWidgets('45_tao-tai-khoan', skip: !_enabled, (t) async {
        await snap(t, '45_tao-tai-khoan', '/auth?mode=signup');
      });
    });
  }
}
