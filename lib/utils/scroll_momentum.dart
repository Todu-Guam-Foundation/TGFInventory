import 'package:flutter/cupertino.dart';

class CustomScrollMomentum extends BouncingScrollPhysics {
  const CustomScrollMomentum({super.parent});

  @override
  CustomScrollMomentum applyTo(ScrollPhysics? ancestor) {
    return CustomScrollMomentum(parent: buildParent(ancestor));
  }

  @override
  Simulation? createBallisticSimulation(ScrollMetrics position, double velocity) {
    final bool isOutOfBounds = position.pixels < position.minScrollExtent ||
        position.pixels > position.maxScrollExtent;
    if (isOutOfBounds) {
      return super.createBallisticSimulation(position, velocity);
    }

    // > 1.0 to increase glide momentum
    // < 1.0 to reduce momentum
    final double adjustedVelocity = velocity * 0.9;

    return super.createBallisticSimulation(position, adjustedVelocity);
  }
}