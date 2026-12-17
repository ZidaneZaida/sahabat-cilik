import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sahabat_cilik/app/providers/app_providers.dart';
import 'package:sahabat_cilik/data/local_storage/local_storage_models.dart';
import 'package:sahabat_cilik/data/repositories/content_repository.dart';
import 'package:sahabat_cilik/data/repositories/local_storage_repository.dart';
import 'package:sahabat_cilik/game_engine/models/approval_status.dart';
import 'package:sahabat_cilik/game_engine/models/episode_definition.dart';
import 'package:sahabat_cilik/game_engine/models/grade_track.dart';
import 'package:sahabat_cilik/game_engine/models/story_node.dart';
import 'package:shared_preferences/shared_preferences.dart';

final class _FakeV2ContentRepository implements ContentRepository {
  _FakeV2ContentRepository(this.episode);

  final EpisodeDefinition episode;

  @override
  Future<ContentLoadResult> loadEpisode({
    required String episodeId,
    required GradeTrack gradeTrack,
  }) async {
    return ContentLoadSuccess(episode: episode, totalPaths: 2);
  }
}

EpisodeDefinition _buildFlagEpisode() {
  return EpisodeDefinition(
    schemaVersion: 2,
    episodeId: 'ep02',
    gradeTrack: GradeTrack.grade13,
    title: 'Uji Flag Sesi',
    summary: 'Episode untuk uji sessionFlags in-memory.',
    contentVersion: 1,
    approvalStatus: ApprovalStatus.approved,
    startNodeId: 'ep02_intro',
    learningObjectives: const <String>['LO-01', 'LO-08'],
    nodes: <StoryNode>[
      const IntroNode(
        nodeId: 'ep02_intro',
        title: 'Mulai',
        objectiveSummary: 'Uji flag',
        text: 'Teks pembuka lengkap untuk semua siswa.',
        shortText: 'Teks pembuka singkat.',
        setFlags: <String>['started_ep02'],
        nextNodeId: 'ep02_ch01',
      ),
      ChoiceNode(
        nodeId: 'ep02_ch01',
        prompt: 'Pilih tindakanmu sekarang.',
        shortText: 'Pilih tindakanmu.',
        setFlags: <String>['reached_choice'],
        choices: const <StoryChoice>[
          StoryChoice(
            choiceId: 'a',
            label: 'Temani teman',
            consequenceNodeId: 'ep02_con_a',
            setFlags: <String>['helped_friend'],
          ),
          StoryChoice(
            choiceId: 'b',
            label: 'Panggil guru',
            consequenceNodeId: 'ep02_con_b',
          ),
        ],
      ),
      const ConsequenceNode(
        nodeId: 'ep02_con_a',
        speaker: 'Lala',
        text: 'Teks dasar konsekuensi A.',
        shortText: 'Dasar A.',
        setFlags: <String>['saw_consequence_a'],
        feedbackNodeId: 'ep02_fb_a',
        variants: <StoryTextVariant>[
          StoryTextVariant(
            showIf: StoryFlagCondition(flag: 'helped_friend', value: true),
            text: 'Varian khusus karena kamu menemani teman.',
            shortText: 'Kamu menemani teman.',
          ),
        ],
      ),
      FeedbackNode(
        nodeId: 'ep02_fb_a',
        title: 'Bagus',
        message: 'Pesan dasar feedback A.',
        safeAction: 'Tetap saling jaga.',
        learningObjectives: const <String>['LO-01'],
        nextNodeId: 'ep02_ref',
      ),
      const ConsequenceNode(
        nodeId: 'ep02_con_b',
        speaker: 'Bu Sari',
        text: 'Teks dasar konsekuensi B.',
        feedbackNodeId: 'ep02_fb_b',
      ),
      FeedbackNode(
        nodeId: 'ep02_fb_b',
        title: 'Bijak',
        message: 'Pesan dasar feedback B.',
        safeAction: 'Minta bantuan guru.',
        learningObjectives: const <String>['LO-08'],
        nextNodeId: 'ep02_ref',
      ),
      ReflectionNode(
        nodeId: 'ep02_ref',
        prompt: 'Siapa yang kamu hubungi?',
        required: true,
        options: const <ReflectionOption>[
          ReflectionOption(optionId: 'guru', label: 'Guru'),
        ],
        acknowledgementMessage: 'Guru siap membantu.',
        learningObjectives: const <String>['LO-08'],
        nextNodeId: 'ep02_end',
      ),
      EndingNode(
        nodeId: 'ep02_end',
        title: 'Tamat',
        summaryPoints: const <String>['Selesai'],
        helpExampleSentence: 'Bu Sari, tolong bantu teman.',
        rewardId: 'badge_ep02_sahabat_ramah',
        rewardTitle: 'Lencana Sahabat Ramah',
        learningObjectives: const <String>['LO-01', 'LO-08'],
      ),
    ],
  );
}

void main() {
  group('Pure helpers — textFor, applySessionFlags, resolveStoryVariant', () {
    test(
      'textFor(preferShort) mengembalikan shortText saat diminta dan tersedia',
      () {
        const introWithShort = IntroNode(
          nodeId: 'n1',
          title: 'Judul',
          objectiveSummary: 'Tujuan',
          text: 'Teks lengkap panjang.',
          shortText: 'Teks pendek.',
          nextNodeId: 'n2',
        );
        expect(introWithShort.textFor(true), 'Teks pendek.');
        expect(introWithShort.textFor(false), 'Teks lengkap panjang.');

        const introNoShort = IntroNode(
          nodeId: 'n2',
          title: 'Judul',
          objectiveSummary: 'Tujuan',
          text: 'Hanya teks lengkap.',
          nextNodeId: 'n3',
        );
        expect(introNoShort.textFor(true), 'Hanya teks lengkap.');
        expect(introNoShort.textFor(false), 'Hanya teks lengkap.');

        const variant = StoryTextVariant(
          showIf: StoryFlagCondition(flag: 'a'),
          text: 'Varian lengkap.',
          shortText: 'Varian pendek.',
        );
        expect(variant.textFor(true), 'Varian pendek.');
        expect(variant.textFor(false), 'Varian lengkap.');
      },
    );

    test(
      'applySessionFlags menggabungkan flag secara immutable tanpa mutasi',
      () {
        final initial = <String>{'flag_a'};
        final updated = applySessionFlags(initial, const <String>[
          'flag_b',
          'flag_a',
        ]);

        expect(initial, <String>{'flag_a'});
        expect(updated, <String>{'flag_a', 'flag_b'});
        expect(() => updated.add('flag_c'), throwsUnsupportedError);
      },
    );

    test('resolveStoryVariant & resolveVariantText memilih varian cocok dan turun aman ke teks dasar', () {
      const variants = <StoryTextVariant>[
        StoryTextVariant(
          showIf: StoryFlagCondition(flag: 'helped_friend', value: true),
          text: 'Kamu memilih menemani.',
          shortText: 'Kamu menemani.',
        ),
        StoryTextVariant(
          showIf: StoryFlagCondition(flag: 'helped_friend', value: false),
          text: 'Kamu belum memilih menemani.',
          shortText: 'Belum menemani.',
        ),
      ];

      expect(
        resolveStoryVariant(variants, const <String>{'helped_friend'})?.text,
        'Kamu memilih menemani.',
      );
      expect(
        resolveStoryVariant(variants, const <String>{})?.text,
        'Kamu belum memilih menemani.',
      );

      // Saat tidak ada varian yang cocok -> jatuh kembali ke teks dasar.
      const onlyWhenSet = <StoryTextVariant>[
        StoryTextVariant(
          showIf: StoryFlagCondition(flag: 'helped_friend', value: true),
          text: 'Varian khusus.',
          shortText: 'Khusus.',
        ),
      ];
      expect(resolveStoryVariant(onlyWhenSet, const <String>{}), isNull);
      expect(
        resolveVariantText(
          baseText: 'Teks dasar.',
          baseShortText: 'Dasar.',
          variants: onlyWhenSet,
          sessionFlags: const <String>{},
          preferShort: false,
        ),
        'Teks dasar.',
      );
      expect(
        resolveVariantText(
          baseText: 'Teks dasar.',
          baseShortText: 'Dasar.',
          variants: onlyWhenSet,
          sessionFlags: const <String>{},
          preferShort: true,
        ),
        'Dasar.',
      );
      expect(
        resolveVariantText(
          baseText: 'Teks dasar.',
          baseShortText: 'Dasar.',
          variants: onlyWhenSet,
          sessionFlags: const <String>{'helped_friend'},
          preferShort: true,
        ),
        'Khusus.',
      );
    });
  });

  group('StoryPlayerController — sessionFlags in-memory lifecycle', () {
    test('menerapkan setFlags dari node & choice, mereset saat restart/reset, dan kosong saat resume checkpoint', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final prefs = await SharedPreferences.getInstance();
      final storageRepo = SharedPreferencesStorageRepository.fromPrefs(prefs);
      final episode = _buildFlagEpisode();

      // Buat profil lokal agar checkpoint tersimpan seperti sesi nyata.
      await storageRepo.saveProfile(
        LocalProfile(
          profileId: 'child_test_01',
          avatarId: 'avatar_01',
          gradeTrack: GradeTrack.grade13,
          createdAt: DateTime.utc(2026, 1, 1),
        ),
      );

      final container = ProviderContainer(
        overrides: [
          localStorageRepositoryProvider.overrideWithValue(storageRepo),
          contentRepositoryProvider.overrideWithValue(
            _FakeV2ContentRepository(episode),
          ),
        ],
      );
      addTearDown(container.dispose);

      // Pastikan AppState siap.
      await container.read(appStateProvider.future);
      final controller = container.read(storyPlayerProvider.notifier);

      // 1. Mulai episode baru: setFlags dari startNode langsung aktif.
      await controller.loadEpisode(
        episodeId: 'ep02',
        gradeTrack: GradeTrack.grade13,
      );
      expect(container.read(storyPlayerProvider).sessionFlags, <String>{
        'started_ep02',
      });

      // 2. Maju linear ke choice: setFlags choice node ditambahkan.
      await controller.advanceLinear();
      expect(container.read(storyPlayerProvider).sessionFlags, <String>{
        'started_ep02',
        'reached_choice',
      });

      // 3. Pilih opsi A: setFlags dari choice dan consequence node aktif.
      final choiceNode =
          container.read(storyPlayerProvider).currentNode as ChoiceNode;
      await controller.selectChoice(choiceNode.choices.first);
      final stateAtCon = container.read(storyPlayerProvider);
      expect(stateAtCon.currentNodeId, 'ep02_con_a');
      expect(stateAtCon.sessionFlags, <String>{
        'started_ep02',
        'reached_choice',
        'helped_friend',
        'saw_consequence_a',
      });

      // Pastikan tidak ada jejak flag di SharedPreferences.
      final rawSession = prefs.getString('sc_v1_story_session') ?? '';
      expect(rawSession, contains('ep02_con_a'));
      expect(rawSession, isNot(contains('helped_friend')));
      expect(rawSession, isNot(contains('flag')));

      // 4. Resume dari checkpoint pada sesi baru: sessionFlags WAJIB kosong
      //    sehingga variant turun secara aman ke teks dasar.
      final resumedContainer = ProviderContainer(
        overrides: [
          localStorageRepositoryProvider.overrideWithValue(storageRepo),
          contentRepositoryProvider.overrideWithValue(
            _FakeV2ContentRepository(episode),
          ),
        ],
      );
      addTearDown(resumedContainer.dispose);
      await resumedContainer.read(appStateProvider.future);

      final resumedController = resumedContainer.read(
        storyPlayerProvider.notifier,
      );
      await resumedController.loadEpisode(
        episodeId: 'ep02',
        gradeTrack: GradeTrack.grade13,
      );
      final resumedState = resumedContainer.read(storyPlayerProvider);
      expect(resumedState.currentNodeId, 'ep02_con_a');
      expect(resumedState.sessionFlags, isEmpty);

      final conNode = resumedState.currentNode as ConsequenceNode;
      expect(
        resolveVariantText(
          baseText: conNode.text,
          baseShortText: conNode.shortText,
          variants: conNode.variants,
          sessionFlags: resumedState.sessionFlags,
        ),
        'Teks dasar konsekuensi A.',
      );

      // 5. forceRestart: hanya menyisakan startNode.setFlags.
      await controller.loadEpisode(
        episodeId: 'ep02',
        gradeTrack: GradeTrack.grade13,
        forceRestart: true,
      );
      expect(container.read(storyPlayerProvider).sessionFlags, <String>{
        'started_ep02',
      });

      // 6. resetPlayerMemory: mengosongkan sessionFlags sepenuhnya.
      controller.resetPlayerMemory();
      expect(container.read(storyPlayerProvider).sessionFlags, isEmpty);
    });
  });
}
