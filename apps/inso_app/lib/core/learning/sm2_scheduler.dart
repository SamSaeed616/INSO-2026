import 'dart:math' as math;

// Store ease as thousandths to match the backend and avoid rounding drift.
typedef ReviewState = ({
  int repetitions,
  int intervalDays,
  int easeMilli,
  int lapses,
});
typedef ScheduledReview = ({ReviewState state, DateTime dueAt, int quality});

const initialReviewState = (
  repetitions: 0,
  intervalDays: 0,
  easeMilli: 2500,
  lapses: 0,
);

ScheduledReview scheduleReview(ReviewState state, int quality, DateTime now) {
  RangeError.checkValueInInterval(quality, 0, 5, 'quality');
  if (state.repetitions < 0 ||
      state.intervalDays < 0 ||
      state.easeMilli < 1300 ||
      state.lapses < 0) {
    throw ArgumentError.value(state, 'state');
  }
  final miss = 5 - quality;
  final ease = math.max(1300, state.easeMilli + 100 - miss * (80 + miss * 20));
  final passed = quality >= 3;
  final days = !passed || state.repetitions == 0
      ? 1
      : state.repetitions == 1
      ? 6
      : math.max(1, (state.intervalDays * state.easeMilli / 1000).round());
  return (
    state: (
      repetitions: passed ? state.repetitions + 1 : 0,
      intervalDays: days,
      easeMilli: ease,
      lapses: state.lapses + (passed ? 0 : 1),
    ),
    dueAt: now.toUtc().add(Duration(days: days)),
    quality: quality,
  );
}
