import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/l10n/wr_tr.dart';
import '../../../core/theme/wr_text.dart';
import '../../../core/theme/wr_tokens.dart';
import '../../../core/widgets/pill_button.dart';
import 'package:workreflection_mobile/core/widgets/wr_paragraph.dart';
import 'package:workreflection_mobile/core/widgets/wr_back_circle.dart';

/// Story tab screen — shows CTA to launch the full WrStoryFlowScreen.
class WrStoryScreen extends StatelessWidget {
  const WrStoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(10, 8, 22, 0),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: IconButton(
                    icon: const WrNavCircle.back(),
                    onPressed: () {
                      if (context.canPop()) {
                        context.pop();
                      } else {
                        context.go('/home');
                      }
                    },
                  ),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(22, 12, 22, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      wrKeepCompounds(tr('Trải nghiệm của tôi', 'My experience')),
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: WrTokens.textMuted,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      wrKeepCompounds(tr('Story của tôi', 'My Story')),
                      style: TextStyle(
                        fontFamily: WrText.serifFamily,
                        fontSize: 24,
                        fontWeight: FontWeight.w600,
                        color: WrTokens.textTitle,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      wrKeepCompounds(tr(
                        'Câu chuyện từ Dấu ấn hành trình của bạn sẽ hiện ra tại đây.',
                        'Stories from your Journey marks will appear here.',
                      )),
                      style: TextStyle(
                        fontSize: 15,
                        color: WrTokens.textSecondary,
                        height: 1.55,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 22),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        wrKeepCompounds(tr(
                          'Đọc câu chuyện phù hợp với bạn lúc này.',
                          'Read a story that fits where you are right now.',
                        )),
                        style: TextStyle(
                          fontSize: 15,
                          color: WrTokens.textSecondary,
                          height: 1.55,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      WrPillButton(
                        label: tr('Bắt đầu đọc', 'Start reading'),
                        variant: WrPillVariant.coral,
                        onPressed: () => context.push('/wr/story/flow'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
