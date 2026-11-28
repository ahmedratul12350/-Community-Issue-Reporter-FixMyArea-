import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'ui.dart';

/// Scalable neighborhood artwork, sharing the reference's flat-vector palette.
class CommunityArt extends StatelessWidget {
  const CommunityArt({this.progress = 0, super.key});
  final double progress;

  @override
  Widget build(BuildContext context) => Semantics(
        label: 'Residents reporting neighborhood issues on a community map',
        image: true,
        child: CustomPaint(
          painter: _CommunityPainter(progress),
          size: const Size(600, 500),
        ),
      );
}

/// Gentle looping pin motion; isolated so the rest of the screen stays still.
class AnimatedCommunityArt extends StatefulWidget {
  const AnimatedCommunityArt({super.key});
  @override
  State<AnimatedCommunityArt> createState() => _AnimatedCommunityArtState();
}

class _AnimatedCommunityArtState extends State<AnimatedCommunityArt>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3200),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context) ||
        !TickerMode.valuesOf(context).enabled) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) => CommunityArt(progress: _controller.value),
        ),
      );
}

class CommunitySplash extends StatefulWidget {
  const CommunitySplash({required this.child, super.key});
  final Widget child;

  @override
  State<CommunitySplash> createState() => _CommunitySplashState();
}

class _CommunitySplashState extends State<CommunitySplash>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animation;
  late final Timer _timer;
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _animation = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat();
    _timer = Timer(const Duration(seconds: 3), () {
      _animation.stop();
      setState(() => _ready = true);
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    _animation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 450),
        child: _ready
            ? widget.child
            : Scaffold(
                key: const ValueKey('community-splash'),
                body: SafeArea(
                  child: Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(
                            width: 520,
                            height: math.min(
                                MediaQuery.sizeOf(context).height * .52, 400),
                            child: AnimatedBuilder(
                              animation: _animation,
                              builder: (context, _) => CommunityArt(
                                progress:
                                    MediaQuery.disableAnimationsOf(context)
                                        ? 0
                                        : _animation.value,
                              ),
                            ),
                          ),
                          const SizedBox(height: 20),
                          const Center(child: AppBrand(size: 44, fontSize: 28)),
                          const SizedBox(height: 10),
                          const Text('Small reports. Better neighborhoods.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                  color: Colors.black54, fontSize: 16)),
                          const SizedBox(height: 28),
                          const SizedBox(
                              width: 140,
                              child: LinearProgressIndicator(
                                color: Colors.blue,
                                backgroundColor: Color(0xFFBBDEFB),
                              )),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
      );
}

class _CommunityPainter extends CustomPainter {
  _CommunityPainter(this.progress);
  final double progress;
  static const blue = Color(0xFF407BFF);
  static const darkBlue = Color(0xFF305CC4);
  static const slate = Color(0xFF37474F);
  static const skin = Color(0xFFEF9B82);
  static const grey = Color(0xFFE8EBED);
  static const green = Color(0xFF45A883);

  @override
  void paint(Canvas canvas, Size size) {
    final scale = math.min(size.width / 600, size.height / 500);
    canvas.save();
    canvas.translate(
        (size.width - 600 * scale) / 2, (size.height - 500 * scale) / 2);
    canvas.scale(scale);
    final cycle = progress * math.pi * 2;
    final paint = Paint()..isAntiAlias = true;
    void rect(double x, double y, double w, double h, Color color,
        [double r = 0]) {
      paint.color = color;
      canvas.drawRRect(
          RRect.fromRectAndRadius(
              Rect.fromLTWH(x, y, w, h), Radius.circular(r)),
          paint);
    }

    void oval(double x, double y, double w, double h, Color color) {
      paint.color = color;
      canvas.drawOval(Rect.fromLTWH(x, y, w, h), paint);
    }

    void line(
        double x, double y, double x2, double y2, Color color, double width) {
      paint
        ..color = color
        ..strokeWidth = width
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(Offset(x, y), Offset(x2, y2), paint);
    }

    void polygon(List<Offset> points, Color color) {
      final path = Path()..moveTo(points.first.dx, points.first.dy);
      for (final point in points.skip(1)) {
        path.lineTo(point.dx, point.dy);
      }
      path.close();
      paint.color = color;
      canvas.drawPath(path, paint);
    }

    void pin(double x, double y, Color color, double phase,
        {bool checked = false}) {
      final bob = math.sin((progress + phase) * math.pi * 2) * 7;
      y += bob;
      final pulse = (progress + phase) % 1;
      canvas.drawCircle(
        Offset(x, y),
        15 + pulse * 16,
        Paint()
          ..color = color.withValues(alpha: .24 * (1 - pulse))
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5,
      );
      // A little squash-and-stretch gives the pins a hand-animated bounce.
      final stretch = 1 + math.sin((progress + phase) * math.pi * 2) * .09;
      canvas.save();
      canvas.translate(x, y);
      canvas.scale(1 / stretch, stretch);
      oval(-14, -15, 28, 28, color);
      polygon([const Offset(-10, 5), const Offset(10, 5), const Offset(0, 24)],
          color);
      if (checked) {
        line(-6, 0, -1, 5, Colors.white, 2.5);
        line(-1, 5, 7, -5, Colors.white, 2.5);
      } else {
        oval(-5, -6, 10, 10, Colors.white);
      }
      canvas.restore();
    }

    void pivot(double x, double y, double angle) {
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(angle);
      canvas.translate(-x, -y);
    }

    void smile(double x, double y) {
      final path = Path()
        ..moveTo(x - 5, y)
        ..quadraticBezierTo(x, y + 6, x + 5, y);
      canvas.drawPath(
          path,
          Paint()
            ..color = slate
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.8
            ..strokeCap = StrokeCap.round);
    }

    void sparkle(double x, double y, double phase) {
      final pulse = .5 + .5 * math.sin(cycle + phase);
      final radius = 3 + pulse * 4;
      final color = blue.withValues(alpha: .2 + pulse * .45);
      line(x - radius, y, x + radius, y, color, 2);
      line(x, y - radius, x, y + radius, color, 2);
    }

    // Ground, distant houses, and street furniture.
    oval(40, 445, 525, 31, grey);
    rect(40, 142, 70, 149, const Color(0xFFCEDFED), 4);
    polygon(
        [const Offset(31, 146), const Offset(75, 110), const Offset(119, 146)],
        const Color(0xFFAAC9E7));
    rect(57, 168, 17, 23, Colors.white, 2);
    rect(82, 168, 17, 23, Colors.white, 2);
    rect(64, 222, 25, 69, const Color(0xFFA4BDD0), 2);
    rect(469, 127, 76, 163, const Color(0xFFD1E2EE), 4);
    polygon(
        [const Offset(460, 131), const Offset(507, 93), const Offset(554, 131)],
        const Color(0xFF9DBDDB));
    for (final x in [482.0, 512.0]) {
      rect(x, 155, 19, 24, Colors.white, 2);
      rect(x, 196, 19, 24, Colors.white, 2);
    }
    line(556, 130, 556, 362, slate, 6);
    line(556, 130, 531, 130, slate, 6);
    oval(517, 130, 26, 9, const Color(0xFFFFD894));
    sparkle(130, 106, 0);
    sparkle(465, 68, 2);
    sparkle(535, 320, 4);
    // Large community board, in the same position as the classroom reference.
    rect(152, 66, 301, 243, darkBlue, 3);
    rect(164, 79, 277, 215, const Color(0xFFF4F7F8));
    rect(175, 90, 255, 27, blue, 3);
    oval(185, 98, 11, 11, Colors.white);
    rect(206, 99, 89, 7, Colors.white, 3);
    rect(363, 99, 55, 7, const Color(0xFFB8CEFF), 3);
    rect(185, 129, 235, 145, const Color(0xFFE1ECDD), 3);
    // Parks, streets, blocks and a river.
    rect(193, 137, 59, 45, const Color(0xFFB6D2AE), 5);
    rect(314, 206, 57, 52, const Color(0xFFB6D2AE), 5);
    line(273, 134, 273, 269, Colors.white, 15);
    line(188, 195, 417, 195, Colors.white, 15);
    line(338, 133, 338, 183, Colors.white, 12);
    line(211, 207, 211, 266, Colors.white, 12);
    line(395, 135, 391, 263, const Color(0xFF9FC8ED), 13);
    rect(288, 145, 28, 24, const Color(0xFFC3CFD7), 2);
    rect(229, 217, 27, 39, const Color(0xFFC3CFD7), 2);
    // A resident's report travels along the map road, with a soft moving halo.
    final reportX = 218 + (1 - math.cos(cycle)) * 82;
    oval(reportX - 9, 186, 18, 18, blue.withValues(alpha: .12));
    oval(reportX - 4, 191, 8, 8, blue);
    pin(238, 156, blue, 0);
    pin(302, 211, const Color(0xFFE99364), .25);
    pin(365, 161, green, .5, checked: true);
    rect(174, 309, 9, 110, slate);
    rect(422, 309, 9, 110, slate);
    // Left resident: blue shirt, smartphone, pointing to the neighborhood map.
    pivot(124, 440, math.sin(cycle) * .022);
    line(115, 315, 104, 438, slate, 24);
    line(137, 315, 153, 438, const Color(0xFF455A64), 23);
    rect(85, 435, 38, 14, blue, 5);
    rect(142, 435, 37, 14, blue, 5);
    polygon([
      const Offset(98, 208),
      const Offset(141, 206),
      const Offset(159, 319),
      const Offset(93, 320)
    ], blue);
    // A distinct shoulder gesture makes the welcome scene visibly come alive.
    pivot(143, 223, (math.sin(cycle) + .22 * math.sin(cycle * 2)) * .12);
    line(143, 223, 179, 246, blue, 23);
    line(179, 246, 219, 206, skin, 16);
    oval(212, 194, 15, 21, skin);
    canvas.restore();
    line(101, 224, 80, 273, blue, 22);
    line(80, 273, 111, 288, skin, 15);
    rect(109, 268, 19, 30, slate, 4);
    rect(113, 273, 11, 17, const Color(0xFFB8D9F2), 2);
    rect(115, 188, 14, 26, skin, 4);
    oval(100, 150, 39, 48, skin);
    oval(94, 142, 42, 25, slate);
    oval(125, 146, 17, 27, slate);
    oval(108, 168, 12, 12, darkBlue);
    oval(124, 168, 12, 12, darkBlue);
    line(118, 173, 125, 173, darkBlue, 2);
    final blink = progress > .43 && progress < .48;
    if (blink) {
      line(111, 174, 116, 174, Colors.white, 1.8);
      line(127, 174, 132, 174, Colors.white, 1.8);
    } else {
      oval(112, 171, 3, 4, Colors.white);
      oval(128, 171, 3, 4, Colors.white);
    }
    smile(120, 185);
    canvas.restore();
    // Right resident looking at a phone.
    pivot(488, 441, math.sin(cycle + math.pi) * .018);
    line(476, 325, 468, 438, slate, 22);
    line(495, 326, 511, 438, const Color(0xFF455A64), 22);
    rect(449, 435, 35, 14, blue, 5);
    rect(501, 435, 35, 14, blue, 5);
    polygon([
      const Offset(464, 227),
      const Offset(504, 225),
      const Offset(518, 328),
      const Offset(452, 329)
    ], blue);
    line(465, 245, 441, 285, blue, 21);
    line(441, 285, 413, 260, skin, 14);
    line(502, 242, 515, 285, blue, 21);
    line(515, 285, 458, 282, skin, 14);
    rect(410, 240, 22, 36, slate, 4);
    rect(414, 245, 14, 23, const Color(0xFFB7D7F1), 2);
    final notificationY = math.sin(cycle + .8) * 5;
    rect(388, 207 + notificationY, 44, 25, Colors.white.withValues(alpha: .85),
        8);
    oval(396, 215 + notificationY, 7, 7, green);
    rect(408, 216 + notificationY, 16, 4, blue, 2);
    rect(479, 209, 13, 24, skin, 4);
    oval(465, 174, 39, 44, skin);
    oval(461, 161, 44, 28, slate);
    oval(491, 175, 18, 36, slate);
    if (progress > .74 && progress < .79) {
      line(473, 194, 478, 194, slate, 1.8);
    } else {
      oval(474, 191, 3, 4, slate);
    }
    smile(479, 203);
    canvas.restore();
    // Repair cone, recycling bin, and a small plant.
    polygon([
      const Offset(225, 441),
      const Offset(244, 393),
      const Offset(264, 441)
    ], const Color(0xFFE99364));
    rect(219, 440, 52, 8, slate, 3);
    rect(235, 416, 18, 7, Colors.white);
    rect(337, 363, 50, 80, darkBlue, 5);
    rect(331, 358, 62, 9, blue, 3);
    line(347, 376, 347, 427, const Color(0xFF759DFF), 3);
    line(361, 376, 361, 427, const Color(0xFF759DFF), 3);
    line(376, 376, 376, 427, const Color(0xFF759DFF), 3);
    oval(341, 440, 10, 10, slate);
    oval(375, 440, 10, 10, slate);
    rect(548, 409, 24, 33, const Color(0xFFBAC6CE), 3);
    pivot(560, 411, math.sin(cycle + .6) * .08);
    line(560, 411, 560, 357, slate, 2);
    oval(544, 357, 15, 33, blue);
    oval(561, 374, 15, 28, darkBlue);
    canvas.restore();
    canvas.restore();
  }

  @override
  bool shouldRepaint(_CommunityPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
