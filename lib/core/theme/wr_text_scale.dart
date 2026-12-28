import 'dart:ui' show clampDouble;

import 'package:flutter/material.dart';

/// Giữ đúng thang cỡ chữ của bản mẫu v586 (`11.5, 13, 15, 17, 20, 24`) khi
/// máy ở mức chuẩn (`systemScale = 1.0`), đồng thời vẫn tôn trọng cỡ chữ hệ
/// thống trong khoảng an toàn `[minSystemScale, maxSystemScale]` (0.85–1.3).
///
/// Đã bỏ đường cong cộng thêm cũ (+1px đến +3px ở chữ nhỏ) từ thời bản UI cũ
/// còn đặt chữ 11–14px: trên các màn mới đã theo đúng thang v586, phần cộng cũ
/// làm chữ thân bài bị phình to thêm 15–20% ngay cả khi máy để mặc định 1.0x.
@immutable
class WrTextScaler implements TextScaler {
  const WrTextScaler({this.systemScale = 1.0});

  /// Hệ số cỡ chữ người dùng đặt trong Cài đặt hệ điều hành.
  final double systemScale;

  /// Chặn trên cho [systemScale]. Hệ điều hành cho kéo tới 2.0–3.0; ở mức đó
  /// các hàng ngang (chip tình huống, thanh tab) tràn viền. 1.3 là mức cao nhất
  /// mà các màn hiện tại còn xếp gọn.
  static const double maxSystemScale = 1.3;

  /// Chặn dưới — vẫn tôn trọng người cố ý chọn chữ nhỏ hơn mặc định, chỉ không
  /// cho nhỏ tới mức phá mục đích của đường cong này.
  static const double minSystemScale = 0.85;

  /// Đọc hệ số hệ thống từ [MediaQuery] rồi bọc lại bằng đường cong.
  factory WrTextScaler.of(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context);
    // TextScaler không phơi ra hệ số trực tiếp (bản nonlinear cũng hợp lệ), nên
    // suy ngược từ một cỡ chữ mẫu.
    final systemScale = scaler.scale(14) / 14;
    return WrTextScaler(systemScale: systemScale);
  }

  @override
  double scale(double fontSize) =>
      fontSize * clampDouble(systemScale, minSystemScale, maxSystemScale);

  @override
  // ignore: deprecated_member_use
  double get textScaleFactor => scale(14) / 14;

  @override
  TextScaler clamp({
    double minScaleFactor = 0,
    double maxScaleFactor = double.infinity,
  }) {
    return WrTextScaler(
      systemScale: clampDouble(systemScale, minScaleFactor, maxScaleFactor),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is WrTextScaler && other.systemScale == systemScale;

  @override
  int get hashCode => systemScale.hashCode;

  @override
  String toString() => 'WrTextScaler(system: $systemScale)';
}

/// Bọc cây widget của app bằng [WrTextScaler]. Đặt ở `MaterialApp.builder` để
/// mọi màn — kể cả dialog và bottom sheet mở qua Navigator gốc — đều nhận.
Widget wrTextScaleBuilder(BuildContext context, Widget? child) {
  return MediaQuery(
    data: MediaQuery.of(context).copyWith(textScaler: WrTextScaler.of(context)),
    child: child ?? const SizedBox.shrink(),
  );
}

/// Vùng chữ giữ đúng cỡ của script Sprint 2: BỎ phần cộng thêm của
/// [WrTextScaler], chỉ còn hệ số cỡ chữ hệ thống (vẫn chặn trong
/// [WrTextScaler.minSystemScale]–[WrTextScaler.maxSystemScale]).
///
/// Dùng cho thẻ có nhiều chữ nhỏ đặt sát nhau mà script đã cân sẵn cỡ: thẻ
/// "Ghi nhận từ hệ thống", thẻ "15 câu hỏi ngắn". Đường cong cộng +2.7px cho
/// chữ 12.5px, nhân cỡ chữ hệ thống 1.15 thì thành ~17px, thẻ phình và chữ rớt
/// dòng (máy thật 13/10).
class WrScriptTextScale extends StatelessWidget {
  const WrScriptTextScale({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final current = MediaQuery.textScalerOf(context);
    final system = current is WrTextScaler
        ? current.systemScale
        : current.scale(14) / 14;
    final clamped = clampDouble(
      system,
      WrTextScaler.minSystemScale,
      WrTextScaler.maxSystemScale,
    );
    return MediaQuery(
      data: MediaQuery.of(
        context,
      ).copyWith(textScaler: TextScaler.linear(clamped)),
      child: child,
    );
  }
}
