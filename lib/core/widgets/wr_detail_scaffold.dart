import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../l10n/wr_tr.dart';
import '../theme/wr_tokens.dart';
import 'eyebrow.dart';
import 'wr_app_background.dart';
import 'wr_hero_header.dart';
import 'wr_paragraph.dart';
import 'wr_pill_back.dart';

/// Khung chung cho các màn đọc mở từ một dòng danh sách.
class WrDetailScaffold extends StatelessWidget {
  const WrDetailScaffold({
    super.key,
    required this.eyebrow,
    required this.title,
    required this.children,
    this.art,
    this.backLabel,
  });

  final String eyebrow;
  final String title;
  final List<Widget> children;

  /// Tab cha của màn.
  final WrHeroArt? art;

  /// Nhãn trên nút quay lại viên thuốc; mặc định "Quay lại".
  final String? backLabel;

  @override
  Widget build(BuildContext context) {
    final banded = art != null;
    final scaffold = Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        elevation: 0,
        automaticallyImplyLeading: false,
        titleSpacing: 16,
        title: Row(
          children: [
            Flexible(
              child: WrPillBack(
                key: const Key('wr_detail_back'),
                label: backLabel ?? tr('Quay lại', 'Back'),
                onTap: () => context.pop(),
              ),
            ),
          ],
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 40),
          children: [
            WrEyebrow(eyebrow),
            const SizedBox(height: 10),
            WrParagraph(
              title,
              style: TextStyle(
                fontFamily: 'Lora',
                fontSize: 24,
                fontWeight: FontWeight.w600,
                color: WrTokens.textTitle,
                height: 1.3,
              ),
              textAlign: TextAlign.start,
            ),
            const SizedBox(height: 20),
            ...children,
          ],
        ),
      ),
    );
    return banded
        ? WrInnerBandBackdrop(art: art!, child: scaffold)
        : WrAppBackground(child: scaffold);
  }
}
