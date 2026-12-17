import 'package:flutter_test/flutter_test.dart';
import 'package:sahabat_cilik/data/local_storage/local_storage_models.dart';
import 'package:sahabat_cilik/features/child/story_player/widgets/grade_tier_config.dart';
import 'package:sahabat_cilik/features/child/story_player/widgets/grade_ui_config.dart';
import 'package:sahabat_cilik/game_engine/models/grade_track.dart';

void main() {
  group(
    'M4a — GradeUiConfig pemetaan 6 kelas & komposisi GradeTier/TierUiConfig',
    () {
      test(
        'memetakan seluruh 6 kelas (1-6) sesuai tabel hasil rekonsiliasi 0.5',
        () {
          final g1 = GradeUiConfig.fromGrade('1', GradeTrack.grade13);
          expect(g1.grade, '1');
          expect(g1.tier, GradeTier.tier1);
          expect(g1.preferShortText, isTrue);
          expect(g1.maxSelectCap, 1);
          expect(g1.choiceMinHeight, 88.0);
          expect(g1.choiceFontSize, 22.0);
          expect(g1.speakDelayMs, 0);
          expect(g1.idleHintMs, 12000);
          expect(g1.upstanderProminence, UpstanderProminence.normal);
          expect(g1.promoteReflection, isFalse);

          final g2 = GradeUiConfig.fromGrade('2', GradeTrack.grade13);
          expect(g2.grade, '2');
          expect(g2.tier, GradeTier.tier1);
          expect(g2.preferShortText, isTrue);
          expect(g2.maxSelectCap, 1);
          expect(g2.choiceMinHeight, 88.0);
          expect(g2.choiceFontSize, 20.0);
          expect(g2.speakDelayMs, 1000);
          expect(g2.idleHintMs, 10000);
          expect(g2.upstanderProminence, UpstanderProminence.normal);
          expect(g2.promoteReflection, isFalse);

          final g3 = GradeUiConfig.fromGrade('3', GradeTrack.grade13);
          expect(g3.grade, '3');
          expect(g3.tier, GradeTier.tier2);
          expect(g3.preferShortText, isFalse);
          expect(g3.maxSelectCap, 2);
          expect(g3.choiceMinHeight, 72.0);
          expect(g3.choiceFontSize, 18.0);
          expect(g3.speakDelayMs, 3000);
          expect(g3.idleHintMs, 12000);
          expect(g3.upstanderProminence, UpstanderProminence.normal);
          expect(g3.promoteReflection, isFalse);

          final g4 = GradeUiConfig.fromGrade('4', GradeTrack.grade46);
          expect(g4.grade, '4');
          expect(g4.tier, GradeTier.tier2);
          expect(g4.preferShortText, isFalse);
          expect(g4.maxSelectCap, 2);
          expect(g4.choiceMinHeight, 64.0);
          expect(g4.choiceFontSize, 17.5);
          expect(g4.speakDelayMs, isNull);
          expect(g4.idleHintMs, 12000);
          expect(g4.upstanderProminence, UpstanderProminence.medium);
          expect(g4.promoteReflection, isFalse);

          final g5 = GradeUiConfig.fromGrade('5', GradeTrack.grade46);
          expect(g5.grade, '5');
          expect(g5.tier, GradeTier.tier3);
          expect(g5.preferShortText, isFalse);
          expect(g5.maxSelectCap, 2);
          expect(g5.choiceMinHeight, 64.0);
          expect(g5.choiceFontSize, 17.5);
          expect(g5.speakDelayMs, isNull);
          expect(g5.idleHintMs, 12000);
          expect(g5.upstanderProminence, UpstanderProminence.prominent);
          expect(g5.promoteReflection, isTrue);

          final g6 = GradeUiConfig.fromGrade('6', GradeTrack.grade46);
          expect(g6.grade, '6');
          expect(g6.tier, GradeTier.tier3);
          expect(g6.maxSelectCap, g5.maxSelectCap);
          expect(g6.choiceMinHeight, g5.choiceMinHeight);
          expect(g6.choiceFontSize, g5.choiceFontSize);
          expect(g6.speakDelayMs, g5.speakDelayMs);
          expect(g6.idleHintMs, g5.idleHintMs);
          expect(g6.upstanderProminence, UpstanderProminence.prominent);
          expect(g6.promoteReflection, isTrue);
        },
      );

      test('fallback aman: null/kosong/invalid/mismatched track -> percaya track (grade_1_3 -> 1, grade_4_6 -> 4) & profile null -> 1', () {
        expect(GradeUiConfig.fromProfile(null).grade, '1');
        expect(GradeUiConfig.fromProfile(null).tier, GradeTier.tier1);

        for (final bad in <String?>[
          null,
          '',
          '  ',
          '0',
          '7',
          'abc',
          'kelas 1',
        ]) {
          final f13 = GradeUiConfig.fromGrade(bad, GradeTrack.grade13);
          expect(f13.grade, '1', reason: 'bad=$bad di grade_1_3 harus jadi 1');
          expect(f13.tier, GradeTier.tier1);

          final f46 = GradeUiConfig.fromGrade(bad, GradeTrack.grade46);
          expect(f46.grade, '4', reason: 'bad=$bad di grade_4_6 harus jadi 4');
          expect(f46.tier, GradeTier.tier2);
        }

        // Ketidakkonsistenan kelas vs track -> percaya track!
        for (final mismatch in const <String>['4', '5', '6']) {
          final cfg = GradeUiConfig.fromGrade(mismatch, GradeTrack.grade13);
          expect(cfg.grade, '1');
          expect(cfg.tier, GradeTier.tier1);
        }
        for (final mismatch in const <String>['1', '2', '3']) {
          final cfg = GradeUiConfig.fromGrade(mismatch, GradeTrack.grade46);
          expect(cfg.grade, '4');
          expect(cfg.tier, GradeTier.tier2);
        }

        // fromProfile dengan spasi/nilai valid.
        final p3 = LocalProfile(
          profileId: 'child_g3_01',
          avatarId: 'avatar_01',
          gradeTrack: GradeTrack.grade13,
          grade: '3',
          createdAt: DateTime.utc(2026, 5, 1),
        );
        expect(GradeUiConfig.fromProfile(p3).grade, '3');
        expect(GradeUiConfig.fromProfile(p3).maxSelectCap, 2);
      });

      test(
        'effectiveMaxSelectFor menerapkan min(node.maxSelect, maxSelectCap)',
        () {
          final g1 = GradeUiConfig.fromGrade('1', GradeTrack.grade13);
          final g3 = GradeUiConfig.fromGrade('3', GradeTrack.grade13);

          expect(g1.effectiveMaxSelectFor(2), 1);
          expect(g1.effectiveMaxSelectFor(1), 1);
          expect(g3.effectiveMaxSelectFor(2), 2);
          expect(g3.effectiveMaxSelectFor(1), 1);
        },
      );
    },
  );
}
