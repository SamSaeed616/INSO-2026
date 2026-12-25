import 'package:flutter_test/flutter_test.dart';
import 'package:inso_app/core/learning/answer_grader.dart';
import 'package:inso_app/core/learning/arabic_normalizer.dart';
import 'package:inso_app/core/learning/sm2_scheduler.dart';

void main() {
  test('SM-2 advances intervals, then resets repetitions on a lapse', () {
    final now = DateTime.utc(2026, 3, 1);
    final first = scheduleReview(initialReviewState, 5, now);
    final second = scheduleReview(first.state, 5, first.dueAt);
    final third = scheduleReview(second.state, 4, second.dueAt);
    expect(first.dueAt, now.add(const Duration(days: 1)));
    expect(second.state.intervalDays, 6);
    expect(third.state.intervalDays, 16);
    final failed = scheduleReview(third.state, 0, third.dueAt);
    expect(failed.state.repetitions, 0);
    expect(failed.state.intervalDays, 1);
    expect(failed.state.lapses, 1);
    expect(
      scheduleReview(
        (repetitions: 0, intervalDays: 0, easeMilli: 1300, lapses: 0),
        0,
        now,
      ).state.easeMilli,
      1300,
    );
    expect(() => scheduleReview(initialReviewState, 6, now), throwsRangeError);
  });

  test(
    'grader preserves written precision and reports incorrect units separately',
    () {
      final result = gradeNumericAnswer(
        answer: '١٫٢٠e٣',
        expected: 1201,
        tolerancePercent: .1,
        unit: 'keV',
        expectedUnit: 'MeV',
        significantFigures: 3,
      );
      expect(result, (
        numericMatch: true,
        unitWarning: true,
        sigFigWarning: false,
      ));
      expect(
        gradeNumericAnswer(
          answer: '0.02',
          expected: 0,
          tolerancePercent: 1,
        ).numericMatch,
        isFalse,
      );
      expect(
        gradeNumericAnswer(
          answer: 'abc',
          expected: 1,
          tolerancePercent: 1,
        ).numericMatch,
        isFalse,
      );
      expect(
        gradeNumericAnswer(
          answer: '1.20',
          expected: 1.2,
          tolerancePercent: 0,
          significantFigures: 2,
        ).sigFigWarning,
        isTrue,
      );
      expect(countSignificantFigures('00120'), 2);
      expect(countSignificantFigures('00120.'), 3);
      expect(normalizeAnswerUnit('cm⁻¹'), normalizeAnswerUnit('cm^-1'));
    },
  );

  test('Arabic normalizer folds letters, tashkeel, and both digit sets', () {
    expect(
      normalizeArabicSearch('  إِشَارَةٌ  ١٢۳  إلى  MeV  '),
      'اشاره 123 الي mev',
    );
  });
}
