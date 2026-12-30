import 'package:flutter/material.dart';
import 'package:ustadia_user_app/assets/themes/app_colors.dart';
import 'package:ustadia_user_app/core/widgets/loading/shimmer.dart';

class ShimmerBox extends StatefulWidget {
  final double height;
  final double? width;
  final BorderRadius borderRadius;
  final EdgeInsets? margin;
  final Color baseColor;
  final Color highlightColor;

  const ShimmerBox(
      {super.key,
      required this.height,
      this.width,
      this.margin,
      this.borderRadius = BorderRadius.zero,
      this.baseColor = AppColors.gray200,
      this.highlightColor = AppColors.gray100});

  @override
  State<ShimmerBox> createState() => ShimmerBoxState();
}

class ShimmerBoxState extends State<ShimmerBox> with SingleTickerProviderStateMixin {
  AnimationController? animationController;
  Animation<double>? animation;

  @override
  void initState() {
    super.initState();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (animationController != null || Shimmer.progressOf(context) != null) return;
    animationController =
        AnimationController(vsync: this, duration: Shimmer.sweepDuration)
          ..repeat();
    animation = CurvedAnimation(parent: animationController!, curve: Curves.linear);
  }

  @override
  void dispose() {
    animationController?.dispose();
    super.dispose();
  }

  /// Sweeps from left to right. It is out of the box at both ends of the
  /// animation, so the repeat has no visible jump.
  LinearGradient highlight(double progress) {
    final center = -2 + 4 * progress;
    return LinearGradient(
        begin: Alignment(center - 1, 0),
        end: Alignment(center + 1, 0),
        colors: [widget.baseColor, widget.highlightColor, widget.baseColor],
        stops: const [0.2, 0.5, 0.8]);
  }

  @override
  Widget build(BuildContext context) {
    final box = Container(
        height: widget.height,
        width: widget.width,
        margin: widget.margin,
        decoration: BoxDecoration(color: widget.baseColor, borderRadius: widget.borderRadius));

    final progress = Shimmer.progressOf(context);
    if (progress != null) {
      return ShaderMask(
          shaderCallback: (rect) => highlight(progress).createShader(rect),
          blendMode: BlendMode.srcATop,
          child: box);
    }

    final animated = animation;
    if (animated == null) return box;

    return AnimatedBuilder(
        animation: animated,
        builder: (context, child) {
          final value = animated.value;
          return ShaderMask(
              shaderCallback: (rect) => highlight(value).createShader(rect),
              blendMode: BlendMode.srcATop,
              child: child);
        },
        child: box);
  }
}
