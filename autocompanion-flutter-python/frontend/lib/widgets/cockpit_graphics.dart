import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';

import '../services/dijkstra.dart';
import '../theme.dart';

/// Soft drifting emerald/cyan/rose aurora orbs behind the cockpit canvas.
class MovingAmbientBackdrop extends StatefulWidget {
  const MovingAmbientBackdrop({super.key, required this.child});

  final Widget child;

  @override
  State<MovingAmbientBackdrop> createState() => _MovingAmbientBackdropState();
}

class _MovingAmbientBackdropState extends State<MovingAmbientBackdrop>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 16),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(gradient: CockpitColors.pageGradient),
      child: Stack(
        children: [
          AnimatedBuilder(
            animation: _ctrl,
            builder: (context, _) {
              final t = _ctrl.value;
              return IgnorePointer(
                child: CustomPaint(
                  painter: _AuroraPainter(t),
                  size: Size.infinite,
                ),
              );
            },
          ),
          widget.child,
        ],
      ),
    );
  }
}

class _AuroraPainter extends CustomPainter {
  const _AuroraPainter(this.t);
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final dx = math.sin(t * math.pi * 2) * 32;
    final dy = math.cos(t * math.pi * 2) * 20;

    void drawOrb(Offset center, double radius, Color color) {
      final paint = Paint()
        ..shader = RadialGradient(
          colors: [color, Colors.transparent],
        ).createShader(Rect.fromCircle(center: center, radius: radius));
      canvas.drawCircle(center, radius, paint);
    }

    drawOrb(Offset(size.width * 0.12 + dx, size.height * 0.10 + dy), 320,
        const Color(0x38006948));
    drawOrb(Offset(size.width * 0.88 - dx, size.height * 0.14 + dy), 300,
        const Color(0x38006780));
    drawOrb(Offset(size.width * 0.80 + dy, size.height * 0.88 - dx), 280,
        const Color(0x28B90035));
  }

  @override
  bool shouldRepaint(covariant _AuroraPainter oldDelegate) => oldDelegate.t != t;
}

/// Spinning dashed compass orbit ring matching CompassOrbitGraphic on LandingView.
class CompassOrbitGraphic extends StatefulWidget {
  const CompassOrbitGraphic({super.key, this.size = 76});

  final double size;

  @override
  State<CompassOrbitGraphic> createState() => _CompassOrbitGraphicState();
}

class _CompassOrbitGraphicState extends State<CompassOrbitGraphic>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 14),
  )..repeat();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (context, _) => CustomPaint(
          painter: _CompassPainter(_ctrl.value),
        ),
      ),
    );
  }
}

class _CompassPainter extends CustomPainter {
  const _CompassPainter(this.progress);
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final r = size.width * 0.46;

    canvas.drawCircle(
      center,
      r,
      Paint()
        ..color = const Color(0x99001711)
        ..style = PaintingStyle.fill,
    );

    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(progress * math.pi * 2);
    final outerPath = Path()..addOval(Rect.fromCircle(center: Offset.zero, radius: r));
    _drawDashedPath(
      canvas,
      outerPath,
      Paint()
        ..color = CockpitColors.cyan.withValues(alpha: 0.75)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
      6,
      5,
    );
    canvas.restore();

    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(-progress * math.pi * 2);
    final needle = Path()
      ..moveTo(0, -r * 0.56)
      ..lineTo(r * 0.14, 0)
      ..lineTo(0, r * 0.56)
      ..lineTo(-r * 0.14, 0)
      ..close();
    canvas.drawPath(needle, Paint()..color = CockpitColors.mint);
    canvas.drawCircle(Offset.zero, r * 0.11, Paint()..color = CockpitColors.bg);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _CompassPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

/// Animated glowing route curve with traveling beacons and pulsing radar nodes.
class CockpitRouteCanvas extends StatefulWidget {
  const CockpitRouteCanvas({
    super.key,
    required this.originLabel,
    required this.destinationLabel,
    this.height = 175,
    this.showBackground = true,
  });

  final String originLabel;
  final String destinationLabel;
  final double height;
  final bool showBackground;

  @override
  State<CockpitRouteCanvas> createState() => _CockpitRouteCanvasState();
}

class _CockpitRouteCanvasState extends State<CockpitRouteCanvas>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 5),
  )..repeat();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: widget.height,
      width: double.infinity,
      decoration: widget.showBackground
          ? BoxDecoration(
              color: const Color(0xFF050F12),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: CockpitColors.border.withValues(alpha: 0.8)),
            )
          : null,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: AnimatedBuilder(
          animation: _ctrl,
          builder: (context, _) => CustomPaint(
            painter: _RouteCurvePainter(
              progress: _ctrl.value,
              originLabel: widget.originLabel,
              destinationLabel: widget.destinationLabel,
              showGrid: widget.showBackground,
            ),
          ),
        ),
      ),
    );
  }
}

class _RouteCurvePainter extends CustomPainter {
  const _RouteCurvePainter({
    required this.progress,
    required this.originLabel,
    required this.destinationLabel,
    required this.showGrid,
  });

  final double progress;
  final String originLabel;
  final String destinationLabel;
  final bool showGrid;

  @override
  void paint(Canvas canvas, Size size) {
    if (showGrid) {
      final gridPaint = Paint()
        ..color = CockpitColors.border.withValues(alpha: 0.4)
        ..strokeWidth = 0.8;
      for (int i = 1; i <= 3; i++) {
        final y = size.height * i / 4;
        canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
      }
      for (int i = 1; i <= 3; i++) {
        final x = size.width * i / 4;
        canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
      }
    }

    final start = Offset(size.width * 0.10, size.height * 0.76);
    final c1 = Offset(size.width * 0.25, size.height * 0.62);
    final c2 = Offset(size.width * 0.40, size.height * 0.50);
    final mid = Offset(size.width * 0.42, size.height * 0.50);
    final c3 = Offset(size.width * 0.62, size.height * 0.42);
    final c4 = Offset(size.width * 0.75, size.height * 0.28);
    final end = Offset(size.width * 0.89, size.height * 0.24);

    final altPath = Path()
      ..moveTo(start.dx, start.dy)
      ..cubicTo(size.width * 0.24, size.height * 0.76, size.width * 0.36,
          size.height * 0.35, size.width * 0.56, size.height * 0.42)
      ..cubicTo(size.width * 0.72, size.height * 0.46, size.width * 0.80,
          size.height * 0.28, end.dx, end.dy);

    if (showGrid) {
      _drawDashedPath(
        canvas,
        altPath,
        Paint()
          ..color = CockpitColors.cyan.withValues(alpha: 0.55)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
        6,
        5,
      );
    }

    final routePath = Path()
      ..moveTo(start.dx, start.dy)
      ..cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, mid.dx, mid.dy)
      ..cubicTo(c3.dx, c3.dy, c4.dx, c4.dy, end.dx, end.dy);

    // Glow stroke
    canvas.drawPath(
      routePath,
      Paint()
        ..shader = LinearGradient(
          colors: [
            CockpitColors.emerald.withValues(alpha: 0.34),
            CockpitColors.cyan.withValues(alpha: 0.34),
            CockpitColors.rose.withValues(alpha: 0.34),
          ],
        ).createShader(Rect.fromPoints(start, end))
        ..style = PaintingStyle.stroke
        ..strokeWidth = 7
        ..strokeCap = StrokeCap.round,
    );

    // Animated dashed stroke
    _drawDashedPath(
      canvas,
      routePath,
      Paint()
        ..color = CockpitColors.mint
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round,
      10,
      6,
      phase: -progress * 48,
    );

    // Traveling glowing beacons
    final metrics = routePath.computeMetrics().toList();
    if (metrics.isNotEmpty) {
      final m = metrics.first;
      final t1 = m.getTangentForOffset(m.length * progress);
      if (t1 != null) {
        canvas.drawCircle(
            t1.position, 10, Paint()..color = CockpitColors.mint.withValues(alpha: 0.28));
        canvas.drawCircle(t1.position, 4.5, Paint()..color = CockpitColors.bright);
      }
      final t2 = m.getTangentForOffset(m.length * ((progress + 0.5) % 1.0));
      if (t2 != null) {
        canvas.drawCircle(t2.position, 3.5, Paint()..color = CockpitColors.cyan);
      }
    }

    // Pulsing ripples
    final ripple1 = 8 + (progress * 12);
    canvas.drawCircle(
      start,
      ripple1,
      Paint()
        ..color = CockpitColors.mint.withValues(alpha: (1 - progress) * 0.7)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
    final p2 = (progress + 0.45) % 1.0;
    canvas.drawCircle(
      end,
      8 + (p2 * 12),
      Paint()
        ..color = CockpitColors.cyan.withValues(alpha: (1 - p2) * 0.7)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );

    void drawDot(Offset pos, Color fill, double r) {
      canvas.drawCircle(pos, r, Paint()..color = fill);
      canvas.drawCircle(
        pos,
        r,
        Paint()
          ..color = CockpitColors.bg
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2,
      );
    }

    drawDot(start, CockpitColors.mint, 6.5);
    drawDot(mid, CockpitColors.rose, 5.5);
    if (showGrid) {
      drawDot(Offset(size.width * 0.64, size.height * 0.40), CockpitColors.cyan, 5.5);
    }
    drawDot(end, CockpitColors.mint, 6.8);

    if (showGrid) {
      void drawLabel(String text, Offset pos, Color color) {
        final tp = TextPainter(
          text: TextSpan(
            text: text,
            style: TextStyle(color: color, fontSize: 10.5, fontWeight: FontWeight.w600),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas, Offset(pos.dx - tp.width / 2, pos.dy));
      }

      drawLabel(originLabel.isEmpty ? 'Origin' : originLabel,
          Offset(start.dx, start.dy + 12), CockpitColors.text);
      drawLabel('Rest / Fuel Stop', Offset(mid.dx, mid.dy + 12), CockpitColors.rose);
      drawLabel(destinationLabel.isEmpty ? 'Destination' : destinationLabel,
          Offset(end.dx - 10, end.dy - 22), CockpitColors.bright);
    }
  }

  @override
  bool shouldRepaint(covariant _RouteCurvePainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.originLabel != originLabel ||
      oldDelegate.destinationLabel != destinationLabel;
}

/// Circular readiness gauge with spinning dashed orbit ring.
class ReadinessGauge extends StatefulWidget {
  const ReadinessGauge({super.key, required this.percent, this.size = 48});

  final int percent;
  final double size;

  @override
  State<ReadinessGauge> createState() => _ReadinessGaugeState();
}

class _ReadinessGaugeState extends State<ReadinessGauge>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 12),
  )..repeat();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (context, _) => CustomPaint(
          painter: _ReadinessPainter(widget.percent / 100.0, _ctrl.value),
        ),
      ),
    );
  }
}

class _ReadinessPainter extends CustomPainter {
  const _ReadinessPainter(this.ratio, this.spin);
  final double ratio;
  final double spin;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final outer = size.width * 0.47;
    final inner = size.width * 0.37;

    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(spin * math.pi * 2);
    _drawDashedPath(
      canvas,
      Path()..addOval(Rect.fromCircle(center: Offset.zero, radius: outer)),
      Paint()
        ..color = CockpitColors.cyan.withValues(alpha: 0.65)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1,
      3,
      4,
    );
    canvas.restore();

    canvas.drawCircle(
      center,
      inner,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.22)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.2,
    );

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: inner),
      -math.pi / 2,
      math.pi * 2 * ratio.clamp(0.0, 1.0),
      false,
      Paint()
        ..color = CockpitColors.mint
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 4.2,
    );
  }

  @override
  bool shouldRepaint(covariant _ReadinessPainter oldDelegate) =>
      oldDelegate.ratio != ratio || oldDelegate.spin != spin;
}

/// Animated multi-color waveform bar for the AI Co-pilot card.
class AiWaveformBar extends StatefulWidget {
  const AiWaveformBar({super.key});

  @override
  State<AiWaveformBar> createState() => _AiWaveformBarState();
}

class _AiWaveformBarState extends State<AiWaveformBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const bars = [
      (12.0, CockpitColors.emerald, 0.0),
      (20.0, CockpitColors.cyan, 0.15),
      (28.0, CockpitColors.mint, 0.30),
      (16.0, CockpitColors.cyan, 0.45),
      (24.0, CockpitColors.emerald, 0.60),
      (14.0, CockpitColors.rose, 0.20),
      (30.0, CockpitColors.mint, 0.50),
      (20.0, CockpitColors.cyan, 0.35),
      (14.0, CockpitColors.emerald, 0.10),
      (26.0, CockpitColors.rose, 0.40),
      (18.0, CockpitColors.cyan, 0.25),
      (22.0, CockpitColors.mint, 0.55),
      (12.0, CockpitColors.emerald, 0.30),
    ];

    return Container(
      height: 44,
      width: double.infinity,
      decoration: BoxDecoration(
        color: const Color(0xFF001711),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: CockpitColors.border),
      ),
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (context, _) {
          return Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              for (final (baseH, color, delay) in bars)
                Container(
                  width: 5,
                  height: baseH * (0.45 + 0.55 * (0.5 + 0.5 * math.sin((_ctrl.value + delay) * math.pi * 2))),
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

/// Interactive 15-city South India highway network with glowing animated Dijkstra shortest path.
class DijkstraMapCanvas extends StatefulWidget {
  const DijkstraMapCanvas({
    super.key,
    required this.origin,
    required this.destination,
    required this.route,
    required this.onSelectCity,
  });

  final String origin;
  final String destination;
  final RouteResult? route;
  final void Function(String cityId) onSelectCity;

  @override
  State<DijkstraMapCanvas> createState() => _DijkstraMapCanvasState();
}

class _DijkstraMapCanvasState extends State<DijkstraMapCanvas>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2800),
  )..repeat();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  static const double _designW = 900;
  static const double _designH = 425;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF050F12),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: CockpitColors.border),
      ),
      padding: const EdgeInsets.all(12),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final w = math.max(constraints.maxWidth, 620.0);
          final h = w * (_designH / _designW);
          return SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: GestureDetector(
              onTapDown: (details) {
                final sx = w / _designW;
                final sy = h / _designH;
                for (final node in roadNetworkNodes) {
                  final p = Offset(node.x * sx, node.y * sy);
                  if ((details.localPosition - p).distance <= 22) {
                    widget.onSelectCity(node.id);
                    break;
                  }
                }
              },
              child: SizedBox(
                width: w,
                height: h,
                child: AnimatedBuilder(
                  animation: _ctrl,
                  builder: (context, _) => CustomPaint(
                    painter: _DijkstraPainter(
                      origin: widget.origin,
                      destination: widget.destination,
                      route: widget.route,
                      progress: _ctrl.value,
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _DijkstraPainter extends CustomPainter {
  const _DijkstraPainter({
    required this.origin,
    required this.destination,
    required this.route,
    required this.progress,
  });

  final String origin;
  final String destination;
  final RouteResult? route;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / _DijkstraMapCanvasState._designW;
    final sy = size.height / _DijkstraMapCanvasState._designH;
    final nodeMap = {for (final n in roadNetworkNodes) n.id: Offset(n.x * sx, n.y * sy)};

    final activeEdges = <String>{};
    final activeNodes = <String>{...?route?.path};
    for (final leg in route?.legs ?? const <RouteLeg>[]) {
      activeEdges.add('${leg.from}::${leg.to}');
      activeEdges.add('${leg.to}::${leg.from}');
    }

    // Cockpit dashed grid
    final gridPaint = Paint()
      ..color = CockpitColors.border.withValues(alpha: 0.35)
      ..strokeWidth = 0.8;
    for (final y in [85.0, 170.0, 255.0, 340.0]) {
      canvas.drawLine(Offset(0, y * sy), Offset(size.width, y * sy), gridPaint);
    }
    for (final x in [180.0, 360.0, 540.0, 720.0]) {
      canvas.drawLine(Offset(x * sx, 0), Offset(x * sx, size.height), gridPaint);
    }

    // Draw inactive edges first
    for (final edge in roadNetworkEdges) {
      final a = nodeMap[edge.from];
      final b = nodeMap[edge.to];
      if (a == null || b == null) continue;
      if (activeEdges.contains('${edge.from}::${edge.to}')) continue;
      canvas.drawLine(
        a,
        b,
        Paint()
          ..color = CockpitColors.border
          ..strokeWidth = 1.6,
      );
    }

    // Draw active shortest-path edges with glow, animated dashes, traveling dot, and distance label
    for (final leg in route?.legs ?? const <RouteLeg>[]) {
      final a = nodeMap[leg.from];
      final b = nodeMap[leg.to];
      if (a == null || b == null) continue;

      canvas.drawLine(
        a,
        b,
        Paint()
          ..color = CockpitColors.mint.withValues(alpha: 0.24)
          ..strokeWidth = 10
          ..strokeCap = StrokeCap.round,
      );

      final path = Path()
        ..moveTo(a.dx, a.dy)
        ..lineTo(b.dx, b.dy);
      _drawDashedPath(
        canvas,
        path,
        Paint()
          ..color = CockpitColors.mint
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.2
          ..strokeCap = StrokeCap.round,
        8,
        5,
        phase: -progress * 32,
      );

      final dotPos = Offset.lerp(a, b, progress)!;
      canvas.drawCircle(dotPos, 3.8, Paint()..color = CockpitColors.bright);

      final mid = Offset((a.dx + b.dx) / 2, (a.dy + b.dy) / 2 - 14);
      final tp = TextPainter(
        text: TextSpan(
          text: '${leg.distanceKm} km',
          style: const TextStyle(
            color: CockpitColors.cyan,
            fontSize: 10.5,
            fontWeight: FontWeight.w700,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(mid.dx - tp.width / 2, mid.dy));
    }

    // Draw all city nodes
    for (final node in roadNetworkNodes) {
      final p = nodeMap[node.id]!;
      final isStart = node.id == origin;
      final isEnd = node.id == destination;
      final onPath = activeNodes.contains(node.id);

      if (isStart || isEnd) {
        final rr = 10 + (progress * 12);
        canvas.drawCircle(
          p,
          rr,
          Paint()
            ..color = (isStart ? CockpitColors.mint : CockpitColors.rose)
                .withValues(alpha: (1 - progress) * 0.72)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.6,
        );
      }

      final r = (isStart || isEnd) ? 8.5 : (onPath ? 6.5 : 4.5);
      final fill = isStart
          ? CockpitColors.mint
          : isEnd
              ? CockpitColors.rose
              : onPath
                  ? CockpitColors.cyan
                  : CockpitColors.card;
      final stroke = (isStart || isEnd || onPath)
          ? CockpitColors.bg
          : const Color(0xFF2E6F5C);

      canvas.drawCircle(p, r, Paint()..color = fill);
      canvas.drawCircle(
        p,
        r,
        Paint()
          ..color = stroke
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2,
      );

      final tp = TextPainter(
        text: TextSpan(
          text: node.label,
          style: TextStyle(
            color: (isStart || isEnd || onPath) ? CockpitColors.bright : CockpitColors.muted,
            fontSize: 11,
            fontWeight: (isStart || isEnd || onPath) ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(p.dx - tp.width / 2, p.dy + 11));
    }
  }

  @override
  bool shouldRepaint(covariant _DijkstraPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.origin != origin ||
      oldDelegate.destination != destination ||
      oldDelegate.route != route;
}

void _drawDashedPath(
  Canvas canvas,
  Path source,
  Paint paint,
  double dashWidth,
  double dashGap, {
  double phase = 0,
}) {
  final step = dashWidth + dashGap;
  for (final PathMetric metric in source.computeMetrics()) {
    double distance = phase % step;
    if (distance > 0) distance -= step;
    while (distance < metric.length) {
      final start = math.max(0.0, distance);
      final end = math.min(metric.length, distance + dashWidth);
      if (end > start) {
        canvas.drawPath(metric.extractPath(start, end), paint);
      }
      distance += step;
    }
  }
}
