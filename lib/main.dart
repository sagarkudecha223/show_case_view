import 'package:flutter/material.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: ShowcaseDemo(),
    );
  }
}

/// 🔹 Showcase target config
class ShowcaseTarget {
  final GlobalKey key;
  final bool isCircle;
  final double borderRadius;
  final String title;

  ShowcaseTarget({
    required this.key,
    required this.title,
    this.isCircle = false,
    this.borderRadius = 15,
  });
}

class ShowcaseDemo extends StatefulWidget {
  const ShowcaseDemo({super.key});

  @override
  State<ShowcaseDemo> createState() => _ShowcaseDemoState();
}

class _ShowcaseDemoState extends State<ShowcaseDemo>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  final containerKey = GlobalKey();
  final iconKey = GlobalKey();

  late List<ShowcaseTarget> steps;
  int stepIndex = 0;

  OverlayEntry? _overlay;
  late AnimationController _pulseController;
  late Animation<double> _scaleAnimation;

  Offset targetOffset = Offset.zero;
  Size targetSize = Size.zero;

  static const double padding = 12;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    steps = [
      ShowcaseTarget(
        key: containerKey,
        title: "This is a rounded container",
        borderRadius: 15,
      ),
      ShowcaseTarget(
        key: iconKey,
        title: "This is a circular IconButton",
        isCircle: true,
      ),
    ];

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    )..repeat(reverse: true);

    _scaleAnimation = Tween(begin: 1.0, end: 1.08).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pulseController.dispose();
    _removeOverlay();
    super.dispose();
  }

  @override
  void didChangeMetrics() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_overlay != null) _showOverlay();
    });
  }

  void _calculateTarget(GlobalKey key) {
    final box = key.currentContext!.findRenderObject() as RenderBox;
    targetSize = box.size;
    targetOffset = box.localToGlobal(Offset.zero);
  }

  void _removeOverlay() {
    _overlay?.remove();
    _overlay = null;
  }

  void _next() {
    stepIndex++;
    if (stepIndex >= steps.length) {
      _removeOverlay();
      return;
    }
    _showOverlay();
  }

  void _showOverlay() {
    _removeOverlay();

    final target = steps[stepIndex];
    _calculateTarget(target.key);

    _overlay = OverlayEntry(
      builder: (context) {
        return GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTap: _next,
          child: Stack(
            children: [
              /// 🔲 Overlay cut-out
              AnimatedBuilder(
                animation: _scaleAnimation,
                builder: (_, __) {
                  final scale = _scaleAnimation.value;

                  final baseWidth =
                      targetSize.width + padding * 2;
                  final baseHeight =
                      targetSize.height + padding * 2;

                  final scaledWidth = baseWidth * scale;
                  final scaledHeight = baseHeight * scale;

                  final rect = Rect.fromLTWH(
                    targetOffset.dx - padding - (scaledWidth - baseWidth) / 2,
                    targetOffset.dy - padding - (scaledHeight - baseHeight) / 2,
                    scaledWidth,
                    scaledHeight,
                  );

                  return CustomPaint(
                    size: MediaQuery.of(context).size,
                    painter: ShowcasePainter(
                      rect: rect,
                      isCircle: target.isCircle,
                      radius: target.borderRadius,
                    ),
                  );
                },
              ),

              /// 🔵 Pulse border
              AnimatedBuilder(
                animation: _scaleAnimation,
                builder: (_, __) {
                  final scale = _scaleAnimation.value;

                  final width = targetSize.width + padding * 2;
                  final height = targetSize.height + padding * 2;

                  return Positioned(
                    left: targetOffset.dx - padding,
                    top: targetOffset.dy - padding,
                    child: Transform.scale(
                      scale: scale,
                      alignment: Alignment.center,
                      child: Container(
                        width: width,
                        height: height,
                        decoration: BoxDecoration(
                          shape: target.isCircle
                              ? BoxShape.circle
                              : BoxShape.rectangle,
                          borderRadius: target.isCircle
                              ? null
                              : BorderRadius.circular(target.borderRadius),
                          border: Border.all(
                            color: Colors.white,
                            width: 2,
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),

              /// 🧾 Tooltip
              Positioned(
                top: targetOffset.dy + targetSize.height + 16,
                left: 24,
                right: 24,
                child: Material(
                  color: Colors.transparent,
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      target.title,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 16),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );

    Overlay.of(context).insert(_overlay!);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Mixed Shape Showcase")),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              key: containerKey,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.blue,
                borderRadius: BorderRadius.circular(15),
              ),
              child: const Text(
                "Rounded Container",
                style: TextStyle(color: Colors.white),
              ),
            ),
            const SizedBox(height: 40),
            IconButton(
              key: iconKey,
              icon: const Icon(Icons.favorite),
              iconSize: 36,
              color: Colors.red,
              onPressed: () {},
            ),
            const SizedBox(height: 40),
            ElevatedButton(
              onPressed: () {
                stepIndex = 0;
                _showOverlay();
              },
              child: const Text("Start Showcase"),
            ),
          ],
        ),
      ),
    );
  }
}

/// 🎨 Painter for both rect & circle
class ShowcasePainter extends CustomPainter {
  final Rect rect;
  final bool isCircle;
  final double radius;

  ShowcasePainter({
    required this.rect,
    required this.isCircle,
    required this.radius,
  });

  @override
  void paint(Canvas canvas, Size size) {
    canvas.saveLayer(Offset.zero & size, Paint());

    // Overlay
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = Colors.black54,
    );

    // Cut-out
    final clearPaint = Paint()..blendMode = BlendMode.clear;

    if (isCircle) {
      canvas.drawCircle(rect.center, rect.width / 2, clearPaint);
    } else {
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, Radius.circular(radius)),
        clearPaint,
      );
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant ShowcasePainter oldDelegate) {
    return rect != oldDelegate.rect ||
        isCircle != oldDelegate.isCircle;
  }
}
