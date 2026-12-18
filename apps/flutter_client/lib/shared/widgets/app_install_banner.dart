import 'package:flutter/material.dart';
import 'app_install_platform_stub.dart'
    if (dart.library.html) 'app_install_platform_web.dart' as platform;

class AppInstallBanner extends StatefulWidget {
  const AppInstallBanner({super.key});

  @override
  State<AppInstallBanner> createState() => _AppInstallBannerState();
}

class _AppInstallBannerState extends State<AppInstallBanner> {
  bool _visible = false;

  @override
  void initState() {
    super.initState();
    _visible = !platform.isAppBannerHidden() && platform.shouldShowAppBanner();
  }

  void _dismiss() {
    platform.hideAppBanner();
    setState(() => _visible = false);
  }

  @override
  Widget build(BuildContext context) {
    if (!_visible) return const SizedBox.shrink();
    return Material(
      color: const Color(0xFF111613),
      child: SafeArea(
        bottom: false,
        child: Container(
          height: 62,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Color(0xFF233028)))),
          child: Row(children: [
            Semantics(
              label: 'Dismiss app banner',
              button: true,
              child: IconButton(
                onPressed: _dismiss,
                tooltip: 'Dismiss app banner',
                icon: const Icon(Icons.close, color: Color(0xFF9CA3AF), size: 20),
              ),
            ),
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(color: const Color(0xFF10B981), borderRadius: BorderRadius.circular(9)),
              child: const Icon(Icons.rocket_launch_rounded, color: Color(0xFF062119), size: 21),
            ),
            const SizedBox(width: 10),
            const Expanded(child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Funderaa', style: TextStyle(color: Color(0xFFF3F4F6), fontSize: 14, fontWeight: FontWeight.w700)),
              SizedBox(height: 2),
              Text('Get the Android App on Google Play', overflow: TextOverflow.ellipsis, style: TextStyle(color: Color(0xFF9CA3AF), fontSize: 11)),
            ])),
            ElevatedButton(
              onPressed: platform.openPlayStore,
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF10B981), foregroundColor: const Color(0xFF062119), minimumSize: const Size(76, 38), padding: const EdgeInsets.symmetric(horizontal: 16), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)), elevation: 0),
              child: const Text('Install', style: TextStyle(fontWeight: FontWeight.w800)),
            ),
          ]),
        ),
      ),
    );
  }
}
