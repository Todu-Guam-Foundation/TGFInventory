import 'dart:math' as math;
import 'package:custom_refresh_indicator/custom_refresh_indicator.dart';
import 'package:flutter/material.dart';
import '../theme/colors.dart';

class CustomPullToRefresh extends StatefulWidget {
  final Future<void> Function() onRefresh;
  final Widget child;

  const CustomPullToRefresh({
    super.key,
    required this.onRefresh,
    required this.child,
  });

  @override
  State<CustomPullToRefresh> createState() => _CustomPullToRefreshState();
}

class _CustomPullToRefreshState extends State<CustomPullToRefresh>
    with SingleTickerProviderStateMixin {
  late AnimationController _spinController;

  @override
  void initState() {
    super.initState();
    _spinController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
  }

  @override
  void dispose() {
    _spinController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const double containerHeight = 65.0;

    return CustomRefreshIndicator(
      onRefresh: widget.onRefresh,
      offsetToArmed: containerHeight,
      builder: (
          BuildContext context,
          Widget child,
          IndicatorController controller,
          ) {
        return AnimatedBuilder(
          animation: Listenable.merge([controller, _spinController]),
          builder: (context, _) {
            final double pullValue = controller.value.clamp(0.0, 1.0);

            // Handle continuous spin state during loading
            if (controller.isLoading) {
              if (!_spinController.isAnimating) {
                _spinController.repeat();
              }
            } else {
              if (_spinController.isAnimating) {
                _spinController.stop();
                _spinController.reset();
              }
            }

            final double dy = controller.isLoading
                ? containerHeight
                : (pullValue * containerHeight);

            // Angle rotation depending on pull
            final double rotationAngle = controller.isLoading
                ? _spinController.value * 2 * math.pi
                : pullValue * 3 * math.pi;

            return Stack(
              children: [
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  height: dy,
                  child: Center(
                    child: Opacity(
                      opacity: controller.isLoading ? 0 : pullValue,
                      child: Transform.scale(
                        scale: controller.isLoading
                            ? 1.0
                            : pullValue.clamp(0.2, 1.0),
                        child: Transform.rotate(
                          angle: rotationAngle,
                          child: const Icon(
                            Icons.refresh_rounded,
                            color: AppColors.greenButton,
                            size: 40,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Transform.translate(
                  offset: Offset(0, dy),
                  child: child,
                ),
              ],
            );
          },
        );
      },
      child: widget.child,
    );
  }
}