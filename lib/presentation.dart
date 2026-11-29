import 'dart:math' as math;

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

abstract final class AppColors {
  static const ink = Color(0xFF203653);
  static const blue = Color(0xFF407BFF);
  static const violet = Color(0xFF8263E8);
  static const mint = Color(0xFF239E83);
  static const coral = Color(0xFFDF6474);
  static const canvas = Color(0xFFF1F6FF);
}

class AppPanel extends StatelessWidget {
  const AppPanel({
    required this.child,
    this.accent = AppColors.blue,
    this.padding = const EdgeInsets.all(18),
    super.key,
  });
  final Widget child;
  final Color accent;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: padding,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Colors.white,
              Color.alphaBlend(accent.withValues(alpha: .035), Colors.white)
            ],
          ),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: accent.withValues(alpha: .12)),
          boxShadow: const [
            BoxShadow(
                color: Color(0x0C204C87), blurRadius: 24, offset: Offset(0, 8))
          ],
        ),
        child: child,
      );
}

class SectionHeading extends StatelessWidget {
  const SectionHeading({
    required this.title,
    required this.icon,
    this.subtitle,
    super.key,
  });
  final String title;
  final String? subtitle;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.blue.withValues(alpha: .10),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: AppColors.blue, size: 23),
          ),
          const SizedBox(width: 12),
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text(title,
                    style: const TextStyle(
                        fontFamily: 'LilitaOne',
                        fontSize: 22,
                        color: AppColors.ink)),
                if (subtitle != null)
                  Text(subtitle!,
                      style: const TextStyle(
                          fontSize: 13, color: Color(0xFF64748B), height: 1.5)),
              ])),
        ]),
      );
}

enum NoticeTone { info, success, warning, error }

String friendlyFailure(Object? error) {
  if (error is String) {
    final code = error.toLowerCase();
    if (code.contains('permission-denied')) {
      return friendlyFailure(
          FirebaseException(plugin: 'app', code: 'permission-denied'));
    }
    if (code.contains('unavailable') ||
        code.contains('network-request-failed')) {
      return friendlyFailure(
          FirebaseException(plugin: 'app', code: 'unavailable'));
    }
  }
  if (error is FirebaseException) {
    return switch (error.code) {
      'invalid-credential' ||
      'wrong-password' ||
      'user-not-found' =>
        'Those sign-in details did not match. Check your email and password, then try again.',
      'email-already-in-use' =>
        'That email is already registered. Sign in or reset your password.',
      'weak-password' =>
        'Choose a stronger password with at least six characters.',
      'invalid-email' => 'Check the email address and try again.',
      'network-request-failed' ||
      'unavailable' =>
        'We could not connect. Check your internet connection and try again.',
      'permission-denied' =>
        'This action is not allowed for your account. If you added a map pin, try removing it; the project owner may need to update the location rules.',
      'unauthenticated' ||
      'user-token-expired' =>
        'Your session has expired. Please sign in again.',
      'too-many-requests' ||
      'resource-exhausted' =>
        'There have been too many requests. Please wait a little before trying again.',
      'failed-precondition' =>
        'This feature is not ready on the server yet. Please try again later.',
      _ => 'We could not complete that action. Please try again.',
    };
  }
  if (error is StateError) return error.message;
  if (error is ArgumentError && error.message is String)
    return error.message as String;
  return 'Something interrupted that action. Please try again.';
}

class NoticePanel extends StatelessWidget {
  const NoticePanel({
    required this.message,
    this.title,
    this.tone = NoticeTone.info,
    this.onDismiss,
    super.key,
  });
  final String message;
  final String? title;
  final NoticeTone tone;
  final VoidCallback? onDismiss;

  @override
  Widget build(BuildContext context) {
    final color = switch (tone) {
      NoticeTone.success => AppColors.mint,
      NoticeTone.warning => const Color(0xFFAF7318),
      NoticeTone.error => AppColors.coral,
      NoticeTone.info => AppColors.blue,
    };
    final icon = switch (tone) {
      NoticeTone.success => Icons.check_circle_rounded,
      NoticeTone.warning => Icons.lightbulb_rounded,
      NoticeTone.error => Icons.cloud_off_rounded,
      NoticeTone.info => Icons.info_rounded,
    };
    final heading = title ??
        switch (tone) {
          NoticeTone.success => 'You’re all set',
          NoticeTone.warning => 'One small thing',
          NoticeTone.error => 'Let’s try that again',
          NoticeTone.info => 'Good to know',
        };
    return Semantics(
      container: true,
      liveRegion: true,
      child: TweenAnimationBuilder<double>(
        key: ValueKey('$tone:$message'),
        tween: Tween(begin: 0, end: 1),
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
        builder: (context, value, child) => Opacity(
          opacity: value,
          child: Transform.translate(
              offset: Offset(0, 8 * (1 - value)), child: child),
        ),
        child: AppPanel(
          accent: color,
          padding: const EdgeInsets.all(14),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                  color: color.withValues(alpha: .12),
                  borderRadius: BorderRadius.circular(13)),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(width: 10),
            Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  Text(heading,
                      style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                          color: AppColors.ink)),
                  const SizedBox(height: 3),
                  Text(message,
                      style: const TextStyle(
                          color: Color(0xFF536780),
                          fontSize: 13,
                          height: 1.45)),
                ])),
            if (onDismiss != null)
              IconButton(
                tooltip: 'Dismiss message',
                onPressed: onDismiss,
                icon: const Icon(Icons.close_rounded, size: 18),
                constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
                padding: EdgeInsets.zero,
              ),
          ]),
        ),
      ),
    );
  }
}

void showAppNotice(
  BuildContext context,
  String message, {
  NoticeTone tone = NoticeTone.info,
}) {
  final messenger = ScaffoldMessenger.of(context);
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      backgroundColor: Colors.transparent,
      elevation: 0,
      behavior: SnackBarBehavior.floating,
      padding: EdgeInsets.zero,
      margin: const EdgeInsets.all(12),
      duration: Duration(seconds: tone == NoticeTone.error ? 8 : 4),
      content: ConstrainedBox(
        constraints:
            BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * .38),
        child: SingleChildScrollView(
            child: NoticePanel(
          message: message,
          tone: tone,
          onDismiss: () => messenger.hideCurrentSnackBar(),
        )),
      ),
    ));
}

/// A tiny journey through a neighborhood, not a stock spinner.
class CityLoader extends StatefulWidget {
  const CityLoader(
      {this.size = 74, this.label, this.color = AppColors.blue, super.key});
  final double size;
  final String? label;
  final Color color;
  @override
  State<CityLoader> createState() => _CityLoaderState();
}

class _CityLoaderState extends State<CityLoader>
    with SingleTickerProviderStateMixin {
  late final AnimationController _motion = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2200),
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
  Widget build(BuildContext context) {
    final artwork = RepaintBoundary(
      child: AnimatedBuilder(
        animation: _motion,
        builder: (context, _) => CustomPaint(
          size: Size.square(widget.size),
          painter: CityLoaderPainter(_motion.value, widget.color),
        ),
      ),
    );
    return Semantics(
      label: widget.label ?? 'Working, please wait',
      liveRegion: true,
      excludeSemantics: true,
      child: widget.label == null
          ? FittedBox(fit: BoxFit.scaleDown, child: artwork)
          : Column(mainAxisSize: MainAxisSize.min, children: [
              artwork,
              if (widget.label != null) ...[
                const SizedBox(height: 12),
                Text(widget.label!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        color: AppColors.ink, fontWeight: FontWeight.w700)),
              ],
            ]),
    );
  }
}

class CityLoaderPainter extends CustomPainter {
  CityLoaderPainter(this.progress, this.color);
  final double progress;
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 80, size.height / 80);
    final road = Path()
      ..moveTo(11, 60)
      ..cubicTo(9, 20, 69, 77, 68, 26)
      ..cubicTo(68, 5, 18, 10, 20, 37)
      ..cubicTo(21, 47, 10, 48, 11, 60)
      ..close();
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round
      ..color = color.withValues(alpha: .16);
    canvas.drawPath(road, paint);
    final metric = road.computeMetrics().first;
    canvas.drawPath(
        metric.extractPath(0, metric.length * progress),
        paint
          ..color = color.withValues(alpha: .65)
          ..strokeWidth = 3);
    final point =
        metric.getTangentForOffset(metric.length * progress)?.position ??
            const Offset(11, 60);
    canvas.drawCircle(point, 7, Paint()..color = color.withValues(alpha: .15));
    canvas.drawCircle(point, 4, Paint()..color = color);
    for (final center in [
      const Offset(11, 60),
      const Offset(68, 26),
      const Offset(20, 37)
    ]) {
      canvas.drawCircle(center, 3, Paint()..color = color);
    }
    final bob = math.sin(progress * math.pi * 2) * 2;
    final pin = Path()
      ..moveTo(40, 47 + bob)
      ..cubicTo(32, 38 + bob, 29, 35 + bob, 29, 29 + bob)
      ..cubicTo(29, 15 + bob, 51, 15 + bob, 51, 29 + bob)
      ..cubicTo(51, 35 + bob, 48, 38 + bob, 40, 47 + bob)
      ..close();
    canvas.drawPath(pin, Paint()..color = color);
    canvas.drawCircle(Offset(40, 29 + bob), 4, Paint()..color = Colors.white);
    canvas.restore();
  }

  @override
  bool shouldRepaint(CityLoaderPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.color != color;
}

class StateCard extends StatelessWidget {
  const StateCard({
    required this.title,
    required this.message,
    this.icon = Icons.explore_rounded,
    this.action,
    this.onAction,
    this.error = false,
    super.key,
  });
  final String title, message;
  final IconData icon;
  final String? action;
  final VoidCallback? onAction;
  final bool error;
  @override
  Widget build(BuildContext context) => AppPanel(
        accent: error ? AppColors.coral : AppColors.blue,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: (error ? AppColors.coral : AppColors.blue)
                    .withValues(alpha: .10)),
            child: Icon(icon,
                size: 36, color: error ? AppColors.coral : AppColors.blue),
          ),
          const SizedBox(height: 16),
          Text(title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                  fontFamily: 'LilitaOne', fontSize: 24, color: AppColors.ink)),
          const SizedBox(height: 8),
          Text(message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Color(0xFF64748B), height: 1.5)),
          if (action != null && onAction != null) ...[
            const SizedBox(height: 14),
            OutlinedButton.icon(
                onPressed: onAction,
                icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                label: Text(action!)),
          ],
        ]),
      );
}

/// Awaits its action, prevents repeat taps, and always clears its busy state.
class AppActionButton extends StatefulWidget {
  const AppActionButton({
    required this.label,
    required this.onPressed,
    this.icon = Icons.arrow_forward_rounded,
    this.busy = false,
    this.destructive = false,
    super.key,
  });
  final String label;
  final Future<void> Function()? onPressed;
  final IconData icon;
  final bool busy, destructive;
  @override
  State<AppActionButton> createState() => _AppActionButtonState();
}

class _AppActionButtonState extends State<AppActionButton> {
  bool _working = false, _pressed = false;
  Future<void> _run() async {
    if (_working || widget.busy || widget.onPressed == null) return;
    setState(() {
      _working = true;
      _pressed = false;
    });
    try {
      await widget.onPressed!();
    } catch (error) {
      if (mounted)
        showAppNotice(context, friendlyFailure(error), tone: NoticeTone.error);
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final busy = _working || widget.busy;
    final disabled = busy || widget.onPressed == null;
    return Listener(
      onPointerDown: (_) {
        if (!disabled) setState(() => _pressed = true);
      },
      onPointerUp: (_) => setState(() => _pressed = false),
      onPointerCancel: (_) => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed && !MediaQuery.disableAnimationsOf(context) ? .97 : 1,
        duration: const Duration(milliseconds: 140),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            boxShadow: disabled
                ? []
                : [
                    BoxShadow(
                        color: (widget.destructive
                                ? AppColors.coral
                                : AppColors.blue)
                            .withValues(alpha: .22),
                        blurRadius: 16,
                        offset: const Offset(0, 6))
                  ],
          ),
          child: FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: widget.destructive
                  ? const Color(0xFFB7455B)
                  : const Color(0xFF305CC4),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16)),
            ),
            onPressed: disabled ? null : _run,
            child: AnimatedSize(
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 180),
              child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (busy)
                      const CityLoader(size: 25, color: Colors.white)
                    else
                      Icon(widget.icon, size: 21),
                    const SizedBox(width: 10),
                    Flexible(
                        child: Text(widget.label, textAlign: TextAlign.center)),
                  ]),
            ),
          ),
        ),
      ),
    );
  }
}

class AnimatedMeter extends StatelessWidget {
  const AnimatedMeter(
      {required this.value, this.color = AppColors.blue, super.key});
  final double value;
  final Color color;
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: value.clamp(0.0, 1.0)),
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 600),
        curve: Curves.easeOutCubic,
        builder: (context, value, _) => Semantics(
          value: '${(value * 100).round()}%',
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: SizedBox(
                height: 8,
                child: LayoutBuilder(
                  builder: (context, constraints) => Stack(children: [
                    Container(color: color.withValues(alpha: .10)),
                    Container(
                        width: constraints.maxWidth * value,
                        decoration: BoxDecoration(
                            gradient: LinearGradient(colors: [
                          color,
                          Color.lerp(color, Colors.white, .35)!
                        ]))),
                  ]),
                )),
          ),
        ),
      );
}
