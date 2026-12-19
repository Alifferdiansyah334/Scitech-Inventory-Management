import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/appearance.dart';
import '../../core/brand.dart';
import '../../ui/brand_mark.dart';
import '../../ui/components.dart';
import '../../ui/motion.dart';
import '../../ui/physics.dart';
import '../../ui/playground.dart';
import '../../ui/progress.dart';
import '../../ui/shapes.dart';
import '../../ui/springs.dart';
import '../../ui/theme.dart';
import '../../ui/tokens.dart';
import '../auth/fling_spin.dart';
import '../home/inventory_jar.dart';

/// Frosted glass interactive hint / live-feedback pill sitting below each stage.
class _GlassFeedbackPill extends StatelessWidget {
  const _GlassFeedbackPill({required this.icon, required this.text, this.active = false});
  final IconData icon;
  final String text;
  final bool active;

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: reducedMotion(context) ? Duration.zero : const Duration(milliseconds: 220),
    transitionBuilder: (child, anim) => FadeTransition(
      opacity: anim,
      child: ScaleTransition(scale: Tween(begin: .94, end: 1.0).animate(anim), child: child),
    ),
    child: Container(
      key: ValueKey('$active-$text'),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
      decoration: BoxDecoration(
        color: active ? Colors.white : Colors.white.withValues(alpha: .16),
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: Colors.white.withValues(alpha: active ? .9 : .28)),
        boxShadow: active
            ? [BoxShadow(color: Colors.black.withValues(alpha: .16), blurRadius: 12, offset: const Offset(0, 4))]
            : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: active ? const Color(0xFF0F2C59) : Colors.white),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.text.labelMedium?.copyWith(
                color: active ? const Color(0xFF0F2C59) : Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

// ============================================================================
// Page 1: Luminous Pulsing Orbit Hub (Drag/Spin + Tap Spotlight + Ripple)
// ============================================================================

const _orbitItems = [
  (name: 'Kamera', note: 'Kamera · 4 unit siap liputan', icon: Icons.photo_camera_outlined),
  (name: 'Drone', note: 'Drone · 2 unit terkalibrasi', icon: Icons.flight_outlined),
  (name: 'Audio', note: 'Audio · 6 set mic & recorder', icon: Icons.mic_none_rounded),
  (name: 'Proyektor', note: 'Proyektor · 3 unit ruang rapat', icon: Icons.videocam_outlined),
  (name: 'Perkakas', note: 'Perkakas · 5 kotak alat lengkap', icon: Icons.handyman_outlined),
];

/// Page 1 interactive stage: glowing SIMS prism hub emitting gentle radar
/// pulses, surrounded by flickable [FlingSpin] equipment categories. Tapping
/// any badge or the hub bursts expressive shapes and focuses its live info pill.
class WelcomeOrbitStage extends StatefulWidget {
  const WelcomeOrbitStage({super.key});

  @override
  State<WelcomeOrbitStage> createState() => _WelcomeOrbitStageState();
}

class _WelcomeOrbitStageState extends State<WelcomeOrbitStage> with SingleTickerProviderStateMixin {
  late final _pulse = AnimationController.unbounded(vsync: this);
  final _centerKey = GlobalKey();
  int _selected = -1;

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  void _selectCategory(int index) {
    HapticFeedback.selectionClick();
    setState(() => _selected = index);
    if (!reducedMotion(context)) {
      _pulse.value = 0;
      springTo(_pulse, 1, AppSprings.bouncy, velocity: 4.5);
    }
  }

  void _burstHub() {
    HapticFeedback.mediumImpact();
    final ctx = _centerKey.currentContext;
    if (ctx != null && !reducedMotion(context)) {
      ShapeBurst.show(
        context,
        origin: ShapeBurst.centerOf(ctx),
        count: 16,
        colors: const [Colors.white, Color(0xFF93C5FD), Color(0xFF60A5FA), Color(0xFF34D399)],
      );
      _pulse.value = 0;
      springTo(_pulse, 1, AppSprings.bouncy, velocity: 5.5);
    }
    setState(() => _selected = (_selected + 1) % _orbitItems.length);
  }

  @override
  Widget build(BuildContext context) {
    final still = reducedMotion(context);
    return LayoutBuilder(
      builder: (context, box) {
        final size = math.min(box.maxWidth, 232.0).clamp(168.0, 232.0);
        final r = size * .37;
        return Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox.square(
              dimension: size,
              child: Ambient(
                period: const Duration(seconds: 24),
                builder: (context, t, _) => AnimatedBuilder(
                  animation: _pulse,
                  builder: (context, _) {
                    final kick = math.sin(_pulse.value.clamp(0.0, 1.0) * math.pi);
                    final ripple = still ? .45 : (t * 4) % 1.0;
                    return Stack(
                      clipBehavior: Clip.none,
                      alignment: Alignment.center,
                      children: [
                        // Breathing radar pulse ring
                        Opacity(
                          opacity: ((1 - ripple) * .35).clamp(0.0, 1.0),
                          child: SizedBox.square(
                            dimension: size * (.46 + ripple * .52),
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(color: Colors.white, width: 1.5),
                              ),
                            ),
                          ),
                        ),
                        // Orbit track ring
                        SizedBox.square(
                          dimension: r * 2,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white.withValues(alpha: .26), width: 1.5),
                            ),
                          ),
                        ),
                        // Inner halo glow
                        SizedBox.square(
                          dimension: r * 1.28,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: RadialGradient(
                                colors: [Colors.white.withValues(alpha: .16), Colors.white.withValues(alpha: 0)],
                              ),
                            ),
                          ),
                        ),
                        // Flickable / spinnable category orbit
                        FlingSpin(
                          child: SizedBox.square(
                            dimension: size,
                            child: Stack(
                              clipBehavior: Clip.none,
                              children: [
                                for (var i = 0; i < _orbitItems.length; i++)
                                  () {
                                    final a = -math.pi / 2 + 2 * math.pi * (t + i / _orbitItems.length);
                                    final focused = i == _selected;
                                    final badgeSize = size * (focused ? .27 : .21);
                                    final dx = size / 2 + math.cos(a) * r - badgeSize / 2;
                                    final dy = size / 2 + math.sin(a) * r - badgeSize / 2;
                                    return Positioned(
                                      left: dx,
                                      top: dy,
                                      child: GestureDetector(
                                        onTap: () => _selectCategory(i),
                                        child: AnimatedScale(
                                          duration: still ? Duration.zero : fastSpatialCurve.duration,
                                          curve: fastSpatialCurve,
                                          scale: focused ? 1.15 : 1.0,
                                          child: Container(
                                            width: badgeSize,
                                            height: badgeSize,
                                            decoration: focused
                                                ? BoxDecoration(
                                                    shape: BoxShape.circle,
                                                    boxShadow: [
                                                      BoxShadow(
                                                        color: Colors.white.withValues(alpha: .42),
                                                        blurRadius: 14,
                                                      ),
                                                    ],
                                                  )
                                                : null,
                                            child: FittedBox(
                                              child: ShapeIcon.category(_orbitItems[i].name, size: 46),
                                            ),
                                          ),
                                        ),
                                      ),
                                    );
                                  }(),
                              ],
                            ),
                          ),
                        ),
                        // Centre interactive glowing SIMS hub
                        GestureDetector(
                          onTap: _burstHub,
                          child: Transform.scale(
                            scale: 1 + kick * .12,
                            child: SizedBox.square(
                              key: _centerKey,
                              dimension: size * .41,
                              child: DecoratedBox(
                                decoration: ShapeDecoration(
                                  color: const Color(simsNightRaisedArgb),
                                  shape: ExpressiveShapeBorder(
                                    ExpressiveShape.cookie12,
                                    rotation: t * math.pi / 2,
                                  ),
                                  shadows: [
                                    BoxShadow(
                                      color: const Color(0xFF3B82F6).withValues(alpha: .45),
                                      blurRadius: 22,
                                      spreadRadius: 1,
                                    ),
                                  ],
                                ),
                                child: Center(child: BrandMark(size: size * .24, glow: true)),
                              ),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
            const SizedBox(height: 12),
            _GlassFeedbackPill(
              icon: _selected < 0 ? Icons.touch_app_rounded : _orbitItems[_selected].icon,
              text: _selected < 0 ? 'Putar orbit atau ketuk ikon' : _orbitItems[_selected].note,
              active: _selected >= 0,
            ),
          ],
        );
      },
    );
  }
}

// ============================================================================
// Page 2: Frosted Glass Physics BallPit Crate + Live Stock Inspector
// ============================================================================

const _crateStock = [
  (name: 'Kamera', ready: 4, total: 5),
  (name: 'Drone', ready: 2, total: 2),
  (name: 'Audio', ready: 6, total: 8),
  (name: 'Proyektor', ready: 3, total: 4),
  (name: 'Perkakas', ready: 5, total: 6),
  (name: 'Lensa', ready: 3, total: 4),
];

/// Page 2 interactive stage: glossy glass physics crate with live pulsing stock
/// badge, wobbling shake button, real throwable [BallPit] balls, and a pop-in
/// stock meter whenever a ball is tapped.
class CratePhysicsStage extends StatefulWidget {
  const CratePhysicsStage({super.key});

  @override
  State<CratePhysicsStage> createState() => _CratePhysicsStageState();
}

class _CratePhysicsStageState extends State<CratePhysicsStage> with SingleTickerProviderStateMixin {
  final _shake = ValueNotifier<int>(0);
  final _crateKey = GlobalKey();
  late final _wobble = AnimationController(vsync: this, duration: const Duration(milliseconds: 380));
  late List<PitBall> _balls;
  bool _built = false;
  ({String name, int ready, int total})? _inspected;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_built) return;
    _built = true;
    _balls = [
      for (final (i, item) in _crateStock.indexed)
        PitBall(
          radius: i.isEven ? 24 : 22,
          label: '${item.name}, ${item.ready} unit siap',
          onTap: () => _inspect(item),
          child: InventoryCrate.ball(Colors.white, item.name),
        ),
    ];
  }

  void _inspect(({String name, int ready, int total}) item) {
    HapticFeedback.lightImpact();
    setState(() => _inspected = item);
    final ctx = _crateKey.currentContext;
    if (ctx != null && !reducedMotion(context)) {
      ShapeBurst.show(
        context,
        origin: ShapeBurst.centerOf(ctx),
        count: 12,
        colors: const [Colors.white, Color(0xFF6EE7B7), Color(0xFF38BDF8)],
      );
    }
  }

  void _doShake() {
    HapticFeedback.mediumImpact();
    _shake.value++;
    if (!reducedMotion(context)) {
      _wobble.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _shake.dispose();
    _wobble.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final still = reducedMotion(context);
    return LayoutBuilder(
      builder: (context, box) {
        final crateWidth = math.min(box.maxWidth, 304.0);
        return Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedBuilder(
              animation: _wobble,
              builder: (context, child) {
                final angle = still ? 0.0 : math.sin(_wobble.value * math.pi * 4) * (1 - _wobble.value) * .05;
                return Transform.rotate(angle: angle, child: child);
              },
              child: SizedBox(
                key: _crateKey,
                width: crateWidth,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Live stock badge + Shake button
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      runAlignment: WrapAlignment.center,
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: .16),
                            borderRadius: BorderRadius.circular(99),
                            border: Border.all(color: Colors.white.withValues(alpha: .26)),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 8,
                                height: 8,
                                decoration: const BoxDecoration(
                                  color: Color(0xFF4ADE80),
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 6),
                              CountUp(
                                23,
                                style: context.text.labelSmall?.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                  fontFeatures: tabular,
                                ),
                              ),
                              Text(
                                ' unit siap',
                                style: context.text.labelSmall?.copyWith(
                                  color: Colors.white.withValues(alpha: .92),
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        PressSpring(
                          scale: .93,
                          child: Material(
                            color: Colors.white,
                            shape: const StadiumBorder(),
                            clipBehavior: Clip.antiAlias,
                            child: InkWell(
                              onTap: _doShake,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(Icons.vibration_rounded, size: 14, color: Color(0xFF0F2C59)),
                                    const SizedBox(width: 5),
                                    Text(
                                      'Kocok rak',
                                      style: context.text.labelSmall?.copyWith(
                                        color: const Color(0xFF0F2C59),
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    // Frosted glass crate with BallPit
                    Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Colors.white.withValues(alpha: .18), Colors.white.withValues(alpha: .08)],
                        ),
                        borderRadius: BorderRadius.circular(28),
                        border: Border.all(color: Colors.white.withValues(alpha: .36), width: 1.6),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: .16),
                            blurRadius: 20,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Stack(
                        children: [
                          // Subtle glass shelf guide lines
                          Positioned(
                            left: 16,
                            right: 16,
                            top: 56,
                            child: Divider(height: 1, color: Colors.white.withValues(alpha: .14)),
                          ),
                          Positioned(
                            left: 16,
                            right: 16,
                            top: 112,
                            child: Divider(height: 1, color: Colors.white.withValues(alpha: .14)),
                          ),
                          BallPit(
                            balls: _balls,
                            height: 158,
                            shakeOnEmptyTap: true,
                            shakeTrigger: _shake,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            if (_inspected != null)
              _GlassFeedbackPill(
                icon: Icons.check_circle_rounded,
                text: '${_inspected!.name} · ${_inspected!.ready}/${_inspected!.total} unit tersedia',
                active: true,
              )
            else
              const _GlassFeedbackPill(
                icon: Icons.sports_baseball_outlined,
                text: 'Lempar bola atau ketuk untuk cek stok',
              ),
          ],
        );
      },
    );
  }
}

// ============================================================================
// Page 3: Layered Interactive Loan Request Card (Stepper + Duration + WA + Send)
// ============================================================================

/// Page 3 interactive stage: realistic floating loan request card with rolling
/// quantity counter, duration pills, wavy progress indicator, interactive WA
/// notification toggle, and celebratory send simulation.
class QuickBorrowStage extends StatefulWidget {
  const QuickBorrowStage({super.key});

  @override
  State<QuickBorrowStage> createState() => _QuickBorrowStageState();
}

class _QuickBorrowStageState extends State<QuickBorrowStage> {
  static const _durations = [1, 3, 7];
  int _qty = 1;
  int _days = 3;
  bool _waNotify = true;
  bool _sent = false;
  final _btnKey = GlobalKey();

  void _stepQty(int delta) {
    final next = (_qty + delta).clamp(1, 3);
    if (next == _qty) return;
    HapticFeedback.selectionClick();
    setState(() {
      _qty = next;
      _sent = false;
    });
  }

  void _pickDays(int d) {
    if (d == _days) return;
    HapticFeedback.selectionClick();
    setState(() {
      _days = d;
      _sent = false;
    });
  }

  void _toggleWa() {
    HapticFeedback.selectionClick();
    setState(() {
      _waNotify = !_waNotify;
      _sent = false;
    });
  }

  void _simulateSubmit() {
    HapticFeedback.mediumImpact();
    setState(() => _sent = !_sent);
    final ctx = _btnKey.currentContext;
    if (_sent && ctx != null && !reducedMotion(context)) {
      ShapeBurst.show(
        context,
        origin: ShapeBurst.centerOf(ctx),
        count: 16,
        colors: const [Color(0xFF4ADE80), Color(0xFF60A5FA), Color(0xFFFBBF24), Colors.white],
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = context.colors;
    final still = reducedMotion(context);
    final progress = (_days / 7).clamp(.18, 1.0);
    return LayoutBuilder(
      builder: (context, box) => Column(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: math.min(box.maxWidth, 322)),
            child: TiltOnTouch(
              maxAngle: .035,
              child: Container(
                decoration: BoxDecoration(
                  color: AppColors.card,
                  borderRadius: BorderRadius.circular(28),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: .22),
                      blurRadius: 24,
                      offset: const Offset(0, 12),
                    ),
                  ],
                ),
                clipBehavior: Clip.antiAlias,
                child: Padding(
                  padding: const EdgeInsets.all(15),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Item row + animated rolling quantity stepper
                      Row(
                        children: [
                          ShapeIcon.category('Kamera', size: 42),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Sony A7 IV Kit',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: context.text.titleSmall?.copyWith(color: AppColors.ink),
                                ),
                                Text(
                                  'Kamera · 4 unit siap',
                                  style: context.text.labelSmall?.copyWith(color: AppColors.muted),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            decoration: BoxDecoration(
                              color: AppColors.low,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _MiniStepBtn(icon: Icons.remove_rounded, enabled: _qty > 1, onTap: () => _stepQty(-1)),
                                SizedBox(
                                  width: 24,
                                  child: AnimatedSwitcher(
                                    duration: still ? Duration.zero : const Duration(milliseconds: 180),
                                    transitionBuilder: (child, anim) => ScaleTransition(scale: anim, child: child),
                                    child: Text(
                                      '$_qty',
                                      key: ValueKey(_qty),
                                      textAlign: TextAlign.center,
                                      style: context.text.titleSmall?.copyWith(
                                        color: AppColors.ink,
                                        fontFeatures: tabular,
                                      ),
                                    ),
                                  ),
                                ),
                                _MiniStepBtn(icon: Icons.add_rounded, enabled: _qty < 3, onTap: () => _stepQty(1)),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 11),
                      // Duration pills + WhatsApp chip
                      Row(
                        children: [
                          for (final (i, d) in _durations.indexed) ...[
                            if (i > 0) const SizedBox(width: 6),
                            Expanded(
                              child: PressSpring(
                                scale: .95,
                                child: AnimatedContainer(
                                  duration: still ? Duration.zero : const Duration(milliseconds: 200),
                                  decoration: BoxDecoration(
                                    color: _days == d ? scheme.primary : AppColors.low,
                                    borderRadius: BorderRadius.circular(13),
                                  ),
                                  clipBehavior: Clip.antiAlias,
                                  child: Material(
                                    color: Colors.transparent,
                                    child: InkWell(
                                      onTap: () => _pickDays(d),
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(vertical: 7),
                                        child: Text(
                                          '$d hari',
                                          textAlign: TextAlign.center,
                                          style: context.text.labelMedium?.copyWith(
                                            color: _days == d ? scheme.onPrimary : AppColors.ink,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                          const SizedBox(width: 6),
                          // Interactive WA toggle badge
                          PressSpring(
                            scale: .93,
                            child: Tooltip(
                              message: 'Notifikasi WhatsApp admin',
                              child: AnimatedContainer(
                                duration: still ? Duration.zero : const Duration(milliseconds: 200),
                                decoration: BoxDecoration(
                                  color: _waNotify ? AppColors.okContainer : AppColors.low,
                                  borderRadius: BorderRadius.circular(13),
                                ),
                                clipBehavior: Clip.antiAlias,
                                child: Material(
                                  color: Colors.transparent,
                                  child: InkWell(
                                    onTap: _toggleWa,
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                                      child: Icon(
                                        Icons.chat_rounded,
                                        size: 17,
                                        color: _waNotify ? AppColors.onOkContainer : AppColors.muted,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      // Wavy progress indicator reacting to duration
                      TweenAnimationBuilder<double>(
                        tween: Tween(end: progress),
                        duration: still ? Duration.zero : const Duration(milliseconds: 300),
                        curve: Curves.easeOutCubic,
                        builder: (context, v, _) => WavyLinearProgress(
                          value: v,
                          height: 10,
                          color: _sent ? AppColors.ok : scheme.primary,
                          trackColor: scheme.secondaryContainer,
                        ),
                      ),
                      const SizedBox(height: 11),
                      // Simulate send button with animated stamp state
                      PressSpring(
                        scale: .96,
                        child: AnimatedContainer(
                          key: _btnKey,
                          duration: still ? Duration.zero : const Duration(milliseconds: 240),
                          decoration: BoxDecoration(
                            color: _sent ? AppColors.okContainer : scheme.secondaryContainer,
                            borderRadius: BorderRadius.circular(99),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: Material(
                            color: Colors.transparent,
                            child: InkWell(
                              onTap: _simulateSubmit,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      _sent ? Icons.check_circle_rounded : Icons.send_rounded,
                                      size: 16,
                                      color: _sent ? AppColors.onOkContainer : scheme.onSecondaryContainer,
                                    ),
                                    const SizedBox(width: 8),
                                    Flexible(
                                      child: Text(
                                        _sent
                                            ? 'Pengajuan $_qty unit ($_days hr) terkirim!'
                                            : 'Coba ajukan $_qty unit · $_days hari',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: context.text.labelLarge?.copyWith(
                                          fontSize: 13,
                                          color: _sent ? AppColors.onOkContainer : scheme.onSecondaryContainer,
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
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          _GlassFeedbackPill(
            icon: _sent ? Icons.verified_rounded : Icons.tune_rounded,
            text: _sent
                ? (_waNotify ? 'Terkirim + siap kirim pesan WA ke admin' : 'Pengajuan tercatat tanpa WA')
                : 'Coba ubah jumlah, durasi & ikon WA',
            active: _sent,
          ),
        ],
      ),
    );
  }
}

class _MiniStepBtn extends StatelessWidget {
  const _MiniStepBtn({required this.icon, required this.enabled, required this.onTap});
  final IconData icon;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    borderRadius: BorderRadius.circular(12),
    onTap: enabled ? onTap : null,
    child: Padding(
      padding: const EdgeInsets.all(6),
      child: Icon(icon, size: 16, color: enabled ? AppColors.ink : AppColors.onDisabled),
    ),
  );
}

// ============================================================================
// Page 4: Interactive Connected 4-Stage Loan Lifecycle Journey
// ============================================================================

const _journeySteps = [
  (
    label: 'Diajukan',
    title: 'Menunggu persetujuan',
    detail: 'Admin langsung menerima notifikasi permintaan Anda.',
    icon: Icons.schedule_rounded,
    shape: ExpressiveShape.sunny8,
    tone: Tone.waiting,
    progress: .25,
  ),
  (
    label: 'Disetujui',
    title: 'Siap diambil',
    detail: 'Ambil barang & unggah foto serah terima sebagai bukti.',
    icon: Icons.photo_camera_outlined,
    shape: ExpressiveShape.flower8,
    tone: Tone.ok,
    progress: .52,
  ),
  (
    label: 'Dipinjam',
    title: 'Sedang digunakan',
    detail: 'Pengingat tenggat otomatis menjaga jadwal kembali.',
    icon: Icons.outbox_rounded,
    shape: ExpressiveShape.cookie9,
    tone: Tone.info,
    progress: .78,
  ),
  (
    label: 'Selesai',
    title: 'Kembali & terverifikasi',
    detail: 'Bukti pengembalian tercatat rapi di riwayat Anda.',
    icon: Icons.task_alt_rounded,
    shape: ExpressiveShape.cookie12,
    tone: Tone.ok,
    progress: 1.0,
  ),
];

/// Page 4 interactive stage: live status card paired with a connected 4-node
/// stepper bar. Auto-advances gently until the user taps any milestone.
class LifecycleTrackStage extends StatefulWidget {
  const LifecycleTrackStage({super.key});

  @override
  State<LifecycleTrackStage> createState() => _LifecycleTrackStageState();
}

class _LifecycleTrackStageState extends State<LifecycleTrackStage> {
  int _step = 0;
  bool _manual = false;
  Timer? _timer;
  final _cardKey = GlobalKey();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _timer?.cancel();
    if (!reducedMotion(context) && !_manual) {
      _timer = Timer.periodic(const Duration(milliseconds: 2700), (_) {
        if (mounted && TickerMode.valuesOf(context).enabled && !_manual) {
          setState(() => _step = (_step + 1) % _journeySteps.length);
        }
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _pick(int index) {
    HapticFeedback.selectionClick();
    _timer?.cancel();
    setState(() {
      _manual = true;
      _step = index;
    });
    if (index == _journeySteps.length - 1 && !reducedMotion(context)) {
      final ctx = _cardKey.currentContext;
      if (ctx != null) {
        ShapeBurst.show(
          context,
          origin: ShapeBurst.centerOf(ctx),
          count: 16,
          colors: const [Color(0xFF4ADE80), Color(0xFF6EE7B7), Colors.white, Color(0xFFFBBF24)],
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final current = _journeySteps[_step];
    final colors = toneColors(current.tone);
    final still = reducedMotion(context);
    return LayoutBuilder(
      builder: (context, box) => Column(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: math.min(box.maxWidth, 324)),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Elevated animated status card
                AnimatedContainer(
                  key: _cardKey,
                  duration: still ? Duration.zero : const Duration(milliseconds: 280),
                  curve: Curves.easeOutCubic,
                  padding: const EdgeInsets.all(15),
                  decoration: BoxDecoration(
                    color: AppColors.card,
                    borderRadius: BorderRadius.circular(28),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: .2),
                        blurRadius: 22,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          AnimatedSwitcher(
                            duration: still ? Duration.zero : const Duration(milliseconds: 280),
                            transitionBuilder: (child, anim) => ScaleTransition(scale: anim, child: child),
                            child: ShapeIcon(
                              key: ValueKey(_step),
                              icon: current.icon,
                              shape: current.shape,
                              size: 46,
                              fill: colors.bg,
                              foreground: colors.fg,
                              iconScale: .5,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: AnimatedSwitcher(
                              duration: still ? Duration.zero : const Duration(milliseconds: 220),
                              layoutBuilder: (c, prev) =>
                                  Stack(alignment: AlignmentDirectional.centerStart, children: [...prev, ?c]),
                              child: Column(
                                key: ValueKey('text-$_step'),
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  StatusPill(current.label, tone: current.tone, dense: true),
                                  const SizedBox(height: 4),
                                  Text(
                                    current.title,
                                    style: context.text.titleSmall?.copyWith(color: AppColors.ink),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      AnimatedSwitcher(
                        duration: still ? Duration.zero : const Duration(milliseconds: 200),
                        child: Text(
                          current.detail,
                          key: ValueKey('detail-$_step'),
                          style: context.text.bodySmall?.copyWith(color: AppColors.muted, height: 1.4),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TweenAnimationBuilder<double>(
                        tween: Tween(end: current.progress),
                        duration: still ? Duration.zero : const Duration(milliseconds: 360),
                        curve: Curves.easeOutCubic,
                        builder: (context, v, _) => WavyLinearProgress(
                          value: v,
                          height: 10,
                          color: colors.fg,
                          trackColor: colors.bg,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                // Interactive connected milestone buttons
                Row(
                  children: [
                    for (var i = 0; i < _journeySteps.length; i++) ...[
                      if (i > 0) const SizedBox(width: 6),
                      Expanded(
                        child: PressSpring(
                          scale: .94,
                          child: AnimatedContainer(
                            duration: still ? Duration.zero : const Duration(milliseconds: 220),
                            decoration: BoxDecoration(
                              color: i == _step
                                  ? Colors.white
                                  : i < _step
                                  ? Colors.white.withValues(alpha: .32)
                                  : Colors.white.withValues(alpha: .15),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: i == _step ? 1 : .24),
                              ),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: Material(
                              color: Colors.transparent,
                              child: InkWell(
                                onTap: () => _pick(i),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                                  child: Text(
                                    _journeySteps[i].label,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    textAlign: TextAlign.center,
                                    style: context.text.labelSmall?.copyWith(
                                      color: i == _step ? const Color(0xFF0F2C59) : Colors.white,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _GlassFeedbackPill(
            icon: Icons.touch_app_rounded,
            text: _manual ? 'Tahap ${_step + 1} dari 4 · ${current.label}' : 'Ketuk tahapan untuk simulasi alur',
            active: _manual,
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// Page 5: Live Mini-Dashboard Mockup + Real Palette & Theme Switcher
// ============================================================================

const _paletteShapes = [
  ExpressiveShape.cookie12,
  ExpressiveShape.flower8,
  ExpressiveShape.clover4,
  ExpressiveShape.sunny8,
  ExpressiveShape.gem,
  ExpressiveShape.pentagon,
  ExpressiveShape.softBurst,
];

/// Page 5 interactive stage: renders a live miniature SIMS dashboard card that
/// re-themes instantaneously alongside the entire onboarding screen whenever
/// the user picks one of the 7 SIMS palettes or Light / Dark / System mode.
class ThemeLivePreviewStage extends StatelessWidget {
  const ThemeLivePreviewStage({super.key});

  @override
  Widget build(BuildContext context) {
    final appearance = AppearanceScope.of(context);
    final scheme = context.colors;
    final pal = context.palette;
    final still = reducedMotion(context);
    const modes = [
      (mode: ThemeMode.system, label: 'Otomatis', icon: Icons.brightness_auto_rounded),
      (mode: ThemeMode.light, label: 'Terang', icon: Icons.wb_sunny_rounded),
      (mode: ThemeMode.dark, label: 'Gelap', icon: Icons.dark_mode_rounded),
    ];

    return LayoutBuilder(
      builder: (context, box) => Column(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: math.min(box.maxWidth, 326)),
            child: Container(
              decoration: BoxDecoration(
                color: AppColors.card,
                borderRadius: BorderRadius.circular(28),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: .22),
                    blurRadius: 24,
                    offset: const Offset(0, 12),
                  ),
                ],
              ),
              clipBehavior: Clip.antiAlias,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Live mini SIMS app preview banner
                    AnimatedContainer(
                      duration: still ? Duration.zero : const Duration(milliseconds: 280),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                      decoration: BoxDecoration(
                        color: pal.hero,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Row(
                        children: [
                          ShapeIcon(
                            icon: Icons.palette_rounded,
                            shape: _paletteShapes[appearance.scheme.index % _paletteShapes.length],
                            size: 34,
                            fill: pal.onHero,
                            foreground: pal.hero,
                            iconScale: .54,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  appearance.scheme.label,
                                  style: context.text.titleSmall?.copyWith(color: pal.onHero),
                                ),
                                Text(
                                  'Pratinjau langsung tema SIMS',
                                  style: context.text.labelSmall?.copyWith(color: pal.onHero.withValues(alpha: .82)),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: ShapeDecoration(
                              color: pal.onHero.withValues(alpha: .18),
                              shape: const StadiumBorder(),
                            ),
                            child: Text(
                              'Aktif',
                              style: context.text.labelSmall?.copyWith(
                                color: pal.onHero,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    // 7 Expressive colour palette swatches
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      spacing: 7,
                      runSpacing: 7,
                      children: [
                        for (final (i, key) in SchemeKey.values.indexed)
                          _PaletteBubble(
                            schemeKey: key,
                            shape: _paletteShapes[i % _paletteShapes.length],
                            selected: appearance.scheme == key,
                            onTap: (origin) {
                              if (appearance.scheme == key) return;
                              HapticFeedback.mediumImpact();
                              if (!still) {
                                final preview = schemeFor(key, Brightness.light);
                                ShapeBurst.show(
                                  context,
                                  origin: origin,
                                  count: 16,
                                  colors: [
                                    key.seed,
                                    preview.secondaryContainer,
                                    preview.tertiary,
                                    preview.primaryContainer,
                                  ],
                                );
                              }
                              appearance.setScheme(key);
                            },
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    // Mode selector pills
                    Row(
                      children: [
                        for (final (i, item) in modes.indexed) ...[
                          if (i > 0) const SizedBox(width: 6),
                          Expanded(
                            child: PressSpring(
                              scale: .95,
                              child: AnimatedContainer(
                                duration: still ? Duration.zero : const Duration(milliseconds: 220),
                                decoration: BoxDecoration(
                                  color: appearance.mode == item.mode ? scheme.primary : AppColors.low,
                                  borderRadius: BorderRadius.circular(13),
                                ),
                                clipBehavior: Clip.antiAlias,
                                child: Material(
                                  color: Colors.transparent,
                                  child: InkWell(
                                    onTap: () {
                                      HapticFeedback.selectionClick();
                                      appearance.setMode(item.mode);
                                    },
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                                      child: Row(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          Icon(
                                            item.icon,
                                            size: 14,
                                            color: appearance.mode == item.mode ? scheme.onPrimary : AppColors.ink,
                                          ),
                                          const SizedBox(width: 4),
                                          Flexible(
                                            child: Text(
                                              item.label,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: context.text.labelSmall?.copyWith(
                                                color: appearance.mode == item.mode ? scheme.onPrimary : AppColors.ink,
                                                fontWeight: FontWeight.w700,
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
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          _GlassFeedbackPill(
            icon: Icons.auto_awesome_rounded,
            text: 'Ketuk warna atau mode untuk mencoba langsung',
            active: true,
          ),
        ],
      ),
    );
  }
}

class _PaletteBubble extends StatelessWidget {
  _PaletteBubble({required this.schemeKey, required this.shape, required this.selected, required this.onTap});
  final SchemeKey schemeKey;
  final ExpressiveShape shape;
  final bool selected;
  final ValueChanged<Offset> onTap;
  final _key = GlobalKey();

  @override
  Widget build(BuildContext context) {
    final still = reducedMotion(context);
    return Semantics(
      button: true,
      selected: selected,
      label: 'Palet ${schemeKey.label}',
      child: PressSpring(
        scale: .88,
        child: GestureDetector(
          key: _key,
          onTap: () {
            final ctx = _key.currentContext;
            onTap(ctx != null ? ShapeBurst.centerOf(ctx) : Offset.zero);
          },
          child: AnimatedScale(
            duration: still ? Duration.zero : fastSpatialCurve.duration,
            curve: fastSpatialCurve,
            scale: selected ? 1.14 : 1.0,
            child: SizedBox.square(
              dimension: 36,
              child: DecoratedBox(
                decoration: ShapeDecoration(
                  color: schemeKey.seed,
                  shape: ExpressiveShapeBorder(
                    selected ? ExpressiveShape.circle : shape,
                    rotation: selected ? .45 : 0,
                  ),
                  shadows: selected
                      ? [BoxShadow(color: schemeKey.seed.withValues(alpha: .45), blurRadius: 10)]
                      : null,
                ),
                child: selected
                    ? Icon(
                        Icons.check_rounded,
                        size: 18,
                        color: contrastRatio(Colors.white, schemeKey.seed) >= 3 ? Colors.white : Colors.black87,
                      )
                    : null,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
