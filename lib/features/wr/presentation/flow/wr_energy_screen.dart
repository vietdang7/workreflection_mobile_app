// Theo `docs/spec-13-12-2026/rules/deep-reflection.json`, Chiêm nghiệm sâu chỉ
// có 4 bước và KHÔNG còn màn check-in năng lượng lặp lại. Giữ lớp này uỷ quyền
// thẳng về bước 1 (`WrStepScreen`) để `app_router.dart` và các nhánh gọi cũ
// tiếp tục biên dịch sạch cho tới khi dọn route.

import 'package:flutter/material.dart';

import '../../../../core/l10n/wr_tr.dart';
import '../../../../core/models/checkin.dart';
import 'wr_step_screen.dart';

String energyLabel(CheckinEnergy energy) => switch (energy) {
  CheckinEnergy.good => tr('Có năng lượng', 'Energised'),
  CheckinEnergy.ok => tr('Bình thường', 'Steady'),
  CheckinEnergy.low => tr('Mệt mỏi', 'Drained'),
};

class WrEnergyScreen extends StatelessWidget {
  const WrEnergyScreen({super.key});

  @override
  Widget build(BuildContext context) => const WrStepScreen();
}
