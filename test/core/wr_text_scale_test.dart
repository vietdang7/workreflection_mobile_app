import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workreflection_mobile/core/theme/wr_text_scale.dart';

void main() {
  group('WrTextScaler', () {
    const scaler = WrTextScaler();

    test('giữ đúng thang cỡ chữ bản mẫu v586 ở mức chuẩn 1.0x', () {
      for (final size in [11.5, 13.0, 15.0, 17.0, 20.0, 24.0, 32.0, 56.0]) {
        expect(scaler.scale(size), closeTo(size, 0.001));
      }
    });

    test('đơn điệu tăng — không đảo bậc phân cấp cỡ chữ', () {
      var previous = 0.0;
      for (var size = 8.0; size <= 60; size += 0.5) {
        final scaled = scaler.scale(size);
        expect(scaled, greaterThan(previous));
        previous = scaled;
      }
    });

    test('chặn hệ số hệ thống trong khoảng an toàn', () {
      // Người dùng kéo cỡ chữ hệ thống lên 3.0 → chỉ nhận tối đa 1.3.
      expect(
        const WrTextScaler(systemScale: 3).scale(14),
        closeTo(14 * WrTextScaler.maxSystemScale, 0.01),
      );
      expect(
        const WrTextScaler(systemScale: 0.5).scale(14),
        closeTo(14 * WrTextScaler.minSystemScale, 0.01),
      );
    });

    testWidgets('builder gắn scaler vào MediaQuery của cây con', (
      tester,
    ) async {
      late TextScaler seen;
      await tester.pumpWidget(
        MaterialApp(
          builder: wrTextScaleBuilder,
          home: Builder(
            builder: (context) {
              seen = MediaQuery.textScalerOf(context);
              return const SizedBox.shrink();
            },
          ),
        ),
      );

      expect(seen, isA<WrTextScaler>());
      expect(seen.scale(13), closeTo(13.0, 0.01));
    });

    testWidgets('giữ đúng hệ số cỡ chữ người dùng đặt ở hệ thống', (
      tester,
    ) async {
      late TextScaler seen;
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(1.2)),
          child: MaterialApp(
            builder: wrTextScaleBuilder,
            home: Builder(
              builder: (context) {
                seen = MediaQuery.textScalerOf(context);
                return const SizedBox.shrink();
              },
            ),
          ),
        ),
      );

      expect(seen.scale(13), closeTo(13.0 * 1.2, 0.01));
    });
  });
}
