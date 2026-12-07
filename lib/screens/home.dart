import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/cities.dart';
import '../core/strings.dart';
import '../core/theme.dart';
import '../core/utils.dart';
import '../core/widgets.dart';
import '../data/models.dart';
import '../data/providers.dart';
import '../logic/prayer_logic.dart';
import '../services/location_service.dart';
import 'azkar.dart';
import 'qibla.dart';
import 'tasbih.dart';
import 'account.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});
  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  Timer? _t;
  bool _locating = false;

  @override
  void initState() {
    super.initState();
    _t = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  Future<void> _useGps() async {
    final tr = ref.read(trProvider);
    setState(() => _locating = true);
    final loc = await LocationService.acquire();
    if (loc != null) {
      ref.read(settingsProvider.notifier).setLocation(loc.lat, loc.lng, gps: true);
    } else if (mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(tr('no_location'))));
    }
    if (mounted) setState(() => _locating = false);
  }

  void _push(Widget w) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => w));

  @override
  Widget build(BuildContext context) {
    final tr = ref.watch(trProvider);
    final s = ref.watch(settingsProvider);
    final times = ref.watch(dayTimesProvider);
    final logs = ref.watch(logsProvider).valueOrNull ?? {};
    final city = cityById(s.cityId);
    final place = s.useGps
        ? tr('my_location')
        : (s.lang == 'ar' ? city?.ar : city?.en) ?? '';

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(children: [
          Expanded(
            child: Text(tr('app_name'),
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
          ),
          Pill(place, color: AppColors.gold, icon: Icons.place_rounded),
          IconButton(
            tooltip: tr('use_gps'),
            onPressed: _locating ? null : _useGps,
            icon: _locating
                ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.my_location_rounded),
          ),
        ]),
        const SizedBox(height: 12),
        times.when(
          loading: () => const SizedBox(height: 200, child: Loading()),
          error: (e, _) => ErrorBox(
              message: tr('error_generic'),
              retryLabel: tr('retry'),
              onRetry: () => ref.invalidate(dayTimesProvider)),
          data: (days) {
            final now = DateTime.now();
            if (dateOnly(now) != days[0].date) {
              WidgetsBinding.instance
                  .addPostFrameCallback((_) => ref.invalidate(dayTimesProvider));
            }
            final next = nextPrayer(now, days[0], days[1]);
            final today = logs[ymd(now)] ?? <String>{};
            return Column(children: [
              _NextCard(next: next, tr: tr, lang: s.lang),
              const SizedBox(height: 16),
              Row(children: [
                _Quick(Icons.explore_rounded, tr('qibla'), () => _push(const QiblaScreen())),
                _Quick(Icons.blur_circular_rounded, tr('tasbih'), () => _push(const TasbihScreen())),
                _Quick(Icons.menu_book_rounded, tr('azkar'), () => _push(const AzkarScreen())),
                _Quick(Icons.more_horiz_rounded, tr('more'), () => _push(const AccountScreen())),
              ]),
              SectionTitle(tr('prayer_times')),
              AppCard(
                padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
                child: Column(children: [
                  _row('sunrise', days[0].t['sunrise']!, tr, s.lang, null, false, null),
                  for (final p in kPrayers)
                    _row(p, days[0].t[p]!, tr, s.lang, today.contains(p),
                        next.key == p && next.time == days[0].t[p], () {
                      ref
                          .read(logRepoProvider)
                          ?.setPrayer(ymd(now), p, !today.contains(p));
                    }),
                ]),
              ),
              Padding(
                padding: const EdgeInsets.all(8),
                child: Text(tr('tap_to_mark'),
                    style: const TextStyle(fontSize: 12), textAlign: TextAlign.center),
              ),
            ]);
          },
        ),
      ],
    );
  }

  Widget _row(String key, DateTime t, Tr tr, String lang, bool? done,
      bool highlight, VoidCallback? onTap) {
    return ListTile(
      onTap: onTap,
      dense: false,
      tileColor: highlight ? AppColors.gold.withOpacity(0.15) : null,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      leading: Icon(
        done == null
            ? Icons.wb_twilight_rounded
            : (done ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded),
        color: done == true ? AppColors.ok : null,
      ),
      title: Text(tr(key),
          style: TextStyle(
              fontSize: 18,
              fontWeight: highlight ? FontWeight.w800 : FontWeight.w600)),
      trailing: Text(fmtTime(t, lang),
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
    );
  }
}

class _NextCard extends StatelessWidget {
  final NextPrayer next;
  final Tr tr;
  final String lang;
  const _NextCard({required this.next, required this.tr, required this.lang});

  @override
  Widget build(BuildContext context) {
    final remaining = next.time.difference(DateTime.now());
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1B2F5E), Color(0xFF0F1D40)],
        ),
        border: Border.all(color: AppColors.gold.withOpacity(0.5)),
      ),
      child: Column(children: [
        Text(tr('next_prayer'), style: const TextStyle(color: AppColors.mist, fontSize: 16)),
        const SizedBox(height: 6),
        Text(tr(next.key),
            style: const TextStyle(
                color: AppColors.gold, fontSize: 40, fontWeight: FontWeight.w900)),
        Text(fmtTime(next.time, lang),
            style: const TextStyle(color: AppColors.cream, fontSize: 22)),
        const SizedBox(height: 10),
        Text('${tr('remaining')}  ${fmtCountdown(remaining)}',
            style: const TextStyle(
                color: AppColors.cream, fontSize: 20, fontWeight: FontWeight.w700)),
      ]),
    );
  }
}

class _Quick extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _Quick(this.icon, this.label, this.onTap);
  @override
  Widget build(BuildContext context) => Expanded(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: AppCard(
            onTap: onTap,
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Column(children: [
              Icon(icon, size: 30, color: Theme.of(context).colorScheme.primary),
              const SizedBox(height: 6),
              Text(label,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontWeight: FontWeight.w700)),
            ]),
          ),
        ),
      );
}
