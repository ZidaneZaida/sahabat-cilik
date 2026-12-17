import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sahabat_cilik/core/assets/app_assets.dart';
import 'package:sahabat_cilik/core/widgets/child_illustrations.dart';
import 'package:sahabat_cilik/game_engine/models/story_node.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('AppAssets — Registry & Verifikasi 16 Aset Lokal', () {
    test('mendaftarkan tepat 16 aset unik di bawah assets/images/', () {
      expect(AppAssets.allImages.length, 16);
      expect(AppAssets.allImages.toSet().length, 16);
      for (final path in AppAssets.allImages) {
        expect(path.startsWith('assets/images/'), isTrue, reason: path);
      }
      expect(AppAssets.episode01PrecacheImages.length, 12);
    });

    test(
      'seluruh 16 aset berhasil dimuat via rootBundle & di-decode sesuai anggaran dimensi',
      () async {
        for (final path in AppAssets.allImages) {
          final data = await rootBundle.load(path);
          final bytes = data.buffer.asUint8List();
          expect(
            bytes.length,
            greaterThan(1000),
            reason: 'Aset $path terlalu kecil atau kosong.',
          );
          if (path.endsWith('.jpg')) {
            // JPEG SOI magic bytes: FF D8
            expect(bytes[0], 0xFF, reason: '$path bukan JPEG valid');
            expect(bytes[1], 0xD8, reason: '$path bukan JPEG valid');
          } else if (path.endsWith('.png')) {
            // PNG signature: 89 50 4E 47
            expect(bytes[0], 0x89, reason: '$path bukan PNG valid');
            expect(bytes[1], 0x50, reason: '$path bukan PNG valid');
            expect(bytes[2], 0x4E, reason: '$path bukan PNG valid');
            expect(bytes[3], 0x47, reason: '$path bukan PNG valid');
          } else {
            fail('Ekstensi aset tidak dikenal: $path');
          }

          final codec = await ui.instantiateImageCodec(bytes);
          final frame = await codec.getNextFrame();
          final w = frame.image.width;
          final h = frame.image.height;
          frame.image.dispose();
          codec.dispose();

          if (path.contains('/backgrounds/')) {
            expect(w, lessThanOrEqualTo(1280), reason: '$path lebar > 1280');
            expect(h, greaterThan(400), reason: '$path terlalu pendek');
          } else if (path.contains('/characters/')) {
            expect(h, 720, reason: '$path tinggi harus 720px');
          } else {
            expect(w, lessThanOrEqualTo(512), reason: '$path lebar > 512');
            expect(h, lessThanOrEqualTo(512), reason: '$path tinggi > 512');
          }
        }
      },
    );

    test('pemetaan latar, karakter+ekspresi, lencana, dan 4 stiker tepat', () {
      // Latar: kunci JSON dan kunci deskriptif Indonesia.
      expect(
        AppAssets.backgroundForAssetId('bg_school_yard'),
        AppAssets.bgHalamanSekolah,
      );
      expect(
        AppAssets.backgroundForAssetId('halaman_sekolah'),
        AppAssets.bgHalamanSekolah,
      );
      expect(
        AppAssets.backgroundForAssetId('bg_school_corridor'),
        AppAssets.bgKoridorSekolah,
      );
      expect(
        AppAssets.backgroundForAssetId('koridor_sekolah'),
        AppAssets.bgKoridorSekolah,
      );
      expect(
        AppAssets.backgroundForAssetId('bg_teacher_room'),
        AppAssets.bgRuangGuru,
      );
      expect(
        AppAssets.backgroundForAssetId('ruang_guru'),
        AppAssets.bgRuangGuru,
      );

      // Karakter + ekspresi.
      expect(
        AppAssets.characterSprite(
          StoryCharacterId.bima,
          CharacterExpression.sedih,
        ),
        AppAssets.charBimaSedih,
      );
      expect(
        AppAssets.characterSprite(
          StoryCharacterId.bima,
          CharacterExpression.khawatir,
        ),
        AppAssets.charBimaSedih,
      );
      expect(
        AppAssets.characterSprite(
          StoryCharacterId.bima,
          CharacterExpression.ragu,
        ),
        AppAssets.charBimaSedih,
      );
      expect(
        AppAssets.characterSprite(
          StoryCharacterId.bima,
          CharacterExpression.senang,
        ),
        AppAssets.charBimaSenang,
      );
      expect(
        AppAssets.characterSprite(
          StoryCharacterId.bima,
          CharacterExpression.lega,
        ),
        AppAssets.charBimaSenang,
      );
      expect(
        AppAssets.characterSprite(
          StoryCharacterId.lala,
          CharacterExpression.khawatir,
        ),
        AppAssets.charLalaKhawatir,
      );
      expect(
        AppAssets.characterSprite(
          StoryCharacterId.lala,
          CharacterExpression.senang,
        ),
        AppAssets.charLalaSenang,
      );
      expect(
        AppAssets.characterSprite(
          StoryCharacterId.lala,
          CharacterExpression.suportif,
        ),
        AppAssets.charLalaSenang,
      );
      expect(
        AppAssets.characterSprite(
          StoryCharacterId.riko,
          CharacterExpression.mengejek,
        ),
        AppAssets.charRikoMengejek,
      );
      expect(
        AppAssets.characterSprite(
          StoryCharacterId.riko,
          CharacterExpression.terkejut,
        ),
        AppAssets.charRikoTerkejut,
      );
      expect(
        AppAssets.characterSprite(
          StoryCharacterId.riko,
          CharacterExpression.serius,
        ),
        AppAssets.charRikoTerkejut,
      );
      expect(
        AppAssets.characterSprite(
          StoryCharacterId.dito,
          CharacterExpression.ragu,
        ),
        AppAssets.charDitoRagu,
      );
      expect(
        AppAssets.characterSprite(
          StoryCharacterId.buSari,
          CharacterExpression.suportif,
        ),
        AppAssets.charBuSariRamah,
      );

      // Lencana & 4 stiker.
      expect(
        AppAssets.rewardBadge('badge_ep01_sahabat_peduli'),
        AppAssets.badgeEp01SahabatPeduli,
      );
      expect(
        AppAssets.stickerById('sticker_buku_bima'),
        AppAssets.stickerBukuBima,
      );
      expect(
        AppAssets.stickerById('sticker_pelangi_sekolah'),
        AppAssets.stickerPelangiSekolah,
      );
      expect(
        AppAssets.stickerById('sticker_ayunan_ceria'),
        AppAssets.stickerAyunanCeria,
      );
      expect(
        AppAssets.stickerById('sticker_kucing_sekolah'),
        AppAssets.stickerKucingSekolah,
      );
      expect(AppAssets.stickerById('tidak_ada'), isNull);
    });

    test(
      'resolveStageCastForNode menyelaraskan emosi Lala, Riko, & Bima pada node kunci',
      () {
        // sc02: Lala khawatir saat ejekan masih berlangsung.
        final sc02Cast = resolveStageCastForNode(
          StorySceneNode(
            nodeId: 'ep01_g13_sc02',
            speaker: 'Lala',
            text: 'Bima terlihat sedih.',
            characters: const <String>['bima', 'riko', 'lala'],
            nextNodeId: 'ep01_g13_ch01',
            activeSpeaker: ActiveSpeaker.lala,
          ),
        );
        expect(
          sc02Cast.firstWhere((a) => a.character == StoryCharacterId.lala).expression,
          CharacterExpression.khawatir,
        );

        // ep01_g46_con01_a: Riko mengejek & disorot saat konsekuensi ikut tertawa.
        final conACast = resolveStageCastForNode(
          const ConsequenceNode(
            nodeId: 'ep01_g46_con01_a',
            speaker: 'Narator',
            text: 'Riko merasa makin didukung.',
            feedbackNodeId: 'ep01_g46_fb01_a',
            activeSpeaker: ActiveSpeaker.riko,
            heartWeather: HeartWeather.rainy,
          ),
        );
        expect(
          conACast.any(
            (a) =>
                a.character == StoryCharacterId.riko &&
                a.expression == CharacterExpression.mengejek &&
                a.isSpeaking,
          ),
          isTrue,
        );
        expect(
          conACast.any(
            (a) =>
                a.character == StoryCharacterId.bima &&
                a.expression == CharacterExpression.sedih,
          ),
          isTrue,
        );

        // ep01_g46_con01_b: Riko terkejut saat konfrontasi.
        final conBCast = resolveStageCastForNode(
          const ConsequenceNode(
            nodeId: 'ep01_g46_con01_b',
            speaker: 'Riko',
            text: 'Riko membalas.',
            feedbackNodeId: 'ep01_g46_fb01_b',
            activeSpeaker: ActiveSpeaker.riko,
            heartWeather: HeartWeather.rainy,
          ),
        );
        expect(
          conBCast.firstWhere((a) => a.character == StoryCharacterId.riko).expression,
          CharacterExpression.terkejut,
        );

        // ep01_g46_con01_c: Bima tetap sedih (belum didekati), Lala suportif.
        final conCCast = resolveStageCastForNode(
          const ConsequenceNode(
            nodeId: 'ep01_g46_con01_c',
            speaker: 'Lala',
            text: 'Ayo lapor ke Bu Sari.',
            feedbackNodeId: 'ep01_g46_fb01_c',
            activeSpeaker: ActiveSpeaker.lala,
            heartWeather: HeartWeather.partlySunny,
          ),
        );
        expect(
          conCCast.firstWhere((a) => a.character == StoryCharacterId.bima).expression,
          CharacterExpression.sedih,
        );
      },
    );
  });
}
