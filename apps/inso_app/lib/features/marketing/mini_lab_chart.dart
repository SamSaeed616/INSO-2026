part of 'mini_lab.dart';

class _LabChart extends StatelessWidget {
  const _LabChart({required this.state, required this.height});
  final _LabState state;
  final double height;
  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final series = dark ? const Color(0xff6699f6) : const Color(0xff2357c9);
    final points = state.points;
    final unit = state.linear ? 'ln(I − B)' : 'cps';
    return Directionality(
      textDirection: TextDirection.ltr,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: dark ? const Color(0xff101827) : Colors.white,
          borderRadius: const BorderRadiusDirectional.all(Radius.circular(14)),
        ),
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(8, 10, 18, 4),
          child: Column(
            children: [
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  unit,
                  style: Theme.of(context).textTheme.labelSmall,
                ),
              ),
              SizedBox(
                height: height,
                child: Semantics(
                  label: tr(
                    context,
                    'Simulated attenuation curve plotted against thickness',
                    'منحنى التوهين المحاكى بدلالة السُمك',
                  ),
                  child: points.length < 2
                      ? const SizedBox.shrink()
                      : LineChart(
                          LineChartData(
                            minX: 0,
                            maxX: state.material.hvl * 5,
                            minY: state.linear ? null : 0,
                            gridData: FlGridData(
                              drawVerticalLine: false,
                              getDrawingHorizontalLine: (_) => FlLine(
                                color: Theme.of(
                                  context,
                                ).dividerColor.withValues(alpha: .18),
                                strokeWidth: 1,
                              ),
                            ),
                            borderData: FlBorderData(show: false),
                            titlesData: FlTitlesData(
                              topTitles: const AxisTitles(),
                              rightTitles: const AxisTitles(),
                              leftTitles: AxisTitles(
                                sideTitles: SideTitles(
                                  showTitles: true,
                                  reservedSize: 34,
                                  getTitlesWidget: (v, m) => Text(
                                    v.toStringAsFixed(0),
                                    style: Theme.of(
                                      context,
                                    ).textTheme.labelSmall,
                                  ),
                                ),
                              ),
                              bottomTitles: AxisTitles(
                                sideTitles: SideTitles(
                                  showTitles: true,
                                  reservedSize: 22,
                                  getTitlesWidget: (v, m) => Text(
                                    v.toStringAsFixed(v < 10 ? 1 : 0),
                                    style: Theme.of(
                                      context,
                                    ).textTheme.labelSmall,
                                  ),
                                ),
                              ),
                            ),
                            lineBarsData: [
                              LineChartBarData(
                                spots: points,
                                color: series,
                                barWidth: 2,
                                dotData: FlDotData(
                                  show: state.noise,
                                  getDotPainter: (_, _, _, _) =>
                                      FlDotCirclePainter(
                                        radius: 4,
                                        color: series,
                                        strokeWidth: 0,
                                      ),
                                ),
                              ),
                            ],
                            lineTouchData: LineTouchData(
                              touchTooltipData: LineTouchTooltipData(
                                fitInsideHorizontally: true,
                                fitInsideVertically: true,
                                getTooltipItems: (spots) => [
                                  for (final p in spots)
                                    LineTooltipItem(
                                      '${p.x.toStringAsFixed(2)} cm · ${p.y.toStringAsFixed(2)} $unit',
                                      const TextStyle(color: Colors.white),
                                    ),
                                ],
                              ),
                            ),
                          ),
                          duration: Duration.zero,
                        ),
                ),
              ),
              Text(
                tr(context, 'Thickness (cm)', 'السُمك (سم)'),
                style: Theme.of(context).textTheme.labelSmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
