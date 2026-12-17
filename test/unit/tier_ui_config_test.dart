import 'package:flutter_test/flutter_test.dart';
import 'package:sahabat_cilik/features/child/story_player/widgets/grade_tier_config.dart';

void main() {
  group('M3 F0 — TierUiConfig', () {
    test('konstruktor default mempertahankan perilaku standar saat ini', () {
      const cfg = TierUiConfig();
      expect(cfg.preferShortText, isFalse);
      expect(cfg.choiceCardMinHeight, 64.0);
      expect(cfg.choiceCardFontSize, 17.5);
      expect(cfg.speakOnNodeEntry, isFalse);
      expect(cfg.idleHighlightDelay, isNull);
      expect(cfg.prominentUpstanderTrigger, isFalse);
    });

    test('forTier(tier1) mengaktifkan teks singkat, kartu 88dp/20sp, speak-once, dan idle 12s', () {
      final cfg = TierUiConfig.forTier(GradeTier.tier1);
      expect(cfg.preferShortText, isTrue);
      expect(cfg.choiceCardMinHeight, 88.0);
      expect(cfg.choiceCardFontSize, 20.0);
      expect(cfg.speakOnNodeEntry, isTrue);
      expect(cfg.idleHighlightDelay, const Duration(seconds: 12));
      expect(cfg.prominentUpstanderTrigger, isFalse);
    });

    test('forTier(tier2) identik dengan default standar', () {
      final cfg = TierUiConfig.forTier(GradeTier.tier2);
      expect(cfg.preferShortText, isFalse);
      expect(cfg.choiceCardMinHeight, 64.0);
      expect(cfg.choiceCardFontSize, 17.5);
      expect(cfg.speakOnNodeEntry, isFalse);
      expect(cfg.idleHighlightDelay, isNull);
      expect(cfg.prominentUpstanderTrigger, isFalse);
    });

    test('forTier(tier3) mengaktifkan prominentUpstanderTrigger saja', () {
      final cfg = TierUiConfig.forTier(GradeTier.tier3);
      expect(cfg.preferShortText, isFalse);
      expect(cfg.choiceCardMinHeight, 64.0);
      expect(cfg.choiceCardFontSize, 17.5);
      expect(cfg.speakOnNodeEntry, isFalse);
      expect(cfg.idleHighlightDelay, isNull);
      expect(cfg.prominentUpstanderTrigger, isTrue);
    });
  });
}
