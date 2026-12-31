// Trà chiều nghề nghiệp — chương trình offline của WorkReflection.
//
// Mockup v574 (`extDetail('tea')` + `openTea`): màn này là danh sách các buổi
// theo ngày, bấm một buổi thì mở tấm trượt chi tiết có giờ, địa điểm, giá, nghi
// thức, nút giữ ghế qua Zalo và nút "Đăng ký buổi này" (v588, 30/12/2026).
//
// ⚠ KHÔNG hiển thị ảnh ở đây (họp khách 2026-07-29): ảnh của web app co lại trên
//   khung điện thoại thì vỡ bố cục.
//
// Dữ liệu đến từ `cc_workshops` dùng chung với web app, lọc theo category (xem
// `wr_tra_chieu.dart`). App chỉ đọc. Giờ, địa điểm, giá và tên buổi lấy đúng từ
// đó, không viết cứng; lịch mẫu của mockup cũ đã bỏ vì mọi ngày trong đó đã qua.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/data/wr_session_transfer_repository.dart';
import '../../../core/l10n/wr_tr.dart';
import '../../../core/logic/wr_tra_chieu.dart';
import '../../../core/models/workshop_models.dart';
import '../../../core/theme/wr_tokens.dart';
import '../../../core/widgets/wr_card.dart';
import '../../../core/widgets/wr_detail_scaffold.dart';
import '../../../core/widgets/wr_empty_card.dart';
import '../../../core/widgets/wr_hero_header.dart';
import '../../../core/widgets/wr_paragraph.dart';
import '../../../core/widgets/wr_sheet.dart';
import '../../auth/guest_session.dart';
import '../../workshops/workshops_providers.dart';

/// Nghi thức trà chiều — nguyên văn mockup v574, có thứ tự.
List<String> get kTraChieuRules => [
  tr(
    'Không chia sẻ câu chuyện của người khác ra bên ngoài không gian trà chiều.',
    'Do not share other people\'s stories outside the tea table.',
  ),
  tr(
    'Không đưa ra lời khuyên khi chưa được hỏi.',
    'Do not give advice unless asked.',
  ),
  tr(
    'Không cần phải chia sẻ nếu chưa sẵn sàng.',
    'No need to share if you are not ready.',
  ),
];

TextStyle get _para =>
    TextStyle(fontSize: 15, color: WrTokens.textSecondary, height: 1.55);

TextStyle get _tiny =>
    TextStyle(fontSize: 13, color: WrTokens.textMuted, height: 1.55);

// ---------------------------------------------------------------------------

class WrTraChieuScreen extends ConsumerStatefulWidget {
  const WrTraChieuScreen({super.key});

  @override
  ConsumerState<WrTraChieuScreen> createState() => _WrTraChieuScreenState();
}

class _WrTraChieuScreenState extends ConsumerState<WrTraChieuScreen> {
  @override
  void initState() {
    super.initState();
    // Màn Mở rộng nằm dưới còn giữ lịch đã tải. Mở màn này thì đọc lại từ web,
    // danh sách cũ vẫn hiện trong lúc chờ.
    if (ref.exists(activeWorkshopsProvider)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) ref.invalidate(activeWorkshopsProvider);
      });
    }
  }

  Future<void> _refresh() async {
    try {
      ref.invalidate(activeWorkshopsProvider);
      await ref.read(activeWorkshopsProvider.future);
    } catch (_) {
      // Lỗi đã hiện trên màn qua trạng thái của provider.
    }
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(activeWorkshopsProvider);
    final workshops = async.valueOrNull;
    final sessions = upcomingTraChieu(
      workshops ?? const [],
      now: DateTime.now(),
    );

    return WrDetailScaffold(
      art: WrHeroArt.act,
      backLabel: tr('Mở rộng', 'Expand'),
      eyebrow: '',
      title: kTraChieuLabel,
      onRefresh: _refresh,
      children: [
        Text(
          wrKeepWords(
            tr(
              'Nơi gặp gỡ và trò chuyện về nghề nghiệp.',
              'A place to meet and talk about work.',
            ),
          ),
          style: _para,
        ),
        const SizedBox(height: 18),
        if (workshops == null && async.isLoading)
          const Padding(
            key: Key('wr_tra_chieu_loading'),
            padding: EdgeInsets.only(top: 40),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (workshops == null)
          WrEmptyCard(
            key: const Key('wr_tra_chieu_error'),
            body: tr(
              'Chưa tải được lịch. Kiểm tra kết nối rồi thử lại.',
              'Could not load the schedule. Check your connection and try again.',
            ),
            primaryLabel: tr('Thử lại', 'Try again'),
            onPrimary: () => ref.invalidate(activeWorkshopsProvider),
          )
        else if (sessions.isEmpty) ...[
          WrEmptyCard(
            key: const Key('wr_tra_chieu_empty'),
            body: tr(
              'Chưa có buổi nào được mở. Khi có lịch mới, buổi sẽ hiện ở đây.',
              'No session is open yet. New ones will show up here.',
            ),
          ),
          const SizedBox(height: 14),
          _ZaloButton(
            label: tr('Nhắn Zalo để hỏi lịch mới', 'Ask about dates on Zalo'),
            onPressed: () => openTraChieuZalo(context),
          ),
        ] else
          for (final s in sessions) ...[
            if (s != sessions.first) const SizedBox(height: 12),
            _SessionRow(
              key: Key('wr_tra_chieu_session_${s.id}'),
              session: s,
              onTap: () => _showSessionSheet(context, s, ref: ref),
            ),
          ],
      ],
    );
  }
}

/// Một buổi: ngày ở trên, câu hỏi của buổi trong ngoặc cong.
class _SessionRow extends StatelessWidget {
  const _SessionRow({super.key, required this.session, required this.onTap});

  final WorkshopDetail session;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return WrCard(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      onTap: onTap,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(wrKeepCompounds(traChieuWhenLabel(session)), style: _tiny),
                const SizedBox(height: 3),
                Text(
                  wrKeepCompounds(traChieuQuotedTitle(session)),
                  style: TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w600,
                    color: WrTokens.textTitle,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Icon(
            Icons.chevron_right_rounded,
            size: 20,
            color: WrTokens.textMuted,
          ),
        ],
      ),
    );
  }
}

void _showSessionSheet(
  BuildContext context,
  WorkshopDetail session, {
  WidgetRef? ref,
  Future<String?> Function(String workshopKey)? mintToken,
}) {
  final venue = session.location?.trim() ?? '';
  final description = session.description?.trim() ?? '';
  showWrSheet<void>(
    context: context,
    label: kTraChieuLabel,
    closeLabel: tr('Đóng', 'Close'),
    builder: (ctx) => Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 8),
        Text(wrKeepCompounds(traChieuWhenLabel(session)), style: _tiny),
        const SizedBox(height: 4),
        Text(
          wrKeepCompounds(traChieuQuotedTitle(session)),
          style: TextStyle(
            fontFamily: 'Lora',
            fontSize: 19,
            fontWeight: FontWeight.w600,
            color: WrTokens.textTitle,
            height: 1.38,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          wrKeepWords(
            description.isNotEmpty ? description : kTraChieuCardDescription,
          ),
          key: const Key('wr_tra_chieu_sheet_description'),
          style: _para,
        ),
        const SizedBox(height: 6),
        Text(wrKeepCompounds(traChieuFormatLabel(session)), style: _tiny),
        const SizedBox(height: 14),
        _SubtleBox(
          key: const Key('wr_tra_chieu_sheet_price'),
          children: [
            Text(
              wrKeepCompounds(traChieuPriceLabel(session)),
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: WrTokens.textTitle,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              wrKeepCompounds(
                '${tr('Gồm trà và bánh', 'Tea and pastries included')} · '
                '${venue.isEmpty ? kTraChieuNoVenue : venue}',
              ),
              style: _tiny,
            ),
          ],
        ),
        const SizedBox(height: 12),
        _SubtleBox(
          key: const Key('wr_tra_chieu_sheet_rules'),
          children: [
            Text(
              wrKeepCompounds(tr('Nghi thức trà chiều', 'Tea table etiquette')),
              style: _tiny,
            ),
            for (final (i, rule) in kTraChieuRules.indexed)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(width: 20, child: Text('${i + 1}.', style: _para)),
                    Expanded(child: Text(wrKeepCompounds(rule), style: _para)),
                  ],
                ),
              ),
          ],
        ),
        const SizedBox(height: 16),
        _ZaloButton(
          label: tr(
            'Nhắn Zalo để giữ một ghế',
            'Message on Zalo to reserve a seat',
          ),
          onPressed: () {
            Navigator.pop(ctx);
            openTraChieuZalo(context);
          },
        ),
        const SizedBox(height: 8),
        OutlinedButton(
          key: const Key('wr_tra_chieu_register_button'),
          onPressed: () {
            Future<String?> Function(String)? mint = mintToken;
            if (mint == null && ref != null && !ref.read(isGuestProvider)) {
              try {
                final repo = ref.read(wrSessionTransferRepositoryProvider);
                mint = repo.mintTraChieuToken;
              } catch (_) {
                mint = null;
              }
            }
            Navigator.pop(ctx);
            openTraChieuRegistration(context, session, mintToken: mint);
          },
          style: OutlinedButton.styleFrom(
            backgroundColor: WrTokens.bgSubtle,
            foregroundColor: WrTokens.textPrimary,
            minimumSize: const Size.fromHeight(48),
            side: BorderSide(color: WrTokens.borderControl),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          child: Text(
            wrKeepCompounds(
              tr('Đăng ký buổi này', 'Register for this session'),
            ),
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          wrKeepCompounds(
            tr(
              'Mở trang đăng ký của Cloud & Coral. Nếu bạn đã đăng nhập trong '
                  'app, trang sẽ tự đăng nhập giúp bạn; nếu cần, bạn vẫn có '
                  'thể đăng nhập bằng cùng tài khoản WorkReflection.',
              'Opens the Cloud & Coral sign-up page. If you are signed in on '
                  'the app, it signs you in automatically; otherwise you can '
                  'sign in with this same WorkReflection account.',
            ),
          ),
          style: _tiny,
        ),
      ],
    ),
  );
}

class _SubtleBox extends StatelessWidget {
  const _SubtleBox({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: WrTokens.bgSubtle,
      borderRadius: BorderRadius.circular(14),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    ),
  );
}

class _ZaloButton extends StatelessWidget {
  const _ZaloButton({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => ElevatedButton(
    key: const Key('wr_tra_chieu_zalo_button'),
    onPressed: onPressed,
    style: ElevatedButton.styleFrom(
      backgroundColor: WrTokens.ctaBg,
      foregroundColor: WrTokens.ctaFg,
      elevation: 0,
      minimumSize: const Size.fromHeight(48),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: WrTokens.accentCoralMotif),
      ),
    ),
    child: Text(
      wrKeepCompounds(label),
      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
    ),
  );
}

// ---------------------------------------------------------------------------

/// Mở trang đăng ký của buổi trên web.
///
/// Dùng tab trong app (SFSafariViewController trên iOS, Custom Tabs trên
/// Android), KHÔNG dùng WebView trần: WebView không giữ phiên đăng nhập.
/// Trà chiều là buổi gặp ngoài đời nên trả tiền trên web là hợp lệ với kho ứng
/// dụng, khác với Premium.
Future<void> openTraChieuRegistration(
  BuildContext context,
  WorkshopDetail session, {
  Future<String?> Function(String workshopKey)? mintToken,
}) async {
  final messenger = ScaffoldMessenger.maybeOf(context);
  final key = traChieuUrlKey(session);
  String? token;
  if (mintToken != null) {
    try {
      token = await mintToken(key);
    } catch (_) {
      token = null;
    }
  }
  final uri = Uri.parse(traChieuWebUrlWithToken(key, token));
  for (final mode in const [
    LaunchMode.inAppBrowserView,
    LaunchMode.externalApplication,
  ]) {
    try {
      if (await launchUrl(uri, mode: mode)) return;
    } catch (_) {
      // Máy không mở được kiểu này thì thử kiểu sau.
    }
  }
  messenger?.showSnackBar(
    SnackBar(
      content: Text(
        wrKeepCompounds(
          tr(
            'Không mở được trang đăng ký. Bạn thử lại, hoặc nhắn Zalo nhé.',
            'Could not open the sign-up page. Try again, or message on Zalo.',
          ),
        ),
      ),
    ),
  );
}

/// Mở Zalo để giữ chỗ.
Future<void> openTraChieuZalo(BuildContext context) async {
  final url = kTraChieuZaloUrl.isNotEmpty
      ? kTraChieuZaloUrl
      : kTraChieuDefaultZaloUrl;
  var opened = false;
  try {
    opened = await launchUrl(
      Uri.parse(url),
      mode: LaunchMode.externalApplication,
    );
  } catch (_) {
    opened = false;
  }
  if (!opened) {
    try {
      opened = await launchUrl(
        Uri.parse(url),
        mode: LaunchMode.platformDefault,
      );
    } catch (_) {
      opened = false;
    }
  }
  if (!opened && context.mounted) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text(
          wrKeepCompounds(tr('Giữ chỗ Trà Chiều', 'Tea Time Reservation')),
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: WrTokens.textTitle,
          ),
        ),
        content: Text(
          wrKeepCompounds(
            tr(
              'Mở ứng dụng Zalo và gửi tin nhắn “TRÀ CHIỀU” đến số 0866883047 để giữ một ghế tham gia.',
              'Open Zalo and send message “TEA TIME” to 0866883047 to reserve a seat.',
            ),
          ),
          style: TextStyle(
            fontSize: 14.5,
            color: WrTokens.textPrimary,
            height: 1.6,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Clipboard.setData(const ClipboardData(text: '0866883047'));
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    tr(
                      'Đã sao chép số Zalo 0866883047',
                      'Copied Zalo number 0866883047',
                    ),
                  ),
                ),
              );
            },
            child: Text(
              tr('Sao chép số', 'Copy number'),
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: WrTokens.accentAquaText,
              ),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              tr('Đã hiểu', 'Got it'),
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: WrTokens.accentNavy,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
