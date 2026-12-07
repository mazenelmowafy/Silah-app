import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/theme.dart';
import '../core/utils.dart';
import '../core/widgets.dart';
import '../data/models.dart';
import '../data/providers.dart';

class DeviceScreen extends ConsumerStatefulWidget {
  const DeviceScreen({super.key});
  @override
  ConsumerState<DeviceScreen> createState() => _DeviceScreenState();
}

class _DeviceScreenState extends ConsumerState<DeviceScreen> {
  Timer? _t;
  int? _picked; // الهدف اللي اختاره المستخدم (يستخدم عند "ابدأ")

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

  Future<void> _cmd(String action, {int? target}) async {
    final tr = ref.read(trProvider);
    try {
      await ref
          .read(deviceRepoProvider)
          .sendCommand(action, target: target)
          .timeout(const Duration(seconds: 8));
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(tr('cmd_sent'))));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(tr('error_generic'))));
      }
    }
  }

  Future<void> _end() async {
    final tr = ref.read(trProvider);
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(tr('end_session')),
        content: Text(tr('end_session_q')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(tr('cancel'))),
          TextButton(onPressed: () => Navigator.pop(c, true), child: Text(tr('ok'))),
        ],
      ),
    );
    if (ok == true) await _cmd('stop');
  }

  Future<void> _start(LiveState st) async {
    final t = _picked ?? st.target;
    setState(() => _picked = null);
    await _cmd('start', target: t);
  }

  @override
  Widget build(BuildContext context) {
    final tr = ref.watch(trProvider);
    final live = ref.watch(liveProvider);
    final offset = ref.watch(serverOffsetProvider).valueOrNull ?? 0;
    final sessions = ref.watch(sessionsProvider).valueOrNull ?? <SessionEntry>[];
    final deviceId = ref.watch(settingsProvider.select((s) => s.deviceId));
    final lang = ref.watch(settingsProvider.select((s) => s.lang));
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: Text(tr('device'))),
      body: live.when(
        loading: () => const Loading(),
        error: (e, _) => ErrorBox(
            message: tr('error_generic'),
            retryLabel: tr('retry'),
            onRetry: () => ref.invalidate(liveProvider)),
        data: (st) {
          if (st == null) {
            return ErrorBox(message: '${tr('no_device_data')}\n($deviceId)');
          }
          final serverNow = DateTime.now().millisecondsSinceEpoch + offset;
          final online = (serverNow - st.ts).abs() < 15000;
          final inProgress = online && st.active && !st.done;
          final shownTarget = _picked ?? st.target;

          var el = st.elapsed;
          if (inProgress) {
            el += DateTime.now().difference(st.receivedAt).inSeconds;
          }
          final shown = st.done ? st.target : st.rakat;
          final progress = st.target == 0
              ? 0.0
              : (st.done ? 1.0 : (st.rakat * 3 + st.bend) / (st.target * 3));

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Row(children: [
                Pill(online ? tr('device_online') : tr('device_offline'),
                    color: online ? AppColors.ok : AppColors.bad,
                    icon: online ? Icons.wifi_rounded : Icons.wifi_off_rounded),
                const Spacer(),
                Text(deviceId, style: const TextStyle(fontWeight: FontWeight.w600)),
              ]),
              const SizedBox(height: 14),
              Opacity(
                opacity: online ? 1 : 0.5,
                child: AppCard(
                  padding: const EdgeInsets.all(24),
                  child: Column(children: [
                    Text(tr('rakat'), style: const TextStyle(fontSize: 18)),
                    // الأرقام لازم تتعرض LTR وإلا الشاشة العربي بتعكسها (0 / 2 تبان 2 / 0)
                    Text('$shown / ${st.target}',
                        textDirection: TextDirection.ltr,
                        style: TextStyle(
                            fontSize: 64, fontWeight: FontWeight.w900, color: cs.primary)),
                    const SizedBox(height: 8),
                    Text(tr('bend'), style: const TextStyle(fontSize: 16)),
                    const SizedBox(height: 8),
                    Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      for (var i = 0; i < 3; i++)
                        Container(
                          margin: const EdgeInsets.symmetric(horizontal: 6),
                          width: 26,
                          height: 26,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: i < st.bend ? cs.primary : Colors.transparent,
                            border: Border.all(color: cs.primary, width: 2),
                          ),
                        ),
                    ]),
                    const SizedBox(height: 18),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: LinearProgressIndicator(value: progress, minHeight: 12),
                    ),
                    const SizedBox(height: 14),
                    Text('${tr('elapsed')}  ${fmtDuration(el)}',
                        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 8),
                    if (!online)
                      Text(tr('last_state'),
                          textAlign: TextAlign.center, style: const TextStyle(fontSize: 14))
                    else if (st.done)
                      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                        const Icon(Icons.check_circle_rounded, color: AppColors.ok),
                        const SizedBox(width: 8),
                        Text(tr('session_done'),
                            style: const TextStyle(
                                fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.ok)),
                      ])
                    else
                      Text(st.active ? tr('in_progress') : tr('idle'),
                          style: const TextStyle(fontSize: 16)),
                  ]),
                ),
              ),
              SectionTitle(tr('target')),
              SizedBox(
                width: double.infinity,
                child: SegmentedButton<int>(
                  segments: [
                    for (final t in const [2, 3, 4])
                      ButtonSegment(value: t, label: Text('$t ${tr('rakats')}')),
                  ],
                  selected: {shownTarget},
                  onSelectionChanged: (!online || inProgress)
                      ? null
                      : (v) {
                          final t = v.first;
                          setState(() => _picked = t);
                          // لو مفيش جلسة مكتملة بنغيّر الهدف على الجهاز فوراً،
                          // وبعد الاكتمال بيتبعت مع زرار "ابدأ".
                          if (!st.done) _cmd('mode', target: t);
                        },
                ),
              ),
              if (inProgress)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(tr('target_locked'), style: const TextStyle(fontSize: 13)),
                ),
              const SizedBox(height: 18),
              if (inProgress)
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.bad,
                    foregroundColor: AppColors.navy900,
                  ),
                  onPressed: _end,
                  icon: const Icon(Icons.stop_rounded, size: 28),
                  label: Text(tr('end_session')),
                )
              else
                ElevatedButton.icon(
                  onPressed: online ? () => _start(st) : null,
                  icon: const Icon(Icons.play_arrow_rounded, size: 28),
                  label: Text(st.done ? tr('start_new') : tr('start_session')),
                ),
              if (!online)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(tr('offline_hint'),
                      textAlign: TextAlign.center, style: const TextStyle(fontSize: 13)),
                ),
              SectionTitle(tr('recent_sessions')),
              if (sessions.isEmpty)
                Padding(padding: const EdgeInsets.all(8), child: Text(tr('no_sessions')))
              else
                for (final s in sessions.take(6))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: AppCard(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      child: Row(children: [
                        Icon(s.completed
                            ? Icons.check_circle_outline_rounded
                            : Icons.remove_circle_outline_rounded),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text('${ymd(s.time)}  ${fmtTime(s.time, lang)}',
                              style: const TextStyle(fontWeight: FontWeight.w600)),
                        ),
                        Text(
                          s.completed
                              ? '${s.target} ${tr('rakats')} · ${fmtDuration(s.duration)}'
                              : '${s.rakats}/${s.target} ${tr('rakats')} · ${tr('ended_early')}',
                          textAlign: TextAlign.end,
                        ),
                      ]),
                    ),
                  ),
            ],
          );
        },
      ),
    );
  }
}
