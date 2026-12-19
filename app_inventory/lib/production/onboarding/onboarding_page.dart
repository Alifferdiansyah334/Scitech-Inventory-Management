import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/brand.dart';
import '../../ui/motion.dart';
import '../../ui/physics.dart';
import '../../ui/shapes.dart';
import '../../ui/springs.dart';
import '../../ui/theme.dart';
import '../../ui/tokens.dart';
import '../auth/auth_parts.dart';
import 'onboarding_motion.dart';
import 'onboarding_stages.dart';

class _OnboardingSlide {
  const _OnboardingSlide({
    required this.id,
    required this.chip,
    required this.chipIcon,
    required this.title,
    required this.body,
    required this.shape,
    required this.stage,
  });

  final String id, chip, title, body;
  final IconData chipIcon;
  final ExpressiveShape shape;
  final Widget stage;
}

/// Immersive 5-page interactive Android onboarding:
/// - Full-bleed smoothly cross-fading gradient atmosphere per slide with a
///   wave transition into the crisp lower narrative surface.
/// - 3D swipe perspective & layered parallax across 5 interactive stages.
/// - Story-style 5-segment progress bars on top, morphing expressive shape
///   dots and an animated circular progress-ring CTA on the bottom.
class OnboardingPage extends StatefulWidget {
  const OnboardingPage({required this.onFinish, super.key});
  final VoidCallback onFinish;

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  final _pages = PageController();
  final _ctaKey = GlobalKey();
  int _index = 0;
  double _page = 0;

  static const _slides = <_OnboardingSlide>[
    _OnboardingSlide(
      id: 'welcome',
      chip: 'Selamat datang',
      chipIcon: Icons.waving_hand_rounded,
      title: 'Inventaris Scitech dalam genggaman',
      body: 'Semua perlengkapan kerja tim — dari kamera, drone, hingga audio — tercatat rapi dan siap dipakai kapan saja.',
      shape: ExpressiveShape.cookie12,
      stage: WelcomeOrbitStage(),
    ),
    _OnboardingSlide(
      id: 'catalog',
      chip: 'Katalog pintar',
      chipIcon: Icons.inventory_2_rounded,
      title: 'Cek stok barang secara real-time',
      body: 'Lihat jumlah unit yang siap dipinjam, telusuri per kategori, dan pantau barang yang sedang digunakan rekan.',
      shape: ExpressiveShape.flower8,
      stage: CratePhysicsStage(),
    ),
    _OnboardingSlide(
      id: 'borrow',
      chip: 'Pengajuan cepat',
      chipIcon: Icons.flash_on_rounded,
      title: 'Ajukan pinjaman tanpa ribet',
      body: 'Atur jumlah unit dan durasi pemakaian, lalu kirim notifikasi WhatsApp ke admin langsung dari formulir.',
      shape: ExpressiveShape.sunny8,
      stage: QuickBorrowStage(),
    ),
    _OnboardingSlide(
      id: 'track',
      chip: 'Alur terpantau',
      chipIcon: Icons.verified_rounded,
      title: 'Pantau status dari awal hingga kembali',
      body: 'Persetujuan admin, bukti foto serah terima, pengingat tenggat, dan riwayat pengembalian terekam jelas.',
      shape: ExpressiveShape.clover4,
      stage: LifecycleTrackStage(),
    ),
    _OnboardingSlide(
      id: 'theme',
      chip: 'Siap digunakan',
      chipIcon: Icons.palette_rounded,
      title: 'Atur gaya tampilan, lalu mulai',
      body: 'Pilih palet warna dan tema terang atau gelap yang paling nyaman — langsung tersimpan di perangkat ini.',
      shape: ExpressiveShape.softBurst,
      stage: ThemeLivePreviewStage(),
    ),
  ];

  /// Rich harmonious colour atmosphere per slide; slide 5 tracks the user's
  /// live chosen [AppPalette] so picking any swatch transforms the whole screen.
  List<SlidePalette> _palettes(BuildContext context) {
    final pal = context.palette;
    final liveTop = Color.lerp(pal.hero, Colors.black, .14)!;
    final liveBottom = pal.hero;
    final liveGlow = Color.lerp(pal.hero, Colors.white, .45)!;
    return [
      const SlidePalette(top: Color(0xFF0A1D3E), bottom: Color(0xFF174382), glow: Color(0xFF60A5FA)),
      const SlidePalette(top: Color(0xFF092A3A), bottom: Color(0xFF0E626A), glow: Color(0xFF34D399)),
      const SlidePalette(top: Color(0xFF171E4E), bottom: Color(0xFF37429E), glow: Color(0xFF818CF8)),
      const SlidePalette(top: Color(0xFF0C2E24), bottom: Color(0xFF1C6B4C), glow: Color(0xFF4ADE80)),
      SlidePalette(top: liveTop, bottom: liveBottom, glow: liveGlow),
    ];
  }

  @override
  void initState() {
    super.initState();
    _pages.addListener(_onScroll);
  }

  void _onScroll() {
    if (!_pages.hasClients) return;
    final next = _pages.page ?? _index.toDouble();
    if ((next - _page).abs() > .001) {
      setState(() => _page = next);
    }
  }

  @override
  void dispose() {
    _pages.removeListener(_onScroll);
    _pages.dispose();
    super.dispose();
  }

  void _goTo(int target) {
    final clamped = target.clamp(0, _slides.length - 1);
    if (clamped == _index) return;
    HapticFeedback.selectionClick();
    if (reducedMotion(context)) {
      _pages.jumpToPage(clamped);
    } else {
      _pages.animateToPage(clamped, duration: const Duration(milliseconds: 440), curve: Curves.easeOutCubic);
    }
  }

  void _finish({bool celebrate = false}) {
    HapticFeedback.mediumImpact();
    if (celebrate && !reducedMotion(context)) {
      final ctx = _ctaKey.currentContext;
      if (ctx != null) {
        final scheme = context.colors;
        ShapeBurst.show(
          context,
          origin: ShapeBurst.centerOf(ctx),
          count: 20,
          colors: [scheme.primary, scheme.tertiary, scheme.secondaryContainer, const Color(0xFF4ADE80)],
        );
      }
    }
    widget.onFinish();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = context.colors;
    final still = reducedMotion(context);
    final isLast = _index == _slides.length - 1;
    final palettes = _palettes(context);

    final baseIndex = _page.floor().clamp(0, _slides.length - 1);
    final nextIndex = (baseIndex + 1).clamp(0, _slides.length - 1);
    final morphT = (_page - baseIndex).clamp(0.0, 1.0);
    final activePalette = SlidePalette.lerp(palettes[baseIndex], palettes[nextIndex], morphT);
    final currentSlide = _slides[_index];

    return PopScope(
      canPop: _index == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _index > 0) _goTo(_index - 1);
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: Scaffold(
          backgroundColor: scheme.surface,
          body: LayoutBuilder(
            builder: (context, viewport) {
              final topInset = MediaQuery.paddingOf(context).top;
              final upperHeight = (viewport.maxHeight * .57).clamp(328.0, 490.0);
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Upper immersive full-bleed animated stage deck
                  SizedBox(
                    height: upperHeight,
                    child: OnboardingAtmosphere(
                      palette: activePalette,
                      page: _page,
                      baseShape: _slides[baseIndex].shape,
                      nextShape: _slides[nextIndex].shape,
                      morph: morphT,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Story progress bars + brand + frosted Skip pill
                          Padding(
                            padding: EdgeInsets.fromLTRB(18, topInset + 10, 14, 4),
                            child: Column(
                              children: [
                                OnboardingProgressBars(count: _slides.length, page: _page),
                                const SizedBox(height: 10),
                                Row(
                                  children: [
                                    const AuthLogo(size: 24, color: Colors.white),
                                    const SizedBox(width: 8),
                                    Text(
                                      appName,
                                      style: context.text.titleSmall?.copyWith(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: .8,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                      decoration: BoxDecoration(
                                        color: Colors.white.withValues(alpha: .16),
                                        borderRadius: BorderRadius.circular(99),
                                      ),
                                      child: Text(
                                        '${_index + 1} / ${_slides.length}',
                                        style: context.text.labelSmall?.copyWith(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w700,
                                          fontFeatures: tabular,
                                        ),
                                      ),
                                    ),
                                    const Spacer(),
                                    AnimatedOpacity(
                                      opacity: isLast ? 0 : 1,
                                      duration: still ? Duration.zero : const Duration(milliseconds: 200),
                                      child: IgnorePointer(
                                        ignoring: isLast,
                                        child: Material(
                                          color: Colors.white.withValues(alpha: .16),
                                          shape: const StadiumBorder(),
                                          clipBehavior: Clip.antiAlias,
                                          child: InkWell(
                                            onTap: _finish,
                                            child: Padding(
                                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                                              child: Text(
                                                'Lewati',
                                                style: context.text.labelMedium?.copyWith(
                                                  color: Colors.white,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          // Swipeable interactive 3D-parallax stage PageView
                          Expanded(
                            child: PageView.builder(
                              controller: _pages,
                              itemCount: _slides.length,
                              onPageChanged: (i) {
                                HapticFeedback.selectionClick();
                                setState(() => _index = i);
                              },
                              itemBuilder: (context, i) {
                                final delta = (_page - i).clamp(-1.0, 1.0);
                                final scale = still ? 1.0 : (1.0 - delta.abs() * .08).clamp(.9, 1.0);
                                final rotY = still ? 0.0 : delta * .14;
                                return Center(
                                  child: SingleChildScrollView(
                                    physics: const ClampingScrollPhysics(),
                                    padding: const EdgeInsets.fromLTRB(18, 4, 18, 22),
                                    child: Transform(
                                      alignment: Alignment.center,
                                      transform: Matrix4.identity()
                                        ..setEntry(3, 2, .0012)
                                        ..rotateY(rotY)
                                        ..scaleByDouble(scale, scale, 1, 1),
                                      child: _slides[i].stage,
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Lower crisp narrative deck with staggered spring entrance
                  Expanded(
                    child: SafeArea(
                      top: false,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(22, 8, 22, 16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(
                              child: SingleChildScrollView(
                                physics: const ClampingScrollPhysics(),
                                child: AnimatedSwitcher(
                                  duration: still ? Duration.zero : const Duration(milliseconds: 280),
                                  layoutBuilder: (current, previous) => Stack(
                                    alignment: AlignmentDirectional.topStart,
                                    children: [...previous, ?current],
                                  ),
                                  child: Column(
                                    key: ValueKey('narrative-${currentSlide.id}'),
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      OnboardingEntrance(
                                        offsetY: 10,
                                        child: _NarrativeChip(
                                          icon: currentSlide.chipIcon,
                                          shape: currentSlide.shape,
                                          label: currentSlide.chip,
                                        ),
                                      ),
                                      const SizedBox(height: 12),
                                      OnboardingEntrance(
                                        delay: const Duration(milliseconds: 45),
                                        offsetY: 14,
                                        child: Semantics(
                                          header: true,
                                          child: WordReveal(
                                            currentSlide.title,
                                            key: ValueKey('title-${currentSlide.id}'),
                                            style: context.text.headlineMedium!.copyWith(
                                              fontSize: math.min(26, viewport.maxWidth * .068),
                                              fontWeight: FontWeight.w800,
                                              height: 1.12,
                                              letterSpacing: -.6,
                                              color: AppColors.ink,
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 10),
                                      OnboardingEntrance(
                                        delay: const Duration(milliseconds: 95),
                                        offsetY: 16,
                                        child: Text(
                                          currentSlide.body,
                                          style: context.text.bodyMedium?.copyWith(
                                            fontSize: 14.5,
                                            color: AppColors.muted,
                                            height: 1.52,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),
                            Center(
                              child: OnboardingShapeDots(
                                shapes: [for (final s in _slides) s.shape],
                                page: _page,
                                current: _index,
                                onSelect: _goTo,
                              ),
                            ),
                            const SizedBox(height: 12),
                            // Bottom back action + full-width progress-ring CTA
                            Row(
                              children: [
                                if (_index > 0) ...[
                                  PressSpring(
                                    scale: .92,
                                    child: IconButton.filledTonal(
                                      tooltip: 'Sebelumnya',
                                      style: IconButton.styleFrom(minimumSize: const Size(56, 56)),
                                      onPressed: () => _goTo(_index - 1),
                                      icon: const Icon(Icons.arrow_back_rounded, size: 22),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                ],
                                Expanded(
                                  child: OnboardingProgressCta(
                                    buttonKey: _ctaKey,
                                    progress: (_page + 1) / _slides.length,
                                    isLast: isLast,
                                    onPressed: () => isLast ? _finish(celebrate: true) : _goTo(_index + 1),
                                  ),
                                ),
                              ],
                            ),
                          ],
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
    );
  }
}

class _NarrativeChip extends StatelessWidget {
  const _NarrativeChip({required this.icon, required this.shape, required this.label});
  final IconData icon;
  final ExpressiveShape shape;
  final String label;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colors;
    return DecoratedBox(
      decoration: ShapeDecoration(color: scheme.secondaryContainer, shape: const StadiumBorder()),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(5, 4, 12, 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            ShapeIcon(
              icon: icon,
              shape: shape,
              size: 22,
              fill: scheme.primary,
              foreground: scheme.onPrimary,
              iconScale: .56,
            ),
            const SizedBox(width: 7),
            Text(
              label,
              style: context.text.labelMedium?.copyWith(
                color: scheme.onSecondaryContainer,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
