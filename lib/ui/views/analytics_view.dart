import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models.dart';
import '../../providers.dart';
import '../../theme/platform_tokens.dart';
import '../adaptive/adaptive_button.dart';
import '../adaptive/adaptive_card.dart';
import '../one_ui_85_kit.dart';

class AnalyticsView extends ConsumerWidget {
  const AnalyticsView({super.key});

  String _formatTotalMinutes(int mins) {
    if (mins < 60) return '${mins}m';
    final h = mins ~/ 60;
    final m = mins % 60;
    return m == 0 ? '${h}h' : '${h}h ${m}m';
  }

  String _formatDateShort(DateTime dt) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    return '${dt.day} ${months[dt.month - 1]} • $h:$m';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = PlatformTokens.of(context);
    final logs = ref.watch(studyLogsProvider);

    final totalMinutes = logs.fold<int>(0, (sum, l) => sum + l.durationMinutes);
    final totalSpills = logs.fold<int>(0, (sum, l) => sum + l.memorySpills);
    final avgStrain = logs.isEmpty
        ? 0.0
        : logs.fold<int>(0, (sum, l) => sum + l.fatigueScore) / logs.length;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 880;
        final pad = isWide ? 24.0 : 14.0;

        return SingleChildScrollView(
          physics: tokens.scrollPhysics,
          padding: tokens.isOneUi
              ? OneUi85Scaffold.scrollPadding(context, horizontal: pad)
              : EdgeInsets.all(pad),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1120),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildKpiRow(
                    tokens,
                    isWide: isWide,
                    totalFocus: _formatTotalMinutes(totalMinutes),
                    avgStrain: logs.isEmpty
                        ? '—'
                        : '${avgStrain.toStringAsFixed(1)}/5',
                    totalSpills: '$totalSpills',
                    totalBlocks: '${logs.length}',
                  ),
                  const SizedBox(height: 16),
                  if (isWide)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: 6,
                          child: _buildFatigueChartCard(tokens, logs),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          flex: 5,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _buildHeatmapCard(tokens, logs),
                              const SizedBox(height: 16),
                              _buildSubjectBalanceCard(
                                tokens,
                                logs,
                                totalMinutes,
                              ),
                            ],
                          ),
                        ),
                      ],
                    )
                  else ...[
                    _buildHeatmapCard(tokens, logs),
                    const SizedBox(height: 12),
                    _buildFatigueChartCard(tokens, logs),
                    const SizedBox(height: 12),
                    _buildSubjectBalanceCard(tokens, logs, totalMinutes),
                  ],
                  const SizedBox(height: 16),
                  _buildRecentLogsCard(context, ref, tokens, logs),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildKpiRow(
    PlatformTokens tokens, {
    required bool isWide,
    required String totalFocus,
    required String avgStrain,
    required String totalSpills,
    required String totalBlocks,
  }) {
    final cards = [
      _KpiTile(
        label: 'Total Focus',
        value: totalFocus,
        icon: Icons.timer_outlined,
        color: tokens.accent,
        tokens: tokens,
      ),
      _KpiTile(
        label: 'Avg Strain',
        value: avgStrain,
        icon: Icons.psychology_outlined,
        color: tokens.accentSecondary,
        tokens: tokens,
      ),
      _KpiTile(
        label: 'Memory Spills',
        value: totalSpills,
        icon: Icons.warning_amber_rounded,
        color: Colors.redAccent,
        tokens: tokens,
      ),
      _KpiTile(
        label: 'Blocks Logged',
        value: totalBlocks,
        icon: Icons.check_circle_outline_rounded,
        color: Colors.lightBlueAccent,
        tokens: tokens,
      ),
    ];

    if (isWide) {
      return Row(
        children: [
          for (int i = 0; i < cards.length; i++) ...[
            Expanded(child: cards[i]),
            if (i < cards.length - 1) const SizedBox(width: 12),
          ],
        ],
      );
    }

    return Column(
      children: [
        Row(
          children: [
            Expanded(child: cards[0]),
            const SizedBox(width: 10),
            Expanded(child: cards[1]),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(child: cards[2]),
            const SizedBox(width: 10),
            Expanded(child: cards[3]),
          ],
        ),
      ],
    );
  }

  Widget _buildHeatmapCard(PlatformTokens tokens, List<StudyBlockLog> logs) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final minutesByDay = <String, int>{};

    for (final l in logs) {
      final key = '${l.timestamp.year}-${l.timestamp.month}-${l.timestamp.day}';
      minutesByDay[key] = (minutesByDay[key] ?? 0) + l.durationMinutes;
    }

    final days = List.generate(14, (i) {
      final date = today.subtract(Duration(days: 13 - i));
      final key = '${date.year}-${date.month}-${date.day}';
      return _DayHeat(date: date, minutes: minutesByDay[key] ?? 0);
    });

    final activeDays = days.where((d) => d.minutes > 0).length;

    return AdaptiveCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '14-Day Consistency',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: tokens.textPrimary,
                ),
              ),
              Text(
                '$activeDays / 14 days active',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: tokens.accent,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: days.map((d) {
              double alpha = 0.06;
              if (d.minutes >= 180) {
                alpha = 0.95;
              } else if (d.minutes >= 90) {
                alpha = 0.65;
              } else if (d.minutes >= 45) {
                alpha = 0.38;
              } else if (d.minutes > 0) {
                alpha = 0.22;
              }

              return Expanded(
                child: Tooltip(
                  message: '${d.date.day}/${d.date.month}: ${d.minutes} mins',
                  child: Container(
                    height: 30,
                    margin: const EdgeInsets.symmetric(horizontal: 2),
                    decoration: BoxDecoration(
                      color: d.minutes > 0
                          ? tokens.accent.withValues(alpha: alpha)
                          : Colors.white.withValues(alpha: 0.05),
                      borderRadius: BorderRadius.circular(
                        tokens.chipRadius * 0.7,
                      ),
                      border: Border.all(
                        color: d.minutes > 0
                            ? tokens.accent.withValues(alpha: 0.35)
                            : tokens.borderColor,
                        width: 0.7,
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildFatigueChartCard(
    PlatformTokens tokens,
    List<StudyBlockLog> logs,
  ) {
    final recent = logs.take(7).toList().reversed.toList();

    return AdaptiveCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '7-Block Fatigue Trend',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: tokens.textPrimary,
                ),
              ),
              Text(
                'Scale 1 (Fresh) → 5 (Max)',
                style: TextStyle(fontSize: 11, color: tokens.textSecondary),
              ),
            ],
          ),
          const SizedBox(height: 18),
          if (recent.length < 2)
            SizedBox(
              height: 190,
              child: Center(
                child: Text(
                  'Log at least 2 study blocks to plot your cognitive fatigue curve.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12.5, color: tokens.textSecondary),
                ),
              ),
            )
          else
            SizedBox(
              height: 210,
              child: LineChart(
                LineChartData(
                  minY: 1,
                  maxY: 5,
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: false,
                    horizontalInterval: 1,
                    getDrawingHorizontalLine: (_) =>
                        FlLine(color: tokens.borderColor, strokeWidth: 0.8),
                  ),
                  borderData: FlBorderData(show: false),
                  titlesData: FlTitlesData(
                    topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        interval: 1,
                        reservedSize: 24,
                        getTitlesWidget: (val, _) => Text(
                          '${val.toInt()}',
                          style: TextStyle(
                            fontSize: 11,
                            color: tokens.textSecondary,
                          ),
                        ),
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        interval: 1,
                        reservedSize: 24,
                        getTitlesWidget: (val, _) {
                          final idx = val.toInt();
                          if (idx < 0 || idx >= recent.length) {
                            return const SizedBox.shrink();
                          }
                          final subj = recent[idx].subject;
                          final short = subj.length > 4
                              ? subj.substring(0, 4)
                              : subj;
                          return Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(
                              short,
                              style: TextStyle(
                                fontSize: 10.5,
                                color: tokens.textSecondary,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  lineBarsData: [
                    LineChartBarData(
                      isCurved: true,
                      preventCurveOverShooting: true,
                      color: tokens.accent,
                      barWidth: 2.8,
                      dotData: FlDotData(
                        show: true,
                        getDotPainter: (_, _, _, _) => FlDotCirclePainter(
                          radius: 4,
                          color: tokens.accent,
                          strokeWidth: 1.5,
                          strokeColor: tokens.surfaceBg,
                        ),
                      ),
                      belowBarData: BarAreaData(
                        show: true,
                        color: tokens.accent.withValues(alpha: 0.14),
                      ),
                      spots: [
                        for (int i = 0; i < recent.length; i++)
                          FlSpot(
                            i.toDouble(),
                            recent[i].fatigueScore.toDouble().clamp(1.0, 5.0),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSubjectBalanceCard(
    PlatformTokens tokens,
    List<StudyBlockLog> logs,
    int totalMinutes,
  ) {
    final bySubject = <String, int>{};
    for (final l in logs) {
      bySubject[l.subject] = (bySubject[l.subject] ?? 0) + l.durationMinutes;
    }
    final sorted = bySubject.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final topPct = (sorted.isNotEmpty && totalMinutes > 0)
        ? (sorted.first.value / totalMinutes)
        : 0.0;

    return AdaptiveCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Subject Balance',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: tokens.textPrimary,
                ),
              ),
              if (topPct > 0.55 && sorted.length > 1)
                Text(
                  'Interleave more!',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: tokens.accentSecondary,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          if (sorted.isEmpty)
            Text(
              'No subject data yet.',
              style: TextStyle(fontSize: 12.5, color: tokens.textSecondary),
            )
          else
            ...sorted.take(5).map((entry) {
              final ratio = totalMinutes > 0
                  ? (entry.value / totalMinutes)
                  : 0.0;
              final pct = (ratio * 100).round();
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: Text(
                            entry.key,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: tokens.textPrimary,
                            ),
                          ),
                        ),
                        Text(
                          '${_formatTotalMinutes(entry.value)} ($pct%)',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: tokens.textSecondary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: ratio.clamp(0.0, 1.0),
                        minHeight: 6,
                        backgroundColor: Colors.white.withValues(alpha: 0.06),
                        valueColor: AlwaysStoppedAnimation<Color>(
                          tokens.accent,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _buildRecentLogsCard(
    BuildContext context,
    WidgetRef ref,
    PlatformTokens tokens,
    List<StudyBlockLog> logs,
  ) {
    return AdaptiveCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Recent Blocks & Breadcrumbs',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: tokens.textPrimary,
            ),
          ),
          const SizedBox(height: 12),
          if (logs.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Center(
                child: Text(
                  'Complete a focus block to build your cognitive log.',
                  style: TextStyle(fontSize: 12.5, color: tokens.textSecondary),
                ),
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: logs.length > 20 ? 20 : logs.length,
              separatorBuilder: (_, _) =>
                  Divider(height: 14, color: tokens.borderColor),
              itemBuilder: (context, index) {
                final log = logs[index];
                final strainColor = log.fatigueScore >= 4
                    ? Colors.redAccent
                    : (log.fatigueScore == 3
                          ? tokens.accentSecondary
                          : tokens.accent);

                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: tokens.accent.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(tokens.chipRadius),
                      ),
                      child: Text(
                        '${log.durationMinutes}m',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: tokens.accent,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  log.subject,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: tokens.textPrimary,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                _formatDateShort(log.timestamp),
                                style: TextStyle(
                                  fontSize: 11,
                                  color: tokens.textSecondary,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(
                            log.breadcrumb.isEmpty
                                ? 'No breadcrumb recorded'
                                : log.breadcrumb,
                            style: TextStyle(
                              fontSize: 12.5,
                              color: log.breadcrumb.isEmpty
                                  ? tokens.textSecondary
                                  : tokens.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Text(
                                'Fatigue ${log.fatigueScore}/5',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: strainColor,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Text(
                                'Spills: ${log.memorySpills}',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: tokens.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    AdaptiveIconButton(
                      icon: Icons.delete_outline_rounded,
                      size: 30,
                      framed: false,
                      color: tokens.textSecondary,
                      tooltip: 'Delete Log',
                      onPressed: () => ref
                          .read(studyLogsProvider.notifier)
                          .deleteLog(log.id),
                    ),
                  ],
                );
              },
            ),
        ],
      ),
    );
  }
}

class _KpiTile extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final PlatformTokens tokens;

  const _KpiTile({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    required this.tokens,
  });

  @override
  Widget build(BuildContext context) {
    return AdaptiveCard(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(tokens.controlRadius),
            ),
            child: Icon(icon, size: 18, color: color),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: tokens.textPrimary,
                  ),
                ),
                Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 11.5, color: tokens.textSecondary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DayHeat {
  final DateTime date;
  final int minutes;

  const _DayHeat({required this.date, required this.minutes});
}
