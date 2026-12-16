// Tài liệu bối cảnh (JD · CV) — Hai Lớp v1.2 §III & §IV.
//
//   Tải lên  : Free (giới hạn số lượng — WrEntitlement.maxContextDocuments)
//   AI đọc và phân tích : Premium (Edge Function `wr-doc-analyze`)
//
// File nằm trong Supabase Storage bucket `context-docs`, đường dẫn lưu vào
// `wr_context_documents.file_path`. Từ 2026-08-04, `wr-doc-analyze` đọc file
// bằng model nhìn được hình, trích chữ vào `extracted_text` và bản phân tích có
// cấu trúc vào `analysis`.
//
// Nội dung đó chảy tiếp đi ba nơi, nên màn này không phải một kho lưu trữ chết:
//   • Trợ lý trò chuyện — `wr-chat/user_context.ts` đọc nguyên văn JD/CV.
//   • Đối chiếu kỹ năng — `wrSkillJdMatchProvider` qua `wrJobContextTextProvider`.
//   • Cơ hội phát triển — khoảng trống giữa công việc và kỹ năng đã hình thành.

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/data/wr_intelligence_repository.dart';
import '../../../core/data/wr_jd_text.dart';
import '../../../core/data/wr_repository.dart';
import '../../../core/l10n/wr_tr.dart';
import '../../../core/logic/wr_entitlement.dart';
import '../../../core/logic/wr_jd_reader.dart';
import '../../../core/models/wr_content.dart';
import '../../../core/models/wr_intelligence.dart';
import '../../../core/theme/wr_tokens.dart';
import '../../../core/widgets/eyebrow.dart';
import '../../../core/widgets/wr_ai_consent_sheet.dart';
import '../../../core/widgets/wr_card.dart';
import '../../../core/widgets/wr_option_row.dart';
import '../../../core/widgets/wr_paragraph.dart';
import '../../../core/widgets/wr_premium_lock.dart';
import '../../../core/widgets/wr_sheet.dart';
import '../jd_local_reading.dart';
import '../wr_providers.dart';

List<(String, String)> get _kDocTypes => <(String, String)>[
  ('jd', tr('Mô tả công việc (JD)', 'Job description (JD)')),
  ('cv', tr('Hồ sơ năng lực (CV)', 'CV / résumé')),
  ('other', tr('Tài liệu khác', 'Other document')),
];

String docTypeLabel(String? type) => _kDocTypes
    .firstWhere((e) => e.$1 == type, orElse: () => _kDocTypes.last)
    .$2;

/// Một file đã chọn. Tách khỏi `file_picker` để test bơm được file giả mà không
/// cần chạm vào trình chọn file của hệ điều hành.
typedef PickedDoc = ({String name, String ext, List<int> bytes});

/// Hàm chọn file — bơm được trong test.
typedef DocPicker = Future<PickedDoc?> Function();

Future<PickedDoc?> _pickWithFilePicker() async {
  final result = await FilePicker.pickFiles(
    type: FileType.custom,
    allowedExtensions: kContextDocExtensions,
    withData: true,
  );
  final file = result?.files.firstOrNull;
  final bytes = file?.bytes;
  if (file == null || bytes == null) return null;
  return (
    name: file.name,
    ext: (file.extension ?? file.name.split('.').last).toLowerCase(),
    bytes: bytes,
  );
}

class WrContextDocScreen extends ConsumerStatefulWidget {
  const WrContextDocScreen({super.key, this.picker});

  /// Cho phép test bơm trình chọn file giả.
  final DocPicker? picker;

  @override
  ConsumerState<WrContextDocScreen> createState() => _WrContextDocScreenState();
}

class _WrContextDocScreenState extends ConsumerState<WrContextDocScreen> {
  bool _busy = false;
  String? _errorMsg;

  /// Id tài liệu đang được AI đọc — để đúng thẻ đó hiện vòng quay.
  String? _analyzingId;

  Future<void> _addDocument(String docType) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _errorMsg = null;
    });
    try {
      final picked = await (widget.picker ?? _pickWithFilePicker)();
      if (picked == null) {
        if (mounted) setState(() => _busy = false);
        return;
      }
      final userId = ref.read(currentUserIdProvider);
      if (userId == null) {
        throw StateError(tr('chưa đăng nhập', 'not signed in'));
      }

      final path = await ref
          .read(wrRepositoryProvider)
          .uploadContextDocument(picked.bytes, picked.ext, docType);

      final id = await ref
          .read(wrIntelligenceRepositoryProvider)
          .insertContextDocument(
            WrContextDocument(userId: userId, docType: docType, filePath: path),
          );
      ref.invalidate(wrContextDocumentsProvider);

      // Tải lên xong thì ĐỌC LUÔN, không bắt người dùng bấm thêm một nút nữa.
      // Họ vừa chọn file JD của mình; không ai làm việc đó rồi lại muốn nó nằm
      // im. Bấm tay chỉ còn dành cho lần đọc lại khi hỏng.
      if (id != null && mounted) {
        setState(() => _busy = false);
        await _analyze(id);
        return;
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _errorMsg = tr(
            'Chưa tải lên được. Bạn thử lại giúp nhé.',
            'Upload failed. Please try again.',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Nhờ máy chủ đọc tài liệu. Dùng cho cả lần đầu lẫn nút "Đọc lại".
  Future<void> _analyze(String documentId) async {
    if (_analyzingId != null) return;

    // Đây là luồng gửi đi NHIỀU dữ liệu riêng tư nhất của app: toàn bộ nội dung
    // JD hoặc CV, kể cả những phần người dùng không hề nhắc tới trong app. Nên
    // cổng chặn đặt ở đây, trước cả khi hiện vòng quay "đang đọc".
    if (!await ensureAiConsent(context, ref)) return;

    setState(() {
      _analyzingId = documentId;
      _errorMsg = null;
    });
    try {
      await ref
          .read(wrIntelligenceRepositoryProvider)
          .analyzeContextDocument(documentId);
      ref.invalidate(wrContextDocumentsProvider);
      // Bối cảnh công việc vừa đổi: phần đối chiếu kỹ năng và Cơ hội phát triển
      // đang đọc chính nguồn này, để nguyên thì hai màn kia còn nói theo dữ
      // liệu cũ cho tới lần mở app sau.
      ref.invalidate(wrJobContextTextProvider);
    } on WrDocAnalysisException catch (e) {
      if (mounted) setState(() => _errorMsg = e.message);
      ref.invalidate(wrContextDocumentsProvider);
    } catch (_) {
      if (mounted) {
        setState(
          () => _errorMsg = tr(
            'Chưa đọc được tài liệu này. Bạn thử lại nhé.',
            'Could not read this document. Please try again.',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _analyzingId = null);
    }
  }

  Future<void> _delete(WrContextDocument doc) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          wrKeepCompounds(tr('Xoá tài liệu này?', 'Delete this document?')),
        ),
        content: Text(
          wrKeepCompounds(
            tr(
              'Nội dung đã đọc từ ${docTypeLabel(doc.docType).toLowerCase()} cũng '
                  'sẽ không còn được dùng cho gợi ý nữa.',
              'What was read from your ${docTypeLabel(doc.docType).toLowerCase()} '
                  'will no longer be used for prompts either.',
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(wrKeepCompounds(tr('Giữ lại', 'Keep it'))),
          ),
          TextButton(
            key: const Key('wr_context_doc_delete_confirm'),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(wrKeepCompounds(tr('Xoá', 'Delete'))),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await ref.read(wrIntelligenceRepositoryProvider).deleteContextDocument(doc);
    ref.invalidate(wrContextDocumentsProvider);
    ref.invalidate(wrJobContextTextProvider);
  }

  // ── Đọc JD ngay trên máy (spec 13/12, tầng 2) ─────────────────────────────

  final _companyCtrl = TextEditingController();
  bool _readingLocal = false;
  String? _localError;

  @override
  void dispose() {
    _companyCtrl.dispose();
    super.dispose();
  }

  /// Chọn tệp, tách chữ, xoá thông tin cá nhân, dò cờ, lưu cờ trên máy.
  /// Chữ của JD chỉ nằm trong bộ nhớ lúc đọc, không lưu và không gửi đi.
  Future<void> _readOnDevice() async {
    if (_readingLocal) return;
    setState(() {
      _readingLocal = true;
      _localError = null;
    });
    try {
      final picked = await (widget.picker ?? _pickWithFilePicker)();
      if (picked == null) return;
      final userId = ref.read(currentUserIdProvider);
      if (userId == null) {
        throw StateError(tr('chưa đăng nhập', 'not signed in'));
      }
      final raw = await ref
          .read(wrJdTextExtractorProvider)
          .extract(picked.bytes, picked.ext);
      final text = redactJdText(raw, companyName: _companyCtrl.text);
      if (text.trim().isEmpty) {
        if (mounted) {
          setState(
            () => _localError = tr(
              'Mình chưa thấy chữ nào trong tệp này. Tệp chụp hoặc quét thành '
                  'hình thì chưa đọc được, bạn thử bản PDF hoặc Word gốc nhé.',
              'No text found in this file. Scanned or photographed files '
                  'cannot be read yet; please try the original PDF or Word file.',
            ),
          );
        }
        return;
      }
      final reading = WrJdReading(
        fileName: picked.name,
        readAt: DateTime.now(),
        flags: readJdFlags(text),
      );
      await ref.read(wrJdLocalStoreProvider).save(userId, reading);
      ref.invalidate(wrJdLocalReadingProvider);
    } catch (_) {
      if (mounted) {
        setState(
          () => _localError = tr(
            'Chưa đọc được tệp này. Bạn thử lại, hoặc dùng tệp PDF hay Word khác nhé.',
            'Could not read this file. Please try again or use another PDF or Word file.',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _readingLocal = false);
    }
  }

  Future<void> _clearLocal() async {
    final userId = ref.read(currentUserIdProvider);
    if (userId == null) return;
    await ref.read(wrJdLocalStoreProvider).clear(userId);
    ref.invalidate(wrJdLocalReadingProvider);
  }

  Future<void> _pickType() async {
    final type = await showWrSheet<String>(
      context: context,
      label: tr('Chọn loại tài liệu', 'Choose document type'),
      closeLabel: tr('Đóng', 'Close'),
      builder: (ctx) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 8),
          for (var i = 0; i < _kDocTypes.length; i++) ...[
            if (i > 0) const SizedBox(height: 10),
            WrOptionRow(
              title: _kDocTypes[i].$2,
              onTap: () => Navigator.of(ctx).pop(_kDocTypes[i].$1),
            ),
          ],
        ],
      ),
    );
    if (type != null) await _addDocument(type);
  }

  @override
  Widget build(BuildContext context) {
    final entitlement =
        ref.watch(wrEntitlementProvider).valueOrNull ??
        WrEntitlement(plan: WrPlan.free);
    final docs = ref.watch(wrContextDocumentsProvider).valueOrNull ?? const [];
    final local = ref.watch(wrJdLocalReadingProvider).valueOrNull;
    final canUpload = entitlement.canUploadContextDocument(docs.length);
    final maxDocs = entitlement.maxContextDocuments;
    final canAnalyze = entitlement.canUseFeature(
      WrPremiumFeature.contextDocAnalysis,
    );

    final noticeBox = Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: WrTokens.bgSubtle,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: WrTokens.borderControl),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            wrKeepCompounds(tr('Trước khi tải lên', 'Before uploading')),
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: WrTokens.textTitle,
            ),
          ),
          const SizedBox(height: 4),
          WrParagraph(
            tr(
              'Vui lòng xoá tên công ty và thông tin nhận dạng tổ chức '
                  'trong tài liệu. Phần còn lại, email và số điện thoại '
                  'được xoá tự động trước khi đưa đi đọc.',
              'Please remove company names and identifying details in '
                  'your document. Email addresses and phone numbers are '
                  'stripped automatically before reading.',
            ),
            textAlign: TextAlign.start,
            style: TextStyle(
              fontSize: 13.5,
              height: 1.45,
              color: WrTokens.textSecondary,
            ),
          ),
        ],
      ),
    );

    final docsSection = <Widget>[
      WrEyebrow(tr('Tài liệu của bạn', 'Your documents')),
      const SizedBox(height: 8),
      if (docs.isEmpty)
        const _EmptyDocs()
      else
        for (final d in docs) ...[
          _DocRow(
            doc: d,
            isAnalyzing: _analyzingId != null && _analyzingId == d.id,
            canAnalyze: canAnalyze,
            onAnalyze: d.id == null ? null : () => _analyze(d.id!),
            onDelete: () => _delete(d),
          ),
          const SizedBox(height: 8),
        ],
      if (_errorMsg != null) ...[
        const SizedBox(height: 8),
        Text(
          wrKeepCompounds(_errorMsg!),
          key: const Key('wr_context_doc_error'),
          style: TextStyle(fontSize: 13.5, color: WrTokens.destructive),
        ),
      ],
    ];

    final uploadButton = SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: (_busy || !canUpload) ? null : _pickType,
        style: ElevatedButton.styleFrom(
          backgroundColor: WrTokens.ctaBg,
          foregroundColor: WrTokens.ctaFg,
          disabledBackgroundColor: WrTokens.ctaBg.withValues(alpha: 0.4),
          disabledForegroundColor: WrTokens.ctaFg.withValues(alpha: 0.55),
          minimumSize: const Size(double.infinity, 48),
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: WrTokens.accentCoralMotif),
          ),
          elevation: 0,
        ),
        icon: const Icon(Icons.attach_file_rounded, size: 18),
        label: Text(
          wrKeepCompounds(
            _busy
                ? tr('Đang tải lên…', 'Uploading…')
                : tr(
                    'Gửi tài liệu cho trợ lý',
                    'Send a document to the assistant',
                  ),
          ),
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
      ),
    );

    return Align(
      alignment: Alignment.bottomCenter,
      child: WrSheetFrame(
        avoidKeyboard: true,
        label: tr('Tải JD lên', 'Upload JD'),
        closeLabel: tr('Đóng', 'Close'),
        onClose: () => Navigator.of(context).maybePop(),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 6),
            Text(
              wrKeepCompounds(
                tr('Tải lên JD hoặc CV của bạn', 'Upload your JD or CV'),
              ),
              style: TextStyle(
                fontFamily: 'Lora',
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: WrTokens.textTitle,
                height: 1.3,
              ),
            ),
            const SizedBox(height: 6),
            WrParagraph(
              tr(
                'Bản mô tả công việc giúp các phép thử được phác gần hơn với '
                    'việc bạn đang làm thật, thay vì nói chung chung.',
                'Your job description helps shape practice exercises closer to '
                    'your real work, instead of speaking in general terms.',
              ),
              textAlign: TextAlign.start,
              style: TextStyle(
                fontSize: 14,
                height: 1.45,
                color: WrTokens.textSecondary,
              ),
            ),
            const SizedBox(height: 12),
            noticeBox,
            const SizedBox(height: 12),
            TextField(
              key: const Key('wr_jd_company_field'),
              controller: _companyCtrl,
              textInputAction: TextInputAction.done,
              decoration: InputDecoration(
                labelText: tr(
                  'Tên công ty trong tài liệu (không bắt buộc)',
                  'Company name in the document (optional)',
                ),
                helperText: tr(
                  'App xoá tên này trước khi đọc.',
                  'The app removes this name before reading.',
                ),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                key: const Key('wr_jd_local_pick'),
                onPressed: _readingLocal ? null : _readOnDevice,
                style: ElevatedButton.styleFrom(
                  backgroundColor: WrTokens.ctaBg,
                  foregroundColor: WrTokens.ctaFg,
                  minimumSize: const Size(double.infinity, 48),
                  padding: const EdgeInsets.symmetric(
                    vertical: 12,
                    horizontal: 16,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: BorderSide(color: WrTokens.accentCoralMotif),
                  ),
                  elevation: 0,
                ),
                icon: const Icon(Icons.attach_file_rounded, size: 18),
                label: Text(
                  wrKeepCompounds(
                    _readingLocal
                        ? tr('Đang đọc…', 'Reading…')
                        : tr(
                            'Chọn tệp để đọc trên máy',
                            'Choose a file to read on this device',
                          ),
                  ),
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              wrKeepCompounds(
                tr(
                  'Nhận tệp PDF hoặc Word (.docx). Tệp được đọc ngay trên điện '
                      'thoại, không gửi đi đâu. App chỉ giữ lại kết quả bên dưới.',
                  'Accepts PDF or Word (.docx). The file is read on your phone '
                      'and never sent anywhere. Only the result below is kept.',
                ),
              ),
              key: const Key('wr_jd_local_note'),
              style: TextStyle(
                fontSize: 13,
                height: 1.5,
                color: WrTokens.textMuted,
              ),
            ),
            if (_localError != null) ...[
              const SizedBox(height: 8),
              Text(
                wrKeepCompounds(_localError!),
                key: const Key('wr_jd_local_error'),
                style: TextStyle(fontSize: 13.5, color: WrTokens.destructive),
              ),
            ],
            if (local != null) ...[
              const SizedBox(height: 12),
              _JdLocalResultCard(reading: local, onRemove: _clearLocal),
            ],
            const SizedBox(height: 10),
            OutlinedButton(
              onPressed: () => context.push('/wr/jd-builder'),
              style: OutlinedButton.styleFrom(
                backgroundColor: WrTokens.bgSubtle,
                foregroundColor: WrTokens.textPrimary,
                minimumSize: const Size(double.infinity, 48),
                side: BorderSide(color: WrTokens.borderControl),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: Text(
                wrKeepCompounds(
                  tr(
                    'Chưa có tệp, tôi tự mô tả vài dòng',
                    'No file yet, I will describe a few lines',
                  ),
                ),
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),

            const SizedBox(height: 22),
            WrEyebrow(tr('Trợ lý đọc tài liệu', 'Document reader')),
            const SizedBox(height: 10),
            if (!canAnalyze) ...[
              WrPremiumLock(
                key: const Key('wr_context_doc_lock'),
                description: tr(
                  'Bản đầy đủ có thêm lựa chọn gửi tài liệu cho trợ lý đọc kỹ, '
                      'rút ra trách nhiệm và yêu cầu của vai trò, rồi chỉ ra '
                      'khoảng cách giữa những gì công việc đòi hỏi và những gì '
                      'bạn đang có.',
                  'The full version adds the option to send your document to '
                      'the assistant for a close read: the responsibilities and '
                      'requirements of the role, and the gap between what the '
                      'job asks and what you have.',
                ),
                ctaLabel: tr('Mở phân tích tài liệu', 'Open document analysis'),
                paywallTrigger: 'context_doc',
              ),
              // Tài liệu đã tải lên từ trước vẫn hiện để người dùng xoá được.
              if (docs.isNotEmpty) ...[
                const SizedBox(height: 14),
                ...docsSection,
              ],
            ] else ...[
              const _WhatAiDoes(),
              const SizedBox(height: 6),
              ...docsSection,
              const SizedBox(height: 8),
              uploadButton,
              if (!canUpload && maxDocs != null) ...[
                const SizedBox(height: 10),
                Text(
                  wrKeepCompounds(
                    tr(
                      'Bạn đã lưu đủ $maxDocs tài liệu. Xoá bớt để gửi tài liệu mới.',
                      'You have stored $maxDocs documents. Delete one to send a new one.',
                    ),
                  ),
                  style: TextStyle(fontSize: 13.5, color: WrTokens.textMuted),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}

/// Nói rõ nội dung đọc được đi đâu.
///
/// Người dùng đưa JD của mình cho một phần mềm thì có quyền biết nó được dùng
/// vào việc gì. Đây cũng là chỗ duy nhất trong app trả lời câu đó.
class _WhatAiDoes extends StatelessWidget {
  const _WhatAiDoes();

  @override
  Widget build(BuildContext context) {
    final items = [
      tr(
        'Trợ lý trò chuyện đọc được nội dung tài liệu và bàn cùng bạn về nó.',
        'The chat assistant can read your document and talk it through with you.',
      ),
      tr(
        'Đối chiếu kỹ năng bạn đã hình thành với những gì vai trò đó cần.',
        'Your formed skills set against what the role needs.',
      ),
    ];
    return Column(
      key: const Key('wr_context_doc_what_ai_does'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final t in items)
          Padding(
            padding: const EdgeInsets.only(bottom: 9),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.check, size: 15, color: WrTokens.accentAquaText),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    wrKeepCompounds(t),
                    style: TextStyle(
                      fontSize: 14.5,
                      height: 1.6,
                      color: WrTokens.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _EmptyDocs extends StatelessWidget {
  const _EmptyDocs();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: WrTokens.bgSubtle,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: WrTokens.borderControl),
      ),
      child: Text(
        wrKeepCompounds(tr('Chưa có tài liệu nào.', 'No documents yet.')),
        style: TextStyle(fontSize: 14.5, color: WrTokens.textMuted),
      ),
    );
  }
}

class _DocRow extends StatelessWidget {
  const _DocRow({
    required this.doc,
    required this.isAnalyzing,
    required this.canAnalyze,
    required this.onAnalyze,
    required this.onDelete,
  });

  final WrContextDocument doc;
  final bool isAnalyzing;
  final bool canAnalyze;
  final VoidCallback? onAnalyze;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final at = doc.uploadedAt;
    final a = doc.analysis;

    return WrCard(
      key: Key('wr_context_doc_${doc.id ?? doc.filePath}'),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.description_outlined,
                size: 18,
                color: WrTokens.textMuted,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      wrKeepCompounds(docTypeLabel(doc.docType)),
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                        color: WrTokens.textPrimary,
                      ),
                    ),
                    if (at != null)
                      Text(
                        wrKeepCompounds('${at.day}/${at.month}/${at.year}'),
                        style: TextStyle(
                          fontSize: 12.5,
                          color: WrTokens.textMuted,
                        ),
                      ),
                  ],
                ),
              ),
              _StatusChip(status: doc.analysisStatus, isAnalyzing: isAnalyzing),
              IconButton(
                key: Key('wr_context_doc_delete_${doc.id ?? doc.filePath}'),
                icon: const Icon(Icons.close, size: 17),
                color: WrTokens.textMuted,
                onPressed: onDelete,
                tooltip: tr('Xoá tài liệu', 'Delete document'),
              ),
            ],
          ),

          // Đã đọc xong: cho thấy đúng thứ máy đã hiểu.
          if (doc.isReady && a != null && !a.isEmpty) ...[
            const SizedBox(height: 12),
            if (a.title != null)
              WrParagraph(
                a.title!,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: WrTokens.textTitle,
                  height: 1.4,
                ),
                textAlign: TextAlign.start,
              ),
            if (a.organization != null)
              Text(
                wrKeepCompounds(a.organization!),
                style: TextStyle(fontSize: 14, color: WrTokens.textSecondary),
              ),
            if (a.summary.isNotEmpty) ...[
              const SizedBox(height: 7),
              WrParagraph(
                a.summary,
                style: TextStyle(
                  fontSize: 14.5,
                  height: 1.6,
                  color: WrTokens.textSecondary,
                ),
              ),
            ],
            if (a.responsibilities.isNotEmpty)
              _MiniList(
                label: tr('Trách nhiệm chính', 'Main responsibilities'),
                items: a.responsibilities,
              ),
            if (a.requirements.isNotEmpty)
              _MiniList(
                label: tr('Yêu cầu', 'Requirements'),
                items: a.requirements,
              ),
            if (a.skills.isNotEmpty)
              _MiniList(
                label: tr('Kỹ năng được nêu', 'Skills mentioned'),
                items: a.skills,
              ),
            const SizedBox(height: 10),
            if (wrEnglish && looksVietnamese(a.summary)) ...[
              Text(
                wrKeepCompounds(
                  tr(
                    'Bản đọc này được viết khi app đang dùng tiếng Việt. Bấm “Đọc lại tài liệu này” để có bản tiếng Anh.',
                    'This reading was written while the app was in Vietnamese. Tap “Read this document again” to get it in English.',
                  ),
                ),
                key: Key('wr_context_doc_lang_note_${doc.id ?? ''}'),
                style: TextStyle(
                  fontSize: 13.5,
                  height: 1.5,
                  color: WrTokens.textMuted,
                ),
              ),
              const SizedBox(height: 6),
            ],
            _TextButtonRow(
              label: tr('Đọc lại tài liệu này', 'Read this document again'),
              keyValue: 'wr_context_doc_reanalyze_${doc.id ?? ''}',
              onTap: canAnalyze ? onAnalyze : null,
            ),
          ],

          if (doc.analysisStatus == DocAnalysisStatus.failed) ...[
            const SizedBox(height: 10),
            Text(
              wrKeepCompounds(
                tr(
                  'Chưa đọc được tài liệu này.',
                  'Could not read this document.',
                ),
              ),
              style: TextStyle(fontSize: 14, color: WrTokens.destructive),
            ),
            const SizedBox(height: 6),
            _TextButtonRow(
              label: tr('Thử đọc lại', 'Try reading again'),
              keyValue: 'wr_context_doc_retry_${doc.id ?? ''}',
              onTap: canAnalyze ? onAnalyze : null,
            ),
          ],

          if (doc.analysisStatus == DocAnalysisStatus.pending &&
              !isAnalyzing) ...[
            const SizedBox(height: 10),
            _TextButtonRow(
              label: canAnalyze
                  ? tr('Đọc tài liệu này', 'Read this document')
                  : tr('Đọc tài liệu (Premium)', 'Read document (Premium)'),
              keyValue: 'wr_context_doc_analyze_${doc.id ?? ''}',
              onTap: canAnalyze ? onAnalyze : null,
            ),
          ],
        ],
      ),
    );
  }
}

class _MiniList extends StatelessWidget {
  const _MiniList({required this.label, required this.items});

  final String label;
  final List<String> items;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            wrKeepCompounds(label.toUpperCase()),
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.8,
              color: WrTokens.textMuted,
            ),
          ),
          const SizedBox(height: 5),
          // Cắt 4 dòng: đây là bản xem lại để kiểm, không phải chỗ đọc cả JD.
          for (final t in items.take(4))
            Padding(
              padding: const EdgeInsets.only(bottom: 3),
              child: Text(
                wrKeepCompounds('· $t'),
                style: TextStyle(
                  fontSize: 14,
                  height: 1.55,
                  color: WrTokens.textPrimary,
                ),
              ),
            ),
          if (items.length > 4)
            Text(
              wrKeepCompounds(
                tr(
                  '… và ${items.length - 4} mục nữa',
                  '… and ${items.length - 4} more',
                ),
              ),
              style: TextStyle(fontSize: 13, color: WrTokens.textMuted),
            ),
        ],
      ),
    );
  }
}

class _TextButtonRow extends StatelessWidget {
  const _TextButtonRow({
    required this.label,
    required this.keyValue,
    required this.onTap,
  });

  final String label;
  final String keyValue;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      key: Key(keyValue),
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: Text(
              wrKeepCompounds(label),
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: onTap == null ? WrTokens.textMuted : WrTokens.accentNavy,
              ),
            ),
          ),
          const SizedBox(width: 5),
          Icon(
            Icons.arrow_forward,
            size: 13,
            color: onTap == null ? WrTokens.textMuted : WrTokens.accentNavy,
          ),
        ],
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status, required this.isAnalyzing});

  final DocAnalysisStatus status;
  final bool isAnalyzing;

  @override
  Widget build(BuildContext context) {
    if (isAnalyzing || status == DocAnalysisStatus.processing) {
      return Row(
        children: [
          const SizedBox(
            width: 12,
            height: 12,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
          const SizedBox(width: 7),
          Text(
            wrKeepCompounds(tr('Đang đọc', 'Reading')),
            style: TextStyle(fontSize: 13, color: WrTokens.textMuted),
          ),
        ],
      );
    }

    final (label, fg, bg) = switch (status) {
      DocAnalysisStatus.ready => (
        tr('Đã đọc', 'Read'),
        WrTokens.accentAquaText,
        WrTokens.accentAquaSoft,
      ),
      DocAnalysisStatus.failed => (
        tr('Chưa đọc được', 'Could not read'),
        WrTokens.accentCoral,
        WrTokens.accentCoralSoft,
      ),
      _ => (
        tr('Chưa đọc', 'Not read yet'),
        WrTokens.textMuted,
        WrTokens.bgSubtle,
      ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        wrKeepCompounds(label),
        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: fg),
      ),
    );
  }
}

/// Kết quả đọc JD trên máy: mảng nào JD có nhắc, mảng nào chưa nhắc. Không
/// hiện mã tiểu cấu phần, chỉ nhãn ngắn.
class _JdLocalResultCard extends StatelessWidget {
  const _JdLocalResultCard({required this.reading, required this.onRemove});

  final WrJdReading reading;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final has = reading.dimsWith(JdFlag.coTrongJd);
    final hasNot = reading.dimsWith(JdFlag.khongCoTrongJd);
    final label = TextStyle(
      fontSize: 14,
      fontWeight: FontWeight.w600,
      color: WrTokens.textTitle,
    );
    final body = TextStyle(
      fontSize: 14,
      height: 1.5,
      color: WrTokens.textSecondary,
    );
    Widget list(List<ScaDimension> dims) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final d in dims)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(wrKeepCompounds('• ${jdDimLabel(d)}'), style: body),
          ),
      ],
    );
    return WrCard(
      key: const Key('wr_jd_local_result'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  reading.fileName,
                  style: label,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              TextButton(
                key: const Key('wr_jd_local_remove'),
                onPressed: onRemove,
                child: Text(wrKeepCompounds(tr('Gỡ', 'Remove'))),
              ),
            ],
          ),
          Text(
            wrKeepCompounds(tr('Đã đọc trên máy', 'Read on this device')),
            style: TextStyle(fontSize: 12.5, color: WrTokens.textMuted),
          ),
          const SizedBox(height: 10),
          if (reading.tooShort)
            Text(
              wrKeepCompounds(
                tr(
                  'Tài liệu này khá ngắn nên chưa đủ để biết công việc đã nói '
                      'rõ những gì. Phép thử vẫn được gợi ý như bình thường.',
                  'This document is quite short, so there is not enough to tell '
                      'what the job spells out. Practice suggestions work as usual.',
                ),
              ),
              key: const Key('wr_jd_local_too_short'),
              style: body,
            )
          else ...[
            if (has.isNotEmpty) ...[
              Text(
                wrKeepCompounds(
                  tr('JD của bạn có nhắc tới', 'Your JD mentions'),
                ),
                style: label,
              ),
              list(has),
              const SizedBox(height: 10),
            ],
            if (hasNot.isNotEmpty) ...[
              Text(
                wrKeepCompounds(
                  tr('JD của bạn chưa nhắc tới', 'Your JD does not mention'),
                ),
                style: label,
              ),
              list(hasNot),
              const SizedBox(height: 10),
            ],
            Text(
              wrKeepCompounds(
                tr(
                  'Văn hoá làm việc thì tài liệu không nói được, nên phần này '
                      'không dựa vào JD. Kết quả chỉ giúp chọn phép thử sát hơn, '
                      'không thay đổi cách đọc dữ liệu của bạn.',
                  'A document cannot speak to work culture, so that part does '
                      'not rely on your JD. The result only helps pick closer '
                      'practices; it does not change how your data is read.',
                ),
              ),
              style: TextStyle(
                fontSize: 13,
                height: 1.5,
                color: WrTokens.textMuted,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
