import 'package:flutter/material.dart';
import '../../ui/button_feedback.dart';
import '../../ui/shapes.dart';
import '../../ui/springs.dart';
import '../../ui/tokens.dart';
import '../catalog/dates.dart';

/// Last refresh as a Material 3 Expressive pill: a shaped sync badge (the
/// morphing loading shape while a refresh runs), the time, and the 30 s
/// auto-refresh cadence. Tapping refreshes now; the pill squashes and tints
/// while held.
class SyncPill extends StatelessWidget {
  const SyncPill({
    required this.updatedAt,
    required this.refreshing,
    required this.onRefresh,
    this.compact = false,
    super.key,
  });
  final DateTime updatedAt;
  final bool refreshing;
  final Future<void> Function() onRefresh;

  /// Compact sidebar card variant used on desktop web.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final ShapeBorder shape = compact
        ? RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadii.lg),
            side: BorderSide(color: AppColors.line.withValues(alpha: .45)),
          )
        : const StadiumBorder();
    final badgeSize = compact ? 30.0 : 36.0;
    final badge = refreshing
        ? ExpressiveLoadingIndicator(
            size: badgeSize,
            contained: true,
            color: AppColors.onSecondary,
            containerColor: AppColors.secondary,
            semanticsLabel: 'Memperbarui data',
          )
        : ShapeIcon(
            icon: Icons.sync_rounded,
            shape: ExpressiveShape.cookie9,
            size: badgeSize,
            fill: AppColors.secondary,
            foreground: AppColors.onSecondary,
            iconScale: .5,
          );
    final pill = Semantics(
      button: true,
      enabled: !refreshing,
      label:
          'Terakhir diperbarui ${stamp(updatedAt)}. Pembaruan otomatis setiap 30 detik. '
          'Ketuk untuk memperbarui sekarang.',
      excludeSemantics: true,
      child: PressSpring(
        enabled: !refreshing,
        scale: .97,
        squash: .04,
        child: Material(
          color: compact ? AppColors.card : AppColors.low,
          shape: shape,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            customBorder: shape,
            enableFeedback: false,
            onTap: refreshing ? null : tactileTap(() => onRefresh()),
            child: Padding(
              padding: compact ? const EdgeInsets.fromLTRB(10, 8, 12, 8) : const EdgeInsets.fromLTRB(6, 6, 18, 6),
              child: Row(
                mainAxisSize: compact ? MainAxisSize.max : MainAxisSize.min,
                children: [
                  badge,
                  const SizedBox(width: 10),
                  Flexible(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          refreshing ? 'Memperbarui…' : 'Diperbarui ${clockTime(updatedAt)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: (compact ? text.labelMedium : text.labelLarge)?.copyWith(
                            color: AppColors.ink,
                            fontWeight: FontWeight.w700,
                            fontFeatures: tabular,
                          ),
                        ),
                        Text(
                          compact ? 'Otomatis tiap 30 detik' : '${shortDate(updatedAt)} · otomatis tiap 30 detik',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: text.labelSmall?.copyWith(color: AppColors.muted, fontFeatures: tabular),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    if (compact) {
      return Tooltip(message: 'Diperbarui ${stamp(updatedAt)} · Klik untuk muat ulang', child: pill);
    }
    return Align(alignment: AlignmentDirectional.centerStart, child: pill);
  }
}
