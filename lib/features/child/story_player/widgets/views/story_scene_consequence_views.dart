import 'package:flutter/material.dart';

import '../../../../../app/theme/app_theme.dart';
import '../../../../../core/theme/stage_tokens.dart';
import '../../../../../core/widgets/child_illustrations.dart';
import '../../../../../core/widgets/game_ui.dart';
import '../../../../../game_engine/models/story_node.dart';
import '../grade_ui_config.dart';
import 'comic_speech_bubble.dart';

/// Tampilan adegan naratif linear yang memadukan panggung ilustrasi karakter,
/// balon dialog komik, tombol Kacamata Empati & Jurus Upstander opsional pada
/// adegan konflik, serta tombol lanjut opsional ke bagian cerita berikutnya.
class StorySceneView extends StatelessWidget {
  /// Membuat tampilan adegan cerita untuk `StorySceneNode` beserta aktor
  /// panggung, Cuaca Hati, status transisi, mode `compact`, kontrol tampilnya
  /// tombol aksi utama `showPrimaryAction`, callback Kacamata Empati opsional
  /// [onOpenEmpathyLens], callback Jurus Upstander opsional
  /// [onOpenUpstanderActions], dan callback lanjut.
  const StorySceneView({
    super.key,
    required this.node,
    required this.actors,
    required this.heartWeather,
    required this.isTransitioning,
    required this.reducedMotion,
    required this.onNext,
    this.compact = false,
    this.showPrimaryAction = true,
    this.preferShortText = false,
    this.sessionFlags = const <String>{},
    this.prominentUpstanderTrigger = false,
    this.upstanderProminence,
    this.onOpenEmpathyLens,
    this.onOpenUpstanderActions,
  });

  final StorySceneNode node;
  final List<StageActor> actors;
  final HeartWeather heartWeather;
  final bool isTransitioning;
  final bool reducedMotion;
  final VoidCallback onNext;
  final bool compact;
  final bool showPrimaryAction;
  final bool preferShortText;
  final Set<String> sessionFlags;
  final bool prominentUpstanderTrigger;
  final UpstanderProminence? upstanderProminence;
  final VoidCallback? onOpenEmpathyLens;
  final VoidCallback? onOpenUpstanderActions;

  /// Membangun kartu ilustrasi adegan, `ComicSpeechBubble` berkunci unik per
  /// node, tombol *"Lihat Perasaan Teman"* saat [onOpenEmpathyLens] tersedia,
  /// tombol *"Apa yang Bisa Kamu Lakukan?"* saat [onOpenUpstanderActions]
  /// tersedia sesuai tingkat [upstanderProminence], serta tombol utama `Lanjut`
  /// bila `showPrimaryAction` aktif.
  @override
  Widget build(BuildContext context) {
    final effectiveProminence =
        upstanderProminence ??
        (prominentUpstanderTrigger
            ? UpstanderProminence.prominent
            : UpstanderProminence.normal);
    final isProminentUpstander =
        effectiveProminence == UpstanderProminence.prominent;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SceneIllustrationCard(
          assetId: node.assetId,
          speaker: node.speaker,
          characters: node.characters,
          actors: actors,
          heartWeather: heartWeather,
          reducedMotion: reducedMotion,
          compact: compact,
        ),
        SizedBox(height: compact ? 6 : 10),
        ComicSpeechBubble(
          key: ValueKey<String>('bubble_${node.nodeId}'),
          nodeId: node.nodeId,
          speaker: node.speaker,
          text: node.text,
          shortText: node.shortText,
          variants: node.variants,
          sessionFlags: sessionFlags,
          preferShortText: preferShortText,
          reducedMotion: reducedMotion,
          compact: compact,
        ),
        if (isProminentUpstander && onOpenUpstanderActions != null) ...[
          SizedBox(height: compact ? 8 : 12),
          _UpstanderTriggerButton(
            onPressed: onOpenUpstanderActions!,
            prominence: UpstanderProminence.prominent,
          ),
        ],
        if (onOpenEmpathyLens != null) ...[
          SizedBox(height: compact ? 8 : 12),
          _EmpathyLensTriggerButton(onPressed: onOpenEmpathyLens!),
        ],
        if (!isProminentUpstander && onOpenUpstanderActions != null) ...[
          SizedBox(height: compact ? 8 : 10),
          _UpstanderTriggerButton(
            onPressed: onOpenUpstanderActions!,
            prominence: effectiveProminence,
          ),
        ],
        if (showPrimaryAction) ...[
          const SizedBox(height: 18),
          GameButton(
            key: const Key('story_scene_next_button'),
            label: 'Lanjut',
            icon: Icons.arrow_forward_rounded,
            variant: GameButtonVariant.primary,
            reducedMotion: reducedMotion,
            onPressed: isTransitioning ? null : onNext,
          ),
        ],
      ],
    );
  }
}

/// Tampilan dampak pilihan anak yang menampilkan **Polaroid POV Card**
/// (*Point of View* karakter terdampak dengan ilustrasi, narasi sudut pandang,
/// dan pesan reflektif empatik), `ComicSpeechBubble` berlabel `Dampak
/// Pilihanmu` (beserta tombol audio VO), tombol Kacamata Empati opsional pada
/// node konflik, dan tombol opsional menuju pesan belajar.
class StoryConsequenceView extends StatelessWidget {
  /// Membuat tampilan konsekuensi untuk `ConsequenceNode` beserta aktor
  /// panggung, Cuaca Hati, status transisi, mode `compact`, kontrol tampilnya
  /// tombol aksi utama `showPrimaryAction`, callback Kacamata Empati opsional
  /// [onOpenEmpathyLens], dan callback lanjut.
  const StoryConsequenceView({
    super.key,
    required this.node,
    required this.actors,
    required this.heartWeather,
    required this.isTransitioning,
    required this.reducedMotion,
    required this.onNext,
    this.compact = false,
    this.showPrimaryAction = true,
    this.preferShortText = false,
    this.sessionFlags = const <String>{},
    this.onOpenEmpathyLens,
  });

  final ConsequenceNode node;
  final List<StageActor> actors;
  final HeartWeather heartWeather;
  final bool isTransitioning;
  final bool reducedMotion;
  final VoidCallback onNext;
  final bool compact;
  final bool showPrimaryAction;
  final bool preferShortText;
  final Set<String> sessionFlags;
  final VoidCallback? onOpenEmpathyLens;

  /// Menentukan apakah konsekuensi saat ini merupakan dampak negatif
  /// berdasarkan Cuaca Hati ([HeartWeather.rainy] atau [HeartWeather.cloudy]).
  bool get _isNegativeImpact =>
      heartWeather == HeartWeather.rainy || heartWeather == HeartWeather.cloudy;

  /// Menentukan karakter utama yang sudut pandangnya ditampilkan pada
  /// [PolaroidPovCard] beserta ekspresi emosinya.
  ({
    StoryCharacterId character,
    CharacterExpression expression,
    String displayName,
  })
  _resolvePovActor() {
    // Jika dampak negatif, prioritaskan sudut pandang Bima (teman terdampak)
    // agar anak berlatih empati pada perasaan korban tanpa membenarkan ejekan.
    if (_isNegativeImpact) {
      for (final actor in actors) {
        if (actor.character == StoryCharacterId.bima) {
          return (
            character: StoryCharacterId.bima,
            expression: CharacterExpression.sedih,
            displayName: 'Bima',
          );
        }
      }
      return (
        character: StoryCharacterId.bima,
        expression: CharacterExpression.sedih,
        displayName: 'Bima',
      );
    }

    // Dampak positif: cocokkan activeSpeaker atau aktor utama pada panggung.
    final active = node.activeSpeaker;
    if (active == ActiveSpeaker.buSari) {
      return (
        character: StoryCharacterId.buSari,
        expression: CharacterExpression.suportif,
        displayName: 'Bu Sari',
      );
    }
    if (active == ActiveSpeaker.lala) {
      return (
        character: StoryCharacterId.lala,
        expression: CharacterExpression.suportif,
        displayName: 'Lala',
      );
    }
    for (final actor in actors) {
      if (actor.character == StoryCharacterId.bima) {
        return (
          character: StoryCharacterId.bima,
          expression: CharacterExpression.senang,
          displayName: 'Bima',
        );
      }
    }
    return (
      character: StoryCharacterId.bima,
      expression: CharacterExpression.senang,
      displayName: 'Bima',
    );
  }

  /// Membangun kartu foto **Polaroid POV** beranimasi cetak perlahan,
  /// `ComicSpeechBubble` dengan lencana `Dampak Pilihanmu`, tombol *"Lihat
  /// Perasaan Teman"* saat [onOpenEmpathyLens] tersedia, dan tombol sekunder
  /// `Lihat Pesan Belajar` bila `showPrimaryAction` aktif.
  @override
  Widget build(BuildContext context) {
    final pov = _resolvePovActor();
    final resolvedText = resolveVariantText(
      baseText: node.text,
      baseShortText: node.shortText,
      variants: node.variants,
      sessionFlags: sessionFlags,
      preferShort: preferShortText,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PolaroidPovCard(
          key: ValueKey<String>('polaroid_pov_${node.nodeId}'),
          povCharacterName: pov.displayName,
          consequenceText: resolvedText,
          isNegativeImpact: _isNegativeImpact,
          compact: compact,
          reducedMotion: reducedMotion,
          illustration: CartoonCharacterPortrait(
            character: pov.character,
            expression: pov.expression,
            size: compact ? 104 : 138,
            fullBodyStage: true,
            showLabel: false,
            reducedMotion: reducedMotion,
          ),
        ),
        SizedBox(height: compact ? 8 : 12),
        ComicSpeechBubble(
          key: ValueKey<String>('bubble_${node.nodeId}'),
          nodeId: node.nodeId,
          speaker: node.speaker,
          text: node.text,
          shortText: node.shortText,
          variants: node.variants,
          sessionFlags: sessionFlags,
          preferShortText: preferShortText,
          badgeText: 'Dampak Pilihanmu',
          reducedMotion: reducedMotion,
          compact: compact,
        ),
        if (onOpenEmpathyLens != null) ...[
          SizedBox(height: compact ? 8 : 12),
          _EmpathyLensTriggerButton(onPressed: onOpenEmpathyLens!),
        ],
        if (showPrimaryAction) ...[
          const SizedBox(height: 18),
          GameButton(
            key: const Key('story_consequence_next_button'),
            label: 'Lihat Pesan Belajar',
            icon: Icons.lightbulb_outline_rounded,
            variant: GameButtonVariant.secondary,
            reducedMotion: reducedMotion,
            onPressed: isTransitioning ? null : onNext,
          ),
        ],
      ],
    );
  }
}

/// Tombol interaktif **"Lihat Perasaan Teman"** (Kacamata Empati) berwarna
/// `AppColors.primary` bertarget sentuh minimal `48 dp` yang muncul khusus
/// pada adegan konflik cerita.
class _EmpathyLensTriggerButton extends StatelessWidget {
  /// Membuat tombol pembuka Kacamata Empati dengan callback [onPressed].
  const _EmpathyLensTriggerButton({required this.onPressed});

  final VoidCallback onPressed;

  /// Membangun tombol berikon kacamata/penglihatan empati dengan latar kertas
  /// lembut yang ramah skala teks `1,5×`.
  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      key: const Key('story_empathy_lens_button'),
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.primary,
        backgroundColor: AppColors.primarySoft,
        side: const BorderSide(color: AppColors.primary, width: 1.6),
        minimumSize: const Size(
          AppMetrics.minTouchTarget,
          AppMetrics.minTouchTarget,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      child: const Row(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.visibility_rounded, size: 20),
          SizedBox(width: 8),
          Flexible(
            child: Text(
              'Lihat Perasaan Teman',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }
}

/// Tombol pemicu **"Apa yang Bisa Kamu Lakukan?"** (*Jurus Upstander*)
/// berwarna hangat `AppColors.helpAccent` dengan 3 tingkat penonjolan
/// ([UpstanderProminence.normal] `>= 64 dp`, [UpstanderProminence.medium]
/// `>= 68 dp`, dan [UpstanderProminence.prominent] `>= 76 dp`).
class _UpstanderTriggerButton extends StatelessWidget {
  /// Membuat tombol pembuka lembar kartu Jurus Upstander dengan callback
  /// [onPressed] dan tingkat penonjolan [prominence] (bawaan
  /// [UpstanderProminence.normal]).
  const _UpstanderTriggerButton({
    required this.onPressed,
    this.prominence = UpstanderProminence.normal,
  });

  final VoidCallback onPressed;
  final UpstanderProminence prominence;

  /// Membangun tombol pemicu Jurus Upstander yang kontras tinggi, selaras
  /// token `StageRadii`/`StageTypography`/`StageShadows`, dan bebas overflow
  /// pada `TextScaler 1,5×`.
  @override
  Widget build(BuildContext context) {
    if (prominence == UpstanderProminence.prominent) {
      return DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(StageRadii.r20),
          boxShadow: StageShadows.pill(
            AppColors.helpAccent.withValues(alpha: 0.34),
          ),
        ),
        child: FilledButton(
          key: const Key('story_upstander_button'),
          onPressed: onPressed,
          style: FilledButton.styleFrom(
            foregroundColor: StageColors.cardWhite,
            backgroundColor: AppColors.helpAccent,
            minimumSize: const Size(StageRadii.minTouchTarget, 76),
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(StageRadii.r20),
              side: const BorderSide(color: StageColors.sunYellow, width: 2.2),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.shield_rounded, size: 24),
              const SizedBox(width: 10),
              Flexible(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Apa yang Bisa Kamu Lakukan?',
                      style: StageTypography.headline(
                        fontSize: 16,
                        color: StageColors.cardWhite,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Pilih jurus pembela teman',
                      style: StageTypography.body(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: StageColors.cardWhite,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (prominence == UpstanderProminence.medium) {
      return DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(StageRadii.r20),
          boxShadow: StageShadows.pill(
            AppColors.helpAccent.withValues(alpha: 0.22),
          ),
        ),
        child: OutlinedButton(
          key: const Key('story_upstander_button'),
          onPressed: onPressed,
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.helpAccent,
            backgroundColor: AppColors.helpSoft,
            side: const BorderSide(color: AppColors.helpAccent, width: 2.2),
            minimumSize: const Size(StageRadii.minTouchTarget, 68),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(StageRadii.r20),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.shield_rounded, size: 22),
              const SizedBox(width: 10),
              Flexible(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Apa yang Bisa Kamu Lakukan?',
                      style: StageTypography.headline(
                        fontSize: 15.5,
                        color: AppColors.helpAccent,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Coba langkah aman',
                      style: StageTypography.body(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: StageColors.ink,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }

    return OutlinedButton(
      key: const Key('story_upstander_button'),
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.helpAccent,
        backgroundColor: AppColors.helpSoft,
        side: const BorderSide(color: AppColors.helpAccent, width: 1.8),
        minimumSize: const Size(
          AppMetrics.minTouchTarget,
          AppMetrics.minTouchTarget,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      child: const Row(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.shield_rounded, size: 20),
          SizedBox(width: 8),
          Flexible(
            child: Text(
              'Apa yang Bisa Kamu Lakukan?',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }
}
