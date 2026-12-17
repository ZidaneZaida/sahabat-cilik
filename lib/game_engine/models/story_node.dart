import 'package:flutter/foundation.dart';

/// Tipe node baku pada alur Story Graph Sahabat Cilik (`contentVersion: 2`).
enum StoryNodeType {
  intro('intro'),
  story('story'),
  choice('choice'),
  consequence('consequence'),
  feedback('feedback'),
  reflection('reflection'),
  ending('ending'),
  emotionSticker('emotion_sticker'),
  clueHunt('clue_hunt'),
  sentenceBuilder('sentence_builder');

  /// Membuat nilai [StoryNodeType] beserta representasi string JSON [wireValue].
  const StoryNodeType(this.wireValue);

  final String wireValue;

  /// Mengonversi nilai mentah JSON [value] menjadi [StoryNodeType], atau `null` bila tidak dikenal.
  static StoryNodeType? tryParse(Object? value) {
    if (value is! String) return null;
    for (final type in StoryNodeType.values) {
      if (type.wireValue == value) return type;
    }
    return null;
  }
}

/// Cuaca hati / atmosfer panggung cerita yang berubah mengikuti empati & solusi.
enum HeartWeather {
  rainy('rainy'),
  cloudy('cloudy'),
  partlySunny('partly_sunny'),
  rainbow('rainbow');

  /// Membuat nilai [HeartWeather] beserta representasi string JSON [wireValue].
  const HeartWeather(this.wireValue);

  final String wireValue;

  /// Mengonversi nilai mentah JSON [value] menjadi [HeartWeather], atau `null` bila tidak dikenal.
  static HeartWeather? tryParse(Object? value) {
    if (value is! String) return null;
    for (final weather in HeartWeather.values) {
      if (weather.wireValue == value) return weather;
    }
    return null;
  }
}

/// Karakter yang sedang disorot (*spotlight*) di panggung adegan.
enum ActiveSpeaker {
  bima('bima'),
  lala('lala'),
  riko('riko'),
  dito('dito'),
  buSari('bu_sari'),
  narrator('narrator');

  /// Membuat nilai [ActiveSpeaker] beserta representasi string JSON [wireValue].
  const ActiveSpeaker(this.wireValue);

  final String wireValue;

  /// Mengonversi nilai mentah JSON [value] menjadi [ActiveSpeaker], atau `null` bila tidak dikenal.
  static ActiveSpeaker? tryParse(Object? value) {
    if (value is! String) return null;
    for (final speaker in ActiveSpeaker.values) {
      if (speaker.wireValue == value) return speaker;
    }
    return null;
  }
}

/// Nada penyampaian feedback edukatif (selalu *no shame*).
enum FeedbackTone {
  supportive('supportive'),
  reflective('reflective');

  /// Membuat nilai [FeedbackTone] beserta representasi string JSON [wireValue].
  const FeedbackTone(this.wireValue);

  final String wireValue;

  /// Mengonversi nilai mentah JSON [value] menjadi [FeedbackTone], atau `null` bila tidak dikenal.
  static FeedbackTone? tryParse(Object? value) {
    if (value is! String) return null;
    for (final tone in FeedbackTone.values) {
      if (tone.wireValue == value) return tone;
    }
    return null;
  }
}

/// Satu opsi tindakan pada node [ChoiceNode].
@immutable
final class StoryChoice {
  /// Membuat satu opsi pilihan tindakan dengan [choiceId], teks [label],
  /// target [consequenceNodeId], serta daftar opsional [setFlags] sesi (Schema v2).
  const StoryChoice({
    required this.choiceId,
    required this.label,
    required this.consequenceNodeId,
    this.setFlags = const <String>[],
  });

  final String choiceId;
  final String label;
  final String consequenceNodeId;

  /// Daftar flag sesi in-memory yang diaktifkan saat pilihan ini diambil (Schema v2).
  final List<String> setFlags;
}

/// Kondisi flag sesi in-memory untuk memilih varian teks cerita (Schema v2).
@immutable
final class StoryFlagCondition {
  /// Membuat kondisi pencocokan [flag] sesi terhadap nilai boolean [value] (bawaan `true`).
  const StoryFlagCondition({required this.flag, this.value = true});

  final String flag;
  final bool value;
}

/// Varian teks alternatif yang aktif saat kondisi [showIf] terpenuhi pada sesi berjalan (Schema v2).
@immutable
final class StoryTextVariant {
  /// Membuat varian teks dengan kondisi [showIf], teks utama [text], dan teks singkat opsional [shortText].
  const StoryTextVariant({
    required this.showIf,
    required this.text,
    this.shortText,
  });

  final StoryFlagCondition showIf;
  final String text;
  final String? shortText;

  /// Mengembalikan [shortText] saat [preferShort] bernilai `true` dan tersedia, atau [text].
  String textFor(bool preferShort) =>
      (preferShort && shortText != null) ? shortText! : text;
}

/// Opsi "aku belum tahu" pada papan stiker emosi (Schema v2).
@immutable
final class EmotionNotSureOption {
  /// Membuat opsi belum tahu dengan identitas [id], label utama [label], dan label singkat opsional [shortLabel].
  const EmotionNotSureOption({
    required this.id,
    required this.label,
    this.shortLabel,
  });

  final String id;
  final String label;
  final String? shortLabel;

  /// Mengembalikan [shortLabel] saat [preferShort] bernilai `true` dan tersedia, atau [label].
  String labelFor(bool preferShort) =>
      (preferShort && shortLabel != null) ? shortLabel! : label;
}

/// Konfigurasi respons edukatif terstruktur untuk papan stiker emosi (Schema v2).
@immutable
final class EmotionResponsesConfig {
  /// Membuat konfigurasi respons untuk pilihan tunggal [single], pasangan [pair],
  /// pasangan lain [otherPair], dan opsi belum tahu [notSure].
  const EmotionResponsesConfig({
    this.single = const <String, String>{},
    this.pair = const <String, String>{},
    this.otherPair,
    this.notSure,
  });

  final Map<String, String> single;
  final Map<String, String> pair;
  final String? otherPair;
  final String? notSure;
}

/// Mengembalikan himpunan baru tak dapat diubah yang menggabungkan [current] dengan [flagsToAdd].
Set<String> applySessionFlags(
  Set<String> current,
  Iterable<String> flagsToAdd,
) {
  if (flagsToAdd.isEmpty) {
    return Set<String>.unmodifiable(current);
  }
  return Set<String>.unmodifiable(<String>{...current, ...flagsToAdd});
}

/// Mencari varian teks pertama pada [variants] yang kondisi `showIf`-nya cocok dengan [sessionFlags].
///
/// Mengembalikan `null` jika tidak ada varian yang cocok sehingga tampilan turun
/// secara aman ke teks dasar node.
StoryTextVariant? resolveStoryVariant(
  List<StoryTextVariant> variants,
  Set<String> sessionFlags,
) {
  for (final variant in variants) {
    final isSet = sessionFlags.contains(variant.showIf.flag);
    if (isSet == variant.showIf.value) {
      return variant;
    }
  }
  return null;
}

/// Memilih teks tampilan akhir berdasarkan [variants], [sessionFlags], dan [preferShort].
///
/// Jika tidak ada varian yang cocok (misalnya saat melanjutkan checkpoint tanpa
/// flag sesi), fungsi ini selalu turun secara aman ke teks dasar ([baseShortText]/[baseText]).
String resolveVariantText({
  required String baseText,
  String? baseShortText,
  required List<StoryTextVariant> variants,
  required Set<String> sessionFlags,
  bool preferShort = false,
}) {
  final matched = resolveStoryVariant(variants, sessionFlags);
  if (matched != null) {
    return matched.textFor(preferShort);
  }
  return (preferShort && baseShortText != null) ? baseShortText : baseText;
}

/// Satu opsi pilihan cepat pada node [ReflectionNode].
@immutable
final class ReflectionOption {
  /// Membuat satu opsi refleksi cepat dengan [optionId] dan teks [label].
  const ReflectionOption({required this.optionId, required this.label});

  final String optionId;
  final String label;
}

/// Satu pilihan stiker emosi pada node [EmotionStickerNode] (Kelas 1–3).
@immutable
final class EmotionStickerOption {
  /// Membuat opsi stiker emosi lengkap dengan kunci visual [emojiKey], penanda [isExpected], dan teks reaksi [reactionText].
  const EmotionStickerOption({
    required this.id,
    required this.label,
    required this.emojiKey,
    required this.isExpected,
    required this.reactionText,
  });

  final String id;
  final String label;
  final String emojiKey;
  final bool isExpected;
  final String reactionText;
}

/// Satu titik petunjuk visual pada node [ClueHuntNode] (Kelas 4–6).
@immutable
final class ClueHuntItem {
  /// Membuat item petunjuk detektif sosial dengan identitas [id], zona panggung [zoneKey], dan penjelasan [detailText].
  const ClueHuntItem({
    required this.id,
    required this.label,
    required this.zoneKey,
    required this.detailText,
  });

  final String id;
  final String label;
  final String zoneKey;
  final String detailText;
}

/// Satu balok potongan kalimat pada node [SentenceBuilderNode].
@immutable
final class SentenceBlockItem {
  /// Membuat satu balok potongan kalimat beserta posisi urutan benarnya pada [orderIndex].
  const SentenceBlockItem({
    required this.id,
    required this.text,
    required this.orderIndex,
  });

  final String id;
  final String text;
  final int orderIndex;
}

/// Kelas dasar *sealed* untuk seluruh node cerita *immutable*.
@immutable
sealed class StoryNode {
  /// Menginisialisasi properti umum setiap node cerita termasuk identitas [nodeId],
  /// tipe [type], metadata panggung opsional, serta daftar opsional [setFlags] sesi (Schema v2).
  const StoryNode({
    required this.nodeId,
    required this.type,
    this.allowCycle = false,
    this.assetId,
    this.heartWeather,
    this.activeSpeaker,
    this.setFlags = const <String>[],
  });

  final String nodeId;
  final StoryNodeType type;
  final bool allowCycle;
  final String? assetId;
  final HeartWeather? heartWeather;
  final ActiveSpeaker? activeSpeaker;

  /// Daftar flag sesi in-memory yang diaktifkan ketika node ini dimasuki (Schema v2).
  final List<String> setFlags;

  /// Daftar seluruh target `nodeId` keluar langsung dari node ini.
  List<String> get outgoingNodeIds;
}

@immutable
final class IntroNode extends StoryNode {
  /// Membuat node pembuka episode yang menampilkan judul, ringkasan tujuan, teks pengantar, dan transisi ke [nextNodeId].
  const IntroNode({
    required super.nodeId,
    required this.title,
    required this.objectiveSummary,
    required this.text,
    required this.nextNodeId,
    this.speaker,
    this.shortText,
    super.assetId,
    super.allowCycle,
    super.heartWeather,
    super.activeSpeaker,
    super.setFlags,
  }) : super(type: StoryNodeType.intro);

  final String title;
  final String objectiveSummary;
  final String text;
  final String nextNodeId;
  final String? speaker;

  /// Teks singkat terkurasi untuk pembaca pemula (Schema v2, opsional).
  final String? shortText;

  /// Mengembalikan [shortText] saat [preferShort] bernilai `true` dan tersedia, atau [text].
  String textFor(bool preferShort) =>
      (preferShort && shortText != null) ? shortText! : text;

  /// Mengembalikan daftar satu elemen tak dapat diubah berisi [nextNodeId] sebagai tujuan keluar dari node pembuka.
  @override
  List<String> get outgoingNodeIds => List<String>.unmodifiable([nextNodeId]);
}

@immutable
final class StorySceneNode extends StoryNode {
  /// Membuat node adegan cerita naratif dengan daftar [characters] dan [variants] tak dapat diubah serta target [nextNodeId].
  StorySceneNode({
    required super.nodeId,
    required this.speaker,
    required this.text,
    required this.nextNodeId,
    List<String> characters = const <String>[],
    this.shortText,
    List<StoryTextVariant> variants = const <StoryTextVariant>[],
    super.assetId,
    super.allowCycle,
    super.heartWeather,
    super.activeSpeaker,
    List<String> setFlags = const <String>[],
  }) : characters = List<String>.unmodifiable(characters),
       variants = List<StoryTextVariant>.unmodifiable(variants),
       super(
         type: StoryNodeType.story,
         setFlags: List<String>.unmodifiable(setFlags),
       );

  final String speaker;
  final String text;
  final String nextNodeId;
  final List<String> characters;

  /// Teks singkat terkurasi untuk pembaca pemula (Schema v2, opsional).
  final String? shortText;

  /// Daftar varian teks kondisional berbasis flag sesi in-memory (Schema v2, opsional).
  final List<StoryTextVariant> variants;

  /// Mengembalikan [shortText] saat [preferShort] bernilai `true` dan tersedia, atau [text].
  String textFor(bool preferShort) =>
      (preferShort && shortText != null) ? shortText! : text;

  /// Mengembalikan daftar satu elemen tak dapat diubah berisi [nextNodeId] sebagai tujuan keluar dari adegan cerita.
  @override
  List<String> get outgoingNodeIds => List<String>.unmodifiable([nextNodeId]);
}

@immutable
final class ChoiceNode extends StoryNode {
  /// Membuat node pilihan bercabang dengan daftar [choices] tak dapat diubah yang masing-masing menuju node konsekuensi.
  ChoiceNode({
    required super.nodeId,
    required this.prompt,
    required List<StoryChoice> choices,
    this.speaker,
    this.shortText,
    super.assetId,
    super.allowCycle,
    super.heartWeather,
    super.activeSpeaker,
    List<String> setFlags = const <String>[],
  }) : choices = List<StoryChoice>.unmodifiable(choices),
       super(
         type: StoryNodeType.choice,
         setFlags: List<String>.unmodifiable(setFlags),
       );

  final String prompt;
  final List<StoryChoice> choices;
  final String? speaker;

  /// Teks singkat terkurasi untuk pembaca pemula (Schema v2, opsional).
  final String? shortText;

  /// Mengembalikan [shortText] saat [preferShort] bernilai `true` dan tersedia, atau [prompt].
  String textFor(bool preferShort) =>
      (preferShort && shortText != null) ? shortText! : prompt;

  /// Mengembalikan seluruh `consequenceNodeId` dari daftar [choices] sebagai tujuan keluar node pilihan.
  @override
  List<String> get outgoingNodeIds =>
      List<String>.unmodifiable(choices.map((c) => c.consequenceNodeId));
}

@immutable
final class ConsequenceNode extends StoryNode {
  /// Membuat node konsekuensi atas pilihan anak yang selalu meneruskan alur ke [feedbackNodeId].
  const ConsequenceNode({
    required super.nodeId,
    required this.speaker,
    required this.text,
    required this.feedbackNodeId,
    this.shortText,
    this.variants = const <StoryTextVariant>[],
    super.assetId,
    super.allowCycle,
    super.heartWeather,
    super.activeSpeaker,
    super.setFlags,
  }) : super(type: StoryNodeType.consequence);

  final String speaker;
  final String text;
  final String feedbackNodeId;

  /// Teks singkat terkurasi untuk pembaca pemula (Schema v2, opsional).
  final String? shortText;

  /// Daftar varian teks kondisional berbasis flag sesi in-memory (Schema v2, opsional).
  final List<StoryTextVariant> variants;

  /// Mengembalikan [shortText] saat [preferShort] bernilai `true` dan tersedia, atau [text].
  String textFor(bool preferShort) =>
      (preferShort && shortText != null) ? shortText! : text;

  /// Mengembalikan daftar satu elemen tak dapat diubah berisi [feedbackNodeId] agar setiap konsekuensi berlanjut ke feedback.
  @override
  List<String> get outgoingNodeIds =>
      List<String>.unmodifiable([feedbackNodeId]);
}

@immutable
final class FeedbackNode extends StoryNode {
  /// Membuat node umpan balik edukatif dengan daftar [learningObjectives] dan [variants] tak dapat diubah serta penanda opsional [isIntentionalRewind].
  FeedbackNode({
    required super.nodeId,
    required this.title,
    required this.message,
    required this.safeAction,
    required List<String> learningObjectives,
    required this.nextNodeId,
    this.tone,
    this.isIntentionalRewind = false,
    this.shortText,
    List<StoryTextVariant> variants = const <StoryTextVariant>[],
    super.assetId,
    super.allowCycle,
    super.heartWeather,
    super.activeSpeaker,
    List<String> setFlags = const <String>[],
  }) : learningObjectives = List<String>.unmodifiable(learningObjectives),
       variants = List<StoryTextVariant>.unmodifiable(variants),
       super(
         type: StoryNodeType.feedback,
         setFlags: List<String>.unmodifiable(setFlags),
       );

  final String title;
  final String message;
  final String safeAction;
  final List<String> learningObjectives;
  final String nextNodeId;
  final FeedbackTone? tone;

  /// Menandai bahwa feedback ini memicu tombol "Putar Ulang Momen ↺"
  /// kembali ke node [ChoiceNode] sebagai siklus edukatif yang disengaja (`EC-012`).
  final bool isIntentionalRewind;

  /// Teks singkat terkurasi untuk pembaca pemula (Schema v2, opsional).
  final String? shortText;

  /// Daftar varian teks kondisional berbasis flag sesi in-memory (Schema v2, opsional).
  final List<StoryTextVariant> variants;

  /// Mengembalikan [shortText] saat [preferShort] bernilai `true` dan tersedia, atau [message].
  String textFor(bool preferShort) =>
      (preferShort && shortText != null) ? shortText! : message;

  /// Mengembalikan daftar satu elemen tak dapat diubah berisi [nextNodeId] sebagai lanjutan atau target putar ulang.
  @override
  List<String> get outgoingNodeIds => List<String>.unmodifiable([nextNodeId]);
}

@immutable
final class EmotionStickerNode extends StoryNode {
  /// Membuat node mini-game tempel stiker emosi dengan daftar [stickers],
  /// [learningObjectives], serta konfigurasi opsional Schema v2 ([maxSelect], [notSure], [responses]).
  EmotionStickerNode({
    required super.nodeId,
    required this.prompt,
    required this.targetCharacterId,
    required List<EmotionStickerOption> stickers,
    required this.nextNodeId,
    required List<String> learningObjectives,
    this.shortText,
    this.maxSelect = 1,
    this.notSure,
    this.responses,
    super.assetId,
    super.allowCycle,
    super.heartWeather,
    super.activeSpeaker,
    List<String> setFlags = const <String>[],
  }) : stickers = List<EmotionStickerOption>.unmodifiable(stickers),
       learningObjectives = List<String>.unmodifiable(learningObjectives),
       super(
         type: StoryNodeType.emotionSticker,
         setFlags: List<String>.unmodifiable(setFlags),
       );

  final String prompt;
  final String targetCharacterId;
  final List<EmotionStickerOption> stickers;
  final String nextNodeId;
  final List<String> learningObjectives;

  /// Teks singkat terkurasi untuk pembaca pemula (Schema v2, opsional).
  final String? shortText;

  /// Jumlah maksimal stiker emosi yang boleh dipilih anak sekaligus (`1` atau `2`, bawaan `1`).
  final int maxSelect;

  /// Opsi "aku belum tahu" opsional pada papan stiker emosi (Schema v2).
  final EmotionNotSureOption? notSure;

  /// Respons terstruktur untuk pilihan tunggal, pasangan, dan belum tahu (Schema v2).
  final EmotionResponsesConfig? responses;

  /// Mengembalikan [shortText] saat [preferShort] bernilai `true` dan tersedia, atau [prompt].
  String textFor(bool preferShort) =>
      (preferShort && shortText != null) ? shortText! : prompt;

  /// Mengembalikan daftar satu elemen tak dapat diubah berisi [nextNodeId] setelah aktivitas stiker emosi selesai.
  @override
  List<String> get outgoingNodeIds => List<String>.unmodifiable([nextNodeId]);
}

@immutable
final class ClueHuntNode extends StoryNode {
  /// Membuat node mini-game cari petunjuk dengan daftar [clues], batas minimum [requiredCluesCount], dan [learningObjectives] tak dapat diubah.
  ClueHuntNode({
    required super.nodeId,
    required this.prompt,
    required List<ClueHuntItem> clues,
    required this.requiredCluesCount,
    required this.meterResultLabel,
    required this.nextNodeId,
    required List<String> learningObjectives,
    this.shortText,
    super.assetId,
    super.allowCycle,
    super.heartWeather,
    super.activeSpeaker,
    List<String> setFlags = const <String>[],
  }) : clues = List<ClueHuntItem>.unmodifiable(clues),
       learningObjectives = List<String>.unmodifiable(learningObjectives),
       super(
         type: StoryNodeType.clueHunt,
         setFlags: List<String>.unmodifiable(setFlags),
       );

  final String prompt;
  final List<ClueHuntItem> clues;
  final int requiredCluesCount;
  final String meterResultLabel;
  final String nextNodeId;
  final List<String> learningObjectives;

  /// Teks singkat terkurasi untuk pembaca pemula (Schema v2, opsional).
  final String? shortText;

  /// Mengembalikan [shortText] saat [preferShort] bernilai `true` dan tersedia, atau [prompt].
  String textFor(bool preferShort) =>
      (preferShort && shortText != null) ? shortText! : prompt;

  /// Mengembalikan daftar satu elemen tak dapat diubah berisi [nextNodeId] setelah seluruh petunjuk ditemukan.
  @override
  List<String> get outgoingNodeIds => List<String>.unmodifiable([nextNodeId]);
}

@immutable
final class SentenceBuilderNode extends StoryNode {
  /// Membuat node mini-game rakit kalimat berani dengan balok [blocks] dan [learningObjectives] tak dapat diubah.
  SentenceBuilderNode({
    required super.nodeId,
    required this.prompt,
    required this.targetCharacterId,
    required List<SentenceBlockItem> blocks,
    required this.completedSentence,
    required this.adultReply,
    required this.nextNodeId,
    required List<String> learningObjectives,
    this.shortText,
    super.assetId,
    super.allowCycle,
    super.heartWeather,
    super.activeSpeaker,
    List<String> setFlags = const <String>[],
  }) : blocks = List<SentenceBlockItem>.unmodifiable(blocks),
       learningObjectives = List<String>.unmodifiable(learningObjectives),
       super(
         type: StoryNodeType.sentenceBuilder,
         setFlags: List<String>.unmodifiable(setFlags),
       );

  final String prompt;
  final String targetCharacterId;
  final List<SentenceBlockItem> blocks;
  final String completedSentence;
  final String adultReply;
  final String nextNodeId;
  final List<String> learningObjectives;

  /// Teks singkat terkurasi untuk pembaca pemula (Schema v2, opsional).
  final String? shortText;

  /// Mengembalikan [shortText] saat [preferShort] bernilai `true` dan tersedia, atau [prompt].
  String textFor(bool preferShort) =>
      (preferShort && shortText != null) ? shortText! : prompt;

  /// Mengembalikan daftar satu elemen tak dapat diubah berisi [nextNodeId] setelah kalimat selesai dirakit.
  @override
  List<String> get outgoingNodeIds => List<String>.unmodifiable([nextNodeId]);
}

@immutable
final class ReflectionNode extends StoryNode {
  /// Membuat node refleksi akhir episode dengan daftar [options] dan [learningObjectives] tak dapat diubah.
  ReflectionNode({
    required super.nodeId,
    required this.prompt,
    required this.required,
    required List<ReflectionOption> options,
    required this.acknowledgementMessage,
    required List<String> learningObjectives,
    required this.nextNodeId,
    this.shortText,
    super.assetId,
    super.allowCycle,
    super.heartWeather,
    super.activeSpeaker,
    List<String> setFlags = const <String>[],
  }) : options = List<ReflectionOption>.unmodifiable(options),
       learningObjectives = List<String>.unmodifiable(learningObjectives),
       super(
         type: StoryNodeType.reflection,
         setFlags: List<String>.unmodifiable(setFlags),
       );

  final String prompt;
  final bool required;
  final List<ReflectionOption> options;
  final String acknowledgementMessage;
  final List<String> learningObjectives;
  final String nextNodeId;

  /// Teks singkat terkurasi untuk pembaca pemula (Schema v2, opsional).
  final String? shortText;

  /// Mengembalikan [shortText] saat [preferShort] bernilai `true` dan tersedia, atau [prompt].
  String textFor(bool preferShort) =>
      (preferShort && shortText != null) ? shortText! : prompt;

  /// Mengembalikan daftar satu elemen tak dapat diubah berisi [nextNodeId] yang mengarah ke node penutup episode.
  @override
  List<String> get outgoingNodeIds => List<String>.unmodifiable([nextNodeId]);
}

@immutable
final class EndingNode extends StoryNode {
  /// Membuat node penutup episode berisi poin ringkasan [summaryPoints], kalimat bantuan, data reward, dan [learningObjectives] tak dapat diubah.
  EndingNode({
    required super.nodeId,
    required this.title,
    required List<String> summaryPoints,
    required this.helpExampleSentence,
    required this.rewardId,
    required this.rewardTitle,
    required List<String> learningObjectives,
    super.assetId,
    super.allowCycle,
    super.heartWeather,
    super.activeSpeaker,
    List<String> setFlags = const <String>[],
  }) : summaryPoints = List<String>.unmodifiable(summaryPoints),
       learningObjectives = List<String>.unmodifiable(learningObjectives),
       super(
         type: StoryNodeType.ending,
         setFlags: List<String>.unmodifiable(setFlags),
       );

  final String title;
  final List<String> summaryPoints;
  final String helpExampleSentence;
  final String rewardId;
  final String rewardTitle;
  final List<String> learningObjectives;

  /// Mengembalikan daftar kosong karena [EndingNode] adalah titik akhir alur episode.
  @override
  List<String> get outgoingNodeIds => const <String>[];
}
