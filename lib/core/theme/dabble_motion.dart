import 'dart:async';

import 'package:material_ui/material_ui.dart';

/// Shared motion curves, durations, route transitions, and micro-interaction
/// primitives implementing the Dabble — Mulberry Press motion spec.
class DabbleMotion {
  DabbleMotion._();

  static const Duration stateChangeDuration = Duration(milliseconds: 120);
  static const Curve stateChangeCurve = Curves.easeOut;

  static const Duration surfaceEnterDuration = Duration(milliseconds: 240);
  static const Curve surfaceEnterCurve = Cubic(0.2, 0.0, 0.0, 1.0);

  static const Duration fadeUpDuration = Duration(milliseconds: 340);
  static const Curve fadeUpCurve = Cubic(0.16, 1.0, 0.3, 1.0);

  static const Duration liquidNavDuration = Duration(milliseconds: 440);
  static const Curve liquidSlideCurve = Cubic(0.32, 1.28, 0.42, 1.0);

  /// Smooth upward fade + scale route transition for studio and preview screens.
  static Route<T> route<T>(WidgetBuilder builder) {
    return PageRouteBuilder<T>(
      transitionDuration: const Duration(milliseconds: 280),
      reverseTransitionDuration: const Duration(milliseconds: 220),
      pageBuilder: (context, animation, secondaryAnimation) => builder(context),
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        if (MediaQuery.disableAnimationsOf(context)) {
          return child;
        }
        final curved = CurvedAnimation(
          parent: animation,
          curve: fadeUpCurve,
          reverseCurve: Curves.easeIn,
        );
        return FadeTransition(
          opacity: curved,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 0.035),
              end: Offset.zero,
            ).animate(curved),
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.985, end: 1.0).animate(curved),
              child: child,
            ),
          ),
        );
      },
    );
  }
}

/// Staggered fade + upward glide entrance (`fadeUp`: 10px -> 0, 340ms).
class DabbleFadeSlideIn extends StatefulWidget {
  final Widget child;
  final Duration delay;
  final Duration duration;
  final double offsetY;

  const DabbleFadeSlideIn({
    super.key,
    required this.child,
    this.delay = Duration.zero,
    this.duration = DabbleMotion.fadeUpDuration,
    this.offsetY = 10.0,
  });

  @override
  State<DabbleFadeSlideIn> createState() => _DabbleFadeSlideInState();
}

class _DabbleFadeSlideInState extends State<DabbleFadeSlideIn>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _opacity;
  late final Animation<double> _translateY;
  Timer? _delayTimer;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration);
    final curved = CurvedAnimation(
      parent: _controller,
      curve: DabbleMotion.fadeUpCurve,
    );
    _opacity = Tween<double>(begin: 0.0, end: 1.0).animate(curved);
    _translateY = Tween<double>(begin: widget.offsetY, end: 0.0).animate(curved);

    if (widget.delay == Duration.zero) {
      _controller.forward();
    } else {
      _delayTimer = Timer(widget.delay, () {
        if (mounted) _controller.forward();
      });
    }
  }

  @override
  void dispose() {
    _delayTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) {
      return widget.child;
    }
    return AnimatedBuilder(
      animation: _controller,
      child: widget.child,
      builder: (context, child) => Opacity(
        opacity: _opacity.value,
        child: Transform.translate(
          offset: Offset(0, _translateY.value),
          child: child,
        ),
      ),
    );
  }
}

/// Tactile press-scale interaction (`active:scale-95`, 120ms ease-out).
class DabblePressScale extends StatefulWidget {
  final Widget child;
  final double pressedScale;
  final bool enabled;

  const DabblePressScale({
    super.key,
    required this.child,
    this.pressedScale = 0.96,
    this.enabled = true,
  });

  @override
  State<DabblePressScale> createState() => _DabblePressScaleState();
}

class _DabblePressScaleState extends State<DabblePressScale> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (!widget.enabled || _pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final disableAnim = MediaQuery.disableAnimationsOf(context);
    return Listener(
      onPointerDown: widget.enabled ? (_) => _setPressed(true) : null,
      onPointerUp: widget.enabled ? (_) => _setPressed(false) : null,
      onPointerCancel: widget.enabled ? (_) => _setPressed(false) : null,
      child: AnimatedScale(
        scale: _pressed && !disableAnim ? widget.pressedScale : 1.0,
        duration: DabbleMotion.stateChangeDuration,
        curve: DabbleMotion.stateChangeCurve,
        child: widget.child,
      ),
    );
  }
}
