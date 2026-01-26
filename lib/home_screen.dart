import 'package:flutter/material.dart';

import 'custom/animated_focus.dart';

class ShowcaseDemoScreen extends StatefulWidget {
  const ShowcaseDemoScreen({super.key});

  @override
  State<ShowcaseDemoScreen> createState() => _ShowcaseDemoScreenState();
}

class _ShowcaseDemoScreenState extends State<ShowcaseDemoScreen> {
  final GlobalKey _menuKey = GlobalKey();
  final GlobalKey _homeKey = GlobalKey();
  final GlobalKey _profileKey = GlobalKey();
  final GlobalKey _settingKey = GlobalKey();

  OverlayEntry? _overlayEntry;
  int _stepIndex = 0;

  late final List<ShowcaseStep> _steps;

  @override
  void initState() {
    super.initState();

    _steps = [
      ShowcaseStep(
        key: _menuKey,
        title: "Menu",
        description: "Open navigation drawer from here",
      ),
      ShowcaseStep(
        key: _homeKey,
        widget: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Image.network(
              'https://static.vecteezy.com/vite/assets/photo-masthead-375-BoK_p8LG.webp',
              height: 200,
              width: 200,
            ),
            Text("Home", style: TextStyle(fontWeight: FontWeight.bold)),
            SizedBox(height: 4),
            Text("Your dashboard & overview"),
          ],
        ),
      ),
      ShowcaseStep(key: _profileKey, title: "Profile"),
      ShowcaseStep(key: _settingKey, title: "Setting"),
    ];

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _showStep();
    });
  }

  void _showStep() {
    if (_stepIndex >= _steps.length) {
      _overlayEntry?.remove();
      return;
    }

    _overlayEntry?.remove();
    _overlayEntry = _createOverlay(_steps[_stepIndex]);
    Overlay.of(context).insert(_overlayEntry!);
  }

  OverlayEntry _createOverlay(ShowcaseStep step) {
    final renderBox = step.key.currentContext!.findRenderObject() as RenderBox;

    final targetSize = renderBox.size;
    final targetPos = renderBox.localToGlobal(Offset.zero);
    final screenSize = MediaQuery.of(context).size;

    const padding = 10.0;

    final isLeft = targetPos.dx < screenSize.width / 2;
    final isTop = targetPos.dy < screenSize.height / 2;

    return OverlayEntry(
      builder: (_) => GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: () {
          _stepIndex++;
          _showStep();
        },
        child: Stack(
          children: [
            // Background overlay
            Container(color: Colors.black12),
            // Highlight box
            AnimatedFocusLight(
              targets: _steps,
              initialFocus: _stepIndex,
              paddingFocus: 15,
            ),
            // child: Positioned(
            //   left: targetPos.dx - 6,
            //   top: targetPos.dy - 6,
            //   child: Container(
            //     width: targetSize.width + 12,
            //     height: targetSize.height + 12,
            //     decoration: BoxDecoration(
            //       // borderRadius: BorderRadius.circular(12),
            //       shape: BoxShape.circle,
            //       border: Border.all(color: Colors.white, width: 2),
            //     ),
            //   ),
            // ),
            // Tooltip
            Positioned(
              left: isLeft ? targetPos.dx + targetSize.width + padding : null,
              right: !isLeft ? screenSize.width - targetPos.dx + padding : null,
              top: isTop ? targetPos.dy + targetSize.height + padding : null,
              bottom: !isTop
                  ? screenSize.height - targetPos.dy + padding
                  : null,
              child: Material(
                color: Colors.transparent,
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: IntrinsicWidth(child: _buildTooltipContent(step)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTooltipContent(ShowcaseStep step) {
    //  Custom widget takes priority
    if (step.widget != null) {
      return step.widget!;
    }

    // Build from title / description
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (step.title != null)
          Text(
            step.title!,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
          ),
        if (step.title != null && step.description != null)
          const SizedBox(height: 4),
        if (step.description != null)
          Text(step.description!, style: const TextStyle(fontSize: 13)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Custom Showcase"),
        leading: IconButton(
          key: _menuKey,
          icon: const Icon(Icons.menu),
          onPressed: () {
            setState(() {
              _stepIndex = 0;
              _overlayEntry = null;
            });
            _showStep();
          },
        ),
      ),
      bottomNavigationBar: BottomNavigationBar(
        items: [
          BottomNavigationBarItem(
            icon: Icon(Icons.home, key: _homeKey),
            label: "Home",
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person, key: _profileKey),
            label: "Profile",
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.settings, key: _settingKey),
            label: "Setting",
          ),
        ],
      ),
      body: const Center(child: Text("Tap anywhere to continue showcase")),
    );
  }
}

/// =======================
/// MODEL
/// =======================
class ShowcaseStep {
  final GlobalKey key;
  final Widget? widget;
  final String? title;
  final String? description;

  ShowcaseStep({required this.key, this.widget, this.title, this.description});
}
