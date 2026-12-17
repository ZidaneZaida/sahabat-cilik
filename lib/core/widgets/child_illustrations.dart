import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers/app_providers.dart';
import '../../app/theme/app_theme.dart';
import '../../game_engine/models/story_node.dart';
import '../assets/app_assets.dart';
import 'game_ui.dart';

export '../assets/app_assets.dart' show CharacterExpression, StoryCharacterId;

/// Metadata tampilan avatar lokal anak (100% vektor/ikon lokal tanpa gambar remote).
final class AvatarVisual {
  const AvatarVisual({
    required this.id,
    required this.label,
    required this.icon,
    required this.backgroundColor,
    required this.foregroundColor,
  });

  final String id;
  final String label;
  final IconData icon;
  final Color backgroundColor;
  final Color foregroundColor;

  static const List<AvatarVisual> all = <AvatarVisual>[
    AvatarVisual(
      id: 'avatar_01',
      label: 'Bintang Ceria',
      icon: Icons.star_rounded,
      backgroundColor: Color(0xFFE7F0FB),
      foregroundColor: AppColors.primary,
    ),
    AvatarVisual(
      id: 'avatar_02',
      label: 'Pelangi Hangat',
      icon: Icons.wb_sunny_rounded,
      backgroundColor: Color(0xFFFFF2E2),
      foregroundColor: AppColors.helpAccent,
    ),
    AvatarVisual(
      id: 'avatar_03',
      label: 'Daun Ramah',
      icon: Icons.eco_rounded,
      backgroundColor: Color(0xFFE5F5F1),
      foregroundColor: AppColors.secondary,
    ),
    AvatarVisual(
      id: 'avatar_04',
      label: 'Awan Tenang',
      icon: Icons.cloud_rounded,
      backgroundColor: Color(0xFFEAF2FA),
      foregroundColor: Color(0xFF1E5288),
    ),
    AvatarVisual(
      id: 'avatar_05',
      label: 'Buku Pintar',
      icon: Icons.menu_book_rounded,
      backgroundColor: Color(0xFFF2ECF9),
      foregroundColor: Color(0xFF5B328A),
    ),
    AvatarVisual(
      id: 'avatar_06',
      label: 'Sahabat Peduli',
      icon: Icons.favorite_rounded,
      backgroundColor: Color(0xFFFDECEF),
      foregroundColor: Color(0xFFA62644),
    ),
  ];

  static AvatarVisual byId(String id) {
    for (final item in all) {
      if (item.id == id) return item;
    }
    return all.first;
  }
}

/// Lencana avatar bulat dengan *semantics* aksesibel.
class AvatarBadge extends StatelessWidget {
  const AvatarBadge({super.key, required this.avatarId, this.size = 56});

  final String avatarId;
  final double size;

  @override
  Widget build(BuildContext context) {
    final visual = AvatarVisual.byId(avatarId);
    return Semantics(
      label: 'Avatar ${visual.label}',
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: visual.backgroundColor,
          shape: BoxShape.circle,
          border: Border.all(color: visual.foregroundColor, width: 2.2),
          boxShadow: [
            BoxShadow(
              color: visual.foregroundColor.withValues(alpha: 0.2),
              offset: const Offset(0, 3),
              blurRadius: 0,
            ),
          ],
        ),
        child: Icon(
          visual.icon,
          size: size * 0.54,
          color: visual.foregroundColor,
        ),
      ),
    );
  }
}

/// Satu aktor karakter di atas panggung adegan.
@immutable
final class StageActor {
  const StageActor({
    required this.character,
    required this.expression,
    this.isSpeaking = false,
  });

  final StoryCharacterId character;
  final CharacterExpression expression;
  final bool isSpeaking;
}

/// Menentukan `HeartWeather` efektif untuk setiap node (mengutamakan field JSON `heartWeather`).
HeartWeather resolveHeartWeatherForNode(StoryNode node) {
  if (node.heartWeather != null) return node.heartWeather!;
  return switch (node) {
    IntroNode() => HeartWeather.partlySunny,
    StorySceneNode() =>
      node.nodeId.contains('sc02') ? HeartWeather.cloudy : HeartWeather.rainy,
    EmotionStickerNode() => HeartWeather.rainy,
    ClueHuntNode() => HeartWeather.rainy,
    ChoiceNode() => HeartWeather.cloudy,
    ConsequenceNode() => HeartWeather.cloudy,
    FeedbackNode(:final tone) =>
      tone == FeedbackTone.supportive
          ? HeartWeather.partlySunny
          : HeartWeather.rainy,
    SentenceBuilderNode() => HeartWeather.partlySunny,
    ReflectionNode() => HeartWeather.rainbow,
    EndingNode() => HeartWeather.rainbow,
  };
}

/// Menentukan jajaran karakter, ekspresi wajah kartun, dan sorotan (`activeSpeaker`)
/// untuk tiap node Episode 01 (`v2`) termasuk 3 tipe node interaktif baru.
List<StageActor> resolveStageCastForNode(StoryNode node) {
  final id = node.nodeId;
  final spotlight = StoryCharacterId.fromActiveSpeaker(node.activeSpeaker);

  List<StageActor> applySpotlight(List<StageActor> base) {
    if (spotlight == null) return base;
    return base
        .map(
          (a) => StageActor(
            character: a.character,
            expression: a.expression,
            isSpeaking: a.character == spotlight,
          ),
        )
        .toList(growable: false);
  }

  switch (node) {
    case IntroNode():
      return applySpotlight(const <StageActor>[
        StageActor(
          character: StoryCharacterId.bima,
          expression: CharacterExpression.senang,
        ),
        StageActor(
          character: StoryCharacterId.lala,
          expression: CharacterExpression.suportif,
        ),
        StageActor(
          character: StoryCharacterId.buSari,
          expression: CharacterExpression.suportif,
        ),
      ]);

    case StorySceneNode():
      final chars = node.characters
          .map(StoryCharacterId.tryFromKey)
          .whereType<StoryCharacterId>()
          .toList(growable: false);
      final effectiveChars = chars.isNotEmpty
          ? chars
          : const <StoryCharacterId>[
              StoryCharacterId.bima,
              StoryCharacterId.riko,
              StoryCharacterId.lala,
            ];
      final isSetupScene = id.contains('story_setup');
      return applySpotlight(
        effectiveChars
            .map((c) {
              final expr = switch (c) {
                StoryCharacterId.bima =>
                  isSetupScene
                      ? CharacterExpression.senang
                      : CharacterExpression.sedih,
                StoryCharacterId.riko => CharacterExpression.mengejek,
                StoryCharacterId.dito => CharacterExpression.ragu,
                // Pada adegan pembuka (`story_setup`) Lala tersenyum hangat; selama
                // konflik/ejekan berlangsung Lala tampil prihatin/empatik.
                StoryCharacterId.lala =>
                  isSetupScene
                      ? CharacterExpression.senang
                      : CharacterExpression.khawatir,
                StoryCharacterId.buSari => CharacterExpression.suportif,
              };
              return StageActor(character: c, expression: expr);
            })
            .toList(growable: false),
      );

    case EmotionStickerNode():
      return applySpotlight(const <StageActor>[
        StageActor(
          character: StoryCharacterId.bima,
          expression: CharacterExpression.sedih,
          isSpeaking: true,
        ),
        StageActor(
          character: StoryCharacterId.lala,
          expression: CharacterExpression.khawatir,
        ),
      ]);

    case ClueHuntNode():
      return applySpotlight(const <StageActor>[
        StageActor(
          character: StoryCharacterId.bima,
          expression: CharacterExpression.sedih,
        ),
        StageActor(
          character: StoryCharacterId.riko,
          expression: CharacterExpression.mengejek,
        ),
        StageActor(
          character: StoryCharacterId.lala,
          expression: CharacterExpression.serius,
          isSpeaking: true,
        ),
      ]);

    case SentenceBuilderNode():
      return applySpotlight(const <StageActor>[
        StageActor(
          character: StoryCharacterId.buSari,
          expression: CharacterExpression.suportif,
          isSpeaking: true,
        ),
        StageActor(
          character: StoryCharacterId.lala,
          expression: CharacterExpression.senang,
        ),
        StageActor(
          character: StoryCharacterId.bima,
          expression: CharacterExpression.lega,
        ),
      ]);

    case ChoiceNode():
      return applySpotlight(const <StageActor>[
        StageActor(
          character: StoryCharacterId.bima,
          expression: CharacterExpression.sedih,
        ),
        StageActor(
          character: StoryCharacterId.riko,
          expression: CharacterExpression.mengejek,
        ),
        StageActor(
          character: StoryCharacterId.dito,
          expression: CharacterExpression.ragu,
        ),
        StageActor(
          character: StoryCharacterId.lala,
          expression: CharacterExpression.khawatir,
          isSpeaking: true,
        ),
      ]);

    case ConsequenceNode():
      final speakerChar = StoryCharacterId.tryFromKey(node.speaker);
      // Konsekuensi ikut tertawa dengan sorotan Riko (mis. ep01_g46_con01_a):
      // tampilkan Riko mengejek (tersorot) & Bima sedih agar sebab-akibat visual akurat.
      if (spotlight == StoryCharacterId.riko && id.contains('con01_a')) {
        return applySpotlight(const <StageActor>[
          StageActor(
            character: StoryCharacterId.riko,
            expression: CharacterExpression.mengejek,
            isSpeaking: true,
          ),
          StageActor(
            character: StoryCharacterId.bima,
            expression: CharacterExpression.sedih,
          ),
        ]);
      }
      // Opsi C kelas 4-6 (menunggu aman lalu berencana lapor): anak belum menghampiri Bima,
      // sehingga Lala tampil suportif sementara Bima masih sedih (membedakan dengan Opsi D).
      if (id.contains('g46') && id.contains('con01_c')) {
        return applySpotlight(const <StageActor>[
          StageActor(
            character: StoryCharacterId.lala,
            expression: CharacterExpression.suportif,
            isSpeaking: true,
          ),
          StageActor(
            character: StoryCharacterId.bima,
            expression: CharacterExpression.sedih,
          ),
        ]);
      }
      if (node.heartWeather == HeartWeather.partlySunny ||
          id.contains('con01_c') ||
          id.contains('con01_d') ||
          (id.contains('con01_b') && id.contains('g13'))) {
        if (id.contains('g13') && id.contains('con01_c')) {
          return applySpotlight(const <StageActor>[
            StageActor(
              character: StoryCharacterId.buSari,
              expression: CharacterExpression.suportif,
              isSpeaking: true,
            ),
            StageActor(
              character: StoryCharacterId.lala,
              expression: CharacterExpression.senang,
            ),
            StageActor(
              character: StoryCharacterId.bima,
              expression: CharacterExpression.lega,
            ),
          ]);
        }
        return applySpotlight(const <StageActor>[
          StageActor(
            character: StoryCharacterId.lala,
            expression: CharacterExpression.suportif,
            isSpeaking: true,
          ),
          StageActor(
            character: StoryCharacterId.bima,
            expression: CharacterExpression.lega,
          ),
        ]);
      }
      if (id.contains('g46') && id.contains('con01_b')) {
        return applySpotlight(const <StageActor>[
          StageActor(
            character: StoryCharacterId.riko,
            expression: CharacterExpression.terkejut,
            isSpeaking: true,
          ),
          StageActor(
            character: StoryCharacterId.lala,
            expression: CharacterExpression.khawatir,
          ),
        ]);
      }
      return applySpotlight(<StageActor>[
        StageActor(
          character: speakerChar ?? StoryCharacterId.lala,
          expression: CharacterExpression.serius,
          isSpeaking: true,
        ),
        const StageActor(
          character: StoryCharacterId.bima,
          expression: CharacterExpression.sedih,
        ),
      ]);

    case FeedbackNode():
      final supportive = node.tone == FeedbackTone.supportive;
      return applySpotlight(<StageActor>[
        StageActor(
          character: spotlight ?? StoryCharacterId.lala,
          expression: supportive
              ? CharacterExpression.suportif
              : CharacterExpression.serius,
          isSpeaking: true,
        ),
        StageActor(
          character: StoryCharacterId.bima,
          expression: supportive
              ? CharacterExpression.senang
              : CharacterExpression.sedih,
        ),
      ]);

    case ReflectionNode():
      return applySpotlight(const <StageActor>[
        StageActor(
          character: StoryCharacterId.buSari,
          expression: CharacterExpression.suportif,
          isSpeaking: true,
        ),
        StageActor(
          character: StoryCharacterId.lala,
          expression: CharacterExpression.senang,
        ),
      ]);

    case EndingNode():
      return applySpotlight(const <StageActor>[
        StageActor(
          character: StoryCharacterId.bima,
          expression: CharacterExpression.senang,
          isSpeaking: true,
        ),
        StageActor(
          character: StoryCharacterId.lala,
          expression: CharacterExpression.senang,
        ),
        StageActor(
          character: StoryCharacterId.buSari,
          expression: CharacterExpression.suportif,
        ),
      ]);
  }
}

/// Sprite karakter ilustrasi AI *knees-up* berdiri menapak dasar panggung
/// (`Alignment.bottomCenter`, `BoxFit.contain`, bayangan tanah lembut) dengan:
/// - Sorotan (*spotlight*) membesar lembut & cahaya latar emas saat [isSpeaking] aktif,
/// - Peredupan halus saat karakter lain sedang berbicara ([dimmed]),
/// - Transisi ekspresi halus (`AnimatedSwitcher` + *gentle bounce*) serta animasi
///   *idle* bernapas yang patuh `ambientAnimationsEnabledProvider` & `reducedMotion`,
/// - *Fallback* otomatis ke ilustrasi vektor `_CartoonCharacterPainter` via
///   `errorBuilder` bila aset gagal dimuat (`EC-013`).
class CartoonCharacterPortrait extends ConsumerStatefulWidget {
  const CartoonCharacterPortrait({
    super.key,
    required this.character,
    required this.expression,
    this.size = 152,
    this.isSpeaking = false,
    this.dimmed = false,
    this.showLabel = true,
    this.fullBodyStage = true,
    @visibleForTesting this.overrideAssetPath,
    this.reducedMotion = false,
  });

  final StoryCharacterId character;
  final CharacterExpression expression;

  /// Tinggi sprite berdiri (untuk `fullBodyStage: true`) atau diameter lingkaran
  /// (untuk `fullBodyStage: false`).
  final double size;
  final bool isSpeaking;
  final bool dimmed;
  final bool showLabel;
  final bool fullBodyStage;
  @visibleForTesting
  final String? overrideAssetPath;
  final bool reducedMotion;

  @override
  ConsumerState<CartoonCharacterPortrait> createState() =>
      _CartoonCharacterPortraitState();
}

class _CartoonCharacterPortraitState
    extends ConsumerState<CartoonCharacterPortrait>
    with SingleTickerProviderStateMixin {
  late final AnimationController _idleController;

  @override
  void initState() {
    super.initState();
    _idleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncIdleFromContext();
  }

  @override
  void didUpdateWidget(covariant CartoonCharacterPortrait oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.reducedMotion != widget.reducedMotion) {
      _syncIdleFromContext();
    }
  }

  @override
  void dispose() {
    _idleController.dispose();
    super.dispose();
  }

  void _syncIdleFromContext() {
    final ambientEnabled = ref.read(ambientAnimationsEnabledProvider);
    final disableAnim = shouldReduceMotion(
      context,
      reducedMotion: widget.reducedMotion,
    );
    final shouldIdle = ambientEnabled && !disableAnim;
    if (shouldIdle) {
      if (!_idleController.isAnimating) {
        _idleController.repeat(reverse: true);
      }
    } else {
      if (_idleController.isAnimating) {
        _idleController.stop();
      }
      if (_idleController.value != 0.0) {
        _idleController.value = 0.0;
      }
    }
  }

  Widget _buildVectorFallback(double fallbackSize) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Container(
        key: ValueKey<String>('fallback_${widget.character.name}'),
        width: fallbackSize,
        height: fallbackSize,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: AppColors.surface,
          border: Border.all(
            color: widget.isSpeaking
                ? AppColors.goldBorder
                : widget.character.accentColor,
            width: widget.isSpeaking ? 3.2 : 2.2,
          ),
          boxShadow: [
            BoxShadow(
              color: widget.character.accentColor.withValues(alpha: 0.22),
              offset: const Offset(0, 4),
              blurRadius: 0,
            ),
          ],
        ),
        child: ClipOval(
          child: CustomPaint(
            painter: _CartoonCharacterPainter(
              character: widget.character,
              expression: widget.expression,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSpriteVisual(String assetPath, bool disableAnim) {
    final spriteHeight = widget.size;
    final shadowWidth = (spriteHeight * 0.54).clamp(48.0, 120.0);

    if (!widget.fullBodyStage) {
      return Container(
        width: spriteHeight,
        height: spriteHeight,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: AppColors.surface,
          border: Border.all(
            color: widget.isSpeaking
                ? AppColors.goldBorder
                : widget.character.accentColor,
            width: widget.isSpeaking ? 3.2 : 2.2,
          ),
          boxShadow: [
            if (widget.isSpeaking)
              BoxShadow(
                color: AppColors.goldBright.withValues(alpha: 0.65),
                blurRadius: 14,
                spreadRadius: 3,
              ),
          ],
        ),
        child: ClipOval(
          child: Image.asset(
            assetPath,
            fit: BoxFit.cover,
            alignment: Alignment.topCenter,
            filterQuality: FilterQuality.medium,
            gaplessPlayback: true,
            excludeFromSemantics: true,
            errorBuilder: (context, error, stackTrace) => CustomPaint(
              key: ValueKey<String>('fallback_${widget.character.name}'),
              painter: _CartoonCharacterPainter(
                character: widget.character,
                expression: widget.expression,
              ),
            ),
          ),
        ),
      );
    }

    return SizedBox(
      height: spriteHeight,
      child: Stack(
        alignment: Alignment.bottomCenter,
        clipBehavior: Clip.none,
        children: [
          // Cahaya sorotan lembut di belakang pembicara aktif.
          if (widget.isSpeaking)
            Positioned(
              bottom: 6,
              child: IgnorePointer(
                child: Container(
                  width: spriteHeight * 0.72,
                  height: spriteHeight * 0.72,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: <Color>[
                        AppColors.goldBright.withValues(alpha: 0.42),
                        AppColors.goldBright.withValues(alpha: 0.0),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          // Bayangan tanah lembut menapak dasar panggung.
          Positioned(
            bottom: 0,
            child: IgnorePointer(
              child: Container(
                width: shadowWidth,
                height: 12,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(999),
                  color: Colors.black.withValues(
                    alpha: widget.isSpeaking ? 0.28 : 0.20,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.16),
                      blurRadius: 8,
                      spreadRadius: 1,
                    ),
                  ],
                ),
              ),
            ),
          ),
          // Sprite PNG *knees-up* berdiri menapak dasar (`Alignment.bottomCenter`).
          // Non-positioned agar aman baik di dalam `Row > Expanded` maupun `Wrap`.
          Padding(
            padding: const EdgeInsets.only(bottom: 3),
            child: AnimatedSwitcher(
              duration: disableAnim
                  ? Duration.zero
                  : const Duration(milliseconds: 220),
              child: Image.asset(
                assetPath,
                key: ValueKey<String>(assetPath),
                height: spriteHeight - 3,
                fit: BoxFit.contain,
                alignment: Alignment.bottomCenter,
                filterQuality: FilterQuality.medium,
                gaplessPlayback: true,
                excludeFromSemantics: true,
                errorBuilder: (context, error, stackTrace) => Align(
                  alignment: Alignment.bottomCenter,
                  child: _buildVectorFallback(
                    (spriteHeight * 0.62).clamp(54.0, 96.0),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<bool>(ambientAnimationsEnabledProvider, (_, _) {
      if (mounted) _syncIdleFromContext();
    });
    final ambientEnabled = ref.watch(ambientAnimationsEnabledProvider);
    final disableAnim = shouldReduceMotion(
      context,
      reducedMotion: widget.reducedMotion,
    );
    final shouldIdle = ambientEnabled && !disableAnim;

    final assetPath =
        widget.overrideAssetPath ??
        AppAssets.characterSprite(widget.character, widget.expression);
    // Kunci cukup pada karakter (bukan ekspresi) agar perubahan ekspresi
    // benar-benar melakukan crossfade mulus melalui AnimatedSwitcher di dalam.
    final animKey = ValueKey<String>('char_${widget.character.name}');
    final spotlightScale = widget.isSpeaking
        ? 1.07
        : (widget.dimmed ? 0.94 : 1.0);
    final targetOpacity = widget.dimmed ? 0.78 : 1.0;

    final portraitCore = Padding(
      padding: const EdgeInsets.only(top: 6),
      child: AnimatedOpacity(
        opacity: targetOpacity,
        duration: disableAnim
            ? Duration.zero
            : const Duration(milliseconds: 220),
        child: AnimatedScale(
          scale: spotlightScale,
          alignment: Alignment.bottomCenter,
          duration: disableAnim
              ? Duration.zero
              : const Duration(milliseconds: 240),
          curve: Curves.easeOutBack,
          child: AnimatedBuilder(
            animation: _idleController,
            builder: (context, child) {
              final dy = shouldIdle
                  ? math.sin(_idleController.value * math.pi) *
                        (widget.isSpeaking ? -3.5 : -1.8)
                  : 0.0;
              return Transform.translate(offset: Offset(0, dy), child: child);
            },
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildSpriteVisual(assetPath, disableAnim),
                if (widget.showLabel) ...[
                  const SizedBox(height: 4),
                  ExcludeSemantics(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: widget.isSpeaking
                            ? widget.character.accentColor
                            : AppColors.surface.withValues(alpha: 0.96),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: widget.isSpeaking
                              ? AppColors.goldBright
                              : widget.character.accentColor,
                          width: widget.isSpeaking ? 1.8 : 1.4,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.16),
                            offset: const Offset(0, 2),
                            blurRadius: 4,
                          ),
                        ],
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          widget.character.displayName,
                          maxLines: 1,
                          style: TextStyle(
                            color: widget.isSpeaking
                                ? Colors.white
                                : AppColors.textPrimary,
                            fontWeight: FontWeight.w800,
                            fontSize: 12.5,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );

    final speakingSuffix = widget.isSpeaking ? ', sedang berbicara' : '';
    return Semantics(
      label:
          'Karakter ${widget.character.displayName} berekspresi ${widget.expression.label}$speakingSuffix',
      child: disableAnim
          ? portraitCore
          : TweenAnimationBuilder<double>(
              key: animKey,
              tween: Tween<double>(begin: 0.0, end: 1.0),
              duration: const Duration(milliseconds: 260),
              curve: Curves.easeOutBack,
              builder: (context, value, child) {
                final dy = (1.0 - value.clamp(0.0, 1.0)) * 8.0;
                return Transform.translate(
                  offset: Offset(0, dy),
                  child: Opacity(opacity: value.clamp(0.0, 1.0), child: child),
                );
              },
              child: portraitCore,
            ),
    );
  }
}

/// Gambar lencana penghargaan lokal (`badge_ep01_sahabat_peduli.png`)
/// dengan efek kilau lembut & *fallback* aman `EC-013`.
class RewardBadgeImage extends StatelessWidget {
  const RewardBadgeImage({
    super.key,
    this.badgeId = 'badge_ep01_sahabat_peduli',
    this.size = 104,
    @visibleForTesting this.overrideAssetPath,
    this.semanticLabel = 'Lencana Sahabat Peduli',
    this.excludeSemantics = false,
  });

  final String? badgeId;
  final double size;
  @visibleForTesting
  final String? overrideAssetPath;
  final String semanticLabel;
  final bool excludeSemantics;

  @override
  Widget build(BuildContext context) {
    final path = overrideAssetPath ?? AppAssets.rewardBadge(badgeId);
    final imageWidget = SizedBox(
      width: size,
      height: size,
      child: Image.asset(
        path,
        fit: BoxFit.contain,
        filterQuality: FilterQuality.medium,
        gaplessPlayback: true,
        excludeFromSemantics: true,
        errorBuilder: (context, error, stackTrace) => Container(
          key: const Key('reward_badge_fallback'),
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.surface,
            border: Border.all(color: AppColors.goldText, width: 3.0),
          ),
          child: Icon(
            Icons.workspace_premium_rounded,
            size: size * 0.56,
            color: AppColors.goldText,
          ),
        ),
      ),
    );

    if (excludeSemantics) {
      return ExcludeSemantics(child: imageWidget);
    }
    return Semantics(image: true, label: semanticLabel, child: imageWidget);
  }
}

class _CartoonCharacterPainter extends CustomPainter {
  const _CartoonCharacterPainter({
    required this.character,
    required this.expression,
  });

  final StoryCharacterId character;
  final CharacterExpression expression;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w * 0.5;

    final bgColor = switch (character) {
      StoryCharacterId.bima => const Color(0xFFE3F1FF),
      StoryCharacterId.lala => const Color(0xFFE0F7F1),
      StoryCharacterId.riko => const Color(0xFFFFEFE0),
      StoryCharacterId.dito => const Color(0xFFF0E8FA),
      StoryCharacterId.buSari => const Color(0xFFE3F5EC),
    };
    canvas.drawRect(Offset.zero & size, Paint()..color = bgColor);

    final skinColor = switch (character) {
      StoryCharacterId.bima => const Color(0xFFF3C59B),
      StoryCharacterId.lala => const Color(0xFFF7CFA9),
      StoryCharacterId.riko => const Color(0xFFE8B589),
      StoryCharacterId.dito => const Color(0xFFF1C79E),
      StoryCharacterId.buSari => const Color(0xFFF2C69C),
    };
    final hairColor = switch (character) {
      StoryCharacterId.bima => const Color(0xFF2B221E),
      StoryCharacterId.lala => const Color(0xFF33241D),
      StoryCharacterId.riko => const Color(0xFF231F20),
      StoryCharacterId.dito => const Color(0xFF3A2C24),
      StoryCharacterId.buSari => const Color(0xFF0F6B5D),
    };

    final isTeacher = character == StoryCharacterId.buSari;
    final shirtPaint = Paint()
      ..color = isTeacher ? const Color(0xFF157A6E) : Colors.white;
    final shoulderRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.14, h * 0.72, w * 0.72, h * 0.34),
      Radius.circular(w * 0.24),
    );
    canvas.drawRRect(shoulderRect, shirtPaint);
    canvas.drawRRect(
      shoulderRect,
      Paint()
        ..color = isTeacher ? const Color(0xFF0A4D43) : const Color(0xFFD0D9E6)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );

    if (!isTeacher) {
      final tiePaint = Paint()..color = const Color(0xFFC82829);
      final tiePath = Path()
        ..moveTo(cx - w * 0.06, h * 0.74)
        ..lineTo(cx + w * 0.06, h * 0.74)
        ..lineTo(cx + w * 0.04, h * 0.96)
        ..lineTo(cx, h * 1.0)
        ..lineTo(cx - w * 0.04, h * 0.96)
        ..close();
      canvas.drawPath(tiePath, tiePaint);
    } else {
      final hijabBody = Path()
        ..moveTo(w * 0.19, h * 0.45)
        ..quadraticBezierTo(w * 0.15, h * 0.78, w * 0.22, h * 0.95)
        ..quadraticBezierTo(cx, h * 1.02, w * 0.78, h * 0.95)
        ..quadraticBezierTo(w * 0.85, h * 0.78, w * 0.81, h * 0.45)
        ..close();
      canvas.drawPath(hijabBody, Paint()..color = const Color(0xFF1C8B7B));
    }

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(cx, h * 0.72),
          width: w * 0.18,
          height: h * 0.14,
        ),
        Radius.circular(w * 0.06),
      ),
      Paint()..color = skinColor,
    );

    if (character == StoryCharacterId.lala) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(cx, h * 0.48),
            width: w * 0.66,
            height: h * 0.56,
          ),
          Radius.circular(w * 0.28),
        ),
        Paint()..color = hairColor,
      );
    } else if (isTeacher) {
      canvas.drawCircle(
        Offset(cx, h * 0.46),
        w * 0.34,
        Paint()..color = const Color(0xFF1C8B7B),
      );
    }

    if (!isTeacher) {
      final earPaint = Paint()..color = skinColor;
      canvas.drawCircle(Offset(cx - w * 0.25, h * 0.49), w * 0.065, earPaint);
      canvas.drawCircle(Offset(cx + w * 0.25, h * 0.49), w * 0.065, earPaint);
    }

    final faceCenter = Offset(cx, h * 0.47);
    canvas.drawOval(
      Rect.fromCenter(center: faceCenter, width: w * 0.51, height: h * 0.49),
      Paint()..color = skinColor,
    );

    _drawHairOrHijabFront(canvas, size, hairColor);

    final blushAlpha =
        (expression == CharacterExpression.senang ||
            expression == CharacterExpression.suportif ||
            expression == CharacterExpression.lega)
        ? 0.34
        : 0.18;
    final blushPaint = Paint()
      ..color = const Color(0xFFE86A6A).withValues(alpha: blushAlpha);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx - w * 0.14, h * 0.55),
        width: w * 0.10,
        height: h * 0.055,
      ),
      blushPaint,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx + w * 0.14, h * 0.55),
        width: w * 0.10,
        height: h * 0.055,
      ),
      blushPaint,
    );

    _drawExpression(canvas, size);

    if (character == StoryCharacterId.dito || isTeacher) {
      final glassPaint = Paint()
        ..color = isTeacher ? const Color(0xFF7A4B00) : const Color(0xFF3E4E68)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8;
      canvas.drawCircle(
        Offset(cx - w * 0.095, h * 0.48),
        w * 0.072,
        glassPaint,
      );
      canvas.drawCircle(
        Offset(cx + w * 0.095, h * 0.48),
        w * 0.072,
        glassPaint,
      );
      canvas.drawLine(
        Offset(cx - w * 0.023, h * 0.48),
        Offset(cx + w * 0.023, h * 0.48),
        glassPaint,
      );
    }
  }

  void _drawHairOrHijabFront(Canvas canvas, Size size, Color hairColor) {
    final w = size.width;
    final h = size.height;
    final cx = w * 0.5;
    final paint = Paint()..color = hairColor;

    switch (character) {
      case StoryCharacterId.bima:
        final path = Path()
          ..moveTo(cx - w * 0.26, h * 0.42)
          ..quadraticBezierTo(cx - w * 0.28, h * 0.20, cx, h * 0.19)
          ..quadraticBezierTo(cx + w * 0.28, h * 0.20, cx + w * 0.26, h * 0.42)
          ..quadraticBezierTo(cx + w * 0.10, h * 0.30, cx - w * 0.06, h * 0.35)
          ..quadraticBezierTo(cx - w * 0.18, h * 0.34, cx - w * 0.26, h * 0.42)
          ..close();
        canvas.drawPath(path, paint);

      case StoryCharacterId.lala:
        final path = Path()
          ..moveTo(cx - w * 0.26, h * 0.41)
          ..quadraticBezierTo(cx - w * 0.26, h * 0.20, cx, h * 0.19)
          ..quadraticBezierTo(cx + w * 0.26, h * 0.20, cx + w * 0.26, h * 0.41)
          ..quadraticBezierTo(cx, h * 0.32, cx - w * 0.26, h * 0.41)
          ..close();
        canvas.drawPath(path, paint);
        final clipPaint = Paint()..color = AppColors.goldBright;
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset(cx - w * 0.20, h * 0.33),
              width: w * 0.09,
              height: h * 0.045,
            ),
            const Radius.circular(4),
          ),
          clipPaint,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset(cx + w * 0.20, h * 0.33),
              width: w * 0.09,
              height: h * 0.045,
            ),
            const Radius.circular(4),
          ),
          clipPaint,
        );

      case StoryCharacterId.riko:
        final path = Path()
          ..moveTo(cx - w * 0.26, h * 0.42)
          ..lineTo(cx - w * 0.25, h * 0.26)
          ..lineTo(cx - w * 0.14, h * 0.16)
          ..lineTo(cx - w * 0.04, h * 0.24)
          ..lineTo(cx + w * 0.05, h * 0.14)
          ..lineTo(cx + w * 0.16, h * 0.24)
          ..lineTo(cx + w * 0.26, h * 0.23)
          ..lineTo(cx + w * 0.26, h * 0.42)
          ..quadraticBezierTo(cx, h * 0.31, cx - w * 0.26, h * 0.42)
          ..close();
        canvas.drawPath(path, paint);

      case StoryCharacterId.dito:
        final path = Path()
          ..moveTo(cx - w * 0.26, h * 0.42)
          ..quadraticBezierTo(cx - w * 0.27, h * 0.19, cx, h * 0.20)
          ..quadraticBezierTo(cx + w * 0.27, h * 0.19, cx + w * 0.26, h * 0.42)
          ..quadraticBezierTo(cx + w * 0.14, h * 0.31, cx, h * 0.36)
          ..quadraticBezierTo(cx - w * 0.14, h * 0.31, cx - w * 0.26, h * 0.42)
          ..close();
        canvas.drawPath(path, paint);

      case StoryCharacterId.buSari:
        final hijabTop = Path()
          ..moveTo(cx - w * 0.26, h * 0.43)
          ..quadraticBezierTo(cx - w * 0.25, h * 0.20, cx, h * 0.19)
          ..quadraticBezierTo(cx + w * 0.25, h * 0.20, cx + w * 0.26, h * 0.43)
          ..quadraticBezierTo(cx, h * 0.28, cx - w * 0.26, h * 0.43)
          ..close();
        canvas.drawPath(hijabTop, Paint()..color = const Color(0xFF0F6B5D));
    }
  }

  void _drawExpression(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w * 0.5;
    final leftEye = Offset(cx - w * 0.095, h * 0.48);
    final rightEye = Offset(cx + w * 0.095, h * 0.48);

    final strokeDark = Paint()
      ..color = const Color(0xFF1F2430)
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.8, w * 0.025)
      ..strokeCap = StrokeCap.round;

    final fillDark = Paint()..color = const Color(0xFF1F2430);
    final eyeShine = Paint()..color = Colors.white;

    if (expression == CharacterExpression.senang ||
        expression == CharacterExpression.lega) {
      final leftArc = Path()
        ..moveTo(leftEye.dx - w * 0.04, leftEye.dy + h * 0.008)
        ..quadraticBezierTo(
          leftEye.dx,
          leftEye.dy - h * 0.032,
          leftEye.dx + w * 0.04,
          leftEye.dy + h * 0.008,
        );
      final rightArc = Path()
        ..moveTo(rightEye.dx - w * 0.04, rightEye.dy + h * 0.008)
        ..quadraticBezierTo(
          rightEye.dx,
          rightEye.dy - h * 0.032,
          rightEye.dx + w * 0.04,
          rightEye.dy + h * 0.008,
        );
      canvas.drawPath(leftArc, strokeDark);
      canvas.drawPath(rightArc, strokeDark);
    } else {
      final pupilShiftX = expression == CharacterExpression.mengejek
          ? w * 0.015
          : (expression == CharacterExpression.ragu ? -w * 0.014 : 0.0);
      final eyeR = w * 0.034;
      canvas.drawCircle(leftEye + Offset(pupilShiftX, 0), eyeR, fillDark);
      canvas.drawCircle(rightEye + Offset(pupilShiftX, 0), eyeR, fillDark);
      canvas.drawCircle(
        leftEye + Offset(pupilShiftX - eyeR * 0.3, -eyeR * 0.3),
        eyeR * 0.35,
        eyeShine,
      );
      canvas.drawCircle(
        rightEye + Offset(pupilShiftX - eyeR * 0.3, -eyeR * 0.3),
        eyeR * 0.35,
        eyeShine,
      );
    }

    switch (expression) {
      case CharacterExpression.sedih:
      case CharacterExpression.khawatir:
        canvas.drawLine(
          Offset(leftEye.dx - w * 0.045, leftEye.dy - h * 0.055),
          Offset(leftEye.dx + w * 0.035, leftEye.dy - h * 0.075),
          strokeDark,
        );
        canvas.drawLine(
          Offset(rightEye.dx - w * 0.035, rightEye.dy - h * 0.075),
          Offset(rightEye.dx + w * 0.045, rightEye.dy - h * 0.055),
          strokeDark,
        );
      case CharacterExpression.mengejek:
        canvas.drawLine(
          Offset(leftEye.dx - w * 0.045, leftEye.dy - h * 0.078),
          Offset(leftEye.dx + w * 0.04, leftEye.dy - h * 0.055),
          strokeDark,
        );
        canvas.drawLine(
          Offset(rightEye.dx - w * 0.04, rightEye.dy - h * 0.058),
          Offset(rightEye.dx + w * 0.045, rightEye.dy - h * 0.088),
          strokeDark,
        );
      case CharacterExpression.ragu:
        canvas.drawLine(
          Offset(leftEye.dx - w * 0.04, leftEye.dy - h * 0.065),
          Offset(leftEye.dx + w * 0.04, leftEye.dy - h * 0.065),
          strokeDark,
        );
        canvas.drawLine(
          Offset(rightEye.dx - w * 0.04, rightEye.dy - h * 0.078),
          Offset(rightEye.dx + w * 0.04, rightEye.dy - h * 0.062),
          strokeDark,
        );
      case CharacterExpression.serius:
      case CharacterExpression.terkejut:
        canvas.drawLine(
          Offset(leftEye.dx - w * 0.045, leftEye.dy - h * 0.064),
          Offset(leftEye.dx + w * 0.04, leftEye.dy - h * 0.056),
          strokeDark,
        );
        canvas.drawLine(
          Offset(rightEye.dx - w * 0.04, rightEye.dy - h * 0.056),
          Offset(rightEye.dx + w * 0.045, rightEye.dy - h * 0.064),
          strokeDark,
        );
      case CharacterExpression.senang:
      case CharacterExpression.lega:
      case CharacterExpression.suportif:
        canvas.drawLine(
          Offset(leftEye.dx - w * 0.04, leftEye.dy - h * 0.072),
          Offset(leftEye.dx + w * 0.04, leftEye.dy - h * 0.076),
          strokeDark,
        );
        canvas.drawLine(
          Offset(rightEye.dx - w * 0.04, rightEye.dy - h * 0.076),
          Offset(rightEye.dx + w * 0.04, rightEye.dy - h * 0.072),
          strokeDark,
        );
    }

    final mouthY = h * 0.595;
    switch (expression) {
      case CharacterExpression.senang:
      case CharacterExpression.suportif:
        final smile = Path()
          ..moveTo(cx - w * 0.075, mouthY - h * 0.01)
          ..quadraticBezierTo(
            cx,
            mouthY + h * 0.065,
            cx + w * 0.075,
            mouthY - h * 0.01,
          );
        canvas.drawPath(smile, strokeDark);
      case CharacterExpression.lega:
        final calmSmile = Path()
          ..moveTo(cx - w * 0.06, mouthY)
          ..quadraticBezierTo(cx, mouthY + h * 0.042, cx + w * 0.06, mouthY);
        canvas.drawPath(calmSmile, strokeDark);
      case CharacterExpression.sedih:
        final frown = Path()
          ..moveTo(cx - w * 0.065, mouthY + h * 0.032)
          ..quadraticBezierTo(
            cx,
            mouthY - h * 0.028,
            cx + w * 0.065,
            mouthY + h * 0.032,
          );
        canvas.drawPath(frown, strokeDark);
        canvas.drawCircle(
          Offset(leftEye.dx - w * 0.01, leftEye.dy + h * 0.055),
          w * 0.022,
          Paint()..color = const Color(0xFF56B4E9),
        );
      case CharacterExpression.khawatir:
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(cx, mouthY + h * 0.015),
            width: w * 0.07,
            height: h * 0.048,
          ),
          strokeDark,
        );
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(cx + w * 0.19, h * 0.42),
            width: w * 0.035,
            height: h * 0.055,
          ),
          Paint()..color = const Color(0xFF69C0F5),
        );
      case CharacterExpression.mengejek:
        final smirk = Path()
          ..moveTo(cx - w * 0.055, mouthY + h * 0.015)
          ..quadraticBezierTo(
            cx + w * 0.02,
            mouthY + h * 0.028,
            cx + w * 0.075,
            mouthY - h * 0.015,
          );
        canvas.drawPath(smirk, strokeDark);
      case CharacterExpression.ragu:
        final unsure = Path()
          ..moveTo(cx - w * 0.055, mouthY + h * 0.012)
          ..quadraticBezierTo(
            cx,
            mouthY - h * 0.008,
            cx + w * 0.055,
            mouthY + h * 0.016,
          );
        canvas.drawPath(unsure, strokeDark);
      case CharacterExpression.serius:
        canvas.drawLine(
          Offset(cx - w * 0.055, mouthY + h * 0.012),
          Offset(cx + w * 0.055, mouthY + h * 0.012),
          strokeDark,
        );
      case CharacterExpression.terkejut:
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(cx, mouthY + h * 0.018),
            width: w * 0.068,
            height: h * 0.058,
          ),
          strokeDark,
        );
    }

    if (expression == CharacterExpression.senang ||
        expression == CharacterExpression.suportif) {
      final sparklePaint = Paint()..color = AppColors.goldBright;
      canvas.drawCircle(Offset(w * 0.84, h * 0.22), w * 0.032, sparklePaint);
      canvas.drawCircle(Offset(w * 0.16, h * 0.24), w * 0.022, sparklePaint);
    }
  }

  @override
  bool shouldRepaint(covariant _CartoonCharacterPainter oldDelegate) =>
      oldDelegate.character != character ||
      oldDelegate.expression != expression;
}

/// Panggung ilustrasi latar sekolah AI penuh (`bg_*.jpg`) + lapisan color grading
/// **Cuaca Hati** + *scrim* WCAG AA + jajaran sprite karakter *knees-up* berdiri
/// menapak dasar panggung dengan sorotan pembicara aktif & *fallback* `EC-013`.
class SceneIllustrationCard extends StatelessWidget {
  const SceneIllustrationCard({
    super.key,
    required this.assetId,
    this.speaker,
    this.characters = const <String>[],
    this.actors,
    this.heartWeather = HeartWeather.partlySunny,
    this.reducedMotion = false,
    this.compact = false,
    @visibleForTesting this.overrideBackgroundAssetPath,
    this.overlay,
  });

  final String? assetId;
  final String? speaker;
  final List<String> characters;
  final List<StageActor>? actors;
  final HeartWeather heartWeather;
  final bool reducedMotion;
  final bool compact;
  @visibleForTesting
  final String? overrideBackgroundAssetPath;
  final Widget? overlay;

  String get _locationLabel {
    final normalized = assetId?.trim().toLowerCase();
    if (normalized != null &&
        (normalized == 'bg_perpustakaan' ||
            normalized == 'bg_library' ||
            normalized.contains('perpustakaan'))) {
      return 'Perpustakaan Sekolah';
    }
    if (normalized != null &&
        (normalized == 'bg_taman_bermain' ||
            normalized == 'bg_playground' ||
            normalized.contains('taman_bermain'))) {
      return 'Taman Bermain';
    }
    return switch (assetId) {
      'bg_school_yard' || 'halaman_sekolah' => 'Halaman Sekolah',
      'bg_school_corridor' || 'koridor_sekolah' => 'Koridor Sekolah',
      'bg_teacher_room' || 'ruang_guru' => 'Ruang Guru',
      _ => 'Sekolah Sahabat Cilik',
    };
  }

  IconData get _locationIcon {
    final normalized = assetId?.trim().toLowerCase();
    if (normalized != null &&
        (normalized == 'bg_perpustakaan' ||
            normalized == 'bg_library' ||
            normalized.contains('perpustakaan'))) {
      return Icons.local_library_rounded;
    }
    if (normalized != null &&
        (normalized == 'bg_taman_bermain' ||
            normalized == 'bg_playground' ||
            normalized.contains('taman_bermain'))) {
      return Icons.park_rounded;
    }
    return switch (assetId) {
      'bg_school_yard' || 'halaman_sekolah' => Icons.park_rounded,
      'bg_school_corridor' || 'koridor_sekolah' => Icons.school_rounded,
      'bg_teacher_room' || 'ruang_guru' => Icons.meeting_room_rounded,
      _ => Icons.location_city_rounded,
    };
  }

  /// Menentukan fokus potongan (*crop alignment*) panel cerita *papercraft*
  /// agar menampilkan sudut latar yang berbeda dari lapisan atmosfer penuh
  /// `AtmosphericStageLayer` dan tidak mengulang foto identik.
  Alignment get _papercraftCropAlignment => switch (assetId) {
    'bg_school_yard' || 'halaman_sekolah' => const Alignment(0.0, 0.78),
    'bg_school_corridor' || 'koridor_sekolah' => const Alignment(0.28, 0.62),
    'bg_teacher_room' || 'ruang_guru' => const Alignment(-0.24, 0.52),
    _ => const Alignment(0.0, 0.72),
  };

  /// Menentukan warna *wash* cuaca tipis (`alpha <= 0.10`) dari token
  /// `AppColors` agar ilustrasi panel tetap hangat dan terang tanpa scrim
  /// gelap berlapis kedua.
  Color _weatherWashColor() {
    return switch (heartWeather) {
      HeartWeather.rainy => AppColors.primaryDark.withValues(alpha: 0.10),
      HeartWeather.cloudy => AppColors.textSecondary.withValues(alpha: 0.08),
      HeartWeather.partlySunny => AppColors.goldBright.withValues(alpha: 0.08),
      HeartWeather.rainbow => AppColors.goldBright.withValues(alpha: 0.06),
    };
  }

  /// Menyusun daftar aktor panggung yang ditampilkan di atas panel cerita
  /// berdasarkan properti `actors`, `characters`, atau `speaker`.
  List<StageActor> _resolveActors() {
    if (actors != null && actors!.isNotEmpty) {
      return actors!;
    }
    final parsedChars = characters
        .map(StoryCharacterId.tryFromKey)
        .whereType<StoryCharacterId>()
        .toList(growable: false);
    if (parsedChars.isNotEmpty) {
      return parsedChars
          .map(
            (c) => StageActor(
              character: c,
              expression: CharacterExpression.senang,
            ),
          )
          .toList(growable: false);
    }
    final speakerChar = StoryCharacterId.tryFromKey(speaker);
    if (speakerChar != null) {
      return <StageActor>[
        StageActor(
          character: speakerChar,
          expression: CharacterExpression.suportif,
          isSpeaking: true,
        ),
      ];
    }
    return const <StageActor>[
      StageActor(
        character: StoryCharacterId.bima,
        expression: CharacterExpression.senang,
      ),
      StageActor(
        character: StoryCharacterId.lala,
        expression: CharacterExpression.suportif,
      ),
    ];
  }

  /// Membangun panel cerita bergaya *papercraft* / *paper cut-out* dengan
  /// bingkai ganda (`AppColors.border` di luar dan matras `AppColors.surface`
  /// di dalam, radius `26`), potongan ilustrasi berfokus berbeda (`cacheWidth`
  /// `600`), *wash* cuaca tipis (`alpha <= 0.10`), pijakan kertas hangat, dan
  /// karakter yang berdiri menonjol di atas panel.
  @override
  Widget build(BuildContext context) {
    final stageActors = _resolveActors();
    final hasAnySpeaker = stageActors.any((a) => a.isSpeaking);
    final bgPath =
        overrideBackgroundAssetPath ?? AppAssets.backgroundForAssetId(assetId);
    final viewportSize = MediaQuery.sizeOf(context);
    final isShortViewport = viewportSize.height <= 430;
    final isCompactMode = compact || isShortViewport;

    return Semantics(
      label: 'Panggung ilustrasi latar $_locationLabel',
      child: LayoutBuilder(
        builder: (context, constraints) {
          final maxW = constraints.maxWidth.isFinite
              ? constraints.maxWidth
              : viewportSize.width;
          final isWide = maxW >= 540;
          final baseSpriteH = isCompactMode
              ? (stageActors.length >= 4 ? 104.0 : 122.0)
              : (isWide
                    ? (stageActors.length >= 4 ? 168.0 : 196.0)
                    : (stageActors.length >= 4 ? 136.0 : 162.0));

          return Container(
            width: double.infinity,
            padding: EdgeInsets.all(isCompactMode ? 4 : 5),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(26),
              border: Border.all(color: AppColors.border, width: 2.0),
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: AppColors.textPrimary.withValues(alpha: 0.12),
                  offset: const Offset(0, 7),
                  blurRadius: 16,
                  spreadRadius: -2,
                ),
                BoxShadow(
                  color: AppColors.primaryDark.withValues(alpha: 0.08),
                  offset: const Offset(0, 3),
                  blurRadius: 0,
                ),
              ],
            ),
            child: ClipRRect(
              key: const Key('scene_papercraft_window'),
              borderRadius: BorderRadius.circular(21),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(21),
                  border: Border.all(color: AppColors.surface, width: 1.5),
                ),
                child: Stack(
                  children: [
                    // 1. Potongan ilustrasi latar berfokus berbeda (`cacheWidth: 600`) + fallback EC-013.
                    Positioned.fill(
                      child: Transform.scale(
                        scale: 1.18,
                        alignment: _papercraftCropAlignment,
                        child: Image.asset(
                          bgPath,
                          key: ValueKey<String>('papercraft_panel_$bgPath'),
                          cacheWidth: 600,
                          fit: BoxFit.cover,
                          alignment: _papercraftCropAlignment,
                          filterQuality: FilterQuality.medium,
                          gaplessPlayback: true,
                          excludeFromSemantics: true,
                          errorBuilder: (context, error, stackTrace) =>
                              CustomPaint(
                                key: const Key('scene_background_fallback'),
                                painter: _DetailedSchoolStagePainter(
                                  assetId: assetId,
                                  heartWeather: heartWeather,
                                ),
                              ),
                        ),
                      ),
                    ),

                    // 2. Wash cuaca tipis (alpha <= 0.10) + lapisan pijakan kertas papercraft.
                    Positioned.fill(
                      child: IgnorePointer(
                        child: ColoredBox(
                          color: _weatherWashColor(),
                          child: CustomPaint(
                            painter: _PapercraftStageOverlayPainter(
                              heartWeather: heartWeather,
                            ),
                          ),
                        ),
                      ),
                    ),

                    // 3. Lencana lokasi, jajaran karakter menonjol di atas panel, & overlay mekanik.
                    Padding(
                      padding: EdgeInsets.fromLTRB(
                        isCompactMode ? 10 : 14,
                        isCompactMode ? 8 : 12,
                        isCompactMode ? 10 : 14,
                        isCompactMode ? 8 : 12,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: isCompactMode ? 10 : 12,
                              vertical: isCompactMode ? 5 : 6,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: AppColors.border,
                                width: 1.5,
                              ),
                              boxShadow: <BoxShadow>[
                                BoxShadow(
                                  color: AppColors.textPrimary.withValues(
                                    alpha: 0.10,
                                  ),
                                  offset: const Offset(0, 2),
                                  blurRadius: 5,
                                ),
                              ],
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  _locationIcon,
                                  size: 16,
                                  color: AppColors.primary,
                                ),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    _locationLabel,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: AppColors.textPrimary,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          SizedBox(height: isCompactMode ? 8 : 16),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: stageActors
                                .map((actor) {
                                  return Expanded(
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 2,
                                      ),
                                      child: CartoonCharacterPortrait(
                                        character: actor.character,
                                        expression: actor.expression,
                                        size: baseSpriteH,
                                        isSpeaking: actor.isSpeaking,
                                        dimmed:
                                            hasAnySpeaker && !actor.isSpeaking,
                                        reducedMotion: reducedMotion,
                                      ),
                                    ),
                                  );
                                })
                                .toList(growable: false),
                          ),
                          if (overlay != null) ...[
                            SizedBox(height: isCompactMode ? 8 : 12),
                            overlay!,
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Pelukis lapisan *papercraft* pada [SceneIllustrationCard] yang menambahkan
/// pijakan potongan kertas melengkung hangat di dasar panggung agar karakter
/// terasa ditempel di atas panel buku cerita.
class _PapercraftStageOverlayPainter extends CustomPainter {
  /// Membuat pelukis lapisan *papercraft* yang menyesuaikan aksen warna dengan
  /// [heartWeather] aktif.
  const _PapercraftStageOverlayPainter({required this.heartWeather});

  final HeartWeather heartWeather;

  /// Melukis dua lapis pijakan kertas melengkung hangat di bagian bawah panel
  /// untuk memberi kedalaman *paper cut-out* tanpa menutupi karakter.
  @override
  void paint(Canvas canvas, Size size) {
    // 1. Pijakan kertas belakang yang lembut untuk memberi kedalaman cut-out.
    final backShelf = Path()
      ..moveTo(0, size.height * 0.78)
      ..quadraticBezierTo(
        size.width * 0.30,
        size.height * 0.71,
        size.width * 0.62,
        size.height * 0.76,
      )
      ..quadraticBezierTo(
        size.width * 0.84,
        size.height * 0.80,
        size.width,
        size.height * 0.74,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    final shelfTint = switch (heartWeather) {
      HeartWeather.rainy => AppColors.surfaceSoft.withValues(alpha: 0.72),
      HeartWeather.cloudy => AppColors.surfaceSoft.withValues(alpha: 0.76),
      HeartWeather.partlySunny => AppColors.meadowBottom.withValues(
        alpha: 0.82,
      ),
      HeartWeather.rainbow => AppColors.goldSoft.withValues(alpha: 0.84),
    };
    canvas.drawPath(backShelf, Paint()..color = shelfTint);

    // 2. Pijakan kertas depan berwarna krem hangat buku cerita + garis tepi tipis.
    final frontShelf = Path()
      ..moveTo(0, size.height * 0.84)
      ..quadraticBezierTo(
        size.width * 0.35,
        size.height * 0.79,
        size.width * 0.70,
        size.height * 0.85,
      )
      ..quadraticBezierTo(
        size.width * 0.88,
        size.height * 0.88,
        size.width,
        size.height * 0.83,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    canvas.drawPath(
      frontShelf,
      Paint()..color = AppColors.background.withValues(alpha: 0.90),
    );
    canvas.drawPath(
      frontShelf,
      Paint()
        ..color = AppColors.surface.withValues(alpha: 0.92)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );
  }

  /// Menentukan apakah lapisan *papercraft* perlu dilukis ulang ketika
  /// [heartWeather] berubah.
  @override
  bool shouldRepaint(covariant _PapercraftStageOverlayPainter oldDelegate) =>
      oldDelegate.heartWeather != heartWeather;
}

class _DetailedSchoolStagePainter extends CustomPainter {
  const _DetailedSchoolStagePainter({
    required this.assetId,
    required this.heartWeather,
  });

  final String? assetId;
  final HeartWeather heartWeather;

  @override
  void paint(Canvas canvas, Size size) {
    switch (assetId?.trim().toLowerCase()) {
      case 'bg_school_corridor':
      case 'koridor_sekolah':
      case 'bg_koridor_sekolah':
        _paintCorridor(canvas, size);
      case 'bg_teacher_room':
      case 'ruang_guru':
      case 'bg_ruang_guru':
        _paintTeacherRoom(canvas, size);
      case 'bg_school_yard':
      case 'halaman_sekolah':
      case 'bg_halaman_sekolah':
      default:
        _paintSchoolYard(canvas, size);
    }
  }

  void _paintSchoolYard(Canvas canvas, Size size) {
    final skyRect = Offset.zero & size;
    final skyColors = switch (heartWeather) {
      HeartWeather.rainy => const <Color>[Color(0xFF9EBAD4), Color(0xFFD5E2EE)],
      HeartWeather.cloudy => const <Color>[
        Color(0xFFB7D1E8),
        Color(0xFFE3EEF8),
      ],
      HeartWeather.partlySunny => const <Color>[
        Color(0xFFB5E0FF),
        Color(0xFFEBF7FF),
      ],
      HeartWeather.rainbow => const <Color>[
        Color(0xFFA6DEFF),
        Color(0xFFFFF8DF),
      ],
    };
    canvas.drawRect(
      skyRect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: skyColors,
        ).createShader(skyRect),
    );

    if (heartWeather == HeartWeather.partlySunny ||
        heartWeather == HeartWeather.rainbow) {
      final sunPos = Offset(size.width - 36, 30);
      canvas.drawCircle(
        sunPos,
        24,
        Paint()..color = AppColors.goldBright.withValues(alpha: 0.35),
      );
      canvas.drawCircle(sunPos, 15, Paint()..color = AppColors.goldBright);
    }

    final cloudPaint = Paint()
      ..color =
          (heartWeather == HeartWeather.rainy
                  ? const Color(0xFF7D97B0)
                  : Colors.white)
              .withValues(alpha: 0.80);
    canvas.drawCircle(Offset(size.width * 0.45, 24), 12, cloudPaint);
    canvas.drawCircle(Offset(size.width * 0.45 + 14, 26), 10, cloudPaint);
    canvas.drawCircle(Offset(size.width * 0.45 - 12, 27), 9, cloudPaint);

    final schoolLeft = size.width * 0.56;
    final schoolTop = size.height * 0.32;
    final schoolW = math.min(130.0, size.width * 0.36);
    final schoolH = size.height * 0.42;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(schoolLeft, schoolTop, schoolW, schoolH),
        const Radius.circular(6),
      ),
      Paint()..color = const Color(0xFFFFF4DC),
    );
    final roof = Path()
      ..moveTo(schoolLeft - 8, schoolTop + 2)
      ..lineTo(schoolLeft + schoolW * 0.5, schoolTop - 22)
      ..lineTo(schoolLeft + schoolW + 8, schoolTop + 2)
      ..close();
    canvas.drawPath(roof, Paint()..color = const Color(0xFFD9534F));

    final winPaint = Paint()..color = const Color(0xFF9CD0F8);
    for (var i = 0; i < 3; i++) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(
            schoolLeft + 12 + (i * (schoolW - 24) / 3),
            schoolTop + 14,
            16,
            18,
          ),
          const Radius.circular(3),
        ),
        winPaint,
      );
    }

    final poleX = schoolLeft - 18;
    canvas.drawLine(
      Offset(poleX, schoolTop - 10),
      Offset(poleX, size.height * 0.72),
      Paint()
        ..color = const Color(0xFF6B7A90)
        ..strokeWidth = 2.4,
    );
    canvas.drawRect(
      Rect.fromLTWH(poleX, schoolTop - 10, 18, 6),
      Paint()..color = const Color(0xFFD62828),
    );
    canvas.drawRect(
      Rect.fromLTWH(poleX, schoolTop - 4, 18, 6),
      Paint()..color = Colors.white,
    );

    canvas.drawRect(
      Rect.fromLTWH(24, size.height * 0.46, 12, size.height * 0.28),
      Paint()..color = const Color(0xFF8C5A3C),
    );
    canvas.drawCircle(
      Offset(30, size.height * 0.42),
      22,
      Paint()..color = const Color(0xFF5CB86E),
    );
    canvas.drawCircle(
      Offset(44, size.height * 0.48),
      16,
      Paint()..color = const Color(0xFF75CC84),
    );

    final lawn = Path()
      ..moveTo(0, size.height * 0.68)
      ..quadraticBezierTo(
        size.width * 0.5,
        size.height * 0.60,
        size.width,
        size.height * 0.68,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(lawn, Paint()..color = const Color(0xFF99DD95));
  }

  void _paintCorridor(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..color = heartWeather == HeartWeather.rainy
            ? const Color(0xFFDCE7F3)
            : const Color(0xFFEDF4FD),
    );
    canvas.drawRect(
      Rect.fromLTWH(0, size.height * 0.64, size.width, size.height * 0.36),
      Paint()..color = const Color(0xFFD6E4F5),
    );
    canvas.drawLine(
      Offset(0, size.height * 0.64),
      Offset(size.width, size.height * 0.64),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.65)
        ..strokeWidth = 1.4,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(
          size.width * 0.72,
          size.height * 0.22,
          46,
          size.height * 0.42,
        ),
        const Radius.circular(6),
      ),
      Paint()..color = const Color(0xFFC89B6E),
    );
    canvas.drawCircle(
      Offset(size.width * 0.72 + 10, size.height * 0.44),
      3,
      Paint()..color = AppColors.goldBright,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(size.width * 0.14, size.height * 0.24, 72, 44),
        const Radius.circular(6),
      ),
      Paint()..color = const Color(0xFFFFE4B5),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(size.width * 0.14, size.height * 0.24, 72, 44),
        const Radius.circular(6),
      ),
      Paint()
        ..color = const Color(0xFFB57A3D)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    canvas.drawRect(
      Rect.fromLTWH(size.width * 0.14 + 8, size.height * 0.24 + 8, 20, 14),
      Paint()..color = Colors.white,
    );
    canvas.drawRect(
      Rect.fromLTWH(size.width * 0.14 + 34, size.height * 0.24 + 10, 28, 16),
      Paint()..color = const Color(0xFFCFF2E6),
    );
  }

  void _paintTeacherRoom(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFFFFF5E4),
    );
    canvas.drawRect(
      Rect.fromLTWH(0, size.height * 0.68, size.width, size.height * 0.32),
      Paint()..color = const Color(0xFFEED3B1),
    );
    final winRect = Rect.fromLTWH(size.width * 0.68, 18, 66, 52);
    canvas.drawRRect(
      RRect.fromRectAndRadius(winRect, const Radius.circular(8)),
      Paint()..color = const Color(0xFFC8E9FF),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(winRect, const Radius.circular(8)),
      Paint()
        ..color = const Color(0xFFB5804A)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4,
    );
    canvas.drawLine(
      Offset(winRect.center.dx, winRect.top),
      Offset(winRect.center.dx, winRect.bottom),
      Paint()
        ..color = const Color(0xFFB5804A)
        ..strokeWidth = 2,
    );
    final shelfRect = Rect.fromLTWH(
      18,
      size.height * 0.24,
      54,
      size.height * 0.44,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(shelfRect, const Radius.circular(6)),
      Paint()..color = const Color(0xFFD6A472),
    );
    final bookColors = <Color>[
      AppColors.primary,
      AppColors.secondary,
      AppColors.goldBright,
      AppColors.helpAccent,
    ];
    for (var i = 0; i < 4; i++) {
      canvas.drawRect(
        Rect.fromLTWH(24 + i * 10.5, size.height * 0.28, 8, 18),
        Paint()..color = bookColors[i],
      );
    }
  }

  @override
  bool shouldRepaint(covariant _DetailedSchoolStagePainter oldDelegate) =>
      oldDelegate.assetId != assetId ||
      oldDelegate.heartWeather != heartWeather;
}
