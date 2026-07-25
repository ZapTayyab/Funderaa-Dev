import 'package:flutter/material.dart';
import '../../core/theme/design_tokens.dart';

class SkeletonLoader extends StatefulWidget {
  final double width;
  final double height;
  final double borderRadius;

  const SkeletonLoader({
    super.key,
    this.width = double.infinity,
    this.height = 16,
    this.borderRadius = VLRadius.sm,
  });

  @override
  State<SkeletonLoader> createState() => _SkeletonLoaderState();
}

class _SkeletonLoaderState extends State<SkeletonLoader>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
    _animation = CurvedAnimation(
        parent: _controller, curve: Curves.easeInOut);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (_, __) => Container(
        width: widget.width,
        height: widget.height,
        decoration: BoxDecoration(
          borderRadius:
              BorderRadius.circular(widget.borderRadius),
          gradient: LinearGradient(
            colors: const [
              SemanticColors.surface2,
              SemanticColors.surface3,
              SemanticColors.surface2,
            ],
            stops: [0.0, _animation.value, 1.0],
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
          ),
        ),
      ),
    );
  }
}

class StartupCardSkeleton extends StatelessWidget {
  const StartupCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: Spacing.s3),
      padding: const EdgeInsets.all(Spacing.s4),
      decoration: BoxDecoration(
        color: SemanticColors.surface1,
        borderRadius: BorderRadius.circular(VLRadius.md),
        border: Border.all(color: SemanticColors.borderSubtle),
      ),
      child: Row(
        children: [
          const SkeletonLoader(
              width: 48, height: 48, borderRadius: VLRadius.md),
          const SizedBox(width: Spacing.s3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SkeletonLoader(height: 14),
                const SizedBox(height: Spacing.s2),
                SkeletonLoader(
                    width: MediaQuery.of(context).size.width * 0.4,
                    height: 12),
                const SizedBox(height: Spacing.s2),
                SkeletonLoader(
                    width: MediaQuery.of(context).size.width * 0.6,
                    height: 10),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class RoundCardSkeleton extends StatelessWidget {
  const RoundCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: Spacing.s3),
      padding: const EdgeInsets.all(Spacing.s4),
      decoration: BoxDecoration(
        color: SemanticColors.surface1,
        borderRadius: BorderRadius.circular(VLRadius.md),
        border: Border.all(color: SemanticColors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const SkeletonLoader(
                  width: 44,
                  height: 44,
                  borderRadius: VLRadius.md),
              const SizedBox(width: Spacing.s3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SkeletonLoader(height: 14),
                    const SizedBox(height: Spacing.s2),
                    SkeletonLoader(
                        width:
                            MediaQuery.of(context).size.width * 0.3,
                        height: 11),
                  ],
                ),
              ),
              const SkeletonLoader(
                  width: 60,
                  height: 20,
                  borderRadius: VLRadius.pill),
            ],
          ),
          const SizedBox(height: Spacing.s3),
          const SkeletonLoader(height: 8, borderRadius: VLRadius.pill),
          const SizedBox(height: Spacing.s2),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const SkeletonLoader(width: 80, height: 11),
              SkeletonLoader(
                  width: MediaQuery.of(context).size.width * 0.25,
                  height: 11),
            ],
          ),
        ],
      ),
    );
  }
}

class SkeletonList extends StatelessWidget {
  final Widget Function() itemBuilder;
  final int count;

  const SkeletonList({
    super.key,
    required this.itemBuilder,
    this.count = 4,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: List.generate(count, (_) => itemBuilder()),
    );
  }
}