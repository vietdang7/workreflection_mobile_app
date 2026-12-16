// Sheet "Lưu lại hành trình của bạn" (`saveSheetHTML`, mockup v47).
//
// Hiện cho khách 1,1 giây sau màn Xong của lần nhìn lại đầu tiên, MỘT lần.
// Chốt 06/10: đợt này chỉ có Email. Apple và Google làm sau (App Store 4.8:
// có Google thì phải có Sign in with Apple), nên nút Email đứng ở vị trí nút
// chính của mockup.

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/wr_tr.dart';
import '../../../core/theme/wr_tokens.dart';
import '../../../core/widgets/wr_sheet.dart';
import 'package:workreflection_mobile/core/widgets/wr_paragraph.dart';

/// Mở sheet. Trả về khi sheet đóng (người dùng chọn Email hoặc Để sau).
Future<void> showSaveJourneySheet(BuildContext context) async {
  final router = GoRouter.of(context);
  final choice = await showWrSheet<_SaveChoice>(
    context: context,
    showCloseButton: false,
    contentPadding: const EdgeInsets.fromLTRB(20, 4, 20, 22),
    builder: (_) => const WrSaveJourneySheet(),
  );
  if (choice == _SaveChoice.email) {
    await router.push<void>('/auth/save');
  } else if (choice == _SaveChoice.later) {
    router.go('/auth');
  }
}

enum _SaveChoice { email, later }

class WrSaveJourneySheet extends StatelessWidget {
  const WrSaveJourneySheet({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      key: const Key('wr_save_journey_sheet'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          wrKeepCompounds(tr('Dấu ấn đầu tiên', 'Your first mark').toUpperCase()),
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.6,
            color: WrTokens.textMuted,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          wrKeepCompounds(tr('Lưu lại hành trình của bạn', 'Keep your journey')),
          style: TextStyle(
            fontFamily: 'Lora',
            fontSize: 22,
            fontWeight: FontWeight.w600,
            color: WrTokens.textTitle,
            height: 1.35,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          wrKeepCompounds(tr(
            'Bạn vừa để lại dấu ấn đầu tiên. Tạo tài khoản để giữ nó an toàn, '
                'kể cả khi bạn đổi điện thoại hoặc cài lại ứng dụng.',
            'You have just left your first mark. Create an account to keep '
                'it safe, even if you change phones or reinstall the app.',
          )),
          style: TextStyle(
            fontSize: 14.5,
            color: WrTokens.textSecondary,
            height: 1.6,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Icon(
              Icons.lock_outline_rounded,
              size: 16,
              color: WrTokens.accentAquaText,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                wrKeepCompounds(tr(
                  'Nội dung vẫn chỉ mình bạn xem được.',
                  'Only you can see what you write.',
                )),
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: WrTokens.accentAquaText,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton(
            key: const Key('wr_save_sheet_email'),
            onPressed: () => Navigator.of(context).pop(_SaveChoice.email),
            style: OutlinedButton.styleFrom(
              backgroundColor: WrTokens.bgCard,
              foregroundColor: WrTokens.textTitle,
              side: BorderSide(
                color: WrTokens.borderControl,
                width: 1,
              ),
              minimumSize: const Size(double.infinity, 46),
              padding: const EdgeInsets.symmetric(vertical: 13),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: Text(
              wrKeepCompounds(tr('Dùng email', 'Use email')),
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Center(
          child: TextButton(
            key: const Key('wr_save_sheet_later'),
            onPressed: () => Navigator.of(context).pop(_SaveChoice.later),
            style: TextButton.styleFrom(
              foregroundColor: WrTokens.textSecondary,
            ),
            child: Text(
              wrKeepCompounds(tr('Để sau', 'Later')),
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          wrKeepCompounds(tr(
            'Nếu chưa lưu, hành trình chỉ nằm trên thiết bị này và sẽ mất '
                'khi bạn xóa ứng dụng.',
            'Until you save it, your journey lives only on this device and '
                'will be lost if you delete the app.',
          )),
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 12.5,
            color: WrTokens.textMuted,
            height: 1.5,
          ),
        ),
      ],
    );
  }
}
