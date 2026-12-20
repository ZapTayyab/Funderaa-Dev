import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';

class AnimatedCreateRoundFab extends StatefulWidget {
  final bool enabled;
  final VoidCallback? onPressed;
  final String tooltip;

  const AnimatedCreateRoundFab({
    super.key,
    required this.enabled,
    required this.onPressed,
    required this.tooltip,
  });

  @override
  State<AnimatedCreateRoundFab> createState() => _AnimatedCreateRoundFabState();
}

class _AnimatedCreateRoundFabState extends State<AnimatedCreateRoundFab>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse;
  bool _pressed = false;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  void _handleTap() {
    if (!widget.enabled) return;
    setState(() => _pressed = true);
    widget.onPressed?.call();
    Future<void>.delayed(const Duration(milliseconds: 260))
        .then((_) => mounted ? setState(() => _pressed = false) : null);
  }

  @override
  Widget build(BuildContext context) {
    final disabled = !widget.enabled;
    final iconColor = disabled ? AppTheme.textDisabled : Colors.white;

    return Tooltip(
      message: widget.tooltip,
      child: AnimatedBuilder(
        animation: _pulse,
        builder: (context, _) {
          final t = _pulse.value;
          final glowOpacity = 0.22 + (0.18 * t);
          final scale = disabled ? 1.0 : (0.98 + (0.06 * t));

          return Transform.scale(
            scale: scale,
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Outer glow
                Positioned.fill(
                  child: IgnorePointer(
                    child: Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: AppTheme.primary.withValues(alpha: glowOpacity),
                            blurRadius: 18,
                            spreadRadius: 2,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                // Main button
                Material(
                  color: Colors.transparent,
                  shape: const CircleBorder(),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: disabled ? null : _handleTap,
                    splashColor:
                        AppTheme.primary.withValues(alpha: 0.25).withValues(alpha: 0.25),
                    child: Container(
                      width: 60,
                      height: 60,
                      decoration: BoxDecoration(
                        gradient: disabled
                            ? null
                            : const LinearGradient(
                                colors: [Color(0xFF4F46E5), Color(0xFF7C3AED)],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                        color: disabled ? AppTheme.surfaceVariant : null,
                        borderRadius: BorderRadius.circular(18),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.05),
                            blurRadius: 22,
                            offset: const Offset(0, 10),
                          ),
                        ],
                      ),
                      child: Center(
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 140),
                          transitionBuilder:
                              (child, animation) => ScaleTransition(
                            scale: animation,
                            child: child,
                          ),
                          child: Icon(
                            _pressed ? Icons.rocket_launch_rounded : Icons.add_rounded,
                            key: ValueKey<bool>(_pressed),
                            color: iconColor,
                            size: 26,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

