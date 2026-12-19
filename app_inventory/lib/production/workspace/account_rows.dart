part of 'account.dart';

/// Wallpaper colours switch; disabled until the platform offers them.
class _DynamicColorRow extends StatefulWidget {
  const _DynamicColorRow({required this.appearance});
  final AppearanceController appearance;

  @override
  State<_DynamicColorRow> createState() => _DynamicColorRowState();
}

class _DynamicColorRowState extends State<_DynamicColorRow> {
  /// Whether the platform offers wallpaper colours; null while checking.
  bool? available;

  @override
  void initState() {
    super.initState();
    _check();
  }

  Future<void> _check() async {
    bool result;
    try {
      result = await DynamicColorPlugin.getCorePalette() != null;
    } catch (_) {
      result = false;
    }
    if (mounted) setState(() => available = result);
  }

  @override
  Widget build(BuildContext context) {
    final appearance = widget.appearance;
    final can = available ?? false;
    return SwitchRow(
      icon: Icons.wallpaper_rounded,
      title: 'Warna dinamis',
      subtitle: available == false ? 'Butuh Android 12 atau lebih baru' : 'Ikuti wallpaper (Android 12+)',
      shape: ExpressiveShape.sunny8,
      value: appearance.dynamicColor && can,
      onChanged: can ? appearance.setDynamicColor : null,
    );
  }
}

/// Avatar in its frame, name, email and team, the role pill and the way to
/// edit them.
class _Profile extends StatelessWidget {
  const _Profile({required this.user, required this.avatar, required this.onEdit});
  final Profile user;
  final AvatarChoice avatar;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final muted = text.bodyMedium?.copyWith(color: AppColors.muted);
    final picture = ProfileAvatar(
      preset: avatar.presetSpec,
      photo: avatar.photo,
      frame: avatar.frame,
      size: 72,
      semanticLabel: 'Foto profil ${user.name}',
    );
    final identity = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(user.name, style: text.headlineSmall?.copyWith(color: AppColors.ink)),
        const SizedBox(height: 2),
        Text(user.email, style: muted),
        if (user.department.isNotEmpty) Text(user.department, style: muted),
        if (user.phone.isNotEmpty) Text(user.phone, style: muted?.copyWith(fontFeatures: tabular)),
        const SizedBox(height: 8),
        StatusPill(user.isAdmin ? 'Admin' : 'Peminjam', tone: Tone.info, dense: true),
      ],
    );
    final stacked = MediaQuery.textScalerOf(context).scale(14) / 14 > 1.5;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (stacked) ...[
          picture,
          const SizedBox(height: AppSpace.md),
          identity,
        ] else
          Row(
            children: [
              picture,
              const SizedBox(width: 14),
              Expanded(child: identity),
            ],
          ),
        const SizedBox(height: AppSpace.lg),
        PillAction(
          label: 'Edit profil',
          icon: Icons.edit_rounded,
          shape: ExpressiveShape.cookie9,
          tonal: true,
          onPressed: onEdit,
        ),
      ],
    );
  }
}

/// Where data lives, as an M3E tonal card: the floating SIMS mark on a
/// cookie badge, a heading, then one connected row per storage place
/// (server vs. this device) so the split reads at a glance.
class _StorageNote extends StatelessWidget {
  const _StorageNote();

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    Widget place(IconData icon, ExpressiveShape shape, String title, String body, {required bool first}) =>
        MergeSemantics(
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.card,
              borderRadius: BorderRadius.vertical(
                top: Radius.circular(first ? 20 : 6),
                bottom: Radius.circular(first ? 6 : 20),
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 14, 12),
              child: Row(
                children: [
                  ShapeIcon(
                    icon: icon,
                    shape: shape,
                    size: 36,
                    fill: AppColors.secondary,
                    foreground: AppColors.onSecondary,
                    iconScale: .5,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: text.labelLarge?.copyWith(color: AppColors.ink, fontWeight: FontWeight.w700),
                        ),
                        Text(body, style: text.bodySmall?.copyWith(color: AppColors.muted)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
    return Material(
      color: AppColors.low,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadii.xxl)),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Bob(
                  distance: 2,
                  turn: .1,
                  child: DecoratedBox(
                    decoration: ShapeDecoration(
                      color: AppColors.brand,
                      shape: const ExpressiveShapeBorder(ExpressiveShape.cookie12),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(9),
                      child: WhiteLogo(size: 26, color: AppColors.onBrand),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text('Data & privasi', style: text.titleMedium?.copyWith(color: AppColors.ink)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            place(
              Icons.cloud_done_outlined,
              ExpressiveShape.clover4,
              'Server Scitech',
              'Barang, pinjaman, dan akun tersimpan aman di server.',
              first: true,
            ),
            const SizedBox(height: 3),
            place(
              Icons.smartphone_rounded,
              ExpressiveShape.sunny8,
              'Hanya perangkat ini',
              'Foto profil dan pilihan tampilan tidak dikirim ke server.',
              first: false,
            ),
          ],
        ),
      ),
    );
  }
}
