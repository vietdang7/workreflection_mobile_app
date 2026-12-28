import 'package:workreflection_mobile/core/data/wr_reading_feedback_repository.dart';

class FakeReadingFeedbackRepository implements WrReadingFeedbackRepository {
  final rows = <({String kind, ReadingFeedback fb})>[];

  @override
  Future<ReadingFeedback?> fetchLatest(String userId, String kind) async =>
      rows.where((r) => r.kind == kind).lastOrNull?.fb;

  @override
  Future<void> insert({
    required String userId,
    required String kind,
    required String readingKey,
    required Map<String, dynamic> reading,
    required bool match,
  }) async => rows.add((
    kind: kind,
    fb: ReadingFeedback(
      match: match,
      readingKey: readingKey,
      reading: reading,
      createdAt: DateTime.now(),
    ),
  ));
}
