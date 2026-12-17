import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Daftar tunggal kata bernada menyalahkan/menghakimi yang dapat disunting
/// langsung oleh pemilik proyek.
const List<String> kBlamingTerms = <String>[
  'salah',
  'keliru',
  'gagal',
  'kurang tepat',
  'coba lagi',
  'benar',
];

/// Frasa Bahasa Indonesia alami yang tidak boleh memicu false positive.
const List<String> kNaturalPhraseExclusions = <String>[
  'salah satu',
  'benar-benar',
  'sebenarnya',
  'kebenaran',
  'membenarkan',
];

/// Daftar eksplisit key metadata/teknis non-anak yang dikecualikan dari lint.
const Set<String> kExcludedMetadataKeys = <String>{
  'episodeId',
  'gradeTrack',
  'approvalStatus',
  'startNodeId',
  'learningObjectives',
  'nodeId',
  'type',
  'assetId',
  'heartWeather',
  'activeSpeaker',
  'nextNodeId',
  'feedbackNodeId',
  'consequenceNodeId',
  'targetCharacterId',
  'characters',
  'choiceId',
  'optionId',
  'id',
  'emojiKey',
  'zoneKey',
  'rewardId',
  'speaker',
  'setFlags',
  'flag',
};

/// Satu-satunya pengecualian historis (grandfathered) yang diizinkan di Ep01.
const ({String fileName, String nodeId, String fieldPath})
kGrandfatheredException = (
  fileName: 'ep01_grade_1_3.json',
  nodeId: 'ep01_g13_ref01',
  fieldPath: 'acknowledgementMessage',
);

/// Batas maksimal kata untuk `shortText` pada episode jalur kelas 1–3 (`*grade_1_3*`).
const int kTier1ShortTextMaxWords = 8;

/// Menemukan istilah menyalahkan pada [text] sambil mengecualikan frasa alami.
List<String> findBlamingTerms(String text) {
  var cleaned = text.toLowerCase();
  for (final phrase in kNaturalPhraseExclusions) {
    final pattern = RegExp(
      '(?<![a-z0-9_])${RegExp.escape(phrase)}(?![a-z0-9_])',
    );
    cleaned = cleaned.replaceAll(pattern, ' ');
  }

  final hits = <String>[];
  for (final term in kBlamingTerms) {
    final pattern = RegExp('(?<![a-z0-9_])${RegExp.escape(term)}(?![a-z0-9_])');
    if (pattern.hasMatch(cleaned)) {
      hits.add(term);
    }
  }
  return hits;
}

/// Menghitung jumlah kata pada [text] dengan pemisah spasi beruntun.
int countWords(String text) {
  final trimmed = text.trim();
  if (trimmed.isEmpty) return 0;
  return trimmed.split(RegExp(r'\s+')).length;
}

final class ContentSafetyLintHit {
  const ContentSafetyLintHit({
    required this.fileName,
    required this.nodeId,
    required this.fieldPath,
    required this.matchedTerms,
    required this.text,
  });

  final String fileName;
  final String nodeId;
  final String fieldPath;
  final List<String> matchedTerms;
  final String text;

  bool get isGrandfathered =>
      fileName == kGrandfatheredException.fileName &&
      nodeId == kGrandfatheredException.nodeId &&
      fieldPath == kGrandfatheredException.fieldPath;

  @override
  String toString() =>
      '$fileName | node=$nodeId | field=$fieldPath | terms=$matchedTerms | "$text"';
}

/// Memindai seluruh teks ramah anak pada dokumen JSON episode [doc].
List<ContentSafetyLintHit> scanEpisodeForBlamingTerms(
  String fileName,
  Map<String, dynamic> doc,
) {
  final hits = <ContentSafetyLintHit>[];

  void walk(
    Object? value,
    String currentNodeId,
    String relativePath, {
    bool isResponseMap = false,
  }) {
    if (value is Map<String, dynamic>) {
      final hasNodeId = value['nodeId'] is String;
      final nextNodeId = hasNodeId ? value['nodeId'] as String : currentNodeId;
      final basePath = hasNodeId ? '' : relativePath;

      for (final entry in value.entries) {
        final key = entry.key;
        if (!isResponseMap && kExcludedMetadataKeys.contains(key)) {
          continue;
        }
        final nextPath = basePath.isEmpty ? key : '$basePath.$key';
        final childIsResponseMap =
            !isResponseMap &&
            (key == 'single' || key == 'pair') &&
            (basePath == 'responses' || basePath.endsWith('.responses'));
        walk(
          entry.value,
          nextNodeId,
          nextPath,
          isResponseMap: childIsResponseMap,
        );
      }
    } else if (value is List) {
      for (var i = 0; i < value.length; i++) {
        final nextPath = relativePath.isEmpty ? '[$i]' : '$relativePath[$i]';
        walk(value[i], currentNodeId, nextPath);
      }
    } else if (value is String) {
      final matched = findBlamingTerms(value);
      if (matched.isNotEmpty) {
        hits.add(
          ContentSafetyLintHit(
            fileName: fileName,
            nodeId: currentNodeId,
            fieldPath: relativePath,
            matchedTerms: matched,
            text: value,
          ),
        );
      }
    }
  }

  walk(doc, '<root>', '');
  return hits;
}

/// Memeriksa aturan maksimal 8 kata untuk setiap `shortText` pada file v2
/// jalur kelas 1–3 (`*grade_1_3*`).
List<String> checkTier1ShortTextWordLimits(
  String fileName,
  Map<String, dynamic> doc,
) {
  final violations = <String>[];
  if (doc['schemaVersion'] != 2 || !fileName.contains('grade_1_3')) {
    return violations;
  }

  final nodes = doc['nodes'];
  if (nodes is! List) return violations;

  for (final rawNode in nodes) {
    if (rawNode is! Map<String, dynamic>) continue;
    final nodeId = (rawNode['nodeId'] as String?) ?? '<unknown>';
    final nodeShort = rawNode['shortText'];
    if (nodeShort is String &&
        countWords(nodeShort) > kTier1ShortTextMaxWords) {
      violations.add(
        '$fileName | node=$nodeId | field=shortText (${countWords(nodeShort)} kata > $kTier1ShortTextMaxWords): "$nodeShort"',
      );
    }
    final variants = rawNode['variants'];
    if (variants is List) {
      for (var i = 0; i < variants.length; i++) {
        final v = variants[i];
        if (v is! Map<String, dynamic>) continue;
        final vShort = v['shortText'];
        if (vShort is String && countWords(vShort) > kTier1ShortTextMaxWords) {
          violations.add(
            '$fileName | node=$nodeId | field=variants[$i].shortText (${countWords(vShort)} kata > $kTier1ShortTextMaxWords): "$vShort"',
          );
        }
      }
    }
  }
  return violations;
}

void main() {
  group('Content-Safety Lint — aturan bahasa aman anak', () {
    test(
      'tidak menandai 5 frasa Bahasa Indonesia alami (zero false positives)',
      () {
        const safeSentences = <String>[
          'Ini adalah salah satu cara yang aman untuk menolong teman.',
          'Bima merasa benar-benar lega setelah bercerita pada Bu Sari.',
          'Sebenarnya Lala hanya ingin ikut bermain bersama.',
          'Mereka berbicara dengan tenang untuk mencari kebenaran cerita.',
          'Tidak ada alasan yang membenarkan ejekan di sekolah.',
        ];

        for (final sentence in safeSentences) {
          expect(
            findBlamingTerms(sentence),
            isEmpty,
            reason: 'Frasa alami tidak boleh terdeteksi: "$sentence"',
          );
        }
      },
    );

    test('mendeteksi kata menyalahkan/menghakimi yang sesungguhnya', () {
      const unsafeCases = <({String text, String expectedTerm})>[
        (text: 'Jawabanmu salah, ayo pikir lagi.', expectedTerm: 'salah'),
        (text: 'Pilihan ini keliru untuk dilakukan.', expectedTerm: 'keliru'),
        (text: 'Kamu gagal menyelesaikan tantangan.', expectedTerm: 'gagal'),
        (
          text: 'Tindakan itu kurang tepat bagi Bima.',
          expectedTerm: 'kurang tepat',
        ),
        (text: 'Yuk coba lagi sampai ketemu.', expectedTerm: 'coba lagi'),
        (text: 'Jawabanmu benar sekali!', expectedTerm: 'benar'),
      ];

      for (final c in unsafeCases) {
        expect(
          findBlamingTerms(c.text),
          contains(c.expectedTerm),
          reason: 'Harus mendeteksi "${c.expectedTerm}" pada "${c.text}"',
        );
      }
    });

    test('memindai seluruh assets/content/episodes/*.json dengan tepat 1 grandfathered hit', () {
      final dir = Directory('assets/content/episodes');
      expect(dir.existsSync(), isTrue);

      final jsonFiles =
          dir
              .listSync()
              .whereType<File>()
              .where((f) => f.path.toLowerCase().endsWith('.json'))
              .toList()
            ..sort((a, b) => a.path.compareTo(b.path));

      expect(jsonFiles.length, greaterThanOrEqualTo(2));

      final unexpectedHits = <ContentSafetyLintHit>[];
      var grandfatheredCount = 0;
      final shortTextViolations = <String>[];

      for (final file in jsonFiles) {
        final fileName = file.uri.pathSegments.last;
        final doc = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
        final hits = scanEpisodeForBlamingTerms(fileName, doc);
        for (final hit in hits) {
          if (hit.isGrandfathered) {
            grandfatheredCount++;
          } else {
            unexpectedHits.add(hit);
          }
        }
        shortTextViolations.addAll(
          checkTier1ShortTextWordLimits(fileName, doc),
        );
      }

      expect(
        unexpectedHits,
        isEmpty,
        reason:
            'Ditemukan kata menyalahkan di luar pengecualian:\n${unexpectedHits.join('\n')}',
      );
      expect(
        grandfatheredCount,
        1,
        reason:
            'Pengecualian grandfathered (${kGrandfatheredException.fileName}: '
            '${kGrandfatheredException.nodeId}.${kGrandfatheredException.fieldPath}) '
            'harus cocok tepat 1 kali.',
      );
      expect(
        shortTextViolations,
        isEmpty,
        reason:
            'Pelanggaran batas <= 8 kata shortText Tier 1:\n${shortTextViolations.join('\n')}',
      );
    });

    test('aturan <= 8 kata untuk shortText Tier 1 (v2 *grade_1_3*) bekerja akurat', () {
      final okDoc = <String, dynamic>{
        'schemaVersion': 2,
        'nodes': <Map<String, dynamic>>[
          <String, dynamic>{
            'nodeId': 'ep02_g13_sc01',
            'shortText': 'Satu dua tiga empat lima enam tujuh delapan.',
            'variants': <Map<String, dynamic>>[
              <String, dynamic>{
                'shortText': 'Lala tersenyum hangat pada teman barunya.',
              },
            ],
          },
        ],
      };
      expect(
        checkTier1ShortTextWordLimits('ep02_grade_1_3.json', okDoc),
        isEmpty,
      );

      final tooLongDoc = <String, dynamic>{
        'schemaVersion': 2,
        'nodes': <Map<String, dynamic>>[
          <String, dynamic>{
            'nodeId': 'ep02_g13_sc01',
            'shortText':
                'Satu dua tiga empat lima enam tujuh delapan sembilan.',
            'variants': <Map<String, dynamic>>[
              <String, dynamic>{
                'shortText':
                    'Ini varian yang panjangnya lebih dari delapan kata penuh.',
              },
            ],
          },
        ],
      };
      final violations = checkTier1ShortTextWordLimits(
        'ep02_grade_1_3.json',
        tooLongDoc,
      );
      expect(violations.length, 2);
      expect(violations.first, contains('ep02_g13_sc01'));
      expect(violations.first, contains('shortText'));
      expect(violations.last, contains('variants[0].shortText'));

      // Untuk grade_4_6 tidak terkena batas 8 kata Tier 1.
      expect(
        checkTier1ShortTextWordLimits('ep02_grade_4_6.json', tooLongDoc),
        isEmpty,
      );
    });
  });
}
