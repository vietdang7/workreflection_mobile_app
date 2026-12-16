// Màn thanh toán Premium — chuyển khoản ngân hàng qua VietQR.
//
// Bám theo `src/pages/Payment.tsx` của web: cùng tài khoản nhận tiền, cùng quy
// ước mã đơn `CNC…`, cùng cửa sổ 30 phút và nhịp hỏi lại 3 giây. Webhook ngân
// hàng không phân biệt đơn đến từ web hay app — nó chỉ dò mã trong nội dung
// chuyển khoản.
//
// Vòng đời một đơn:
//   tạo đơn 'pending'  →  hiện QR  →  người dùng chuyển khoản
//        →  SePay gọi webhook  →  complete_payment  →  status = 'paid'
//        →  màn này thấy 'paid' khi hỏi lại  →  mở khoá Premium
//
// Nhánh 0đ (voucher giảm 100%) không có QR: gọi thẳng complete_payment, đúng
// nhánh mà RLS cho phép chủ đơn tự hoàn tất.

import '../../../core/l10n/wr_tr.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/data/payment_repository.dart';
import '../../../core/logic/wr_payment.dart';
import '../../../core/logic/wr_pricing.dart';
import '../../../core/theme/wr_tokens.dart';
import '../../../core/widgets/wr_card.dart';
import '../../../core/widgets/wr_sheet.dart';
import '../../profile/profile_providers.dart';
import '../wr_providers.dart';
import '../../../core/widgets/wr_paragraph.dart';
import '../../../core/widgets/wr_title_text.dart';

class WrPaymentScreen extends ConsumerStatefulWidget {
  const WrPaymentScreen({super.key, this.plan});

  /// Gói người dùng đã chọn ở Paywall (năm hay tháng).
  ///
  /// null khi màn này được mở thẳng, không đi qua Paywall — khi đó lấy gói chọn
  /// sẵn (`wrPremiumPricingProvider`) để không có đường nào dẫn tới màn thanh
  /// toán mà không biết đang bán gói nào.
  final WrPremiumPricing? plan;

  @override
  ConsumerState<WrPaymentScreen> createState() => _WrPaymentScreenState();
}

class _WrPaymentScreenState extends ConsumerState<WrPaymentScreen> {
  WrOrder? _order;
  String? _fatalError;
  bool _creating = true;

  /// Đã hoàn tất — hiện màn cảm ơn thay vì QR.
  bool _done = false;

  Duration _remaining = kPaymentWindow;
  Timer? _ticker;
  Timer? _poller;

  // Voucher
  final _voucherCtl = TextEditingController();
  String? _voucherError;
  bool _voucherBusy = false;
  String? _appliedCode;

  // Đơn 0đ
  bool _completingFree = false;
  String? _freeError;

  // Hoá đơn
  WrInvoiceForm _invoice = const WrInvoiceForm();
  Timer? _invoiceDebounce;

  String? _copiedField;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _createOrder());
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _poller?.cancel();
    _invoiceDebounce?.cancel();
    _voucherCtl.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------------
  // Vòng đời đơn
  // ---------------------------------------------------------------------

  Future<void> _createOrder() async {
    final WrPremiumPricing pricing =
        widget.plan ?? await ref.read(wrPremiumPricingProvider.future);

    // Không có product_id thì không tạo đơn: complete_payment tra
    // `cc_products` bằng id để biết cấp Premium bao nhiêu ngày, thiếu là đơn
    // trả tiền xong mà không rõ hạn.
    if (!pricing.canPurchase) {
      if (!mounted) return;
      setState(() {
        _creating = false;
        _fatalError = tr(
          'Chưa đọc được gói Premium từ hệ thống. '
              'Bạn thử lại sau ít phút giúp mình nhé.',
          'Could not read the Premium plans. '
              'Please try again in a few minutes.',
        );
      });
      return;
    }

    try {
      final repo = ref.read(paymentRepositoryProvider);

      // Nhặt lại đơn còn hạn trước khi tạo mới. Bấm nâng cấp rồi thoát ra vài
      // lần sẽ để lại một loạt đơn 'expired' rác trong bảng quản trị.
      final reused = await repo.findReusablePendingOrder(
        productId: pricing.productId!,
        amount: pricing.currentPrice,
      );
      final order =
          reused ??
          await repo.createPremiumOrder(
            productId: pricing.productId!,
            amount: pricing.currentPrice,
            currency: pricing.currency,
          );

      if (!mounted) return;
      setState(() {
        _order = order;
        // Đơn dùng lại thì đếm nốt phần hạn còn lại, không quay về 30 phút.
        _remaining = _remainingFor(order);
        _creating = false;
      });
      _startTimers();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _creating = false;
        _fatalError = tr(
          'Không tạo được đơn hàng. Kiểm tra kết nối rồi thử lại.',
          'Could not create the order. Check your connection and try again.',
        );
      });
    }
  }

  /// Hạn còn lại của [order]. Đơn không ghi `expires_at` thì cho trọn cửa sổ.
  Duration _remainingFor(WrOrder order) {
    final at = order.expiresAt;
    if (at == null) return kPaymentWindow;
    final left = at.difference(DateTime.now().toUtc());
    if (left.isNegative) return Duration.zero;
    // Kẹp trên: đơn có hạn dài bất thường cũng không hiện quá cửa sổ chuẩn.
    return left > kPaymentWindow ? kPaymentWindow : left;
  }

  void _startTimers() {
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      final next = _remaining - const Duration(seconds: 1);
      if (next.inSeconds <= 0) {
        setState(() => _remaining = Duration.zero);
        _expire();
        return;
      }
      setState(() => _remaining = next);
    });

    _poller = Timer.periodic(kPaymentPollInterval, (_) => _poll());
  }

  Future<void> _poll() async {
    final order = _order;
    if (order == null || _done) return;
    try {
      final fresh = await ref
          .read(paymentRepositoryProvider)
          .getOrder(order.id);
      if (!mounted) return;
      if (fresh.isPaid) {
        _onPaid();
      } else {
        setState(() => _order = fresh);
      }
    } catch (_) {
      // Mất mạng chốc lát thì bỏ qua nhịp này, nhịp sau hỏi lại. Không báo lỗi
      // vì người dùng đang chờ chuyển khoản, hiện lỗi chỉ làm họ hoang mang.
    }
  }

  void _onPaid() {
    _ticker?.cancel();
    _poller?.cancel();
    // Bỏ công tắc thử nghiệm nếu đang bật. Nó nằm cao hơn mọi nguồn quyền
    // khác trong wrEntitlementProvider, nên một công tắc "ép miễn phí" bỏ quên
    // sẽ nuốt trọn gói vừa mua: tiền đã trả, DB đã cấp, mà app vẫn khoá.
    // Mua thật thì phải thắng công cụ thử nghiệm.
    if (ref.read(canTogglePremiumProvider)) {
      ref.read(premiumOverrideProvider.notifier).set(null);
    }
    // Đọc lại quyền: cc_profiles.role vừa được complete_payment nâng lên
    // 'premium', không làm mới thì app vẫn tưởng đang là Free.
    ref.invalidate(ccProfileProvider);
    ref.invalidate(wrEntitlementProvider);
    if (!mounted) return;
    setState(() => _done = true);
  }

  Future<void> _expire() async {
    _ticker?.cancel();
    _poller?.cancel();
    final order = _order;
    if (order == null) return;
    try {
      await ref.read(paymentRepositoryProvider).expireOrder(order.id);
    } catch (_) {
      // Đánh dấu hết hạn thất bại cũng không sao: đơn 'pending' quá hạn không
      // gây hại, và người dùng vẫn thấy màn hết giờ.
    }
    if (!mounted) return;
    setState(() => _order = order.copyWith(status: 'expired'));
  }

  /// Bắt đầu lại từ đầu sau khi đơn hết hạn — tạo đơn mới, hẹn giờ mới.
  void _restart() {
    setState(() {
      _order = null;
      _creating = true;
      _remaining = kPaymentWindow;
      _appliedCode = null;
      _voucherError = null;
      _voucherCtl.clear();
      _invoice = const WrInvoiceForm();
      _completingFree = false;
      _freeError = null;
    });
    _createOrder();
  }

  /// Đơn 0đ: không có gì để chuyển khoản, tự hoàn tất.
  Future<void> _completeFree() async {
    final order = _order;
    if (order == null || _completingFree) return;
    setState(() {
      _completingFree = true;
      _freeError = null;
    });
    try {
      await ref.read(paymentRepositoryProvider).completeFreeOrder(order.id);
      _onPaid();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _completingFree = false;
        // Kèm nguyên văn lỗi server. Một câu chung chung "thử lại giúp mình"
        // đã từng giấu mất lỗi 42883 của RPC, phải đi dựng đơn thử mới lần ra.
        _freeError = tr(
          'Không hoàn tất được đơn.\n$e',
          'Could not complete the order.\n$e',
        );
      });
    }
  }

  // ---------------------------------------------------------------------
  // Voucher
  // ---------------------------------------------------------------------

  Future<void> _applyVoucher() async {
    final order = _order;
    if (order == null) return;
    setState(() {
      _voucherBusy = true;
      _voucherError = null;
    });
    try {
      final role = ref.read(ccProfileProvider).valueOrNull?['role'] as String?;
      final updated = await ref
          .read(paymentRepositoryProvider)
          .applyVoucher(order: order, code: _voucherCtl.text, userRole: role);
      if (!mounted) return;
      setState(() {
        _order = updated;
        _appliedCode = _voucherCtl.text.trim().toUpperCase();
        _voucherBusy = false;
      });
      // Giảm 100% thì không còn gì để quét — đi thẳng tới hoàn tất.
      if (updated.isFree) await _completeFree();
    } on WrVoucherException catch (e) {
      if (!mounted) return;
      setState(() {
        _voucherError = e.message;
        _voucherBusy = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _voucherError = tr(
          'Có lỗi xảy ra, thử lại giúp mình',
          'Something went wrong, please try again',
        );
        _voucherBusy = false;
      });
    }
  }

  /// Mở bảng gợi ý mã. Chọn một mã là điền vào ô rồi áp dụng luôn, như web.
  Future<void> _openVoucherList() async {
    final repo = ref.read(paymentRepositoryProvider);
    final role = ref.read(ccProfileProvider).valueOrNull?['role'] as String?;
    final userId = ref.read(ccProfileProvider).valueOrNull?['id'] as String?;

    final picked = await showWrSheet<String>(
      context: context,
      label: tr('Chọn mã giảm giá', 'Pick a discount code'),
      closeLabel: tr('Đóng', 'Close'),
      builder: (_) => _VoucherListSheet(
        load: () async {
          final all = await repo.listVouchers();
          return selectableVouchers(all, userId: userId, userRole: role);
        },
      ),
    );

    if (picked == null || !mounted) return;
    _voucherCtl.text = picked;
    await _applyVoucher();
  }

  Future<void> _removeVoucher() async {
    final order = _order;
    if (order == null) return;
    setState(() => _voucherBusy = true);
    try {
      final updated = await ref
          .read(paymentRepositoryProvider)
          .removeVoucher(order);
      if (!mounted) return;
      setState(() {
        _order = updated;
        _appliedCode = null;
        _voucherCtl.clear();
        _voucherError = null;
        _freeError = null;
      });
    } finally {
      if (mounted) setState(() => _voucherBusy = false);
    }
  }

  // ---------------------------------------------------------------------
  // Hoá đơn
  // ---------------------------------------------------------------------

  void _updateInvoice(WrInvoiceForm next) {
    setState(() => _invoice = next);
    // Lưu trễ 500ms như web: gõ tới đâu ghi tới đó sẽ nện DB mỗi phím.
    _invoiceDebounce?.cancel();
    _invoiceDebounce = Timer(const Duration(milliseconds: 500), () {
      final order = _order;
      if (order == null) return;
      ref
          .read(paymentRepositoryProvider)
          .saveInvoiceInfo(order.id, next)
          .catchError((_) {
            // Lưu hụt một nhịp không chặn thanh toán; lần gõ sau ghi đè lại.
          });
    });
  }

  Future<void> _copy(String text, String field) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    setState(() => _copiedField = field);
    Timer(const Duration(seconds: 2), () {
      if (mounted) setState(() => _copiedField = null);
    });
  }

  // ---------------------------------------------------------------------
  // Giao diện
  // ---------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final isOrderList =
        !_creating &&
        _fatalError == null &&
        !_done &&
        _order != null &&
        _order!.status != 'expired';

    return Scaffold(
      backgroundColor: Colors.transparent,
      resizeToAvoidBottomInset: false,
      body: Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => Navigator.of(context).maybePop(),
            ),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: WrSheetFrame(
              avoidKeyboard: true,
              scrollable: !isOrderList,
              label: tr('Thanh toán', 'Payment'),
              closeLabel: tr('Đóng', 'Close'),
              onClose: () => Navigator.of(context).maybePop(),
              contentPadding: isOrderList
                  ? const EdgeInsets.fromLTRB(20, 4, 20, 28)
                  : const EdgeInsets.fromLTRB(20, 0, 20, 12),
              child: _body(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _body() {
    if (_creating) {
      return Padding(
        key: const Key('wr_payment_loading'),
        padding: const EdgeInsets.symmetric(vertical: 48),
        child: Center(
          child: CircularProgressIndicator(color: WrTokens.ctaBg),
        ),
      );
    }

    final fatal = _fatalError;
    if (fatal != null) {
      return _Message(key: const Key('wr_payment_error'), text: fatal);
    }

    if (_done) return const _SuccessView(key: Key('wr_payment_success'));

    final order = _order;
    if (order == null) {
      return _Message(
        key: const Key('wr_payment_error'),
        text: tr('Không tạo được đơn hàng.', 'Could not create the order.'),
      );
    }

    if (order.status == 'expired') {
      return _ExpiredView(
        key: const Key('wr_payment_expired'),
        order: order,
        onRetry: _restart,
      );
    }

    return ListView(
      padding: EdgeInsets.zero,
      children: [
        _CountdownBar(remaining: _remaining),
        const SizedBox(height: 16),
        _AmountCard(order: order),
        const SizedBox(height: 14),
        _VoucherCard(
          controller: _voucherCtl,
          appliedCode: _appliedCode,
          error: _voucherError,
          busy: _voucherBusy,
          onApply: _applyVoucher,
          onRemove: _removeVoucher,
          onBrowse: _openVoucherList,
        ),
        const SizedBox(height: 14),
        if (order.isFree)
          _FreeOrderCard(
            busy: _completingFree,
            error: _freeError,
            onComplete: _completeFree,
          )
        else ...[
          _QrCard(order: order),
          const SizedBox(height: 14),
          _BankCard(order: order, copiedField: _copiedField, onCopy: _copy),
        ],
        const SizedBox(height: 14),
        _InvoiceCard(form: _invoice, onChanged: _updateInvoice),
        if (!order.isFree) ...[
          const SizedBox(height: 18),
          const _WaitingNote(),
        ],
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Thành phần
// ---------------------------------------------------------------------------

class _Card extends StatelessWidget {
  const _Card({required this.child, super.key});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return WrCard(
      padding: const EdgeInsets.all(16),
      child: child,
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.text, super.key});
  final String text;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Text(
          wrKeepCompounds(text),
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 16.5,
            color: WrTokens.textSecondary,
            height: 1.5,
          ),
        ),
      ),
    );
  }
}

class _CountdownBar extends StatelessWidget {
  const _CountdownBar({required this.remaining});
  final Duration remaining;

  @override
  Widget build(BuildContext context) {
    final urgent = remaining.inMinutes < 5;
    return Container(
      key: const Key('wr_payment_countdown'),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: urgent ? WrTokens.accentCoralSoft : WrTokens.accentAquaSoft,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.schedule,
            size: 17,
            color: urgent ? WrTokens.accentCoral : WrTokens.accentAquaText,
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              wrKeepCompounds(tr(
                'Đơn còn hiệu lực ${formatCountdown(remaining)}',
                'Order valid for ${formatCountdown(remaining)}',
              )),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: urgent ? WrTokens.accentCoral : WrTokens.accentAquaText,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AmountCard extends StatelessWidget {
  const _AmountCard({required this.order});
  final WrOrder order;

  @override
  Widget build(BuildContext context) {
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            wrKeepCompounds(tr('SỐ TIỀN CẦN CHUYỂN', 'AMOUNT TO TRANSFER')),
            style: TextStyle(
              fontSize: 12.5,
              letterSpacing: 0.8,
              fontWeight: FontWeight.w700,
              color: WrTokens.textMuted,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                wrKeepCompounds(formatVndPrice(order.finalAmount)),
                key: const Key('wr_payment_amount'),
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  color: WrTokens.textTitle,
                ),
              ),
              if (order.discountAmount > 0) ...[
                const SizedBox(width: 10),
                Padding(
                  padding: const EdgeInsets.only(bottom: 5),
                  child: Text(
                    wrKeepCompounds(formatVndPrice(order.originalAmount)),
                    style: TextStyle(
                      fontSize: 16.5,
                      color: WrTokens.textMuted,
                      decoration: TextDecoration.lineThrough,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _VoucherCard extends StatelessWidget {
  const _VoucherCard({
    required this.controller,
    required this.appliedCode,
    required this.error,
    required this.busy,
    required this.onApply,
    required this.onRemove,
    required this.onBrowse,
  });

  final TextEditingController controller;
  final String? appliedCode;
  final String? error;
  final bool busy;
  final VoidCallback onApply;
  final VoidCallback onRemove;
  final VoidCallback onBrowse;

  @override
  Widget build(BuildContext context) {
    final applied = appliedCode;
    return _Card(
      key: const Key('wr_payment_voucher'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  wrKeepCompounds(tr('MÃ GIẢM GIÁ', 'DISCOUNT CODE')),
                  style: TextStyle(
                    fontSize: 12.5,
                    letterSpacing: 0.8,
                    fontWeight: FontWeight.w700,
                    color: WrTokens.textMuted,
                  ),
                ),
              ),
              if (applied == null)
                TextButton(
                  key: const Key('wr_payment_voucher_browse'),
                  onPressed: busy ? null : onBrowse,
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: EdgeInsets.zero,
                  ),
                  child: Text(
                    wrKeepCompounds(tr('Chọn mã có sẵn', 'Pick a code')),
                    style: TextStyle(
                      fontSize: 14.5,
                      color: WrTokens.accentNavy,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          if (applied != null)
            Row(
              children: [
                Icon(
                  Icons.check_circle_outlined,
                  size: 18,
                  color: WrTokens.accentAquaText,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    wrKeepCompounds(tr('Đã áp dụng $applied', '$applied applied')),
                    key: const Key('wr_payment_voucher_applied'),
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w600,
                      color: WrTokens.textTitle,
                    ),
                  ),
                ),
                TextButton(
                  key: const Key('wr_payment_voucher_remove'),
                  onPressed: busy ? null : onRemove,
                  child: Text(wrKeepCompounds(tr('Gỡ', 'Remove'))),
                ),
              ],
            )
          else
            Row(
              children: [
                Expanded(
                  child: TextField(
                    key: const Key('wr_payment_voucher_input'),
                    controller: controller,
                    textCapitalization: TextCapitalization.characters,
                    decoration: InputDecoration(
                      hintText: tr('Nhập mã', 'Enter a code'),
                      isDense: true,
                      filled: true,
                      fillColor: WrTokens.bgSubtle,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(color: WrTokens.borderControl),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                ElevatedButton(
                  key: const Key('wr_payment_voucher_apply'),
                  onPressed: busy ? null : onApply,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: WrTokens.accentNavy,
                    foregroundColor: WrTokens.isDark
                        ? WrTokens.bgApp
                        : WrTokens.onDark,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: Text(wrKeepCompounds(tr('Áp dụng', 'Apply'))),
                ),
              ],
            ),
          if (error != null) ...[
            const SizedBox(height: 8),
            Text(
              wrKeepCompounds(error!),
              key: const Key('wr_payment_voucher_error'),
              style: TextStyle(fontSize: 14.5, color: WrTokens.accentCoral),
            ),
          ],
        ],
      ),
    );
  }
}

class _FreeOrderCard extends StatelessWidget {
  const _FreeOrderCard({
    required this.busy,
    required this.error,
    required this.onComplete,
  });

  final bool busy;
  final String? error;
  final VoidCallback onComplete;

  @override
  Widget build(BuildContext context) {
    return _Card(
      key: const Key('wr_payment_free_card'),
      child: Column(
        children: [
          Icon(
            Icons.card_giftcard_outlined,
            size: 34,
            color: WrTokens.accentAquaText,
          ),
          const SizedBox(height: 10),
          WrTitleText(
            tr('Đơn này miễn phí', 'This order is free'),
            style: TextStyle(
              fontSize: 16.5,
              fontWeight: FontWeight.w700,
              color: WrTokens.textTitle,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            wrKeepCompounds(tr(
              'Mã giảm giá đã trừ hết. Không cần chuyển khoản.',
              'The discount covers it all. No transfer needed.',
            )),
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14.5, color: WrTokens.textMuted),
          ),
          if (error != null) ...[
            const SizedBox(height: 12),
            Text(
              wrKeepCompounds(error!),
              key: const Key('wr_payment_free_error'),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: WrTokens.accentCoral,
                height: 1.4,
              ),
            ),
          ],
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              key: const Key('wr_payment_free_complete'),
              onPressed: busy ? null : onComplete,
              style: ElevatedButton.styleFrom(
                backgroundColor: WrTokens.ctaBg,
                foregroundColor: WrTokens.ctaFg,
                minimumSize: const Size(double.infinity, 46),
                padding: const EdgeInsets.symmetric(vertical: 13),
                side: BorderSide(color: WrTokens.accentCoralMotif),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: Text(
                wrKeepCompounds(busy
                    ? tr('Đang xử lý…', 'Processing…')
                    : (error == null
                          ? tr('Nhận Premium', 'Get Premium')
                          : tr('Thử lại', 'Try again'))),
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Bảng gợi ý mã giảm giá. Trả về mã được chọn qua Navigator.pop.
class _VoucherListSheet extends StatefulWidget {
  const _VoucherListSheet({required this.load});

  final Future<List<WrVoucher>> Function() load;

  @override
  State<_VoucherListSheet> createState() => _VoucherListSheetState();
}

class _VoucherListSheetState extends State<_VoucherListSheet> {
  late final Future<List<WrVoucher>> _future = widget.load();

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          wrKeepCompounds(tr(
            'Những mã đang dùng được cho gói Premium.',
            'Codes you can use for Premium right now.',
          )),
          style: TextStyle(fontSize: 14.5, color: WrTokens.textMuted),
        ),
        const SizedBox(height: 14),
        FutureBuilder<List<WrVoucher>>(
          future: _future,
          builder: (context, snap) {
            if (snap.connectionState != ConnectionState.done) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 36),
                child: Center(
                  child: CircularProgressIndicator(color: WrTokens.ctaBg),
                ),
              );
            }
            final list = snap.data ?? const <WrVoucher>[];
            if (list.isEmpty) {
              return Padding(
                key: const Key('wr_payment_voucher_list_empty'),
                padding: const EdgeInsets.symmetric(vertical: 36),
                child: Center(
                  child: Text(
                    wrKeepCompounds(tr(
                      'Chưa có mã nào dành cho bạn lúc này.',
                      'No codes available for you at the moment.',
                    )),
                    style: TextStyle(
                      fontSize: 15.5,
                      color: WrTokens.textMuted,
                    ),
                  ),
                ),
              );
            }
            final now = DateTime.now();
            return Column(
              key: const Key('wr_payment_voucher_list'),
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = 0; i < list.length; i++) ...[
                  if (i > 0) const SizedBox(height: 10),
                  _VoucherTile(
                    voucher: list[i],
                    reason: voucherIneligibleReason(list[i], now: now),
                  ),
                ],
              ],
            );
          },
        ),
      ],
    );
  }
}

class _VoucherTile extends StatelessWidget {
  const _VoucherTile({required this.voucher, required this.reason});

  final WrVoucher voucher;
  final String? reason;

  @override
  Widget build(BuildContext context) {
    final usable = reason == null;
    final maxUses = voucher.maxUses;
    return Opacity(
      opacity: usable ? 1 : 0.55,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: WrTokens.borderControl),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    wrKeepCompounds(voucher.code),
                    style: TextStyle(
                      fontSize: 16.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1,
                      color: WrTokens.textTitle,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    wrKeepCompounds(voucherDiscountLabel(voucher)),
                    style: TextStyle(
                      fontSize: 14.5,
                      color: WrTokens.textSecondary,
                    ),
                  ),
                  if (voucher.validTo != null ||
                      (maxUses != null && maxUses > 0))
                    Padding(
                      padding: const EdgeInsets.only(top: 3),
                      child: Text(
                        wrKeepCompounds([
                          if (voucher.validTo != null)
                            'HSD ${_date(voucher.validTo!)}',
                          if (maxUses != null && maxUses > 0)
                            tr(
                              'còn ${maxUses - voucher.usedCount}/$maxUses lượt',
                              '${maxUses - voucher.usedCount}/$maxUses uses left',
                            ),
                        ].join(' · ')),
                        style: TextStyle(
                          fontSize: 13.5,
                          color: WrTokens.textMuted,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            if (usable)
              ElevatedButton(
                key: Key('wr_payment_voucher_pick_${voucher.code}'),
                onPressed: () => Navigator.of(context).pop(voucher.code),
                style: ElevatedButton.styleFrom(
                  backgroundColor: WrTokens.accentAquaText,
                  foregroundColor: WrTokens.isDark
                      ? WrTokens.bgApp
                      : WrTokens.onDark,
                  visualDensity: VisualDensity.compact,
                ),
                child: Text(wrKeepCompounds(tr('Dùng', 'Use'))),
              )
            else
              Text(
                wrKeepCompounds(reason!),
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: WrTokens.textMuted,
                ),
              ),
          ],
        ),
      ),
    );
  }

  String _date(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
}

class _QrCard extends StatelessWidget {
  const _QrCard({required this.order});
  final WrOrder order;

  @override
  Widget build(BuildContext context) {
    final url = buildVietQrUrl(
      orderCode: order.code,
      amount: order.finalAmount,
    );
    return _Card(
      child: Column(
        children: [
          Text(
            wrKeepCompounds(tr(
              'Mở app ngân hàng và quét mã',
              'Open your banking app and scan the code',
            )),
            style: TextStyle(
              fontSize: 15.5,
              fontWeight: FontWeight.w600,
              color: WrTokens.textTitle,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            wrKeepCompounds(tr(
              'Số tiền và nội dung đã nằm sẵn trong mã',
              'The amount and reference are already in the code',
            )),
            style: TextStyle(fontSize: 14, color: WrTokens.textMuted),
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.network(
              url,
              key: const Key('wr_payment_qr'),
              width: 220,
              height: 220,
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) => SizedBox(
                width: 220,
                height: 220,
                child: Center(
                  child: Text(
                    wrKeepCompounds(tr(
                      'Không tải được mã QR.\nBạn chuyển khoản thủ công\ntheo thông tin bên dưới nhé.',
                      'Could not load the QR code.\nPlease transfer manually\nusing the details below.',
                    )),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14.5,
                      color: WrTokens.textSecondary,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BankCard extends StatelessWidget {
  const _BankCard({
    required this.order,
    required this.copiedField,
    required this.onCopy,
  });

  final WrOrder order;
  final String? copiedField;
  final void Function(String value, String field) onCopy;

  @override
  Widget build(BuildContext context) {
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            wrKeepCompounds(tr('HOẶC CHUYỂN KHOẢN THỦ CÔNG', 'OR TRANSFER MANUALLY')),
            style: TextStyle(
              fontSize: 12.5,
              letterSpacing: 0.8,
              fontWeight: FontWeight.w700,
              color: WrTokens.textMuted,
            ),
          ),
          const SizedBox(height: 12),
          _row(tr('Ngân hàng', 'Bank'), WrBankInfo.bankName, null),
          _row(
            tr('Số tài khoản', 'Account number'),
            WrBankInfo.accountNumber,
            'account',
          ),
          _row(
            tr('Chủ tài khoản', 'Account name'),
            WrBankInfo.accountName,
            null,
          ),
          _row(
            tr('Số tiền', 'Amount'),
            order.finalAmount.round().toString(),
            'amount',
          ),
          _row(tr('Nội dung', 'Reference'), order.code, 'code'),
          const SizedBox(height: 10),
          WrParagraph(
            tr(
              'Giữ nguyên nội dung chuyển khoản. Sai nội dung là hệ thống không '
                  'nhận ra đơn của bạn.',
              'Keep the reference exactly as it is. Get it wrong and the system '
                  'cannot match your order.',
            ),
            style: TextStyle(
              fontSize: 14,
              color: WrTokens.accentCoral,
              height: 1.4,
            ),
            textAlign: TextAlign.start,
          ),
        ],
      ),
    );
  }

  Widget _row(String label, String value, String? copyField) {
    final copied = copyField != null && copiedField == copyField;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          SizedBox(
            width: 104,
            child: Text(
              wrKeepCompounds(label),
              style: TextStyle(fontSize: 14.5, color: WrTokens.textMuted),
            ),
          ),
          Expanded(
            child: Text(
              wrKeepCompounds(value),
              style: TextStyle(
                fontSize: 15.5,
                fontWeight: FontWeight.w600,
                color: WrTokens.textTitle,
              ),
            ),
          ),
          if (copyField != null)
            IconButton(
              key: Key('wr_payment_copy_$copyField'),
              visualDensity: VisualDensity.compact,
              icon: Icon(
                copied ? Icons.check : Icons.copy_rounded,
                size: 17,
                color: copied ? WrTokens.accentAquaText : WrTokens.textMuted,
              ),
              onPressed: () => onCopy(value, copyField),
            ),
        ],
      ),
    );
  }
}

class _InvoiceCard extends StatelessWidget {
  const _InvoiceCard({required this.form, required this.onChanged});

  final WrInvoiceForm form;
  final ValueChanged<WrInvoiceForm> onChanged;

  @override
  Widget build(BuildContext context) {
    final err = form.validationError;
    return _Card(
      key: const Key('wr_payment_invoice'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  wrKeepCompounds(tr('Xuất hoá đơn VAT', 'Issue a VAT invoice')),
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: WrTokens.textTitle,
                  ),
                ),
              ),
              Switch(
                key: const Key('wr_payment_invoice_toggle'),
                value: form.requested,
                activeThumbColor: WrTokens.ctaBg,
                onChanged: (v) => onChanged(form.copyWith(requested: v)),
              ),
            ],
          ),
          if (form.requested) ...[
            const SizedBox(height: 4),
            WrParagraph(
              tr(
                'Hoá đơn phát hành sau khi thanh toán thành công và gửi vào email '
                    'bạn điền ở đây.',
                'The invoice is issued after payment goes through and sent to the '
                    'email you enter here.',
              ),
              style: TextStyle(
                fontSize: 14,
                color: WrTokens.textMuted,
                height: 1.4,
              ),
              textAlign: TextAlign.start,
            ),
            const SizedBox(height: 12),
            _field(
              tr('Tên người mua', 'Buyer name'),
              'invoice_buyer',
              form.buyerName,
              (v) => onChanged(form.copyWith(buyerName: v)),
            ),
            _field(
              tr('Địa chỉ', 'Address'),
              'invoice_address',
              form.address,
              (v) => onChanged(form.copyWith(address: v)),
            ),
            _field(
              tr('Tên đơn vị (nếu có)', 'Company name (optional)'),
              'invoice_legal',
              form.legalName,
              (v) => onChanged(form.copyWith(legalName: v)),
            ),
            _field(
              tr('Mã số thuế (nếu có)', 'Tax code (optional)'),
              'invoice_tax',
              form.taxCode,
              (v) => onChanged(form.copyWith(taxCode: v)),
            ),
            _field(
              tr('Email nhận hoá đơn', 'Email for the invoice'),
              'invoice_email',
              form.email,
              (v) => onChanged(form.copyWith(email: v)),
            ),
            if (err != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  wrKeepCompounds(err),
                  key: const Key('wr_payment_invoice_error'),
                  style: TextStyle(fontSize: 14.5, color: WrTokens.accentCoral),
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _field(
    String label,
    String keyName,
    String value,
    ValueChanged<String> onChangedField,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: TextFormField(
        key: Key('wr_payment_$keyName'),
        initialValue: value,
        onChanged: onChangedField,
        decoration: InputDecoration(
          labelText: label,
          isDense: true,
          filled: true,
          fillColor: WrTokens.bgSubtle,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(color: WrTokens.borderControl),
          ),
        ),
      ),
    );
  }
}

class _WaitingNote extends StatelessWidget {
  const _WaitingNote();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        SizedBox(
          width: 14,
          height: 14,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: WrTokens.textMuted,
          ),
        ),
        const SizedBox(width: 10),
        Flexible(
          child: Text(
            wrKeepCompounds(tr(
              'Đang chờ ngân hàng báo về. Bạn cứ để màn này mở.',
              'Waiting on the bank. Just leave this screen open.',
            )),
            style: TextStyle(fontSize: 14.5, color: WrTokens.textMuted),
          ),
        ),
      ],
    );
  }
}

class _ExpiredView extends StatelessWidget {
  const _ExpiredView({required this.order, required this.onRetry, super.key});

  final WrOrder order;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: WrTokens.amber.withValues(alpha: 0.12),
          ),
          child: Icon(
            Icons.schedule,
            size: 26,
            color: WrTokens.amber,
          ),
        ),
        const SizedBox(height: 8),
        WrTitleText(
          tr('Đơn hàng đã hết hạn', 'This order has expired'),
          style: TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.w800,
            color: WrTokens.textTitle,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          wrKeepCompounds(tr(
            'Phiên thanh toán ${kPaymentWindow.inMinutes} phút đã kết thúc. '
                'Bạn tạo đơn mới rồi quét lại nhé.',
            'The ${kPaymentWindow.inMinutes}-minute payment window has closed. '
                'Create a new order and scan again.',
          )),
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 14,
            color: WrTokens.textSecondary,
            height: 1.4,
          ),
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
          decoration: BoxDecoration(
            color: WrTokens.bgCard,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: WrTokens.borderControl),
          ),
          child: Column(
            children: [
              _row(tr('Mã đơn hàng', 'Order code'), order.code),
              _row(
                tr('Số tiền', 'Amount'),
                formatVndAmount(order.finalAmount),
              ),
              _row(
                tr('Dịch vụ', 'Service'),
                'Work Reflection Premium',
                last: true,
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            key: const Key('wr_payment_expired_retry'),
            onPressed: onRetry,
            icon: const Icon(Icons.refresh, size: 18),
            label: Text(
              wrKeepCompounds(tr('Tạo đơn mới', 'Create a new order')),
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: WrTokens.ctaBg,
              foregroundColor: WrTokens.ctaFg,
              minimumSize: const Size(double.infinity, 46),
              padding: const EdgeInsets.symmetric(vertical: 12),
              side: BorderSide(color: WrTokens.accentCoralMotif),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).maybePop(),
          child: Text(wrKeepCompounds(tr('Để sau', 'Later'))),
        ),
      ],
    );
  }

  Widget _row(String label, String value, {bool last = false}) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 7),
      decoration: last
          ? null
          : BoxDecoration(
              border: Border(bottom: BorderSide(color: WrTokens.divider)),
            ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: Text(
              wrKeepCompounds(label),
              style: TextStyle(fontSize: 13.5, color: WrTokens.textMuted),
            ),
          ),
          const SizedBox(width: 10),
          Flexible(
            flex: 3,
            child: Text(
              wrKeepCompounds(value),
              textAlign: TextAlign.end,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: WrTokens.textTitle,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SuccessView extends StatelessWidget {
  const _SuccessView({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.check_circle_outlined,
            size: 64,
            color: WrTokens.accentAquaText,
          ),
          const SizedBox(height: 18),
          WrTitleText(
            tr('Đã nhận được thanh toán', 'Payment received'),
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: WrTokens.textTitle,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            wrKeepCompounds(tr(
              'Premium đã mở. Toàn bộ phần khoá trước đây giờ dùng được ngay.',
              'Premium is open. Everything that was locked works now.',
            )),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 16,
              color: WrTokens.textSecondary,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 26),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              key: const Key('wr_payment_success_cta'),
              onPressed: () => context.go('/home'),
              style: ElevatedButton.styleFrom(
                backgroundColor: WrTokens.ctaBg,
                foregroundColor: WrTokens.ctaFg,
                minimumSize: const Size(double.infinity, 48),
                padding: const EdgeInsets.symmetric(vertical: 14),
                side: BorderSide(color: WrTokens.accentCoralMotif),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: Text(
                wrKeepCompounds(tr('Bắt đầu dùng', 'Get started')),
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
