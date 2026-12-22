/**
 * lib/features/crash_game/widgets/crash_chart.dart
 * ─────────────────────────────────────────────────────────────────────────────
 * Animation de la courbe exponentielle avec CustomPainter :
 * - Grille pointillée #222222 + labels Y (1×..100×) et X (temps)
 * - Courbe exponentielle lissée + dégradé sous courbe + effet glow BlurStyle.outer
 * - Animation de secousse (shake) lors du crash
 * ─────────────────────────────────────────────────────────────────────────────
 */

import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../../../core/constants.dart';
import '../crash_state.dart';

class CrashChart extends StatefulWidget {
  final double currentMultiplier;
  final RoundPhase phase;

  const CrashChart({
    Key? key,
    required this.currentMultiplier,
    required this.phase,
  }) : super(key: key);

  @override
  _CrashChartState createState() => _CrashChartState();
}

class _CrashChartState extends State<CrashChart>
    with SingleTickerProviderStateMixin {
  late AnimationController _shakeController;

  @override
  void initState() {
    super.initState();
    _shakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
  }

  @override
  void didUpdateWidget(CrashChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.phase == RoundPhase.crashed &&
        oldWidget.phase != RoundPhase.crashed) {
      _shakeController.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _shakeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _shakeController,
      builder: (context, child) {
        final double shake = math.sin(_shakeController.value * math.pi * 6) *
            10 *
            (1.0 - _shakeController.value);

        return Transform.translate(
          offset: Offset(shake, 0),
          child: CustomPaint(
            painter: _CrashChartPainter(
              multiplier: widget.currentMultiplier,
              phase: widget.phase,
            ),
            child: const SizedBox.expand(),
          ),
        );
      },
    );
  }
}

class _CrashChartPainter extends CustomPainter {
  final double multiplier;
  final RoundPhase phase;

  _CrashChartPainter({
    required this.multiplier,
    required this.phase,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // 1. Fond
    final bgPaint = Paint()..color = AppConstants.COULEUR_FOND;
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), bgPaint);

    const double padLeft = 12;
    const double padRight = 44;
    const double padTop = 14;
    const double padBottom = 24;
    final double chartWidth = math.max(10.0, size.width - padLeft - padRight);
    final double chartHeight = math.max(10.0, size.height - padTop - padBottom);
    final double baseY = padTop + chartHeight;

    // 2. Grille horizontale pointillée (#222222 tous les 20%) + labels Y
    final gridPaint = Paint()
      ..color = const Color(0xFF222222)
      ..strokeWidth = 1.0;

    final List<String> yLabels = ['1×', '2×', '5×', '10×', '20×', '100×'];
    final List<double> yPositions = [0.0, 0.15, 0.35, 0.50, 0.65, 1.0];

    for (int i = 0; i < yPositions.length; i++) {
      final double y = baseY - (yPositions[i] * chartHeight);
      // Ligne pointillée
      const double dashWidth = 5.0;
      const double dashSpace = 4.0;
      double startX = padLeft;
      while (startX < padLeft + chartWidth) {
        canvas.drawLine(
          Offset(startX, y),
          Offset(math.min(startX + dashWidth, padLeft + chartWidth), y),
          gridPaint,
        );
        startX += dashWidth + dashSpace;
      }

      // Label axe Y à droite
      final tp = TextPainter(
        text: TextSpan(
          text: yLabels[i],
          style: TextStyle(
            color: Colors.white.withOpacity(0.55),
            fontSize: 10,
            fontWeight: FontWeight.w500,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(padLeft + chartWidth + 6, y - tp.height / 2));
    }

    // 3. Labels axe X (temps estimé écoulé en secondes : multi = e^(0.06*t) => t = ln(multi)/0.06)
    final double elapsedSec =
        multiplier > 1.0 ? math.log(multiplier) / 0.06 : 0.0;
    final double maxAxisSec = math.max(10.0, elapsedSec);
    for (int s = 0; s <= 4; s++) {
      final double frac = s / 4.0;
      final double x = padLeft + frac * chartWidth;
      final int secLabel = (frac * maxAxisSec).round();
      final tp = TextPainter(
        text: TextSpan(
          text: '${secLabel}s',
          style: TextStyle(
            color: Colors.white.withOpacity(0.5),
            fontSize: 10,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(x - tp.width / 2, baseY + 6));
    }

    if (phase == RoundPhase.inactif || phase == RoundPhase.attente) {
      return;
    }

    // 4. Courbe exponentielle réelle
    final Color curveColor = phase == RoundPhase.crashed
        ? AppConstants.COULEUR_PERTE
        : AppConstants.COULEUR_GAIN;

    final double multiLog = math.log(math.max(1.0, multiplier));
    final double maxLog = math.log(100.0);
    final double normalizedHeight = (multiLog / maxLog).clamp(0.0, 1.0);

    final path = Path();
    final fillPath = Path();
    path.moveTo(padLeft, baseY);
    fillPath.moveTo(padLeft, baseY);

    const int points = 60;
    double lastX = padLeft;
    double lastY = baseY;

    for (int i = 1; i <= points; i++) {
      final double t = i / points;
      final double x = padLeft + t * chartWidth;
      // Progression exponentielle de la courbe (t^2.2) vers la hauteur cible
      final double expFactor = math.pow(t, 2.2).toDouble();
      final double y = baseY - (normalizedHeight * chartHeight * expFactor);
      path.lineTo(x, y);
      fillPath.lineTo(x, y);
      lastX = x;
      lastY = y;
    }

    fillPath.lineTo(lastX, baseY);
    fillPath.close();

    // Dégradé sous la courbe
    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          curveColor.withOpacity(0.28),
          curveColor.withOpacity(0.0),
        ],
      ).createShader(Rect.fromLTWH(padLeft, padTop, chartWidth, chartHeight));
    canvas.drawPath(fillPath, fillPaint);

    final glowPaint = Paint()
      ..color = curveColor.withOpacity(0.55)
      ..strokeWidth = 9.0
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.outer, 8.0);

    final curvePaint = Paint()
      ..color = curveColor
      ..strokeWidth = 4.0
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    canvas.drawPath(path, glowPaint);
    canvas.drawPath(path, curvePaint);

    // Point lumineux à la pointe de la courbe
    canvas.drawCircle(
      Offset(lastX, lastY),
      6.0,
      Paint()..color = curveColor,
    );
  }

  @override
  bool shouldRepaint(covariant _CrashChartPainter oldDelegate) {
    return oldDelegate.multiplier != multiplier || oldDelegate.phase != phase;
  }
}
