// Nền dùng chung của mockup v568: hero, dải cảm xúc, thẻ chuẩn.

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workreflection_mobile/core/logic/wr_ai_voice.dart';
import 'package:workreflection_mobile/core/theme/wr_tokens.dart';
import 'package:workreflection_mobile/core/widgets/wr_app_background.dart';
import 'package:workreflection_mobile/core/widgets/wr_card.dart';
import 'package:workreflection_mobile/core/widgets/wr_detail_scaffold.dart';
import 'package:workreflection_mobile/core/widgets/wr_hero_header.dart';

Widget _host(Widget child, {double top = 0}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(
      size: const Size(390, 844),
      padding: EdgeInsets.only(top: top),
    ),
    child: Scaffold(body: SingleChildScrollView(child: child)),
  ),
);

void main() {
  setUp(() {
    WrTokens.setBrightness(Brightness.light);
  });

  group('ảnh hero', () {
    test('đủ ảnh tab, band và auth.webp trên đĩa và pubspec khai báo thư mục', () {
      final paths = <String>{
        for (final a in WrHeroArt.values) a.asset,
        for (final m in WrMoodPalette.moods) WrReflectBand.assetFor(m),
      };
      expect(paths, hasLength(6));
      for (final p in paths) {
        expect(File(p).existsSync(), isTrue, reason: p);
      }
      expect(File(WrHeroArt.authAsset).existsSync(), isTrue);
      expect(
        File('pubspec.yaml').readAsStringSync(),
        contains('- assets/images/hero/'),
      );
    });

    test('bốn tab bốn ảnh riêng', () {
      expect(WrHeroArt.home.asset, 'assets/images/hero/hero_homnay.webp');
      expect(WrHeroArt.understand.asset, 'assets/images/hero/hero_hieu.webp');
      expect(WrHeroArt.act.asset, 'assets/images/hero/hero_phat.webp');
      expect(WrHeroArt.grow.asset, 'assets/images/hero/hero_hanh.webp');
    });

    test('dải màn con: căng thẳng / mơ hồ / khá ổn dùng band_a', () {
      for (final m in ['stress', 'foggy', 'ok']) {
        expect(WrReflectBand.assetFor(m), endsWith('band_a.webp'), reason: m);
      }
      for (final m in ['tired', 'outofsync', 'happy', null]) {
        expect(WrReflectBand.assetFor(m), endsWith('band_b.webp'), reason: m);
      }
    });
  });

  group('WrMoodPalette', () {
    test('sáu mã khớp lưới check-in, mã lạ rơi về happy', () {
      expect(WrMoodPalette.moods.toSet(), {
        'stress',
        'tired',
        'foggy',
        'outofsync',
        'ok',
        'happy',
      });
      expect(WrMoodPalette.normalize(null), 'happy');
      expect(WrMoodPalette.normalize('khong-co'), 'happy');
      expect(WrMoodPalette.dot('ok'), const Color(0xFF4FB59B));
    });
  });

  group('WrHeroHeader', () {
    testWidgets('cao 224 cộng thanh trạng thái, bản compact cao 184 + top', (
      tester,
    ) async {
      await tester.pumpWidget(
        _host(
          WrHeroHeader.inner(
            key: const Key('hero'),
            art: WrHeroArt.understand,
            eyebrow: 'Hiểu mình',
            title: 'Những điều đang lặp lại',
            subtitle: 'Sau một thời gian nhìn lại, có vài chuyện cứ quay về.',
          ),
          top: 24,
        ),
      );
      expect(tester.getSize(find.byKey(const Key('hero'))).height, 248);
      expect(find.text('HIỂU MÌNH'), findsOneWidget);
      expect(find.text('Những điều đang lặp lại'), findsOneWidget);

      await tester.pumpWidget(
        _host(
          WrHeroHeader.compact(
            key: const Key('hero_compact'),
            art: WrHeroArt.understand,
            eyebrow: 'Hiểu mình',
            title: 'Điểm lặp lại',
          ),
          top: 24,
        ),
      );
      expect(tester.getSize(find.byKey(const Key('hero_compact'))).height, 208);
    });

    testWidgets('chữ 1.15 (máy khách): không tràn, hero cao theo chữ', (
      tester,
    ) async {
      for (final width in [320.0, 390.0]) {
        await tester.pumpWidget(
          MaterialApp(
            home: MediaQuery(
              data: MediaQueryData(
                size: Size(width, 844),
                padding: const EdgeInsets.only(top: 47),
                textScaler: const TextScaler.linear(1.15),
              ),
              child: Scaffold(
                body: SingleChildScrollView(
                  child: WrHeroHeader.home(
                    key: const Key('hero'),
                    title: 'Chào Nguyễn Thị Thanh Hương',
                    overline: 'Thứ Năm, 24 tháng 12',
                    subtitle:
                        'Dừng lại một chút. Hôm nay của bạn đang như thế nào?',
                    trailing: const SizedBox(width: 36, height: 36),
                  ),
                ),
              ),
            ),
          ),
        );
        expect(tester.takeException(), isNull, reason: 'width $width');
        final hero = tester.getRect(find.byKey(const Key('hero')));
        expect(hero.height, greaterThanOrEqualTo(224 + 47));
        final subtitle = tester.getRect(
          find.textContaining('Dừng lại một chút'),
        );
        expect(subtitle.bottom, lessThanOrEqualTo(hero.bottom));
      }
    });

    testWidgets('Home: chữ textTitle, mô tả textSecondary, không quầng màu', (
      tester,
    ) async {
      await tester.pumpWidget(
        _host(
          WrHeroHeader.home(
            title: 'Chào Yumi',
            overline: 'Thứ Ba, 24 tháng 6',
            subtitle: 'Dừng lại một chút.',
          ),
        ),
      );
      final title = tester.widget<Text>(find.text('Chào Yumi'));
      expect(title.style!.color, WrTokens.textTitle);
      final copy = tester.widget<Text>(find.text('Dừng lại một chút.'));
      expect(copy.style!.color, WrTokens.textSecondary);
      final backdrop = tester.widget<WrHeroBackdrop>(
        find.byType(WrHeroBackdrop),
      );
      expect(backdrop.asset, WrHeroArt.home.asset);
      expect(backdrop.landscapeTint, isFalse);
    });

    testWidgets('eyebrow trên hero dùng màu textTitle', (tester) async {
      await tester.pumpWidget(
        _host(
          WrHeroHeader.inner(
            art: WrHeroArt.act,
            eyebrow: 'Phát triển',
            title: 'Thực hành',
          ),
        ),
      );
      final eyebrow = tester.widget<Text>(find.text('PHÁT TRIỂN'));
      expect(eyebrow.style!.color, WrTokens.textTitle);
    });
  });

  testWidgets('WrReflectBand mang mã cảm xúc đã chuẩn hoá', (tester) async {
    await tester.pumpWidget(_host(const WrReflectBand(mood: 'la')));
    expect(find.byKey(const Key('wr_reflect_band_happy')), findsOneWidget);
  });

  group('dải màn con theo tab (decorateInner, v55)', () {
    test('ảnh bg_* có trên đĩa, màu theo INNER_PAL', () {
      for (final a in WrHeroArt.values) {
        expect(File(a.bgAsset).existsSync(), isTrue, reason: a.bgAsset);
      }
      expect(WrHeroArt.understand.bandMood, 'tired');
      expect(WrHeroArt.act.bandMood, 'ok');
      expect(WrHeroArt.grow.bandMood, 'happy');
    });

    testWidgets('WrReflectBand.tab dùng ảnh bg của tab', (tester) async {
      await tester.pumpWidget(_host(WrReflectBand.tab(WrHeroArt.grow)));
      expect(find.byKey(const Key('wr_reflect_band_tab_grow')), findsOneWidget);
      final img = tester.widget<Image>(find.byType(Image));
      expect((img.image as AssetImage).assetName, WrHeroArt.grow.bgAsset);
    });

    testWidgets('WrDetailScaffold có art thì có dải, không thì nền trơn', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: WrDetailScaffold(
            eyebrow: 'E',
            title: 'T',
            art: WrHeroArt.grow,
            children: const [],
          ),
        ),
      );
      expect(find.byKey(const Key('wr_reflect_band_tab_grow')), findsOneWidget);
      expect(
        tester.widget<Scaffold>(find.byType(Scaffold)).backgroundColor,
        Colors.transparent,
      );

      await tester.pumpWidget(
        const MaterialApp(
          home: WrDetailScaffold(eyebrow: 'E', title: 'T', children: []),
        ),
      );
      expect(find.byType(WrReflectBand), findsNothing);
      expect(find.byType(WrAppBackground), findsOneWidget);
      expect(
        tester.widget<Scaffold>(find.byType(Scaffold)).backgroundColor,
        Colors.transparent,
      );
    });
  });

  group('WrCard', () {
    testWidgets('thẻ thường bo 18, viền borderControl', (tester) async {
      await tester.pumpWidget(_host(const WrCard(child: Text('a'))));
      final box = tester.widget<Container>(
        find.ancestor(of: find.text('a'), matching: find.byType(Container)),
      );
      final deco = box.decoration! as BoxDecoration;
      expect(deco.borderRadius, BorderRadius.circular(18));
      expect((deco.border! as Border).top.color, WrTokens.borderControl);
    });

    testWidgets('thẻ nét đứt vẫn bấm được', (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        _host(
          WrCard(dashed: true, onTap: () => taps++, child: const Text('b')),
        ),
      );
      await tester.tap(find.text('b'));
      expect(taps, 1);
    });

    testWidgets('WrMentorCard: chọn thì viền accentCoralMotif', (tester) async {
      await tester.pumpWidget(
        _host(const WrMentorCard(selected: true, child: Text('c'))),
      );
      final box = tester.widget<AnimatedContainer>(
        find.byType(AnimatedContainer),
      );
      final deco = box.decoration! as BoxDecoration;
      expect((deco.border! as Border).top.color, WrTokens.accentCoralMotif);
    });
  });

  test('giọng AI mặc định tắt (khách 06/10)', () {
    expect(kAiVoiceEnabled, isFalse);
  });
}
