import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/theme.dart';
import '../core/utils.dart';
import '../core/widgets.dart';
import '../data/models.dart';
import '../data/providers.dart';
import '../logic/gamification.dart';
import 'reset_dialog.dart';

DateTime _daysAgo(int k) {
  final n = DateTime.now();
  return DateTime(n.year, n.month, n.day - k);
}

IconData badgeIcon(String id) {
  switch (id) {
    case 'first_session':
      return Icons.sensors_rounded;
    case 'streak7':
      return Icons.local_fire_department_rounded;
    case 'streak30':
      return Icons.whatshot_rounded;
    case 'prayers100':
      return Icons.workspace_premium_rounded;
    case 'full_day':
      return Icons.wb_sunny_rounded;
    default:
      return Icons.menu_book_rounded;
  }
}

class ReportsScreen extends ConsumerWidget {
  const ReportsScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tr = ref.watch(trProvider);
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(tr('reports')),
          actions: [
            IconButton(
              tooltip: tr('reset_stats'),
              onPressed: () => confirmAndReset(context, ref),
              icon: const Icon(Icons.restart_alt_rounded),
            ),
          ],
          bottom: TabBar(tabs: [Tab(text: tr('tracking')), Tab(text: tr('analytics'))]),
        ),
        body: const TabBarView(children: [_TrackingTab(), _AnalyticsTab()]),
      ),
    );
  }
}

class StatsCard extends ConsumerWidget {
  const StatsCard({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tr = ref.watch(trProvider);
    final st = ref.watch(statsProvider);
    Widget cell(IconData i, String v, String l) => Expanded(
          child: Column(children: [
            Icon(i, color: Theme.of(context).colorScheme.primary, size: 28),
            const SizedBox(height: 4),
            Text(v, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900)),
            Text(l, style: const TextStyle(fontSize: 13), textAlign: TextAlign.center),
          ]),
        );
    return AppCard(
      child: Column(children: [
        Row(children: [
          cell(Icons.stars_rounded, '${st.points}', tr('points')),
          cell(Icons.local_fire_department_rounded, '${st.currentStreak}', tr('streak')),
          cell(Icons.check_circle_rounded, '${st.totalPrayers}', tr('total_prayers')),
        ]),
        const SizedBox(height: 16),
        Wrap(spacing: 10, runSpacing: 10, alignment: WrapAlignment.center, children: [
          for (final id in kBadgeIds)
            Tooltip(
              message: tr('badge_$id'),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                CircleAvatar(
                  radius: 24,
                  backgroundColor: st.badges.contains(id)
                      ? AppColors.gold
                      : Colors.grey.withOpacity(0.25),
                  child: Icon(badgeIcon(id),
                      color: st.badges.contains(id) ? AppColors.navy900 : Colors.grey),
                ),
                const SizedBox(height: 4),
                SizedBox(
                  width: 78,
                  child: Text(tr('badge_$id'),
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 11),
                      maxLines: 2),
                ),
              ]),
            ),
        ]),
      ]),
    );
  }
}

// ------------------------- المتابعة -------------------------
class _TrackingTab extends ConsumerStatefulWidget {
  const _TrackingTab();
  @override
  ConsumerState<_TrackingTab> createState() => _TrackingTabState();
}

class _TrackingTabState extends ConsumerState<_TrackingTab> {
  int _days = 7;

  void _editDay(DateTime day) {
    showModalBottomSheet(
      context: context,
      builder: (_) => Consumer(builder: (c, ref, _) {
        final tr = ref.watch(trProvider);
        final logs = ref.watch(logsProvider).valueOrNull ?? {};
        final done = logs[ymd(day)] ?? <String>{};
        return SafeArea(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text('${tr('edit_day')}  ${ymd(day)}',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            ),
            for (final p in kPrayers)
              CheckboxListTile(
                value: done.contains(p),
                title: Text(tr(p), style: const TextStyle(fontSize: 18)),
                onChanged: (v) =>
                    ref.read(logRepoProvider)?.setPrayer(ymd(day), p, v == true),
              ),
            const SizedBox(height: 8),
          ]),
        );
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tr = ref.watch(trProvider);
    final logs = ref.watch(logsProvider);
    return logs.when(
      loading: () => const Loading(),
      error: (e, _) => ErrorBox(message: tr('error_generic')),
      data: (map) => ListView(padding: const EdgeInsets.all(16), children: [
        const StatsCard(),
        const SizedBox(height: 14),
        SegmentedButton<int>(
          segments: [
            ButtonSegment(value: 7, label: Text(tr('week'))),
            ButtonSegment(value: 30, label: Text(tr('month'))),
          ],
          selected: {_days},
          onSelectionChanged: (v) => setState(() => _days = v.first),
        ),
        const SizedBox(height: 12),
        for (var k = 0; k < _days; k++)
          Builder(builder: (_) {
            final day = _daysAgo(k);
            final done = map[ymd(day)] ?? <String>{};
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: AppCard(
                onTap: () => _editDay(day),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                child: Row(children: [
                  SizedBox(
                    width: 92,
                    child: Text(k == 0 ? tr('today') : ymd(day).substring(5),
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                  ),
                  for (final p in kPrayers)
                    Expanded(
                      child: Column(children: [
                        Icon(
                          done.contains(p)
                              ? Icons.check_circle_rounded
                              : Icons.radio_button_unchecked_rounded,
                          color: done.contains(p) ? AppColors.ok : Colors.grey,
                        ),
                        Text(tr(p), style: const TextStyle(fontSize: 10)),
                      ]),
                    ),
                ]),
              ),
            );
          }),
        Padding(
          padding: const EdgeInsets.all(8),
          child: Text(tr('tap_day_edit'),
              textAlign: TextAlign.center, style: const TextStyle(fontSize: 12)),
        ),
      ]),
    );
  }
}

// ------------------------- التحليلات -------------------------
class _AnalyticsTab extends ConsumerStatefulWidget {
  const _AnalyticsTab();
  @override
  ConsumerState<_AnalyticsTab> createState() => _AnalyticsTabState();
}

class _AnalyticsTabState extends ConsumerState<_AnalyticsTab> {
  int _days = 7;

  List<double> _series(Map<String, Set<String>> logs, int endAgo) =>
      List.generate(_days, (i) {
        final d = _daysAgo(endAgo + _days - 1 - i);
        return (logs[ymd(d)]?.where(kPrayers.contains).length ?? 0).toDouble();
      });

  @override
  Widget build(BuildContext context) {
    final tr = ref.watch(trProvider);
    final s = ref.watch(settingsProvider);
    final logs = ref.watch(logsProvider).valueOrNull ?? {};
    final claims = ref.watch(claimsProvider).valueOrNull ?? <String, Claim>{};

    final cur = _series(logs, 0);
    final prev = _series(logs, _days);
    final totalCur = cur.fold<double>(0, (a, b) => a + b);
    final totalPrev = prev.fold<double>(0, (a, b) => a + b);
    final change = totalPrev == 0
        ? (totalCur > 0 ? 100.0 : 0.0)
        : (totalCur - totalPrev) / totalPrev * 100;

    final from = ymd(_daysAgo(_days - 1));
    final to = ymd(_daysAgo(0));
    final inRange = claims.values
        .where((c) => c.date.compareTo(from) >= 0 && c.date.compareTo(to) <= 0)
        .toList();
    final rakats = inRange.fold<int>(0, (a, c) => a + c.rakats);
    final fardRakats =
        inRange.where((c) => c.type == 'fard').fold<int>(0, (a, c) => a + c.rakats);
    final sunnahRakats =
        inRange.where((c) => c.type == 'sunnah').fold<int>(0, (a, c) => a + c.rakats);

    final perPrayer = {for (final p in kPrayers) p: 0};
    for (var i = 0; i < _days; i++) {
      final set = logs[ymd(_daysAgo(i))] ?? <String>{};
      for (final p in kPrayers) {
        if (set.contains(p)) perPrayer[p] = perPrayer[p]! + 1;
      }
    }

    final gold = Theme.of(context).colorScheme.primary;
    final steel = Theme.of(context).colorScheme.secondary;
    final labelStyle = const TextStyle(fontSize: 11);

    FlTitlesData titles() => FlTitlesData(
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 26,
              interval: 1,
              getTitlesWidget: (v, m) => Text(v.toInt().toString(), style: labelStyle),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 24,
              interval: _days <= 7 ? 1 : 5,
              getTitlesWidget: (v, m) {
                final i = v.toInt();
                if (i < 0 || i >= _days) return const SizedBox.shrink();
                final d = _daysAgo(_days - 1 - i);
                return Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text('${d.day}/${d.month}', style: labelStyle),
                );
              },
            ),
          ),
        );

    Widget chart;
    if (s.reportLayout == 'lines') {
      LineChartBarData line(List<double> v, Color c) => LineChartBarData(
            spots: [for (var i = 0; i < v.length; i++) FlSpot(i.toDouble(), v[i])],
            isCurved: true,
            color: c,
            barWidth: 3,
            dotData: FlDotData(show: _days <= 7),
          );
      chart = LineChart(LineChartData(
        minY: 0,
        maxY: 5,
        gridData: const FlGridData(show: true, drawVerticalLine: false),
        borderData: FlBorderData(show: false),
        titlesData: titles(),
        lineBarsData: [line(prev, steel), line(cur, gold)],
      ));
    } else {
      chart = BarChart(BarChartData(
        minY: 0,
        maxY: 5,
        gridData: const FlGridData(show: true, drawVerticalLine: false),
        borderData: FlBorderData(show: false),
        titlesData: titles(),
        barGroups: [
          for (var i = 0; i < _days; i++)
            BarChartGroupData(x: i, barRods: [
              BarChartRodData(toY: prev[i], color: steel, width: _days <= 7 ? 8 : 3),
              BarChartRodData(toY: cur[i], color: gold, width: _days <= 7 ? 8 : 3),
            ]),
        ],
      ));
    }

    Widget stat(String label, String value) => Expanded(
          child: AppCard(
            padding: const EdgeInsets.all(14),
            child: Column(children: [
              Text(value, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900)),
              const SizedBox(height: 4),
              Text(label, textAlign: TextAlign.center, style: const TextStyle(fontSize: 12)),
            ]),
          ),
        );

    return ListView(padding: const EdgeInsets.all(16), children: [
      Row(children: [
        Expanded(
          child: SegmentedButton<int>(
            segments: [
              ButtonSegment(value: 7, label: Text(tr('week'))),
              ButtonSegment(value: 30, label: Text(tr('month'))),
            ],
            selected: {_days},
            onSelectionChanged: (v) => setState(() => _days = v.first),
          ),
        ),
        const SizedBox(width: 8),
        IconButton(
          tooltip: tr('report_layout'),
          onPressed: () => ref.read(settingsProvider.notifier).update((x) =>
              x.copyWith(reportLayout: x.reportLayout == 'bars' ? 'lines' : 'bars')),
          icon: Icon(s.reportLayout == 'bars'
              ? Icons.show_chart_rounded
              : Icons.bar_chart_rounded),
        ),
      ]),
      const SizedBox(height: 12),
      Row(children: [
        stat(tr('total_prayers'), totalCur.toInt().toString()),
        const SizedBox(width: 8),
        stat(tr('total_rakats'), '$rakats'),
        const SizedBox(width: 8),
        stat(tr('avg_per_day'), (totalCur / _days).toStringAsFixed(1)),
      ]),
      const SizedBox(height: 8),
      Row(children: [
        stat(tr('fard_rakats'), '$fardRakats'),
        const SizedBox(width: 8),
        stat(tr('sunnah_rakats'), '$sunnahRakats'),
      ]),
      const SizedBox(height: 8),
      AppCard(
        padding: const EdgeInsets.all(14),
        child: Row(children: [
          Icon(change >= 0 ? Icons.trending_up_rounded : Icons.trending_down_rounded,
              color: change >= 0 ? AppColors.ok : AppColors.bad),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
                '${tr('vs_previous')}: ${change >= 0 ? '+' : ''}${change.toStringAsFixed(0)}%',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          ),
        ]),
      ),
      SectionTitle(tr('prayers_per_day')),
      AppCard(
        padding: const EdgeInsets.fromLTRB(8, 20, 16, 8),
        child: Column(children: [
          SizedBox(height: 220, child: chart),
          const SizedBox(height: 10),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(Icons.circle, size: 12, color: gold),
            const SizedBox(width: 6),
            Text(tr('current_period')),
            const SizedBox(width: 18),
            Icon(Icons.circle, size: 12, color: steel),
            const SizedBox(width: 6),
            Text(tr('previous_period')),
          ]),
        ]),
      ),
      SectionTitle(tr('by_prayer')),
      AppCard(
        child: Column(children: [
          for (final p in kPrayers)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(children: [
                SizedBox(width: 70, child: Text(tr(p))),
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                        value: perPrayer[p]! / _days, minHeight: 12),
                  ),
                ),
                const SizedBox(width: 10),
                Text('${perPrayer[p]}/$_days'),
              ]),
            ),
        ]),
      ),
    ]);
  }
}
