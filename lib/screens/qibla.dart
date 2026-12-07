import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_compass/flutter_compass.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/theme.dart';
import '../data/providers.dart';
import '../logic/qibla.dart';

class QiblaScreen extends ConsumerStatefulWidget {
  const QiblaScreen({super.key});
  @override
  ConsumerState<QiblaScreen> createState() => _QiblaScreenState();
}

class _QiblaScreenState extends ConsumerState<QiblaScreen> {
  bool _wasAligned = false;

  @override
  Widget build(BuildContext context) {
    final tr = ref.watch(trProvider);
    final s = ref.watch(settingsProvider);
    final qibla = qiblaBearing(s.lat, s.lng);
    final stream = FlutterCompass.events;

    return Scaffold(
      appBar: AppBar(title: Text(tr('qibla'))),
      body: SafeArea(child: stream == null
          ? Center(child: Padding(padding: const EdgeInsets.all(24), child: Text(tr('no_compass'))))
          : StreamBuilder<CompassEvent>(
              stream: stream,
              builder: (c, snap) {
                final heading = snap.data?.heading;
                if (heading == null) {
                  return const Center(child: CircularProgressIndicator());
                }
                final diff = ((qibla - heading + 540) % 360) - 180;
                final aligned = diff.abs() < 3;
                if (aligned && !_wasAligned) HapticFeedback.mediumImpact();
                _wasAligned = aligned;
                return Column(children: [
                  const SizedBox(height: 24),
                  Text('${qibla.round()}°',
                      style: TextStyle(
                          fontSize: 56,
                          fontWeight: FontWeight.w900,
                          color: Theme.of(context).colorScheme.primary)),
                  Text(tr('toward_makkah')),
                  const SizedBox(height: 16),
                  Expanded(
                    child: Center(
                      child: AspectRatio(
                        aspectRatio: 1,
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: CustomPaint(
                            painter: _CompassPainter(
                              heading: heading,
                              qibla: qibla,
                              aligned: aligned,
                              ring: Theme.of(context).colorScheme.secondary,
                              accent: Theme.of(context).colorScheme.primary,
                              text: Theme.of(context).colorScheme.onSurface,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: Text(
                      aligned ? tr('facing_qibla') : tr('calibrate_hint'),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          fontSize: 16,
                          fontWeight: aligned ? FontWeight.w800 : FontWeight.w500,
                          color: aligned ? AppColors.ok : null),
                    ),
                  ),
                ]);
              },
            )),
    );
  }
}

class _CompassPainter extends CustomPainter {
  final double heading, qibla;
  final bool aligned;
  final Color ring, accent, text;
  _CompassPainter({
    required this.heading,
    required this.qibla,
    required this.aligned,
    required this.ring,
    required this.accent,
    required this.text,
  });

  void _label(Canvas canvas, String t, Offset o, Color color, double size) {
    final tp = TextPainter(
      text: TextSpan(
          text: t,
          style: TextStyle(color: color, fontSize: size, fontWeight: FontWeight.w800)),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, o - Offset(tp.width / 2, tp.height / 2));
  }

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2;
    canvas.drawCircle(
        c,
        r,
        Paint()
          ..color = ring
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4);

    // الحلقة اللي بتلف مع اتجاه الموبايل (الشمال)
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(-heading * pi / 180);
    for (var a = 0; a < 360; a += 30) {
      canvas.save();
      canvas.rotate(a * pi / 180);
      canvas.drawLine(Offset(0, -r), Offset(0, -r + (a % 90 == 0 ? 18 : 9)),
          Paint()..color = ring..strokeWidth = 3);
      canvas.restore();
    }
    _label(canvas, 'N', Offset(0, -r + 38), text, 22);
    _label(canvas, 'S', Offset(0, r - 38), text.withOpacity(0.6), 18);
    _label(canvas, 'E', Offset(r - 38, 0), text.withOpacity(0.6), 18);
    _label(canvas, 'W', Offset(-r + 38, 0), text.withOpacity(0.6), 18);
    canvas.restore();

    // مؤشر القبلة
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate((qibla - heading) * pi / 180);
    final color = aligned ? AppColors.ok : accent;
    final p = Paint()
      ..color = color
      ..strokeWidth = 7
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset.zero, Offset(0, -r * 0.62), p);
    final head = Path()
      ..moveTo(0, -r * 0.82)
      ..lineTo(-16, -r * 0.62)
      ..lineTo(16, -r * 0.62)
      ..close();
    canvas.drawPath(head, Paint()..color = color);
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(0, -r * 0.92), width: 22, height: 22),
            const Radius.circular(3)),
        Paint()..color = color);
    canvas.drawCircle(Offset.zero, 9, Paint()..color = color);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _CompassPainter old) =>
      old.heading != heading || old.qibla != qibla || old.aligned != aligned;
}
