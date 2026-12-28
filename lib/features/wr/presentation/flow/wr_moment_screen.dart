// Theo `docs/spec-13-12-2026/rules/deep-reflection.json`, Chiêm nghiệm sâu bắt
// đầu thẳng từ bước 1 (`WrStepScreen`), không có màn chọn Human Moment chen
// giữa. Giữ lớp này uỷ quyền sạch về `WrStepScreen` để tương thích ngược.

import 'package:flutter/material.dart';

import 'wr_step_screen.dart';

class WrMomentScreen extends StatelessWidget {
  const WrMomentScreen({super.key});

  @override
  Widget build(BuildContext context) => const WrStepScreen();
}
