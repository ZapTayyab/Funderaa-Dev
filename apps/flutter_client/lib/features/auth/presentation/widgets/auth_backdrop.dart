import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../../../core/theme/funderaa_colors.dart';

/// Shared pearl/geometric backdrop for auth screens. The oversized wordmark
/// only reacts to touches on exposed backdrop areas; foreground glass cards
/// absorb their own pointers.
class AuthBackdrop extends StatefulWidget {
  const AuthBackdrop({super.key, required this.child});

  final Widget child;

  @override
  State<AuthBackdrop> createState() => _AuthBackdropState();
}

class _AuthBackdropState extends State<AuthBackdrop>
    with SingleTickerProviderStateMixin {
  late final AnimationController _liquidController;
  Offset? _pointer;

  @override
  void initState() {
    super.initState();
    _liquidController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 180),
      reverseDuration: const Duration(milliseconds: 500),
    );
  }

  @override
  void dispose() {
    _liquidController.dispose();
    super.dispose();
  }

  void _updatePointer(Offset local, Size size) {
    final normalized = Offset(
      (local.dx / size.width).clamp(0.0, 1.0),
      (local.dy / size.height).clamp(0.0, 1.0),
    );
    setState(() => _pointer = normalized);
    _liquidController.forward();
  }

  void _release() {
    _liquidController.reverse();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = Size(constraints.maxWidth, constraints.maxHeight);
        final compactHeight = size.height < 360;
        return Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapDown: (d) => _updatePointer(d.localPosition, size),
                onTapUp: (_) => _release(),
                onTapCancel: _release,
                onPanDown: (d) => _updatePointer(d.localPosition, size),
                onPanUpdate: (d) => _updatePointer(d.localPosition, size),
                onPanEnd: (_) => _release(),
                onPanCancel: _release,
                child: DecoratedBox(
                  decoration: const BoxDecoration(
                    gradient: FunderaaColors.pearlRadial,
                  ),
                  child: CustomPaint(
                    painter: _AuthGeometryPainter(),
                    child: AnimatedBuilder(
                      animation: _liquidController,
                      builder: (context, _) => _AuthWordmark(
                        reveal: _liquidController.value,
                        pointer: _pointer,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            if (!compactHeight)
              ..._floatingTokens(size)
            else
              ..._perimeterTokens(size),
            Positioned.fill(child: widget.child),
          ],
        );
      },
    );
  }

  List<Widget> _floatingTokens(Size size) {
    const items = [
      ('\$', Color(0xFF1A1A1A), 18.0, 28.0, 44.0),
      ('₮', FunderaaColors.tetherTeal, 0.0, 74.0, 3.0),
      ('Ξ', Color(0xFF1E293B), 0.0, 88.0, 36.0),
      ('₿', Color(0xFF1A1A1A), 22.0, 0.0, 32.0),
    ];
    return List.generate(items.length, (i) {
      final item = items[i];
      final left = item.$3 > 0
          ? item.$3
          : (i == 1 ? 26.0 : size.width - item.$5 - 22);
      final top = item.$4 > 0
          ? item.$4
          : (i == 2 ? size.height * 0.32 : size.height * 0.42);
      return Positioned(
        left: left,
        top: top,
        child: IgnorePointer(
          child: _TokenBubble(symbol: item.$1, color: item.$2, size: item.$5),
        ),
      );
    });
  }

  List<Widget> _perimeterTokens(Size size) => [
        const Positioned(
          left: 8,
          top: 8,
          child: IgnorePointer(
            child: _TokenBubble(
              symbol: '\$',
              color: FunderaaColors.obsidianCharcoal,
              size: 30,
            ),
          ),
        ),
        const Positioned(
          right: 8,
          top: 8,
          child: IgnorePointer(
            child: _TokenBubble(
              symbol: 'Ξ',
              color: Color(0xFF1E293B),
              size: 30,
            ),
          ),
        ),
      ];
}

class _AuthWordmark extends StatelessWidget {
  const _AuthWordmark({required this.reveal, required this.pointer});

  final double reveal;
  final Offset? pointer;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontSize: 180,
      fontWeight: FontWeight.w600,
      height: 0.88,
      letterSpacing: -7,
      color: FunderaaColors.wordmarkGhost,
    );
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: FittedBox(
          fit: BoxFit.fitWidth,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Text('FUNDERAA', maxLines: 1, style: style),
              if (pointer != null)
                Opacity(
                  opacity: reveal,
                  child: ShaderMask(
                    blendMode: BlendMode.srcIn,
                    shaderCallback: (bounds) {
                      return RadialGradient(
                        center: Alignment(
                          pointer!.dx * 2 - 1,
                          pointer!.dy * 2 - 1,
                        ),
                        radius: 0.62,
                        colors: const [
                          FunderaaColors.cobaltAccent,
                          FunderaaColors.cobaltDeep,
                          Colors.transparent,
                        ],
                        stops: const [0.0, 0.42, 0.72],
                      ).createShader(bounds);
                    },
                    child: Text(
                      'FUNDERAA',
                      maxLines: 1,
                      style: style.copyWith(color: Colors.white),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AuthGeometryPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final dark = Paint()
      ..color = const Color(0xFFE6E9EE)
      ..style = PaintingStyle.fill;
    final white = Paint()
      ..color = Colors.white.withValues(alpha: 0.82)
      ..style = PaintingStyle.fill;
    final blue = Paint()
      ..color = FunderaaColors.cobaltAccent.withValues(alpha: 0.12)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 18;

    final topSize = math.min(size.width, size.height) * 0.56;
    canvas.drawCircle(Offset(-topSize * 0.08, topSize * 0.12), topSize, dark);
    canvas.save();
    canvas.clipPath(
      Path()
        ..addRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(0, 0, size.width, topSize * 0.82),
            const Radius.circular(0),
          ),
        ),
    );
    canvas.drawCircle(
      Offset(-topSize * 0.08, topSize * 0.12),
      topSize - 32,
      white,
    );
    canvas.restore();
    canvas.drawArc(
      Rect.fromCircle(
        center: Offset(size.width * 0.08, size.height * 0.18),
        radius: topSize * 0.76,
      ),
      -math.pi * 0.12,
      math.pi * 0.46,
      false,
      blue,
    );

    final corner = Offset(size.width + 16, size.height + 12);
    final bottomR = math.min(size.width, size.height) * 0.48;
    canvas.drawCircle(corner, bottomR, dark);
    canvas.drawCircle(corner, bottomR * 0.7, white);

    final dashed = Paint()
      ..color = FunderaaColors.obsidianCharcoal.withValues(alpha: 0.10)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    const steps = 28;
    for (var i = 0; i < steps; i++) {
      if (i.isOdd) continue;
      final path = Path()
        ..arcTo(
          Rect.fromCircle(center: corner, radius: bottomR * 0.84),
          math.pi + (i / steps) * (math.pi / 2),
          (math.pi / 2) / steps,
          false,
        );
      canvas.drawPath(path, dashed);
    }

    final diamond = Path()
      ..moveTo(size.width * 0.87, size.height * 0.10)
      ..lineTo(size.width * 0.94, size.height * 0.18)
      ..lineTo(size.width * 0.87, size.height * 0.26)
      ..lineTo(size.width * 0.80, size.height * 0.18)
      ..close();
    canvas.drawPath(diamond, white);
    canvas.drawPath(
      diamond,
      Paint()
        ..color = FunderaaColors.obsidianCharcoal.withValues(alpha: 0.08)
        ..style = PaintingStyle.stroke,
    );

    final line = Paint()
      ..color = FunderaaColors.obsidianCharcoal.withValues(alpha: 0.06)
      ..strokeWidth = 1;
    canvas.drawLine(
      Offset(size.width * 0.06, size.height * 0.82),
      Offset(size.width * 0.32, size.height * 0.56),
      line,
    );
  }

  @override
  bool shouldRepaint(covariant _AuthGeometryPainter oldDelegate) => false;
}

class _TokenBubble extends StatelessWidget {
  const _TokenBubble({
    required this.symbol,
    required this.color,
    required this.size,
  });

  final String symbol;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.78),
        borderRadius: BorderRadius.circular(size * 0.34),
        border: Border.all(color: Colors.white, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.10),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Text(
        symbol,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w700,
          fontSize: size * 0.42,
        ),
      ),
    );
  }
}

/// Shared four-dot Funderaa mark.
class FunderaaMark extends StatelessWidget {
  const FunderaaMark({super.key, this.size = 22});

  final double size;

  @override
  Widget build(BuildContext context) {
    final dot = size * 0.36;
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        children: [
          Positioned(left: 0, top: 0, child: _dot(dot, FunderaaColors.obsidianCharcoal)),
          Positioned(right: 0, top: 0, child: _dot(dot, FunderaaColors.obsidianCharcoal)),
          Positioned(left: 0, bottom: 0, child: _dot(dot, FunderaaColors.obsidianCharcoal)),
          Positioned(right: 0, bottom: 0, child: _dot(dot, FunderaaColors.cobaltAccent)),
        ],
      ),
    );
  }

  Widget _dot(double value, Color color) => Container(
        width: value,
        height: value,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      );
}

/// Utility for drawing the signature cobalt accent dot in the wordmark.
TextSpan funderaaWordmarkSpan({double fontSize = 20}) {
  return TextSpan(
    style: TextStyle(fontSize: fontSize, fontWeight: FontWeight.w700),
    children: const [
      TextSpan(
        text: 'Funderaa',
        style: TextStyle(color: FunderaaColors.obsidianCharcoal, letterSpacing: -0.5),
      ),
      TextSpan(
        text: '.',
        style: TextStyle(color: FunderaaColors.cobaltAccent),
      ),
    ],
  );
}

/// Small helper so callers can tint screenshots/goldens consistently.
Color get authBackdropFallback => const ui.Color(0xFFFAFAFB);
