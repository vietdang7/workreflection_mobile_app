// Tầng 1 AI chạy trên thiết bị: đoán nhãn tình huống bằng TF-IDF + biên độ
// top1/top2 (`docs/spec-13-12-2026/rules/ai-layers.json`, mockup v586
// `guessSit`).
//
// Nguyên tắc: chữ người dùng không rời máy; KHÔNG bao giờ gắn nhãn lặng lẽ.
// Kết quả chỉ đưa ra ứng viên và độ chắc 0..1 để UI chạy đúng ba nhánh theo
// `wr_thresholds.dart`:
//   >= kWrLabelAutoSuggest (0.85) : hỏi "Đúng rồi" / "Không phải"
//   >= kWrLabelQueueFrom   (0.60) : "chưa đủ chắc", vào hàng chờ (chặn Ô 3)
//   <  kWrLabelQueueFrom   (0.60) : lưu không nhãn, không làm phiền
//
// Pure Dart, không phụ thuộc Flutter.

import 'dart:math' as math;

import '../models/wr_content.dart';
import 'wr_thresholds.dart';

/// Nhánh giao diện tương ứng độ chắc của ứng viên đứng đầu.
enum WrLabelConfidenceTier {
  /// >= [kWrLabelAutoSuggest] (0.85): hỏi xác nhận một câu trước khi gắn.
  autoSuggest,

  /// [kWrLabelQueueFrom] (0.60) .. < [kWrLabelAutoSuggest] (0.85): nói thật
  /// là chưa đủ chắc, đưa vào hàng chờ xác nhận (chặn sinh Ô 3).
  pendingQueue,

  /// < [kWrLabelQueueFrom] (0.60): lưu không nhãn, không làm phiền.
  unlabeled,
}

WrLabelConfidenceTier wrLabelConfidenceTier(double confidence) {
  if (confidence >= kWrLabelAutoSuggest) {
    return WrLabelConfidenceTier.autoSuggest;
  }
  if (confidence >= kWrLabelQueueFrom) {
    return WrLabelConfidenceTier.pendingQueue;
  }
  return WrLabelConfidenceTier.unlabeled;
}

/// Một ứng viên nhãn tình huống trả về từ bộ đoán trên thiết bị.
class WrLabelCandidate {
  const WrLabelCandidate({
    required this.situationId,
    required this.cosine,
    required this.confidence,
  });

  final String situationId;

  /// Độ tương đồng cosine thô (0..1) giữa vector câu người dùng và tài liệu.
  final double cosine;

  /// Độ chắc đã quy đổi theo biên độ top1/top2 (0..1). Chỉ ứng viên đứng đầu
  /// mang giá trị > 0; các ứng viên sau giữ [cosine] để mở 2 lựa chọn gần nhất.
  final double confidence;

  WrLabelConfidenceTier get tier => wrLabelConfidenceTier(confidence);

  Map<String, dynamic> toJson() => {
    'id': situationId,
    'cos': cosine,
    'conf': confidence,
  };

  static WrLabelCandidate? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final id = raw['id'];
    final cos = raw['cos'];
    final conf = raw['conf'];
    if (id is! String || id.isEmpty || cos is! num || conf is! num) {
      return null;
    }
    return WrLabelCandidate(
      situationId: id,
      cosine: cos.toDouble(),
      confidence: conf.toDouble(),
    );
  }
}

/// Tài liệu nguồn của một tình huống để dựng chỉ mục TF-IDF.
class WrLabelDoc {
  const WrLabelDoc({
    required this.id,
    required this.title,
    this.story = '',
    this.aha = '',
  });

  final String id;
  final String title;
  final String story;
  final String aha;

  String get combinedText => '$title $story $aha';
}

/// Từ dừng tiếng Việt, chép đúng `STOP` trong `mockup-v586.html`.
const Set<String> kWrLabelStopWords = {
  'tôi',
  'mình',
  'bạn',
  'là',
  'và',
  'của',
  'có',
  'không',
  'đã',
  'được',
  'một',
  'những',
  'cái',
  'người',
  'việc',
  'làm',
  'ở',
  'trong',
  'ra',
  'vào',
  'với',
  'thì',
  'mà',
  'nhưng',
  'cho',
  'khi',
  'nên',
  'rất',
  'cũng',
  'lại',
  'nữa',
  'này',
  'đó',
  'các',
  'về',
  'từ',
  'như',
  'hay',
  'hoặc',
  'bị',
  'phải',
  'đang',
  'vẫn',
  'chỉ',
  'còn',
  'đến',
  'nếu',
  'vì',
  'nó',
  'sẽ',
  'hơn',
  'quá',
  'theo',
  'trên',
  'dưới',
  'sau',
  'trước',
  'nhiều',
  'ít',
  'lúc',
  'thấy',
  'biết',
  'muốn',
  'cần',
};

final RegExp _nonWord = RegExp(r'[^\p{L}\p{N}\s]', unicode: true);
final RegExp _whitespace = RegExp(r'\s+');

/// Tách và bỏ từ dừng, giữ nguyên dấu tiếng Việt (khớp `lnorm` trong mockup).
List<String> wrLabelNormalize(String? text) {
  final cleaned = (text ?? '').toLowerCase().replaceAll(_nonWord, ' ');
  return [
    for (final w in cleaned.split(_whitespace))
      if (w.isNotEmpty && !kWrLabelStopWords.contains(w)) w,
  ];
}

/// Unigram và bigram liền kề (khớp `lterms` trong mockup).
List<String> wrLabelTerms(String? text) {
  final words = wrLabelNormalize(text);
  final out = <String>[];
  for (var i = 0; i < words.length; i++) {
    out.add(words[i]);
    if (i < words.length - 1) {
      out.add('${words[i]} ${words[i + 1]}');
    }
  }
  return out;
}

/// Chỉ mục TF-IDF dựng một lần trên bộ tình huống tĩnh (tối đa 90 tình huống).
class WrLabelIndex {
  WrLabelIndex._({
    required this.documentCount,
    required Map<String, int> df,
    required List<({String id, Map<String, double> vector})> docs,
  }) : _df = df,
       _docs = docs;

  /// Dựng chỉ mục từ danh sách tài liệu đã ghép sẵn.
  factory WrLabelIndex.fromDocs(Iterable<WrLabelDoc> rawDocs) {
    final tokenized = <({String id, List<String> terms})>[
      for (final d in rawDocs)
        (id: d.id, terms: wrLabelTerms(d.combinedText)),
    ];
    final df = <String, int>{};
    for (final d in tokenized) {
      for (final term in d.terms.toSet()) {
        df[term] = (df[term] ?? 0) + 1;
      }
    }
    final n = tokenized.length;
    Map<String, double> vectorize(List<String> terms) =>
        _buildVector(terms, df, n);
    return WrLabelIndex._(
      documentCount: n,
      df: df,
      docs: [
        for (final d in tokenized) (id: d.id, vector: vectorize(d.terms)),
      ],
    );
  }

  /// Dựng chỉ mục từ catalog ứng dụng (`WrSituation` + `WrStory` đi kèm).
  /// Bỏ mục tự mô tả (`custom`/`other`) và mục đã ngừng dùng.
  factory WrLabelIndex.fromCatalog({
    required List<WrSituation> situations,
    List<WrStory> stories = const [],
  }) {
    final storyById = {for (final st in stories) st.storyId: st};
    final docs = <WrLabelDoc>[];
    for (final s in situations) {
      if (s.isCustom || s.isRetired) continue;
      final st = storyById[s.code];
      docs.add(
        WrLabelDoc(
          id: s.code,
          title: s.textVi,
          story: st?.storyContentVi ?? '',
          aha: st?.ahaMessageVi ?? '',
        ),
      );
    }
    return WrLabelIndex.fromDocs(docs);
  }

  final int documentCount;
  final Map<String, int> _df;
  final List<({String id, Map<String, double> vector})> _docs;

  bool get isEmpty => _docs.isEmpty;

  static Map<String, double> _buildVector(
    List<String> terms,
    Map<String, int> df,
    int n,
  ) {
    if (n == 0 || terms.isEmpty) return const {};
    final tf = <String, int>{};
    for (final t in terms) {
      if (!df.containsKey(t)) continue;
      tf[t] = (tf[t] ?? 0) + 1;
    }
    if (tf.isEmpty) return const {};
    final vec = <String, double>{};
    var normSq = 0.0;
    for (final entry in tf.entries) {
      final docFreq = df[entry.key]!;
      final w = (1 + math.log(entry.value)) * math.log(n / docFreq);
      vec[entry.key] = w;
      normSq += w * w;
    }
    final norm = normSq > 0 ? math.sqrt(normSq) : 1.0;
    vec.updateAll((_, v) => v / norm);
    return vec;
  }

  /// Trả về tối đa [limit] ứng viên gần nhất, xếp theo cosine giảm dần (hoà
  /// theo mã để cùng dữ liệu luôn ra cùng thứ tự).
  ///
  /// Quy đổi độ chắc khớp `mockup-v586.html > guessSit`:
  ///   margin = top2 ? top1.cos / top2.cos : 3.0
  ///   k      = min(1.0, margin / 2.2)
  ///   conf   = i == 0 ? min(1.0, (top1.cos / 0.5) * k) : 0.0
  List<WrLabelCandidate> guess(String text, {int limit = 3}) {
    if (isEmpty || limit <= 0) return const [];
    final q = _buildVector(wrLabelTerms(text), _df, documentCount);
    if (q.isEmpty) return const [];

    final hits = <({String id, double cos})>[];
    for (final d in _docs) {
      var dot = 0.0;
      for (final entry in q.entries) {
        final dv = d.vector[entry.key];
        if (dv != null) dot += entry.value * dv;
      }
      if (dot > 0) hits.add((id: d.id, cos: dot));
    }
    if (hits.isEmpty) return const [];

    hits.sort((a, b) {
      final byCos = b.cos.compareTo(a.cos);
      return byCos != 0 ? byCos : a.id.compareTo(b.id);
    });
    final top = hits.take(limit).toList();
    final margin = top.length > 1 ? top[0].cos / top[1].cos : 3.0;
    final k = math.min(1.0, margin / 2.2);
    final topConf = math.min(1.0, (top[0].cos / 0.5) * k);

    return [
      for (var i = 0; i < top.length; i++)
        WrLabelCandidate(
          situationId: top[i].id,
          cosine: top[i].cos,
          confidence: i == 0 ? topConf : 0.0,
        ),
    ];
  }
}

/// Tiện ích một lần cho call site chưa giữ sẵn [WrLabelIndex].
List<WrLabelCandidate> wrGuessSituations({
  required String text,
  required List<WrSituation> situations,
  List<WrStory> stories = const [],
  int limit = 3,
}) => WrLabelIndex.fromCatalog(
  situations: situations,
  stories: stories,
).guess(text, limit: limit);
