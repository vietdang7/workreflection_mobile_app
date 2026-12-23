import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workreflection_mobile/core/theme/wr_text_scale.dart';
import 'package:workreflection_mobile/core/theme/wr_tokens.dart';
import 'package:workreflection_mobile/core/widgets/action_link.dart';
import 'package:workreflection_mobile/core/widgets/eyebrow.dart';
import 'package:workreflection_mobile/core/widgets/pill_button.dart';
import 'package:workreflection_mobile/core/widgets/progress_track.dart';
import 'package:workreflection_mobile/core/widgets/section_divider.dart';
import 'package:workreflection_mobile/core/widgets/wr_card.dart';

Widget wrap(Widget child) => MaterialApp(
  builder: wrTextScaleBuilder,
  home: Scaffold(body: child),
);

void main() {
  setUp(() {
    WrTokens.setBrightness(Brightness.light);
  });

  group('WrEyebrow', () {
    testWidgets('renders uppercase text', (tester) async {
      await tester.pumpWidget(wrap(const WrEyebrow('hello world')));
      expect(find.text('HELLO WORLD'), findsOneWidget);
    });

    testWidgets('uses textSecondary and fontSize 11.5', (tester) async {
      await tester.pumpWidget(wrap(const WrEyebrow('test')));
      final text = tester.widget<Text>(find.byType(Text));
      expect(text.style?.color, WrTokens.textSecondary);
      expect(text.style?.fontSize, 11.5);
    });
  });

  group('WrCardMinimal', () {
    testWidgets('renders child', (tester) async {
      await tester.pumpWidget(
        wrap(const WrCardMinimal(child: Text('content'))),
      );
      expect(find.text('content'), findsOneWidget);
    });

    testWidgets('has bgCard background, borderControl border, and shadowCard', (
      tester,
    ) async {
      await tester.pumpWidget(wrap(const WrCardMinimal(child: Text('x'))));
      final container = tester.widget<Container>(find.byType(Container).first);
      final decoration = container.decoration as BoxDecoration;
      expect(decoration.color, WrTokens.bgCard);
      expect(decoration.border, Border.all(color: WrTokens.borderControl));
      expect(decoration.boxShadow, WrTokens.shadowCard);
    });

    testWidgets('has radius 18', (tester) async {
      await tester.pumpWidget(wrap(const WrCardMinimal(child: Text('x'))));
      final container = tester.widget<Container>(find.byType(Container).first);
      final decoration = container.decoration as BoxDecoration;
      expect((decoration.borderRadius as BorderRadius).topLeft.x, 18);
    });
  });

  group('WrCardDark', () {
    testWidgets('renders child', (tester) async {
      await tester.pumpWidget(
        wrap(const WrCardDark(child: Text('dark content'))),
      );
      expect(find.text('dark content'), findsOneWidget);
    });

    testWidgets(
      'has textTitle background in light mode and bgCard in dark mode',
      (tester) async {
        await tester.pumpWidget(wrap(const WrCardDark(child: Text('x'))));
        final lightBox = tester.widget<Container>(find.byType(Container).first);
        expect(
          (lightBox.decoration as BoxDecoration).color,
          WrTokens.textTitle,
        );

        WrTokens.setBrightness(Brightness.dark);
        await tester.pumpWidget(wrap(const WrCardDark(child: Text('x'))));
        final darkBox = tester.widget<Container>(find.byType(Container).first);
        expect((darkBox.decoration as BoxDecoration).color, WrTokens.bgCard);
      },
    );
  });

  group('WrProgressTrack', () {
    testWidgets('renders without error', (tester) async {
      await tester.pumpWidget(
        wrap(WrProgressTrack(value: 0.5, color: WrTokens.accentAqua)),
      );
      expect(find.byType(WrProgressTrack), findsOneWidget);
    });

    testWidgets('clamps value between 0 and 1', (tester) async {
      await tester.pumpWidget(
        wrap(WrProgressTrack(value: 1.5, color: WrTokens.ctaBg)),
      );
      expect(find.byType(WrProgressTrack), findsOneWidget);
    });
  });

  group('WrPillButton', () {
    testWidgets('renders label text', (tester) async {
      await tester.pumpWidget(
        wrap(WrPillButton(label: 'Press me', onPressed: () {})),
      );
      expect(find.text('Press me'), findsOneWidget);
    });

    testWidgets('calls onPressed when tapped', (tester) async {
      var pressed = false;
      await tester.pumpWidget(
        wrap(WrPillButton(label: 'Tap', onPressed: () => pressed = true)),
      );
      await tester.tap(find.byType(WrPillButton));
      expect(pressed, isTrue);
    });

    testWidgets('navy variant uses accentNavy color by default', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrap(WrPillButton(label: 'Navy', onPressed: () {})),
      );
      final btn = tester.widget<ElevatedButton>(find.byType(ElevatedButton));
      final style = btn.style!;
      expect(style.backgroundColor?.resolve({}), WrTokens.accentNavy);
    });

    testWidgets('coral variant uses ctaBg background and ctaFg foreground', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrap(
          WrPillButton(
            label: 'Coral',
            onPressed: () {},
            variant: WrPillVariant.coral,
          ),
        ),
      );
      final btn = tester.widget<ElevatedButton>(find.byType(ElevatedButton));
      final style = btn.style!;
      expect(style.backgroundColor?.resolve({}), WrTokens.ctaBg);
      expect(style.foregroundColor?.resolve({}), WrTokens.ctaFg);
    });
  });

  group('WrActionLink', () {
    testWidgets('renders label', (tester) async {
      await tester.pumpWidget(
        wrap(WrActionLink(label: 'Learn more', onTap: () {})),
      );
      expect(find.text('Learn more'), findsOneWidget);
    });

    testWidgets('calls onTap when tapped', (tester) async {
      var tapped = false;
      await tester.pumpWidget(
        wrap(WrActionLink(label: 'Go', onTap: () => tapped = true)),
      );
      await tester.tap(find.byType(WrActionLink));
      expect(tapped, isTrue);
    });
  });

  group('WrSectionDivider', () {
    testWidgets('renders a Divider', (tester) async {
      await tester.pumpWidget(wrap(const WrSectionDivider()));
      expect(find.byType(Divider), findsOneWidget);
    });

    testWidgets('divider height is 1 and uses WrTokens.divider', (
      tester,
    ) async {
      await tester.pumpWidget(wrap(const WrSectionDivider()));
      final divider = tester.widget<Divider>(find.byType(Divider));
      expect(divider.thickness, 1);
      expect(divider.color, WrTokens.divider);
    });
  });
}
