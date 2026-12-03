import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../services/haptic_service.dart';

class FingerprintButton extends StatefulWidget {
  final bool isCompleted;
  final String completionTimeText;
  final VoidCallback onHoldCompleted;

  const FingerprintButton({
    super.key,
    required this.isCompleted,
    required this.completionTimeText,
    required this.onHoldCompleted,
  });

  @override
  State<FingerprintButton> createState() => _FingerprintButtonState();
}

class _FingerprintButtonState extends State<FingerprintButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  int _lastTickSecond = 0;
  bool _isHolding = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 5),
    );

    _controller.addListener(() {
      if (_controller.isAnimating) {
        final currentSecond = (_controller.value * 5).floor();
        if (currentSecond > _lastTickSecond) {
          _lastTickSecond = currentSecond;
          HapticService.holdTick();
        }
      }
    });

    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        setState(() {
          _isHolding = false;
        });
        HapticService.success();
        widget.onHoldCompleted();
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onTapDown(TapDownDetails details) {
    if (widget.isCompleted) return;
    setState(() {
      _isHolding = true;
      _lastTickSecond = 0;
    });
    HapticService.holdTick();
    _controller.forward(from: 0.0);
  }

  void _onTapUp(TapUpDetails details) {
    _resetEarly();
  }

  void _onTapCancel() {
    _resetEarly();
  }

  void _resetEarly() {
    if (widget.isCompleted) return;
    if (_controller.isAnimating && !_controller.isCompleted) {
      _controller.stop();
      _controller.reset();
      HapticService.cancel();
      setState(() {
        _isHolding = false;
        _lastTickSecond = 0;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    const double size = 210.0;

    return Center(
      child: GestureDetector(
        onTapDown: _onTapDown,
        onTapUp: _onTapUp,
        onTapCancel: _onTapCancel,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            final progress = widget.isCompleted ? 1.0 : _controller.value;
            final remainingSeconds = (5 - (_controller.value * 5)).ceil();

            Color trackColor = const Color(0xFF2A2A32);
            Color activeColor = const Color(0xFF10B981); // Emerald
            if (!widget.isCompleted && _isHolding) {
              activeColor = const Color(0xFF34D399);
            }

            return Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: widget.isCompleted
                    ? const Color(0xFF064E3B).withValues(alpha: 0.3)
                    : _isHolding
                        ? const Color(0xFF1E293B)
                        : const Color(0xFF18181B),
                border: Border.all(
                  color: widget.isCompleted
                      ? const Color(0xFF10B981).withValues(alpha: 0.4)
                      : const Color(0xFF27272A),
                  width: 2,
                ),
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // Circular Progress Ring
                  CustomPaint(
                    size: const Size(size, size),
                    painter: _CircularProgressPainter(
                      progress: progress,
                      trackColor: trackColor,
                      progressColor: activeColor,
                      strokeWidth: 6.0,
                    ),
                  ),

                  // Center Content
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        widget.isCompleted
                            ? Icons.check_circle_outline_rounded
                            : Icons.fingerprint_rounded,
                        size: 72,
                        color: widget.isCompleted
                            ? const Color(0xFF10B981)
                            : _isHolding
                                ? const Color(0xFF34D399)
                                : const Color(0xFFA1A1AA),
                      ),
                      const SizedBox(height: 8),
                      if (widget.isCompleted) ...[
                        const Text(
                          "CONFIRMED",
                          style: TextStyle(
                            color: Color(0xFF10B981),
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.5,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          widget.completionTimeText,
                          style: const TextStyle(
                            color: Color(0xFF9CA3AF),
                            fontSize: 12,
                            fontFamily: 'monospace',
                          ),
                        ),
                      ] else if (_isHolding) ...[
                        Text(
                          "${remainingSeconds}s",
                          style: const TextStyle(
                            color: Color(0xFF34D399),
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            fontFamily: 'monospace',
                            letterSpacing: 1.0,
                          ),
                        ),
                        const SizedBox(height: 2),
                        const Text(
                          "Keep Holding...",
                          style: TextStyle(
                            color: Color(0xFF9CA3AF),
                            fontSize: 11,
                          ),
                        ),
                      ] else ...[
                        const Text(
                          "HOLD 5 SECONDS",
                          style: TextStyle(
                            color: Color(0xFFD4D4D8),
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 1.2,
                          ),
                        ),
                        const SizedBox(height: 2),
                        const Text(
                          "Touch to Confirm",
                          style: TextStyle(
                            color: Color(0xFF71717A),
                            fontSize: 10,
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _CircularProgressPainter extends CustomPainter {
  final double progress;
  final Color trackColor;
  final Color progressColor;
  final double strokeWidth;

  _CircularProgressPainter({
    required this.progress,
    required this.trackColor,
    required this.progressColor,
    required this.strokeWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - strokeWidth) / 2;

    // Background track
    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;

    canvas.drawCircle(center, radius, trackPaint);

    if (progress <= 0.0) return;

    // Progress arc
    final progressPaint = Paint()
      ..color = progressColor
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = strokeWidth;

    const startAngle = -math.pi / 2;
    final sweepAngle = 2 * math.pi * progress;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      startAngle,
      sweepAngle,
      false,
      progressPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _CircularProgressPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.progressColor != progressColor ||
        oldDelegate.trackColor != trackColor;
  }
}
