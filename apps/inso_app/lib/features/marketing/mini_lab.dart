import 'dart:math' as math;
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/l10n/locale.dart';
import '../../core/physics/attenuation_engine.dart';

part 'mini_lab_chart.dart';

final _lab = NotifierProvider<_LabController, _LabState>(_LabController.new);

class _LabState {
  _LabState(
    this.material,
    this.thickness,
    this.seconds,
    this.background,
    this.noise,
    this.linear,
  ) {
    final sample = PoissonSampler(235);
    final end = material.hvl * 5;
    readings = List.generate(17, (i) {
      final x = end * i / 16;
      final expected =
          attenuatedRate(x, mu: material.mu, i0: 210, background: b) * seconds;
      return (
        thickness: x,
        seconds: seconds,
        counts: noise ? sample.sample(expected).toDouble() : expected,
      );
    });
    fit = fitAttenuation(readings, background: b);
    final expected =
        attenuatedRate(thickness, mu: material.mu, i0: 210, background: b) *
        seconds;
    count = noise
        ? PoissonSampler(
            137 + (thickness * 1000).round(),
          ).sample(expected).toDouble()
        : expected;
    points = readings
        .where((r) => !linear || r.counts / seconds > b)
        .map((r) {
          final rate = r.counts / seconds;
          return FlSpot(r.thickness, linear ? math.log(rate - b) : rate);
        })
        .toList(growable: false);
  }
  final Absorber material;
  final double thickness, seconds;
  final bool background, noise, linear;
  double get b => background ? 8 : 0;
  late final List<AttenuationReading> readings;
  late final List<FlSpot> points;
  late final AttenuationFit? fit;
  late final double count;
}

class _LabController extends Notifier<_LabState> {
  @override
  _LabState build() => _LabState(Absorber.lead, .4, 4, true, false, false);
  void update({
    Absorber? material,
    double? thickness,
    double? seconds,
    bool? background,
    bool? noise,
    bool? linear,
  }) {
    final m = material ?? state.material;
    state = _LabState(
      m,
      thickness ?? (material == null ? state.thickness : m.hvl),
      seconds ?? state.seconds,
      background ?? state.background,
      noise ?? state.noise,
      linear ?? state.linear,
    );
  }
}

String _name(BuildContext context, Absorber m) => switch (m) {
  Absorber.lead => tr(context, 'Lead', 'رصاص'),
  Absorber.aluminum => tr(context, 'Aluminum', 'ألمنيوم'),
  Absorber.concrete => tr(context, 'Concrete', 'خرسانة'),
  Absorber.water => tr(context, 'Water', 'ماء'),
};

class MiniLab extends ConsumerWidget {
  const MiniLab({super.key, this.compact = false});
  final bool compact;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(_lab), theme = Theme.of(context);
    final set = ref.read(_lab.notifier);
    final mono = theme.textTheme.titleMedium?.copyWith(
      fontFamily: 'JetBrains Mono',
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsetsDirectional.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              tr(context, 'LIVE MINI-LAB  /  Cs-137', 'مختبر مباشر  /  Cs-137'),
              style: theme.textTheme.labelLarge,
            ),
            const SizedBox(height: 8),
            Text(
              tr(context, 'Radiation attenuation', 'توهين الإشعاع'),
              style: theme.textTheme.headlineSmall,
            ),
            Text(
              tr(
                context,
                '0.662 MeV · Simulated narrow-beam measurements',
                '0.662 MeV · قياسات حزمة ضيّقة بالمحاكاة',
              ),
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: [
                for (final m in Absorber.values)
                  ChoiceChip(
                    label: Text(_name(context, m)),
                    selected: s.material == m,
                    onSelected: (_) => set.update(material: m),
                  ),
              ],
            ),
            Text(
              tr(
                context,
                'Absorber thickness (cm)',
                'سُمك المادّة الماصّة (سم)',
              ),
            ),
            Slider(
              value: s.thickness,
              max: s.material.hvl * 5,
              label: s.thickness.toStringAsFixed(2),
              onChanged: (v) => set.update(thickness: v),
            ),
            Text(
              '${s.thickness.toStringAsFixed(2)} cm   •   ${(s.count / s.seconds).toStringAsFixed(1)} cps',
              textDirection: TextDirection.ltr,
              style: mono,
            ),
            if (!compact) ...[
              const SizedBox(height: 12),
              Text(
                '${tr(context, 'Counting time', 'زمن العدّ')}: ${s.seconds.toStringAsFixed(0)} s',
              ),
              Slider(
                value: s.seconds,
                min: 1,
                max: 12,
                divisions: 11,
                label: s.seconds.toStringAsFixed(0),
                onChanged: (v) => set.update(seconds: v),
              ),
              Wrap(
                spacing: 8,
                children: [
                  FilterChip(
                    label: Text(tr(context, 'Background', 'الخلفية')),
                    selected: s.background,
                    onSelected: (v) => set.update(background: v),
                  ),
                  FilterChip(
                    label: Text(tr(context, 'Poisson noise', 'ضوضاء بواسون')),
                    selected: s.noise,
                    onSelected: (v) => set.update(noise: v),
                  ),
                  FilterChip(
                    label: Text(tr(context, 'Linearize', 'تحويل خطّي')),
                    selected: s.linear,
                    onSelected: (v) => set.update(linear: v),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 16),
            _LabChart(state: s, height: compact ? 135 : 225),
            if (!compact) ...[
              const SizedBox(height: 12),
              Text(
                tr(
                  context,
                  'Weighted fit: background-subtracted log rate',
                  'الملاءمة الموزونة: لوغاريتم المعدّل بعد طرح الخلفية',
                ),
              ),
              if (s.fit case final f?)
                Text(
                  'μ = ${f.mu.toStringAsFixed(3)} ± ${f.sigmaMu.toStringAsFixed(3)} cm⁻¹  •  HVL = ${f.hvl?.toStringAsFixed(2) ?? '—'} cm  •  R² = ${f.rSquared.toStringAsFixed(3)}',
                  style: mono,
                  textDirection: TextDirection.ltr,
                )
              else
                Text(
                  tr(
                    context,
                    'Not enough usable data for a fit.',
                    'لا توجد بيانات كافية لإجراء الملاءمة.',
                  ),
                ),
              ExpansionTile(
                title: Text(
                  tr(context, 'View data table', 'عرض جدول البيانات'),
                ),
                children: [
                  for (final p in s.points)
                    Text(
                      '${p.x.toStringAsFixed(2)} cm   •   ${p.y.toStringAsFixed(3)} ${s.linear ? 'ln(cps)' : 'cps'}',
                      textDirection: TextDirection.ltr,
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
