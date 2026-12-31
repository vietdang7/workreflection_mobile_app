// Reflection Episode repository — WXS v1.0 Chương 4 & 6.
// Abstract interface + Supabase implementation + Riverpod provider.
// Supabase queries live ONLY here.
//
// Repository là nơi cuối cùng chặn transition bất hợp lệ (WXS §4.4). UI có thể
// sai, state machine ở đây thì không được sai.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../logic/wr_experience_state.dart';
import '../models/wr_content.dart';
import '../models/wr_episode.dart';

// ---------------------------------------------------------------------------
// Abstract interface
// ---------------------------------------------------------------------------

abstract class WrEpisodeRepository {
  /// Episode đang mở gần nhất của [userId] — dùng để resume (WXS §4.5).
  /// Trả về null khi không còn Episode nào đang mở.
  Future<ReflectionEpisode?> fetchOpenEpisode(String userId);

  /// Đọc một Episode theo id.
  Future<ReflectionEpisode?> fetchEpisode(String episodeId);

  /// Lịch sử Episode, mới nhất trước.
  Future<List<ReflectionEpisode>> fetchEpisodes(String userId, {int? limit});

  /// Mở một Episode mới ở state Captured. Trả về Episode đã có id.
  Future<ReflectionEpisode> openEpisode(ReflectionEpisode episode);

  /// Ghi một bước phản tư: thêm pattern vào patterns_done, lưu ghi chú.
  /// Tự chuyển Captured → Exploring ở bước đầu tiên.
  /// [situation] gắn thêm ngữ cảnh tình huống nếu bước này là chọn tình huống.
  ///
  /// [clearSituation] (chỉ khi [situation] null) gỡ tình huống đã gắn trước đó
  /// và ghi chú của bước [pattern]: người dùng lùi về bước 1 rồi đổi sang
  /// "Điều khác, để tôi tự mô tả".
  Future<ReflectionEpisode> recordPattern({
    required ReflectionEpisode episode,
    required ReflectionPattern pattern,
    String? note,
    WrSituation? situation,
    bool clearSituation = false,
  });

  /// Lưu Draft Meaning — chưa vào Career Memory (WXS §4.3 State 4).
  Future<ReflectionEpisode> saveDraftMeaning({
    required ReflectionEpisode episode,
    required String meaning,
  });

  /// Người dùng xác nhận Meaning (WXS Inv.3 — AI không được làm thay).
  Future<ReflectionEpisode> confirmMeaning({
    required ReflectionEpisode episode,
    required String meaning,
    String? insightId,
  });

  /// Sửa lại câu Meaning của một Episode ĐÃ xác nhận, giữ nguyên trạng thái.
  ///
  /// WXS §4.4 cấm đi ngược `meaning_confirmed → meaning_forming`, nên không thể
  /// dùng lại [saveDraftMeaning] để sửa. Nhưng người dùng vẫn quay lại được màn
  /// Ý nghĩa (màn Lựa chọn mở bằng push, bấm Back là về), và sửa một câu chữ
  /// không phải là đi ngược tiến trình nhận thức — nó không đổi trạng thái nào
  /// cả. Vì vậy đây là một phép cập nhật thuần, KHÔNG có assertTransition.
  Future<ReflectionEpisode> reviseMeaning({
    required ReflectionEpisode episode,
    required String meaning,
  });

  /// Lưu Tiny Next Step (HXA Pattern Commit).
  /// [choice] là câu người dùng chọn từ Bể Lựa chọn (v1.6 §V · §VI); null khi
  /// họ tự viết. [action] là điều họ cam kết làm, luôn có.
  Future<ReflectionEpisode> commitAction({
    required ReflectionEpisode episode,
    required String action,
    String? choice,
  });

  /// Đổi lại lựa chọn của một Episode ĐÃ cam kết, giữ nguyên trạng thái.
  ///
  /// Cùng lý do với [reviseMeaning]: `committed → committed` không nằm trong
  /// bảng transition (WXS §4.4), nên không dùng lại được [commitAction] để đổi
  /// câu. Nhưng người dùng vẫn quay lại được màn Lựa chọn bằng nút Back, và đổi
  /// một Tiny Next Step khi phiên còn mở thì không đi ngược tiến trình nhận
  /// thức nào. Vì vậy đây là phép cập nhật thuần, KHÔNG có assertTransition.
  Future<ReflectionEpisode> reviseAction({
    required ReflectionEpisode episode,
    required String action,
    String? choice,
  });

  /// Đóng Episode: đưa vào Career Memory (WXS §4.3 State 7).
  Future<ReflectionEpisode> integrate({
    required ReflectionEpisode episode,
    String? memoryEventId,
  });

  /// Tạm dừng — Episode ngủ, không mất (WXS §4.5).
  Future<ReflectionEpisode> makeDormant(ReflectionEpisode episode);

  /// Mở lại một Episode cũ để diễn giải lại (Backward Flow, WXS §3.5).
  Future<ReflectionEpisode> reactivate(ReflectionEpisode episode);

  /// Lưu một ghi nhanh thành ghi nhận đã khép (state integrated, có
  /// closed_at). Ghi nhanh không đi qua các bước phản tư nên không đi qua
  /// state machine; xem `lib/core/logic/wr_quick_capture.dart`.
  Future<ReflectionEpisode> saveQuickCapture(ReflectionEpisode episode);

  /// Gắn tình huống cho một ghi nhanh đã lưu mà chưa có tình huống.
  Future<ReflectionEpisode> labelQuickCapture({
    required ReflectionEpisode episode,
    required WrSituation situation,
  });

  /// Xoá hẳn một ghi nhận, kèm các bản chép chữ của nó.
  Future<void> deleteEpisode(ReflectionEpisode episode);

  /// Bật/tắt quyền đọc của Người đồng hành cho danh sách [episodeIds].
  Future<void> setEpisodesAiShared({
    required String userId,
    required List<String> episodeIds,
    required bool shared,
  });

  /// Thu hồi quyền đọc của Người đồng hành trên toàn bộ ghi nhận của [userId].
  Future<void> revokeAllEpisodesAiShared(String userId);
}

// ---------------------------------------------------------------------------
// Riverpod provider (overridable in tests)
// ---------------------------------------------------------------------------

final wrEpisodeRepositoryProvider = Provider<WrEpisodeRepository>((ref) {
  return SupabaseWrEpisodeRepository(Supabase.instance.client);
});

// ---------------------------------------------------------------------------
// Live Supabase implementation
// ---------------------------------------------------------------------------

class SupabaseWrEpisodeRepository implements WrEpisodeRepository {
  const SupabaseWrEpisodeRepository(this._client);

  final SupabaseClient _client;

  static const _table = 'wr_reflection_episodes';

  /// Các state còn quay lại tiếp được — khớp [ExperienceState.isResumable].
  static final List<String> _openStates = ExperienceState.values
      .where((s) => s.isResumable)
      .map((s) => s.dbValue)
      .toList(growable: false);

  @override
  Future<ReflectionEpisode?> fetchOpenEpisode(String userId) async {
    final rows = await _client
        .from(_table)
        .select()
        .eq('user_id', userId)
        .inFilter('state', _openStates)
        .order('updated_at', ascending: false)
        .limit(1);
    if (rows.isEmpty) return null;
    return ReflectionEpisode.fromJson(rows.first);
  }

  @override
  Future<ReflectionEpisode?> fetchEpisode(String episodeId) async {
    final row = await _client
        .from(_table)
        .select()
        .eq('id', episodeId)
        .maybeSingle();
    if (row == null) return null;
    return ReflectionEpisode.fromJson(row);
  }

  @override
  Future<List<ReflectionEpisode>> fetchEpisodes(
    String userId, {
    int? limit,
  }) async {
    var query = _client
        .from(_table)
        .select()
        .eq('user_id', userId)
        .order('opened_at', ascending: false);
    if (limit != null) query = query.limit(limit);
    final rows = await query;
    return rows.map(ReflectionEpisode.fromJson).toList();
  }

  @override
  Future<ReflectionEpisode> openEpisode(ReflectionEpisode episode) async {
    final row = await _client
        .from(_table)
        .insert(episode.toInsert())
        .select()
        .single();
    return ReflectionEpisode.fromJson(row);
  }

  @override
  Future<ReflectionEpisode> recordPattern({
    required ReflectionEpisode episode,
    required ReflectionPattern pattern,
    String? note,
    WrSituation? situation,
    bool clearSituation = false,
  }) async {
    // Bước phản tư đầu tiên đưa Episode từ Captured sang Exploring.
    final nextState =
        episode.state == ExperienceState.captured ||
            episode.state == ExperienceState.reactivated
        ? ExperienceState.exploring
        : episode.state;
    if (nextState != episode.state) {
      assertTransition(episode.state, nextState);
    }

    final patterns = episode.patternsDone.contains(pattern)
        ? episode.patternsDone
        : [...episode.patternsDone, pattern];
    final notes = {...episode.notes};
    if (note != null && note.trim().isNotEmpty) {
      notes[pattern.dbValue] = note.trim();
    }
    final clear = clearSituation && situation == null;
    if (clear && (note == null || note.trim().isEmpty)) {
      notes.remove(pattern.dbValue);
    }

    return _patch(episode, {
      'state': nextState.dbValue,
      'patterns_done': patterns.map((p) => p.dbValue).toList(),
      'notes': notes,
      if (situation != null) ...{
        'situation_code': situation.code,
        'sca_dimension': situation.scaDimension.dbValue,
        if (situation.humanNeed != null)
          'human_need': situation.humanNeed!.dbValue,
      },
      if (clear) ...{
        'situation_code': null,
        'sca_dimension': null,
        'human_need': episode.humanMoment.relatedNeed.dbValue,
      },
    });
  }

  @override
  Future<ReflectionEpisode> saveDraftMeaning({
    required ReflectionEpisode episode,
    required String meaning,
  }) async {
    // Episode vừa được mở lại đi qua Exploring trước (WXS §4.3 State 9) —
    // hai chặng đều hợp lệ, không phải nhảy cóc.
    var from = episode.state;
    if (from == ExperienceState.reactivated) {
      assertTransition(from, ExperienceState.exploring);
      from = ExperienceState.exploring;
    }
    if (from != ExperienceState.meaningForming) {
      assertTransition(from, ExperienceState.meaningForming);
    }
    return _patch(episode, {
      'state': ExperienceState.meaningForming.dbValue,
      'draft_meaning': meaning.trim(),
    });
  }

  @override
  Future<ReflectionEpisode> confirmMeaning({
    required ReflectionEpisode episode,
    required String meaning,
    String? insightId,
  }) async {
    assertTransition(episode.state, ExperienceState.meaningConfirmed);
    return _patch(episode, {
      'state': ExperienceState.meaningConfirmed.dbValue,
      'draft_meaning': meaning.trim(),
      if (insightId != null) 'confirmed_insight_id': insightId,
    });
  }

  @override
  Future<ReflectionEpisode> reviseMeaning({
    required ReflectionEpisode episode,
    required String meaning,
  }) async {
    // Cố ý không có assertTransition — xem lý do ở khai báo trong interface.
    return _patch(episode, {'draft_meaning': meaning.trim()});
  }

  @override
  Future<ReflectionEpisode> commitAction({
    required ReflectionEpisode episode,
    required String action,
    String? choice,
  }) async {
    assertTransition(episode.state, ExperienceState.committed);
    final picked = choice?.trim();
    return _patch(episode, {
      'state': ExperienceState.committed.dbValue,
      'tiny_action': action.trim(),
      // Chỉ ghi khi thật sự có lựa chọn được chọn. Người tự viết thì để null
      // chứ không chép lại tiny_action — làm vậy là biến một câu tự viết thành
      // "đã chọn từ bể", tức bịa ra dữ liệu chưa từng xảy ra.
      if (picked != null && picked.isNotEmpty) 'reflect_choice': picked,
    });
  }

  @override
  Future<ReflectionEpisode> reviseAction({
    required ReflectionEpisode episode,
    required String action,
    String? choice,
  }) async {
    // Cố ý không có assertTransition — xem lý do ở khai báo trong interface.
    final picked = choice?.trim();
    return _patch(episode, {
      'tiny_action': action.trim(),
      // Ghi cả khi rỗng: người dùng vừa đổi từ một câu chọn sẵn sang câu tự
      // viết thì reflect_choice cũ không còn đúng nữa, giữ lại là bịa.
      'reflect_choice': picked != null && picked.isNotEmpty ? picked : null,
    });
  }

  @override
  Future<ReflectionEpisode> integrate({
    required ReflectionEpisode episode,
    String? memoryEventId,
  }) async {
    assertTransition(episode.state, ExperienceState.integrated);
    return _patch(episode, {
      'state': ExperienceState.integrated.dbValue,
      if (memoryEventId != null) 'memory_event_id': memoryEventId,
      'closed_at': DateTime.now().toUtc().toIso8601String(),
    });
  }

  /// Lúc khép, chữ của ghi nhận được chép sang `wr_career_memory_events` và
  /// `wr_reflection_steps`. Hai bảng đó không trỏ về ghi nhận gốc, nên tìm theo
  /// ngày khép và đúng nguyên văn. Xoá bản chép trước: hỏng giữa chừng thì ghi
  /// nhận còn đó và người dùng bấm lại được.
  @override
  Future<void> deleteEpisode(ReflectionEpisode episode) async {
    final id = episode.id;
    if (id == null) throw StateError('Episode chưa có id.');
    final closedAt = episode.closedAt;
    if (closedAt != null) {
      final texts = {
        for (final t in [
          ...episode.notes.values,
          episode.draftMeaning,
          episode.reflectChoice,
          episode.tinyAction,
        ])
          if (t != null && t.trim().isNotEmpty) t.trim(),
      };
      final from = closedAt.toUtc().subtract(const Duration(days: 1));
      final to = closedAt.toUtc().add(const Duration(days: 1));
      final events = await _client
          .from('wr_career_memory_events')
          .select('id, reflection_text')
          .eq('user_id', episode.userId)
          .eq('behavior', 'reflection_episode')
          .gte('created_at', from.toIso8601String())
          .lte('created_at', to.toIso8601String());
      await _deleteCopies(
        'wr_career_memory_events',
        events,
        column: 'reflection_text',
        texts: texts,
      );
      final steps = await _client
          .from('wr_reflection_steps')
          .select('id, content')
          .eq('user_id', episode.userId)
          .gte('created_at', from.toIso8601String())
          .lte('created_at', to.toIso8601String());
      await _deleteCopies(
        'wr_reflection_steps',
        steps,
        column: 'content',
        texts: texts,
      );
    }
    await _client.from(_table).delete().eq('id', id);
  }

  Future<void> _deleteCopies(
    String table,
    List<Map<String, dynamic>> rows, {
    required String column,
    required Set<String> texts,
  }) async {
    final ids = [
      for (final r in rows)
        if (texts.contains((r[column] as String?)?.trim())) r['id'] as Object,
    ];
    if (ids.isEmpty) return;
    await _client.from(table).delete().inFilter('id', ids);
  }

  @override
  Future<ReflectionEpisode> makeDormant(ReflectionEpisode episode) async {
    assertTransition(episode.state, ExperienceState.dormant);
    return _patch(episode, {'state': ExperienceState.dormant.dbValue});
  }

  @override
  Future<ReflectionEpisode> reactivate(ReflectionEpisode episode) async {
    assertTransition(episode.state, ExperienceState.reactivated);
    return _patch(episode, {
      'state': ExperienceState.reactivated.dbValue,
      'closed_at': null,
    });
  }

  @override
  Future<ReflectionEpisode> saveQuickCapture(ReflectionEpisode episode) async {
    final row = await _client
        .from(_table)
        .insert({
          ...episode.toInsert(),
          'closed_at': (episode.closedAt ?? DateTime.now())
              .toUtc()
              .toIso8601String(),
        })
        .select()
        .single();
    return ReflectionEpisode.fromJson(row);
  }

  @override
  Future<ReflectionEpisode> labelQuickCapture({
    required ReflectionEpisode episode,
    required WrSituation situation,
  }) {
    return _patch(episode, {
      'situation_code': situation.code,
      'sca_dimension': situation.scaDimension.dbValue,
      'human_need': situation.humanNeed?.dbValue,
    });
  }

  @override
  Future<void> setEpisodesAiShared({
    required String userId,
    required List<String> episodeIds,
    required bool shared,
  }) async {
    if (episodeIds.isEmpty) return;
    await _client
        .from(_table)
        .update({
          'ai_shared': shared,
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        })
        .eq('user_id', userId)
        .inFilter('id', episodeIds);
  }

  @override
  Future<void> revokeAllEpisodesAiShared(String userId) async {
    await _client
        .from(_table)
        .update({
          'ai_shared': false,
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        })
        .eq('user_id', userId)
        .eq('ai_shared', true);
  }

  // -------------------------------------------------------------------------

  Future<ReflectionEpisode> _patch(
    ReflectionEpisode episode,
    Map<String, dynamic> values,
  ) async {
    final id = episode.id;
    if (id == null) {
      throw StateError('Episode chưa có id, gọi openEpisode trước.');
    }
    final row = await _client
        .from(_table)
        .update({
          ...values,
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        })
        .eq('id', id)
        .select()
        .single();
    return ReflectionEpisode.fromJson(row);
  }
}
