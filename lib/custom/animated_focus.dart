import 'dart:async';
import 'dart:math';
import 'dart:ui';

import 'package:flutter/material.dart';
import '../home_screen.dart';
import 'clipper/circle_clipper.dart';
import 'paint/light_paint.dart';

class AnimatedFocusLight extends StatefulWidget {
  const AnimatedFocusLight({
    super.key,
    required this.targets,
    this.focus,
    this.finish,
    this.removeFocus,
    this.clickTarget,
    this.beforeFocus,
    this.clickTargetWithTapPosition,
    this.clickOverlay,
    this.paddingFocus = 10,
    this.colorShadow = Colors.black,
    this.opacityShadow = 0.8,
    this.focusAnimationDuration,
    this.unFocusAnimationDuration,
    this.pulseAnimationDuration,
    this.pulseVariation,
    this.imageFilter,
    this.pulseEnable = true,
    this.rootOverlay = false,
    this.initialFocus = 0,
    this.backgroundSemanticLabel,
  }) : assert(targets.length > 0);

  final List<ShowcaseStep> targets;
  final Function(ShowcaseStep)? focus;
  final FutureOr Function(ShowcaseStep)? clickTarget;
  final FutureOr Function(ShowcaseStep, TapDownDetails)?
  clickTargetWithTapPosition;
  final FutureOr Function(ShowcaseStep)? clickOverlay;
  final FutureOr<void> Function(ShowcaseStep)? beforeFocus;
  final Function? removeFocus;
  final Function()? finish;
  final double paddingFocus;
  final Color colorShadow;
  final double opacityShadow;
  final Duration? focusAnimationDuration;
  final Duration? unFocusAnimationDuration;
  final Duration? pulseAnimationDuration;
  final Tween<double>? pulseVariation;
  final bool pulseEnable;
  final bool rootOverlay;
  final ImageFilter? imageFilter;
  final int initialFocus;
  final String? backgroundSemanticLabel;

  @override
  // ignore: no_logic_in_create_state
  AnimatedFocusLightState createState() => pulseEnable
      ? AnimatedPulseFocusLightState()
      : AnimatedStaticFocusLightState();
}

abstract class AnimatedFocusLightState extends State<AnimatedFocusLight>
    with TickerProviderStateMixin {
  final defaultFocusAnimationDuration = Durations.long4;
  late AnimationController _controller;
  late CurvedAnimation _curvedAnimation;

  late ShowcaseStep _targetFocus;
  Offset _positioned = Offset.zero;
  TargetPosition? _targetPosition;

  double _sizeCircle = 100;
  int _currentFocus = 0;
  double _progressAnimated = 0;
  int nextIndex = 0;
  bool _isAnimating = true;

  Future<void> _revertAnimation() async {
    _isAnimating = true;
    _controller.duration = unFocusDuration;
  }

  void _listener(AnimationStatus status);

  Duration get focusDuration =>
      // _targetFocus.focusAnimationDuration ??
      //     widget.focusAnimationDuration ??
      defaultFocusAnimationDuration;

  Duration get unFocusDuration =>
      // _targetFocus.unFocusAnimationDuration ??
      //     widget.unFocusAnimationDuration ??
      //     _targetFocus.focusAnimationDuration ??
      //     widget.focusAnimationDuration ??
      defaultFocusAnimationDuration;

  @override
  void initState() {
    super.initState();
    _currentFocus = widget.initialFocus;
    _targetFocus = widget.targets[_currentFocus];
    _controller = AnimationController(
      vsync: this,
      duration: focusDuration,
      animationBehavior: AnimationBehavior.preserve,
    )..addStatusListener(_listener);

    _curvedAnimation = CurvedAnimation(parent: _controller, curve: Curves.ease);

    Future.delayed(Duration.zero, _runFocus);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void next() => _tapHandler();

  void previous() {
    if (_isAnimating) return;
    nextIndex--;
    _revertAnimation();
  }

  void goTo(int index) {
    if (_isAnimating) return;
    nextIndex = index;
    _revertAnimation();
  }

  Future _tapHandler({bool targetTap = false, bool overlayTap = false}) async {
    if (_isAnimating) return;
    nextIndex++;
    if (targetTap) {
      await widget.clickTarget?.call(_targetFocus);
    }
    if (overlayTap) {
      await widget.clickOverlay?.call(_targetFocus);
    }
    return _revertAnimation();
  }

  Future<void> _runFocus() async {
    if (_currentFocus < 0) return;
    _targetFocus = widget.targets[_currentFocus];

    _controller.duration = focusDuration;

    if (widget.beforeFocus != null) {
      await widget.beforeFocus!(_targetFocus);
    }

    TargetPosition? targetPosition;
    try {
      targetPosition = getTargetCurrent(
        _targetFocus,
        rootOverlay: widget.rootOverlay,
      );
    } catch (e) {
      debugPrint(e.toString());
      // debugPrintStack(stackTrace: s);
    }

    if (targetPosition == null) {
      _finish();
      return;
    }

    safeSetState(() {
      _targetPosition = targetPosition!;

      _positioned = Offset(
        targetPosition.offset.dx + (targetPosition.size.width / 2),
        targetPosition.offset.dy + (targetPosition.size.height / 2),
      );

      if (targetPosition.size.height > targetPosition.size.width) {
        _sizeCircle = targetPosition.size.height * 0.6 + _getPaddingFocus();
      } else {
        _sizeCircle = targetPosition.size.width * 0.6 + _getPaddingFocus();
      }
    });

    await _controller.forward();
    _isAnimating = false;
  }

  void _goToFocus(int index) {
    if (index >= 0 && index < widget.targets.length) {
      _currentFocus = index;
      _runFocus();
    } else {
      _finish();
    }
  }

  void _finish() {
    safeSetState(() => _currentFocus = 0);
    widget.finish!();
  }

  Widget _getLightPaint(ShowcaseStep targetFocus) {
    if (widget.imageFilter != null) {
      return ClipPath(
        clipper: CircleClipper(
          _progressAnimated,
          _positioned,
          _sizeCircle,
          BorderSide.none,
        ),
        // clipper: _getClipper(targetFocus.shape),
        child: BackdropFilter(
          filter: widget.imageFilter!,
          child: _getSizedPainter(targetFocus),
        ),
      );
    } else {
      return _getSizedPainter(targetFocus);
    }
  }

  SizedBox _getSizedPainter(ShowcaseStep targetFocus) {
    return SizedBox(
      width: double.maxFinite,
      height: double.maxFinite,
      child: CustomPaint(painter: _getPainter(targetFocus)),
    );
  }

  CustomPainter _getPainter(ShowcaseStep target) => LightPaint(
    _progressAnimated,
    _positioned,
    _sizeCircle,
    colorShadow: widget.colorShadow,
    borderSide: BorderSide.none,
    opacityShadow: widget.opacityShadow,
  );

  double _getPaddingFocus() => (widget.paddingFocus);
}

class AnimatedStaticFocusLightState extends AnimatedFocusLightState {
  double get width =>
      (_targetPosition?.size.width ?? 0) + _getPaddingFocus() * 4;

  double get height =>
      (_targetPosition?.size.height ?? 0) + _getPaddingFocus() * 4;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (_, child) {
          _progressAnimated = _curvedAnimation.value;
          return Stack(
            children: <Widget>[
              _getLightPaint(_targetFocus),
              Positioned(
                child: Container(
                  color: Colors.transparent,
                  width: width,
                  height: height,
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Future<void> _revertAnimation() async {
    await super._revertAnimation();
    return _controller.reverse();
  }

  @override
  void _listener(AnimationStatus status) {
    if (status == AnimationStatus.completed) {
      widget.focus?.call(_targetFocus);
    }
    if (status == AnimationStatus.dismissed) {
      _goToFocus(nextIndex);
    }

    if (status == AnimationStatus.reverse) {
      widget.removeFocus?.call();
    }
  }
}

class AnimatedPulseFocusLightState extends AnimatedFocusLightState {
  final defaultPulseAnimationDuration = const Duration(milliseconds: 500);
  final defaultPulseVariation = Tween(begin: 1.0, end: 0.99);
  late AnimationController _controllerPulse;
  late Animation _tweenPulse;

  bool _finishFocus = false;
  bool _initReverse = false;

  get left => (_targetPosition?.offset.dx ?? 0) - _getPaddingFocus() * 2;

  get top => (_targetPosition?.offset.dy ?? 0) - _getPaddingFocus() * 2;

  get width => (_targetPosition?.size.width ?? 0) + _getPaddingFocus() * 4;

  get height => (_targetPosition?.size.height ?? 0) + _getPaddingFocus() * 4;

  @override
  void initState() {
    super.initState();
    _controllerPulse = AnimationController(
      vsync: this,
      duration: widget.pulseAnimationDuration ?? defaultPulseAnimationDuration,
    );

    _tweenPulse = _createTweenAnimation(
      // _targetFocus.pulseVariation ??
      //     widget.pulseVariation ??
      defaultPulseVariation,
    );

    _controllerPulse.addStatusListener(_listenerPulse);
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: widget.backgroundSemanticLabel,
      button: true,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (_, child) {
          _progressAnimated = _curvedAnimation.value;
          return AnimatedBuilder(
            animation: _controllerPulse,
            builder: (_, child) {
              if (_finishFocus) {
                _progressAnimated = _tweenPulse.value;
              }
              return Stack(
                children: <Widget>[
                  _getLightPaint(_targetFocus),
                  Positioned(
                    left: left,
                    top: top,
                    child: Container(
                      color: Colors.transparent,
                      width: width,
                      height: height,
                    ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }

  @override
  Future<void> _runFocus() {
    _tweenPulse = _createTweenAnimation(
      // _targetFocus.pulseVariation ??
      //     widget.pulseVariation ??
      defaultPulseVariation,
    );
    _finishFocus = false;
    return super._runFocus();
  }

  @override
  Future<void> _revertAnimation() async {
    await super._revertAnimation();
    _initReverse = true;
    return _controllerPulse.reverse(from: _controllerPulse.value);
  }

  @override
  void dispose() {
    _controllerPulse.dispose();
    super.dispose();
  }

  @override
  void _listener(AnimationStatus status) {
    if (status == AnimationStatus.completed) {
      safeSetState(() => _finishFocus = true);

      widget.focus?.call(_targetFocus);

      _controllerPulse.forward();
    }
    if (status == AnimationStatus.dismissed) {
      _finishFocus = false;
      _initReverse = false;
      _goToFocus(nextIndex);
    }

    if (status == AnimationStatus.reverse) {
      widget.removeFocus?.call();
    }
  }

  void _listenerPulse(AnimationStatus status) {
    if (status == AnimationStatus.completed) {
      _controllerPulse.reverse();
    }

    if (status == AnimationStatus.dismissed) {
      if (_initReverse) {
        safeSetState(() => _finishFocus = false);
        _controller.reverse();
      } else if (_finishFocus) {
        _controllerPulse.forward();
      }
    }
  }

  Animation _createTweenAnimation(Tween<double> tween) {
    return tween.animate(
      CurvedAnimation(parent: _controllerPulse, curve: Curves.ease),
    );
  }
}

class TargetPosition {
  /// The size (width and height) of the target area.
  final Size size;

  /// The position (x, y coordinates) of the target area's top-left corner.
  final Offset offset;

  TargetPosition(this.size, this.offset);

  /// Gets the center point of the target area.
  ///
  /// Calculates the center by adding half the width and height to the offset.
  Offset get center =>
      Offset(offset.dx + size.width / 2, offset.dy + size.height / 2);

  double getBiggerSpaceBorder(Size size) {
    double maxDistanceX = center.dx > size.width / 2
        ? center.dx
        : size.width - center.dx;
    double maxDistanceY = center.dy > size.height / 2
        ? center.dy
        : size.height - center.dy;
    return max(maxDistanceX, maxDistanceY);
  }
}

TargetPosition? getTargetCurrent(
  ShowcaseStep target, {
  bool rootOverlay = false,
}) {
  var key = target.key;

  try {
    final RenderBox renderBoxRed =
        key.currentContext!.findRenderObject() as RenderBox;
    final size = renderBoxRed.size;

    BuildContext? context;
    if (rootOverlay) {
      context = key.currentContext!
          .findRootAncestorStateOfType<OverlayState>()
          ?.context;
    } else {
      context = key.currentContext!
          .findAncestorStateOfType<NavigatorState>()
          ?.context;
    }
    Offset offset;
    if (context != null) {
      offset = renderBoxRed.localToGlobal(
        Offset.zero,
        ancestor: context.findRenderObject(),
      );
    } else {
      offset = renderBoxRed.localToGlobal(Offset.zero);
    }

    return TargetPosition(size, offset);
  } catch (e) {
    throw 'It was not possible to obtain target position ($key)';
  }
}

extension StateExt on State {
  /// Safely calls [setState] only if the widget is still mounted.
  ///
  /// This prevents errors when trying to update state after the widget
  /// has been disposed or removed from the widget tree.
  void safeSetState(VoidCallback call) {
    if (mounted) {
      // ignore: invalid_use_of_protected_member
      setState(call);
    }
  }
}
