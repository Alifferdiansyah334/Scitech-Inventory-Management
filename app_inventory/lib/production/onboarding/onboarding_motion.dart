import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../ui/motion.dart';
import '../../ui/shapes.dart';
import '../../ui/springs.dart';
import '../../ui/theme.dart';

/// Per-slide colour story for the full-bleed upper canvas gradient.
class SlidePalette {
  const SlidePalette({required this.top, required this.bottom, required this.glow});
  final Color top, bottom, glow;

  static SlidePalette lerp(SlidePalette a, SlidePalette b, double t) => SlidePalette(
    top: Color.lerp(a.top, b.top, t)!,
    bottom: Color.lerp(a.bottom, b.bottom, t)!,
    glow: Color.lerp(a.glow, b.glow, t)!,
  );
}

/// Full-bleed animated hero atmosphere for the upper half of onboarding:
/// smoothly cross-fading multi-stop gradient, soft glowing aura orbs, a
/// swipe-coupled morphing expressive shape, drifting micro-particles, and a
/// gently shifting organic wave cut into the lower surface.
class OnboardingAtmosphere extends StatelessWidget {
  const OnboardingAtmosphere({
    required this.palette,
    required this.page,
    required this.baseShape,
    required this.nextShape,
    required this.morph,
    required this.child,
    super.key,
  });

  final SlidePalette palette;
  final double page;
  final ExpressiveShape baseShape, nextShape;
  final double morph;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final still = reducedMotion(context);
    return ClipPath(
      clipper: _WaveClipper(phase: page),
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [palette.top, palette.bottom],
          ),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Top-right soft luminous orb
            Positioned(
              right: -70 - (page % 1) * 18,
              top: -60,
              child: IgnorePointer(
                child: Container(
                  width: 240,
                  height: 240,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [palette.glow.withValues(alpha: .42), palette.glow.withValues(alpha: 0)],
                    ),
                  ),
                ),
              ),
            ),
            // Bottom-left secondary glow
            Positioned(
              left: -80,
              bottom: -20,
              child: IgnorePointer(
                child: Container(
                  width: 220,
                  height: 220,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [Colors.white.withValues(alpha: .16), Colors.white.withValues(alpha: 0)],
                    ),
                  ),
                ),
              ),
            ),
            // Large sculptural morphing shape driven by swipe progress
            Positioned(
              right: -105,
              top: -90,
              child: IgnorePointer(
                child: SizedBox.square(
                  dimension: 270,
                  child: DecoratedBox(
                    decoration: ShapeDecoration(
                      color: Colors.white.withValues(alpha: .07),
                      shape: ExpressiveShapeBorder(
                        baseShape,
                        morphTo: nextShape,
                        morph: morph,
                        rotation: page * .7,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            // Counter-turning shape at bottom left
            Positioned(
              left: -72,
              bottom: -44,
              child: IgnorePointer(
                child: SizedBox.square(
                  dimension: 176,
                  child: DecoratedBox(
                    decoration: ShapeDecoration(
                      color: Colors.white.withValues(alpha: .06),
                      shape: ExpressiveShapeBorder(nextShape, rotation: -page * .55),
                    ),
                  ),
                ),
              ),
            ),
            // Drifting ambient micro-shapes with parallax
            if (!still) _DriftingShapes(page: page),
            child,
          ],
        ),
      ),
    );
  }
}

class _WaveClipper extends CustomClipper<Path> {
  const _WaveClipper({required this.phase});
  final double phase;

  @override
  Path getClip(Size size) {
    final shift = math.sin(phase * math.pi * .65) * 14;
    final h = size.height;
    final w = size.width;
    return Path()
      ..lineTo(0, h - 24)
      ..quadraticBezierTo(w * .28, h + 4 + shift * .4, w * .54, h - 14)
      ..quadraticBezierTo(w * .82, h - 32 - shift * .4, w, h - 10)
      ..lineTo(w, 0)
      ..close();
  }

  @override
  bool shouldReclip(_WaveClipper old) => (old.phase - phase).abs() > .002;
}

class _DriftingShapes extends StatelessWidget {
  const _DriftingShapes({required this.page});
  final double page;

  static const _items = [
    (x: .10, y: .24, size: 12.0, shape: ExpressiveShape.sunny8, speed: 1.0),
    (x: .86, y: .20, size: 14.0, shape: ExpressiveShape.cookie9, speed: -1.1),
    (x: .90, y: .74, size: 11.0, shape: ExpressiveShape.clover4, speed: 1.4),
    (x: .12, y: .78, size: 13.0, shape: ExpressiveShape.flower8, speed: -.85),
    (x: .52, y: .14, size: 9.0, shape: ExpressiveShape.gem, speed: .7),
  ];

  @override
  Widget build(BuildContext context) => Positioned.fill(
    child: IgnorePointer(
      child: LayoutBuilder(
        builder: (context, box) => Ambient(
          period: const Duration(seconds: 20),
          builder: (context, t, _) => Stack(
            children: [
              for (final (i, s) in _items.indexed)
                Positioned(
                  left: box.maxWidth * s.x + math.sin(t * 2 * math.pi + i * 1.3) * 7 - page * 10 * s.speed,
                  top: box.maxHeight * s.y + math.cos(t * 2 * math.pi + i * 1.1) * 7,
                  child: SizedBox.square(
                    dimension: s.size,
                    child: DecoratedBox(
                      decoration: ShapeDecoration(
                        color: Colors.white.withValues(alpha: .16),
                        shape: ExpressiveShapeBorder(s.shape, rotation: t * 2 * math.pi * s.speed),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Sleek 5-segment story-style top progress bar coupled smoothly to [page].
class OnboardingProgressBars extends StatelessWidget {
  const OnboardingProgressBars({required this.count, required this.page, super.key});
  final int count;
  final double page;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      for (var i = 0; i < count; i++) ...[
        if (i > 0) const SizedBox(width: 5),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: SizedBox(
              height: 4,
              child: LayoutBuilder(
                builder: (context, box) {
                  final fill = (page - i + 1).clamp(0.0, 1.0);
                  return Stack(
                    fit: StackFit.expand,
                    children: [
                      ColoredBox(color: Colors.white.withValues(alpha: .22)),
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: Container(
                          width: box.maxWidth * fill,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(99),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ],
    ],
  );
}

/// Morphing expressive step indicator dots that can also be tapped to jump.
class OnboardingShapeDots extends StatelessWidget {
  const OnboardingShapeDots({
    required this.shapes,
    required this.page,
    required this.current,
    required this.onSelect,
    super.key,
  });

  final List<ExpressiveShape> shapes;
  final double page;
  final int current;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colors;
    return Semantics(
      label: 'Halaman ${current + 1} dari ${shapes.length}',
      child: SizedBox(
        height: 28,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < shapes.length; i++)
              () {
                final focus = (1.0 - (page - i).abs()).clamp(0.0, 1.0);
                final size = 9.0 + 13.0 * focus;
                return Semantics(
                  button: true,
                  selected: i == current,
                  label: 'Ke halaman ${i + 1}',
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => onSelect(i),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                      child: SizedBox.square(
                        dimension: size,
                        child: DecoratedBox(
                          decoration: ShapeDecoration(
                            color: Color.lerp(scheme.outlineVariant, scheme.primary, focus),
                            shape: ExpressiveShapeBorder(
                              ExpressiveShape.circle,
                              morphTo: shapes[i],
                              morph: focus,
                              rotation: focus * math.pi / 3,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }(),
          ],
        ),
      ),
    );
  }
}

/// Tactile bottom CTA that draws an animated circular progress ring around
/// "Lanjut" on slides 1–4 and morphs smoothly into a wide celebratory
/// "Mulai sekarang" pill on slide 5.
class OnboardingProgressCta extends StatelessWidget {
  const OnboardingProgressCta({
    required this.progress,
    required this.isLast,
    required this.onPressed,
    this.buttonKey,
    super.key,
  });

  final double progress;
  final bool isLast;
  final VoidCallback onPressed;
  final GlobalKey? buttonKey;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colors;
    final still = reducedMotion(context);
    return PressSpring(
      scale: .95,
      squash: .05,
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: progress.clamp(0.0, 1.0)),
        duration: still ? Duration.zero : const Duration(milliseconds: 360),
        curve: Curves.easeOutCubic,
        builder: (context, arc, _) => AnimatedContainer(
          key: buttonKey,
          duration: still ? Duration.zero : const Duration(milliseconds: 300),
          curve: Curves.easeOutCubic,
          height: 58,
          decoration: BoxDecoration(
            color: scheme.primary,
            borderRadius: BorderRadius.circular(29),
            boxShadow: [
              BoxShadow(
                color: scheme.primary.withValues(alpha: .32),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onPressed,
              child: Padding(
                padding: EdgeInsets.fromLTRB(isLast ? 22 : 20, 6, 8, 6),
                child: Row(
                  children: [
                    const SizedBox(width: 44),
                    Expanded(
                      child: AnimatedSwitcher(
                        duration: still ? Duration.zero : const Duration(milliseconds: 220),
                        child: Text(
                          isLast ? 'Mulai sekarang' : 'Lanjut',
                          key: ValueKey(isLast),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: context.text.labelLarge?.copyWith(
                            color: scheme.onPrimary,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox.square(
                      dimension: 44,
                      child: CustomPaint(
                        painter: _RingPainter(
                          progress: arc,
                          color: scheme.onPrimary,
                          track: scheme.onPrimary.withValues(alpha: .22),
                        ),
                        child: Center(
                          child: Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: scheme.onPrimary.withValues(alpha: .16),
                              shape: BoxShape.circle,
                            ),
                            child: AnimatedSwitcher(
                              duration: still ? Duration.zero : const Duration(milliseconds: 220),
                              transitionBuilder: (child, anim) => ScaleTransition(scale: anim, child: child),
                              child: Icon(
                                isLast ? Icons.rocket_launch_rounded : Icons.arrow_forward_rounded,
                                key: ValueKey(isLast),
                                size: 19,
                                color: scheme.onPrimary,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  const _RingPainter({required this.progress, required this.color, required this.track});
  final double progress;
  final Color color, track;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide / 2 - 2;
    final trackPaint = Paint()
      ..color = track
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4;
    canvas.drawCircle(center, radius, trackPaint);

    final activePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 2.6;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      math.pi * 2 * progress.clamp(0.0, 1.0),
      false,
      activePaint,
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      (old.progress - progress).abs() > .001 || old.color != color || old.track != track;
}

/// Staggered spring entrance animation (fade + slight upward spring slide) for
/// onboarding narrative pieces when arriving on a new page.
class OnboardingEntrance extends StatefulWidget {
  const OnboardingEntrance({required this.child, this.delay = Duration.zero, this.offsetY = 18, super.key});
  final Widget child;
  final Duration delay;
  final double offsetY;

  @override
  State<OnboardingEntrance> createState() => _OnboardingEntranceState();
}

class _OnboardingEntranceState extends State<OnboardingEntrance> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 420));
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (reducedMotion(context)) {
      _c.value = 1;
      return;
    }
    if (widget.delay == Duration.zero) {
      _c.forward();
    } else {
      Future<void>.delayed(widget.delay, () {
        if (mounted) _c.forward();
      });
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (reducedMotion(context)) return widget.child;
    return AnimatedBuilder(
      animation: _c,
      builder: (context, child) {
        final t = Curves.easeOutCubic.transform(_c.value);
        return Opacity(
          opacity: t.clamp(0.0, 1.0),
          child: Transform.translate(offset: Offset(0, (1 - t) * widget.offsetY), child: child),
        );
      },
      child: widget.child,
    );
  }
}
