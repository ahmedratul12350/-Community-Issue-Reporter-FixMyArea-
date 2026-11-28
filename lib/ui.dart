import 'package:flutter/material.dart';

/// Visual styling adapted from the Academix reference project.
ThemeData referenceTheme() => ThemeData(
      fontFamily: 'Poppins',
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: Colors.blue.shade50,
      ),
      scaffoldBackgroundColor: Colors.blue.shade50,
      appBarTheme: AppBarTheme(
        centerTitle: true,
        backgroundColor: Colors.blue.shade200,
        foregroundColor: Colors.black,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        hintStyle: const TextStyle(color: Colors.grey),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFD0DFF0)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Colors.blue, width: 2),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: const Color(0xFF407BFF),
          foregroundColor: Colors.white,
          textStyle: const TextStyle(
              fontFamily: 'Poppins', fontWeight: FontWeight.w600),
          padding: const EdgeInsets.symmetric(vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          animationDuration: const Duration(milliseconds: 180),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF407BFF),
          foregroundColor: Colors.white,
          textStyle: const TextStyle(
              fontFamily: 'Poppins', fontWeight: FontWeight.w600),
          elevation: 0,
          padding: const EdgeInsets.symmetric(vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          animationDuration: const Duration(milliseconds: 180),
        ),
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 3,
        margin: const EdgeInsets.only(bottom: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      textTheme: const TextTheme(
        titleLarge: TextStyle(
          fontSize: 24,
          fontWeight: FontWeight.w600,
          color: Colors.black,
        ),
        labelMedium: TextStyle(fontSize: 15, color: Colors.black54),
      ),
    );

class MenuCard extends StatelessWidget {
  const MenuCard({
    required this.icon,
    required this.title,
    required this.color,
    required this.onTap,
    super.key,
  });

  final IconData icon;
  final String title;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => PressFeedback(
          child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            boxShadow: const [
              BoxShadow(
                color: Color(0x142D5C91),
                blurRadius: 20,
                offset: Offset(0, 6),
              )
            ],
            border: Border.all(color: const Color(0xFFE1EBF8)),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: .10),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Icon(icon, size: 32, color: color),
              ),
              const SizedBox(height: 10),
              Text(
                title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.grey.shade800,
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ));
}

/// Adds pointer and hover feedback without taking over the child's tap action.
class PressFeedback extends StatefulWidget {
  const PressFeedback({required this.child, super.key});
  final Widget child;

  @override
  State<PressFeedback> createState() => _PressFeedbackState();
}

class _PressFeedbackState extends State<PressFeedback> {
  bool _pressed = false, _hovered = false;

  @override
  Widget build(BuildContext context) => MouseRegion(
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() {
          _hovered = false;
          _pressed = false;
        }),
        child: Listener(
          onPointerDown: (_) => setState(() => _pressed = true),
          onPointerUp: (_) => setState(() => _pressed = false),
          onPointerCancel: (_) => setState(() => _pressed = false),
          child: AnimatedScale(
            scale: MediaQuery.disableAnimationsOf(context)
                ? 1
                : _pressed
                    ? .96
                    : _hovered
                        ? 1.015
                        : 1,
            duration: const Duration(milliseconds: 160),
            curve: Curves.easeOutCubic,
            child: widget.child,
          ),
        ),
      );
}

class Entrance extends StatelessWidget {
  const Entrance({required this.child, this.index = 0, super.key});
  final Widget child;
  final int index;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 380 + index * 70),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) => Opacity(
        opacity: value,
        child: Transform.translate(
            offset: Offset(0, 18 * (1 - value)), child: child),
      ),
      child: child,
    );
  }
}

class AppBrand extends StatelessWidget {
  const AppBrand({this.size = 36, this.fontSize = 23, super.key});
  final double size, fontSize;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(size * .26),
            child: Image.asset('assets/images/app_logo.png',
                width: size, height: size, excludeFromSemantics: true),
          ),
          const SizedBox(width: 10),
          Flexible(
              child: Text('FixMyArea',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: fontSize,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -.7,
                      color: const Color(0xFF173451)))),
        ],
      );
}

/// Keep the reference grid on desktop, with readable cards on small phones.
class CommunityMenuGrid extends StatelessWidget {
  const CommunityMenuGrid({required this.children, super.key});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, constraints) {
          final textScale = MediaQuery.textScalerOf(context).scale(15) / 15;
          final columns = constraints.maxWidth / textScale < 370 ? 2 : 3;
          return GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: columns,
            crossAxisSpacing: 15,
            mainAxisSpacing: 15,
            childAspectRatio: textScale > 1.3 ? .75 : .93,
            children: [
              for (var i = 0; i < children.length; i++)
                Entrance(index: i, child: children[i]),
            ],
          );
        },
      );
}

class FeaturePage extends StatelessWidget {
  const FeaturePage({
    required this.title,
    required this.child,
    required this.onLogout,
    super.key,
  });

  final String title;
  final Widget child;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: Text(title),
          actions: [
            IconButton(
              tooltip: 'Logout',
              color: Colors.red,
              onPressed: onLogout,
              icon: const Icon(Icons.logout),
            ),
          ],
        ),
        body: child,
      );
}

class AboutContent extends StatelessWidget {
  const AboutContent({super.key});

  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Center(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: Image.asset('assets/images/app_logo.png',
                  width: 100, height: 100),
            ),
          ),
          const SizedBox(height: 15),
          const Text(
            'FixMyArea',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 5),
          const Text(
            'Report · Support · Resolve',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey),
          ),
          const SizedBox(height: 25),
          Text('About App', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 10),
          const Text(
            'FixMyArea connects residents to a better neighborhood. Report local '
            'problems, support issues with upvotes, and follow progress through '
            'comments and status updates.',
            style: TextStyle(height: 1.5),
          ),
          const SizedBox(height: 25),
          Text('Features', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 10),
          for (final feature in [
            'Community issue reporting',
            'Anonymous reports and private ownership',
            'Upvotes and community discussions',
            'Status history and reopen requests',
            'Administrator dashboard and priorities',
          ])
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.check_circle, color: Colors.blue),
              title: Text(feature),
            ),
          const Divider(),
          const Text(
            'UI adapted from Academix by Shishir707 and contributors.\n'
            'Reference: Flutter_CSC464_Flutter_Final_Project-Group10-Section2-P005\n'
            'Built with Flutter and Firebase.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey, height: 1.5),
          ),
        ],
      );
}
