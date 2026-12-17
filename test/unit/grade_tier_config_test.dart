import 'package:flutter_test/flutter_test.dart';
import 'package:sahabat_cilik/data/local_storage/local_storage_models.dart';
import 'package:sahabat_cilik/features/child/story_player/widgets/grade_tier_config.dart';
import 'package:sahabat_cilik/game_engine/models/grade_track.dart';

void main() {
  group('Modul 2a — GradeTier.fromGrade & GradeTier.fromProfile', () {
    test('memetakan seluruh 6 kelas SD (1-6) yang konsisten dengan GradeTrack', () {
      expect(
        GradeTier.fromGrade('1', GradeTrack.grade13),
        GradeTier.tier1,
      );
      expect(
        GradeTier.fromGrade('2', GradeTrack.grade13),
        GradeTier.tier1,
      );
      expect(
        GradeTier.fromGrade('3', GradeTrack.grade13),
        GradeTier.tier2,
      );
      expect(
        GradeTier.fromGrade('4', GradeTrack.grade46),
        GradeTier.tier2,
      );
      expect(
        GradeTier.fromGrade('5', GradeTrack.grade46),
        GradeTier.tier3,
      );
      expect(
        GradeTier.fromGrade('6', GradeTrack.grade46),
        GradeTier.tier3,
      );
      // Mendukung spasi di awal/akhir secara aman.
      expect(
        GradeTier.fromGrade(' 2 ', GradeTrack.grade13),
        GradeTier.tier1,
      );
      expect(
        GradeTier.fromGrade(' 5 ', GradeTrack.grade46),
        GradeTier.tier3,
      );
    });

    test(
      'mengembalikan tier terendah dari GradeTrack saat grade null, kosong, bukan angka, atau di luar 1-6',
      () {
        for (final badGrade in <String?>[
          null,
          '',
          '   ',
          'abc',
          '0',
          '7',
          '-1',
          '1.5',
          'kelas 2',
        ]) {
          expect(
            GradeTier.fromGrade(badGrade, GradeTrack.grade13),
            GradeTier.tier1,
            reason: 'grade=$badGrade pada grade_1_3 harus jatuh ke tier1',
          );
          expect(
            GradeTier.fromGrade(badGrade, GradeTrack.grade46),
            GradeTier.tier2,
            reason: 'grade=$badGrade pada grade_4_6 harus jatuh ke tier2',
          );
        }
      },
    );

    test(
      'mengembalikan tier terendah dari GradeTrack saat grade tidak konsisten dengan GradeTrack',
      () {
        // Kelas 4, 5, 6 tidak konsisten dengan grade_1_3 -> fallback tier1.
        for (final mismatched in const <String>['4', '5', '6']) {
          expect(
            GradeTier.fromGrade(mismatched, GradeTrack.grade13),
            GradeTier.tier1,
            reason: 'grade=$mismatched tidak konsisten dengan grade_1_3',
          );
        }

        // Kelas 1, 2, 3 tidak konsisten dengan grade_4_6 -> fallback tier2.
        for (final mismatched in const <String>['1', '2', '3']) {
          expect(
            GradeTier.fromGrade(mismatched, GradeTrack.grade46),
            GradeTier.tier2,
            reason: 'grade=$mismatched tidak konsisten dengan grade_4_6',
          );
        }
      },
    );

    test('fromProfile menangani profil null, seluruh kelas valid, dan profil tanpa grade', () {
      expect(GradeTier.fromProfile(null), GradeTier.tier1);

      LocalProfile makeProfile(String? grade, GradeTrack track) => LocalProfile(
            profileId: 'sc_tier_test_01',
            avatarId: 'avatar_01',
            gradeTrack: track,
            grade: grade,
            createdAt: DateTime.utc(2026, 12, 13),
          );

      expect(
        GradeTier.fromProfile(makeProfile('1', GradeTrack.grade13)),
        GradeTier.tier1,
      );
      expect(
        GradeTier.fromProfile(makeProfile('2', GradeTrack.grade13)),
        GradeTier.tier1,
      );
      expect(
        GradeTier.fromProfile(makeProfile('3', GradeTrack.grade13)),
        GradeTier.tier2,
      );
      expect(
        GradeTier.fromProfile(makeProfile('4', GradeTrack.grade46)),
        GradeTier.tier2,
      );
      expect(
        GradeTier.fromProfile(makeProfile('5', GradeTrack.grade46)),
        GradeTier.tier3,
      );
      expect(
        GradeTier.fromProfile(makeProfile('6', GradeTrack.grade46)),
        GradeTier.tier3,
      );

      // Profil lama tanpa field grade -> fallback ke tier terendah sesuai gradeTrack.
      expect(
        GradeTier.fromProfile(makeProfile(null, GradeTrack.grade13)),
        GradeTier.tier1,
      );
      expect(
        GradeTier.fromProfile(makeProfile(null, GradeTrack.grade46)),
        GradeTier.tier2,
      );

      // Profil dengan grade yang bertentangan dengan gradeTrack.
      expect(
        GradeTier.fromProfile(makeProfile('6', GradeTrack.grade13)),
        GradeTier.tier1,
      );
      expect(
        GradeTier.fromProfile(makeProfile('2', GradeTrack.grade46)),
        GradeTier.tier2,
      );
    });
  });
}
