import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workreflection_mobile/core/l10n/wr_tr.dart';
import 'package:workreflection_mobile/core/theme/wr_text_scale.dart';
import 'package:workreflection_mobile/core/theme/wr_tokens.dart';
import 'package:workreflection_mobile/core/widgets/wr_chip.dart';
import 'package:workreflection_mobile/core/widgets/wr_empty_card.dart';
import 'package:workreflection_mobile/core/widgets/wr_list_more.dart';
import 'package:workreflection_mobile/core/widgets/wr_motif.dart';
import 'package:workreflection_mobile/core/widgets/wr_option_row.dart';
import 'package:workreflection_mobile/core/widgets/wr_pill_back.dart';
import 'package:workreflection_mobile/core/widgets/wr_sheet.dart';
import 'package:workreflection_mobile/core/widgets/wr_step_bars.dart';
import 'package:workreflection_mobile/core/widgets/wr_tile.dart';

Widget _wrap(Widget child) => MaterialApp(
  builder: wrTextScaleBuilder,
  home: Scaffold(body: child),
);

void main() {
  setUp(() {
    wrSetLocale('vi');
    WrTokens.setBrightness(Brightness.light);
  });

  group('WrSheetFrame & showWrSheet', () {
    testWidgets('hien thanh keo, nhan trai, nut dong ben phai, bo tren 26', (
      tester,
    ) async {
      var closed = false;
      await tester.pumpWidget(
        _wrap(
          Align(
            alignment: Alignment.bottomCenter,
            child: WrSheetFrame(
              label: 'Ghi nhanh',
              closeLabel: 'Để sau',
              onClose: () => closed = true,
              footer: const Text('Footer'),
              child: const Text('Noi dung sheet'),
            ),
          ),
        ),
      );

      expect(find.text('Ghi nhanh'), findsOneWidget);
      expect(find.text('Để sau'), findsOneWidget);
      expect(find.text('Noi dung sheet'), findsOneWidget);
      expect(find.text('Footer'), findsOneWidget);

      final panel = tester.widget<Container>(
        find.descendant(
          of: find.byType(WrSheetFrame),
          matching: find.byWidgetPredicate(
            (w) =>
                w is Container &&
                w.decoration is BoxDecoration &&
                (w.decoration! as BoxDecoration).borderRadius ==
                    const BorderRadius.vertical(top: Radius.circular(26)),
          ),
        ),
      );
      expect(
        (panel.decoration! as BoxDecoration).color,
        WrTokens.bgCard,
      );

      await tester.tap(find.byKey(const Key('wr_sheet_close')));
      expect(closed, isTrue);
    });

    testWidgets('showWrSheet mo tam truot voi blur va dong khi bam nut dong', (
      tester,
    ) async {
      String? result;
      await tester.pumpWidget(
        _wrap(
          Builder(
            builder: (context) => ElevatedButton(
              onPressed: () async {
                result = await showWrSheet<String>(
                  context: context,
                  label: 'Tấm trượt',
                  builder: (ctx) => TextButton(
                    onPressed: () => Navigator.of(ctx).pop('xong'),
                    child: const Text('Chon'),
                  ),
                );
              },
              child: const Text('Mo'),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Mo'));
      await tester.pumpAndSettle();

      expect(find.byType(WrSheetFrame), findsOneWidget);
      expect(find.byType(BackdropFilter), findsOneWidget);
      expect(find.text('Tấm trượt'), findsOneWidget);

      await tester.tap(find.text('Chon'));
      await tester.pumpAndSettle();
      expect(result, 'xong');
      expect(find.byType(WrSheetFrame), findsNothing);
    });
  });

  group('WrTile & WrTileGrid', () {
    testWidgets('o 2 cot co chieu cao >= 140, bo 18, badge thuong va badge coral', (
      tester,
    ) async {
      var tapped = false;
      await tester.pumpWidget(
        _wrap(
          Padding(
            padding: const EdgeInsets.all(16),
            child: WrTileGrid(
              tiles: [
                WrTile(
                  icon: Icons.repeat,
                  title: 'Điểm lặp lại',
                  description: 'Chuyện hay quay về',
                  badgeCount: 4,
                  onTap: () => tapped = true,
                ),
                WrTile(
                  icon: Icons.lightbulb_outline,
                  title: 'Điều nhận ra',
                  description: 'Giả thuyết chờ xác nhận',
                  badgeCount: 2,
                  badgeAlert: true,
                  onTap: () {},
                ),
                WrTile(
                  icon: Icons.history,
                  title: 'Ký ức nghề nghiệp',
                  description: 'Bản rộng cả hàng',
                  badgeLabel: 'Mới',
                  wide: true,
                  onTap: () {},
                ),
              ],
            ),
          ),
        ),
      );

      expect(find.text('Điểm lặp lại'), findsOneWidget);
      expect(find.text('4'), findsOneWidget);
      expect(find.text('2'), findsOneWidget);
      expect(find.text('Mới'), findsOneWidget);

      final firstTileRect = tester.getRect(find.byType(WrTile).first);
      final secondTileRect = tester.getRect(find.byType(WrTile).at(1));
      final wideTileRect = tester.getRect(find.byType(WrTile).at(2));

      expect(firstTileRect.height, greaterThanOrEqualTo(140));
      expect(firstTileRect.top, secondTileRect.top);
      expect(wideTileRect.width, greaterThan(firstTileRect.width));

      // Kiem tra mau badge coral khi badgeAlert: true
      final alertBadgeContainer = tester.widget<Container>(
        find.ancestor(of: find.text('2'), matching: find.byType(Container)).first,
      );
      expect(
        (alertBadgeContainer.decoration! as BoxDecoration).color,
        WrTokens.ctaBg,
      );
      final alertBadgeText = tester.widget<Text>(find.text('2'));
      expect(alertBadgeText.style?.color, WrTokens.ctaFg);

      await tester.tap(find.text('Điểm lặp lại'));
      expect(tapped, isTrue);
    });
  });

  group('WrPillBack', () {
    testWidgets('hien ten man cha, cao >= 42, bam goi onTap', (tester) async {
      var popped = false;
      await tester.pumpWidget(
        _wrap(WrPillBack(label: 'Hiểu mình', onTap: () => popped = true)),
      );

      expect(find.text('Hiểu mình'), findsOneWidget);
      expect(find.byIcon(Icons.chevron_left_rounded), findsOneWidget);
      expect(tester.getSize(find.byType(WrPillBack)).height, greaterThanOrEqualTo(42));

      await tester.tap(find.byType(WrPillBack));
      expect(popped, isTrue);
    });
  });

  group('WrCappedList & WrListMoreButton (quy tac 5 muc)', () {
    testWidgets('dung 5 muc thi KHONG co nut Xem them', (tester) async {
      final items = List.generate(5, (i) => 'Mục ${i + 1}');
      await tester.pumpWidget(
        _wrap(
          SingleChildScrollView(
            child: WrCappedList<String>(
              items: items,
              noun: 'mục',
              itemBuilder: (_, item, __) => Text(item),
            ),
          ),
        ),
      );

      for (final item in items) {
        expect(find.text(item), findsOneWidget);
      }
      expect(find.byType(WrListMoreButton), findsNothing);
      expect(find.textContaining('Xem thêm'), findsNothing);
    });

    testWidgets('6 muc thi hien 5 muc va nut Xem them 1 mục nữa, bam mo rong roi thu gon', (
      tester,
    ) async {
      final items = List.generate(6, (i) => 'Mục ${i + 1}');
      await tester.pumpWidget(
        _wrap(
          SingleChildScrollView(
            child: WrCappedList<String>(
              items: items,
              noun: 'mục',
              itemBuilder: (_, item, __) => Text(item),
            ),
          ),
        ),
      );

      expect(find.text('Mục 5'), findsOneWidget);
      expect(find.text('Mục 6'), findsNothing);
      expect(find.text('Xem thêm 1 mục nữa'), findsOneWidget);

      await tester.tap(find.text('Xem thêm 1 mục nữa'));
      await tester.pump();

      expect(find.text('Mục 6'), findsOneWidget);
      expect(find.text('Thu gọn'), findsOneWidget);

      await tester.tap(find.text('Thu gọn'));
      await tester.pump();

      expect(find.text('Mục 6'), findsNothing);
      expect(find.text('Xem thêm 1 mục nữa'), findsOneWidget);
    });

    testWidgets('hai danh sach giu trang thai mo rong doc lap', (tester) async {
      final listA = List.generate(6, (i) => 'A${i + 1}');
      final listB = List.generate(7, (i) => 'B${i + 1}');
      await tester.pumpWidget(
        _wrap(
          SingleChildScrollView(
            child: Column(
              children: [
                WrCappedList<String>(
                  items: listA,
                  noun: 'thẻ A',
                  itemBuilder: (_, item, __) => Text(item),
                ),
                WrCappedList<String>(
                  items: listB,
                  noun: 'thẻ B',
                  itemBuilder: (_, item, __) => Text(item),
                ),
              ],
            ),
          ),
        ),
      );

      await tester.tap(find.text('Xem thêm 1 thẻ A nữa'));
      await tester.pump();

      expect(find.text('A6'), findsOneWidget);
      expect(find.text('B6'), findsNothing);
      expect(find.text('Xem thêm 2 thẻ B nữa'), findsOneWidget);
    });
  });

  group('WrEmptyCard', () {
    testWidgets('hien nhan nho, doan chu, motif va toi da 2 nut', (tester) async {
      var primaryTapped = false;
      var secondaryTapped = false;
      await tester.pumpWidget(
        _wrap(
          WrEmptyCard(
            eyebrow: 'Chưa có chủ đề nào',
            body: 'Chủ đề thực hành hình thành từ ghi nhận của bạn.',
            primaryLabel: 'Ghi lại một điều hôm nay',
            onPrimary: () => primaryTapped = true,
            secondaryLabel: '+ Tự thêm chủ đề',
            onSecondary: () => secondaryTapped = true,
          ),
        ),
      );

      expect(find.text('Chưa có chủ đề nào'), findsOneWidget);
      expect(
        find.text('Chủ đề thực hành hình thành từ ghi nhận của bạn.'),
        findsOneWidget,
      );
      expect(find.byType(WrMotif), findsOneWidget);

      await tester.tap(find.text('Ghi lại một điều hôm nay'));
      await tester.tap(find.text('+ Tự thêm chủ đề'));
      expect(primaryTapped, isTrue);
      expect(secondaryTapped, isTrue);
    });
  });

  group('WrChip', () {
    testWidgets('doi mau khi selected va goi onTap', (tester) async {
      var selected = false;
      await tester.pumpWidget(
        _wrap(
          StatefulBuilder(
            builder: (context, setState) => WrChip(
              label: 'Họp',
              selected: selected,
              onTap: () => setState(() => selected = !selected),
            ),
          ),
        ),
      );

      final matUnselected = tester.widget<Material>(
        find.descendant(
          of: find.byType(WrChip),
          matching: find.byType(Material),
        ),
      );
      expect(matUnselected.color, WrTokens.bgSubtle);

      await tester.tap(find.byType(WrChip));
      await tester.pump();

      final matSelected = tester.widget<Material>(
        find.descendant(
          of: find.byType(WrChip),
          matching: find.byType(Material),
        ),
      );
      expect(matSelected.color, WrTokens.accentAquaSoft);
    });
  });

  group('WrOptionRow', () {
    testWidgets('hien tieu de, mo ta va doi mau vien/nen khi chon', (
      tester,
    ) async {
      var tapped = false;
      await tester.pumpWidget(
        _wrap(
          WrOptionRow(
            title: 'Lựa chọn 1',
            subtitle: 'Mô tả ngắn',
            selected: true,
            onTap: () => tapped = true,
          ),
        ),
      );

      expect(find.text('Lựa chọn 1'), findsOneWidget);
      expect(find.text('Mô tả ngắn'), findsOneWidget);

      final box = tester.widget<Container>(
        find.descendant(
          of: find.byType(WrOptionRow),
          matching: find.byType(Container),
        ),
      );
      final deco = box.decoration! as BoxDecoration;
      expect(deco.color, WrTokens.accentAquaSoft);
      expect((deco.border! as Border).top.color, WrTokens.accentAquaText);

      await tester.tap(find.byType(WrOptionRow));
      expect(tapped, isTrue);
    });
  });

  group('WrStepBars', () {
    testWidgets('mac dinh 4 vach ngang, to dung so buoc hoan thanh', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          WrStepBars(
            completedSteps: const [true, false, true, false],
            activeColor: WrTokens.ctaBg,
          ),
        ),
      );

      final bars = tester
          .widgetList<Container>(
            find.descendant(
              of: find.byType(WrStepBars),
              matching: find.byType(Container),
            ),
          )
          .toList();
      expect(bars, hasLength(4));
      expect((bars[0].decoration! as BoxDecoration).color, WrTokens.ctaBg);
      expect((bars[1].decoration! as BoxDecoration).color, WrTokens.bgSubtle);
      expect((bars[2].decoration! as BoxDecoration).color, WrTokens.ctaBg);
      expect((bars[3].decoration! as BoxDecoration).color, WrTokens.bgSubtle);
    });
  });

  group('WrMotif', () {
    testWidgets('render du 7 loai motif khong loi trong Stack va doc lap', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          SingleChildScrollView(
            child: Column(
              children: [
                for (final kind in WrMotifKind.values)
                  SizedBox(
                    width: 120,
                    height: 120,
                    child: Stack(children: [WrMotif(kind: kind)]),
                  ),
                const WrMotif(
                  kind: WrMotifKind.arcs,
                  small: true,
                  positioned: false,
                ),
              ],
            ),
          ),
        ),
      );

      expect(
        find.byType(WrMotif),
        findsNWidgets(WrMotifKind.values.length + 1),
      );
      expect(
        find.descendant(
          of: find.byType(WrMotif),
          matching: find.byType(CustomPaint),
        ),
        findsNWidgets(WrMotifKind.values.length + 1),
      );
    });
  });
}
