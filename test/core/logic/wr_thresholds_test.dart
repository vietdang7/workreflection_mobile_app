// Các ngưỡng trong app phải khớp `docs/spec-13-12-2026/rules/thresholds.json`,
// và các hằng cũ phải trỏ về `wr_thresholds.dart` (lỗi D2 của đặc tả).

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:workreflection_mobile/core/logic/wr_career_memory_rules.dart';
import 'package:workreflection_mobile/core/logic/wr_chapters.dart';
import 'package:workreflection_mobile/core/logic/wr_deep_interpretation.dart';
import 'package:workreflection_mobile/core/logic/wr_experience_reading.dart';
import 'package:workreflection_mobile/core/logic/wr_practice_v47.dart';
import 'package:workreflection_mobile/core/logic/wr_repeated_situations.dart';
import 'package:workreflection_mobile/core/logic/wr_sca_deep_dive.dart';
import 'package:workreflection_mobile/core/logic/wr_thresholds.dart';

void main() {
  final spec =
      jsonDecode(
            File(
              'docs/spec-13-12-2026/rules/thresholds.json',
            ).readAsStringSync(),
          )
          as Map<String, dynamic>;
  num v(String key, [String field = 'value']) =>
      (spec[key] as Map<String, dynamic>)[field] as num;

  test('wr_thresholds.dart khớp thresholds.json', () {
    expect(kWrNeedMin, v('need_min'));
    expect(kWrRepeatWindowDays, v('repeat_window_days'));
    expect(kWrConditionWeak, v('condition_weak_threshold'));
    expect(kWrBandNangDo, v('condition_bands', 'nang_do'));
    expect(kWrBandChuaDeu, v('condition_bands', 'nang_do_chua_deu'));
    expect(kWrBandThatThuong, v('condition_bands', 'that_thuong'));
    expect(kWrBandCanTro, v('condition_bands', 'can_tro'));
    expect(kWrRereadAfterDisagree, v('reread_after_disagree'));
    expect(kWrSurveyStaleMonths, v('survey_stale_months', 'value'));
    expect(kWrStanceMinPractices, v('stance_sentence_min', 'practices'));
    expect(kWrStanceMinThemes, v('stance_sentence_min', 'distinct_themes'));
    expect(kWrChapterValidEntries, v('chapter_create', 'valid_entries'));
    expect(kWrChapterMinWeeks, v('chapter_create', 'min_weeks'));
    expect(
      kWrChapterSwitchConsecutive,
      v('chapter_switch', 'consecutive_valid_entries'),
    );
    expect(kWrFreeActiveThemes, v('free_active_themes'));
    expect(kWrMaintainLogPerDay, v('maintain_log_per_day'));
    expect(kWrThemeNameMin, v('theme_name_min'));
    expect(kWrInsightRefreshMin, v('insight_refresh_min'));
    expect(kWrLabelAutoSuggest, v('label_confidence', 'auto_suggest_from'));
    expect(kWrLabelQueueFrom, v('label_confidence', 'queue_from'));
    expect(kWrPillarShapeMin, 2);
  });

  test('D2: mọi ngưỡng lặp lại là một số', () {
    expect(kRepeatedSituationsMinCount, kWrNeedMin);
    expect(kThemeMinCount, kWrNeedMin);
    expect(kDeepRepeatMinCount, kWrNeedMin);
  });

  test('ngưỡng điều kiện theo condition_bands', () {
    expect(kCondUpAvg, kWrBandNangDo);
    expect(kCondMidAvg, kWrBandThatThuong);
    expect(kScaLevelHigh, kWrBandNangDo);
    expect(kScaLevelMid, kWrConditionWeak);
  });

  test('các ngưỡng còn lại trỏ về wr_thresholds.dart', () {
    expect(kScaPatternWindowDays, kWrRepeatWindowDays);
    expect(kSurveyStaleMonths, kWrSurveyStaleMonths);
    expect(kStanceMinPractices, kWrStanceMinPractices);
    expect(kStanceMinThemes, kWrStanceMinThemes);
    expect(kChapterMinEntries, kWrChapterValidEntries);
    expect(kChapterMinWeeks, kWrChapterMinWeeks);
    expect(kWrChaptersVisible, isTrue);
  });
}
