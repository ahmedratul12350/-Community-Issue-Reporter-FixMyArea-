import 'package:flutter/material.dart';
import 'dart:math' as math;
import 'presentation.dart';

/// Visual styling adapted from the Academix reference project.
ThemeData referenceTheme() => ThemeData(
      fontFamily: 'Nunito',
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
        shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(bottom: Radius.circular(22))),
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
        errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: AppColors.coral)),
        focusedErrorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: AppColors.coral, width: 2)),
        errorMaxLines: 3,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: const Color(0xFF305CC4),
          foregroundColor: Colors.white,
          textStyle: const TextStyle(fontFamily: 'LilitaOne', fontSize: 18),
          padding: const EdgeInsets.symmetric(vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          animationDuration: const Duration(milliseconds: 180),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF305CC4),
          foregroundColor: Colors.white,
          textStyle: const TextStyle(fontFamily: 'LilitaOne', fontSize: 18),
          elevation: 0,
          padding: const EdgeInsets.symmetric(vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          animationDuration: const Duration(milliseconds: 180),
        ),
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: const EdgeInsets.only(bottom: 14),
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
            side: const BorderSide(color: Color(0xFFE1EBF8))),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
        titleTextStyle: const TextStyle(
            fontFamily: 'LilitaOne', fontSize: 24, color: AppColors.ink),
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        side: BorderSide.none,
        backgroundColor: const Color(0xFFEAF1FF),
        labelStyle: const TextStyle(
            fontFamily: 'Nunito',
            fontWeight: FontWeight.w700,
            color: AppColors.ink),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.blue,
        side: const BorderSide(color: Color(0xFFCCDBF5)),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      )),
      textTheme: const TextTheme(
        titleLarge: TextStyle(
          fontFamily: 'LilitaOne',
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
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Colors.white,
                Color.alphaBlend(color.withValues(alpha: .065), Colors.white)
              ],
            ),
            borderRadius: BorderRadius.circular(22),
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
                  gradient: LinearGradient(colors: [
                    color.withValues(alpha: .12),
                    color.withValues(alpha: .04)
                  ]),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: MovingMenuIcon(icon: icon, color: color),
              ),
              const SizedBox(height: 10),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 5),
                child: ClashLabel(title, fontSize: 16),
              ),
            ],
          ),
        ),
      ));
}

/// A licensed, locally bundled alternative to proprietary Clash lettering.
class ClashLabel extends StatelessWidget {
  const ClashLabel(this.text, {this.fontSize = 26, this.maxLines, super.key});
  final String text;
  final double fontSize;
  final int? maxLines;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontFamily: 'LilitaOne',
      fontSize: fontSize,
      height: 1.15,
      fontWeight: FontWeight.w400,
      letterSpacing: .1,
    );
    return Stack(
      alignment: Alignment.center,
      children: [
        ExcludeSemantics(
            child: RichText(
          textAlign: TextAlign.center,
          textScaler: MediaQuery.textScalerOf(context),
          maxLines: maxLines,
          overflow:
              maxLines == null ? TextOverflow.clip : TextOverflow.ellipsis,
          text: TextSpan(
              text: text,
              style: style.copyWith(
                foreground: Paint()
                  ..style = PaintingStyle.stroke
                  ..strokeJoin = StrokeJoin.round
                  ..strokeWidth = fontSize * .15
                  ..color = const Color(0xFF182435),
                shadows: const [
                  Shadow(color: Color(0x66202B40), offset: Offset(0, 3))
                ],
              )),
        )),
        Text(text,
            textAlign: TextAlign.center,
            maxLines: maxLines,
            overflow:
                maxLines == null ? TextOverflow.clip : TextOverflow.ellipsis,
            style: style.copyWith(color: Colors.white)),
      ],
    );
  }
}

/// Each destination has a distinct, gentle idle movement.
class MovingMenuIcon extends StatefulWidget {
  const MovingMenuIcon({required this.icon, required this.color, super.key});
  final IconData icon;
  final Color color;
  @override
  State<MovingMenuIcon> createState() => _MovingMenuIconState();
}

class _MovingMenuIconState extends State<MovingMenuIcon>
    with SingleTickerProviderStateMixin {
  late final AnimationController _motion = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2800),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context) ||
        !TickerMode.valuesOf(context).enabled) {
      _motion.stop();
    } else if (!_motion.isAnimating) {
      _motion.repeat();
    }
  }

  @override
  void dispose() {
    _motion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
        child: AnimatedBuilder(
          animation: _motion,
          child: Icon(widget.icon, size: 32, color: widget.color),
          builder: (context, child) {
            final reduced = MediaQuery.disableAnimationsOf(context);
            final wave = reduced ? 0.0 : math.sin(_motion.value * math.pi * 2);
            final icon = widget.icon;
            final bounce =
                icon == Icons.add_location_alt || icon == Icons.person;
            final pulse =
                icon == Icons.thumb_up || icon == Icons.admin_panel_settings;
            return Transform.translate(
              offset: Offset(0, bounce ? -wave.abs() * 4 : wave * 1.5),
              child: Transform.rotate(
                angle: bounce || pulse ? 0 : wave * .10,
                child: Transform.scale(
                    scale: pulse ? 1 + wave * .08 : 1, child: child),
              ),
            );
          },
        ),
      );
}

/// Adds pointer and hover feedback without taking over the child's tap action.
class PressFeedback extends StatefulWidget {
  const PressFeedback({required this.child, super.key});
  final Widget child;

  @override
  State<PressFeedback> createState() => _PressFeedbackState();
}

class AppIconButton extends StatefulWidget {
  const AppIconButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.color,
    super.key,
  });
  final IconData icon;
  final String tooltip;
  final Future<void> Function()? onPressed;
  final Color? color;
  @override
  State<AppIconButton> createState() => _AppIconButtonState();
}

class _AppIconButtonState extends State<AppIconButton> {
  bool _busy = false;
  @override
  Widget build(BuildContext context) => PressFeedback(
          child: IconButton(
        tooltip: widget.tooltip,
        color: widget.color ?? AppColors.blue,
        onPressed: _busy || widget.onPressed == null
            ? null
            : () async {
                setState(() => _busy = true);
                try {
                  await widget.onPressed!();
                } catch (error) {
                  if (mounted)
                    showAppNotice(context, friendlyFailure(error),
                        tone: NoticeTone.error);
                } finally {
                  if (mounted) setState(() => _busy = false);
                }
              },
        icon: AnimatedSwitcher(
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 200),
          transitionBuilder: (child, animation) =>
              ScaleTransition(scale: animation, child: child),
          child: _busy
              ? CityLoader(
                  key: const ValueKey('busy'),
                  size: 24,
                  color: widget.color ?? AppColors.blue)
              : Icon(widget.icon, key: ValueKey(widget.icon)),
        ),
      ));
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
              child: ClashLabel('FixMyArea', fontSize: fontSize, maxLines: 1)),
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
            childAspectRatio: constraints.maxWidth > 800
                ? 1.65
                : textScale > 1.3
                    ? .75
                    : .93,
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
          title: ClashLabel(title, fontSize: 23, maxLines: 1),
          actions: [
            AppIconButton(
              tooltip: 'Logout',
              color: Colors.red,
              onPressed: () async => onLogout(),
              icon: Icons.logout,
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
          AppPanel(
              accent: AppColors.violet,
              child: Column(children: [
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
              ])),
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
