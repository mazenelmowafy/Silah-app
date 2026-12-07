import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/providers.dart';

class TasbihScreen extends ConsumerStatefulWidget {
  const TasbihScreen({super.key});
  @override
  ConsumerState<TasbihScreen> createState() => _TasbihScreenState();
}

class _TasbihScreenState extends ConsumerState<TasbihScreen> {
  int _count = 0;
  int _goal = 33;

  @override
  void initState() {
    super.initState();
    final p = ref.read(sharedPrefsProvider);
    _count = p.getInt('tasbih_count') ?? 0;
    _goal = p.getInt('tasbih_goal') ?? 33;
  }

  void _save() {
    final p = ref.read(sharedPrefsProvider);
    p.setInt('tasbih_count', _count);
    p.setInt('tasbih_goal', _goal);
  }

  void _tap() {
    setState(() => _count++);
    if (_goal > 0 && _count % _goal == 0) {
      HapticFeedback.heavyImpact();
    } else {
      HapticFeedback.selectionClick();
    }
    _save();
  }

  @override
  Widget build(BuildContext context) {
    final tr = ref.watch(trProvider);
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: Text(tr('tasbih'))),
      body: SafeArea(child: Column(children: [
        const SizedBox(height: 16),
        Wrap(spacing: 8, children: [
          for (final g in const [33, 99, 100, 0])
            ChoiceChip(
              label: Text(g == 0 ? '∞' : '$g'),
              selected: _goal == g,
              onSelected: (_) {
                setState(() => _goal = g);
                _save();
              },
            ),
        ]),
        Expanded(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _tap,
            child: Center(
              child: AspectRatio(
                aspectRatio: 1,
                child: CustomPaint(
                  painter: _BeadsPainter(
                      count: _count, goal: _goal, on: cs.primary, off: cs.secondary.withOpacity(0.5)),
                  child: Center(
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      Text('$_count',
                          style: TextStyle(
                              fontSize: 80, fontWeight: FontWeight.w900, color: cs.primary)),
                      if (_goal > 0)
                        Text('/ $_goal', textDirection: TextDirection.ltr, style: const TextStyle(fontSize: 22)),
                    ]),
                  ),
                ),
              ),
            ),
          ),
        ),
        Text(tr('tap_to_count')),
        TextButton.icon(
          onPressed: () {
            setState(() => _count = 0);
            _save();
          },
          icon: const Icon(Icons.refresh_rounded),
          label: Text(tr('reset')),
        ),
        const SizedBox(height: 16),
      ])),
    );
  }
}

class _BeadsPainter extends CustomPainter {
  final int count, goal;
  final Color on, off;
  _BeadsPainter({required this.count, required this.goal, required this.on, required this.off});

  @override
  void paint(Canvas canvas, Size size) {
    const n = 33;
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2 - 22;
    final lit = goal == 0 ? count % n : (count % goal) * n ~/ goal;
    final full = goal > 0 && count > 0 && count % goal == 0;
    for (var i = 0; i < n; i++) {
      final a = -pi / 2 + 2 * pi * i / n;
      final o = c + Offset(cos(a), sin(a)) * r;
      final active = full || i < lit;
      canvas.drawCircle(o, active ? 11 : 9, Paint()..color = active ? on : off);
    }
  }

  @override
  bool shouldRepaint(covariant _BeadsPainter old) =>
      old.count != count || old.goal != goal;
}
