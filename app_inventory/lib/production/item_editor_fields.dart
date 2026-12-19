part of 'item_editor.dart';

/// 16:9 cover (radius 28): the picked photo, else the item's photo, else a
/// shaped add badge with the invitation. A photo gets a 'Ganti' pill.
class _CoverPicker extends StatelessWidget {
  const _CoverPicker({required this.photo, required this.current, required this.state, required this.onTap});
  final Future<Uint8List>? photo;
  final String current;
  final AppState state;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colors;
    final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(28));
    final Widget? image = photo != null
        ? FutureBuilder<Uint8List>(
            future: photo,
            builder: (context, snap) => snap.hasData
                ? Image.memory(snap.data!, fit: BoxFit.cover)
                : ColoredBox(color: scheme.surfaceContainerHighest),
          )
        : current.isNotEmpty
        ? Image.network(
            state.api.imageUrl(current),
            headers: state.api.authHeaders,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => ColoredBox(color: scheme.surfaceContainerHighest),
          )
        : null;
    final body = image == null
        ? Padding(
            padding: const EdgeInsets.all(12),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ShapeIcon(
                    icon: Icons.add_photo_alternate_outlined,
                    shape: ExpressiveShape.cookie12,
                    size: 60,
                    fill: scheme.secondaryContainer,
                    foreground: scheme.onSecondaryContainer,
                  ),
                  const SizedBox(height: 10),
                  Text('Tambahkan foto barang', style: context.text.labelLarge),
                  const SizedBox(height: 2),
                  Text(
                    'Opsional · maks. 2 MB',
                    style: context.text.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                  ),
                ],
              ),
            ),
          )
        : Stack(
            fit: StackFit.expand,
            children: [
              image,
              Align(
                alignment: Alignment.bottomRight,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: DecoratedBox(
                    decoration: ShapeDecoration(
                      color: scheme.surfaceContainerLowest.withValues(alpha: .92),
                      shape: const StadiumBorder(),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(8, 5, 12, 5),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          ShapeIcon(
                            icon: Icons.swap_horiz_rounded,
                            shape: ExpressiveShape.cookie9,
                            size: 24,
                            fill: scheme.primary,
                            foreground: scheme.onPrimary,
                            iconScale: .58,
                          ),
                          const SizedBox(width: 6),
                          Text('Ganti', style: context.text.labelLarge),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
    return Semantics(
      button: true,
      label: image == null ? 'Pilih foto barang' : 'Ganti foto barang',
      child: PressSpring(
        enabled: onTap != null,
        scale: .98,
        squash: .05,
        child: Material(
          color: scheme.surfaceContainerHigh,
          shape: shape,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            customBorder: shape,
            onTap: tactileTap(onTap),
            enableFeedback: false,
            child: AspectRatio(aspectRatio: 16 / 9, child: body),
          ),
        ),
      ),
    );
  }
}

/// Category as one expressive field whose badge takes the chosen
/// category's shape and icon, the existing categories as a scrolling row of
/// filter chips (picking one fills the field), then the icon presets for
/// the category. [iconKey] is the picked preset, null while the category
/// still uses its keyword icon.
class _CategoryField extends StatelessWidget {
  const _CategoryField({
    required this.controller,
    required this.options,
    required this.enabled,
    required this.validator,
    required this.iconKey,
    required this.onIcon,
  });
  final TextEditingController controller;
  final List<String> options;
  final bool enabled;
  final FormFieldValidator<String> validator;
  final String? iconKey;
  final ValueChanged<String> onIcon;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) {
      final current = controller.text.trim();
      final preset = categoryIconPresets[iconKey];
      final ({ExpressiveShape shape, IconData icon}) style = preset == null
          ? (shape: categoryStyle(current).shape, icon: categoryStyle(current).icon)
          : (shape: preset.shape, icon: preset.icon);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ExpressiveTextField(
            controller: controller,
            label: 'Kategori',
            icon: style.icon,
            shape: style.shape,
            hint: options.isEmpty ? 'Ketik kategori, mis. Kamera' : 'Pilih di bawah atau ketik kategori baru',
            enabled: enabled,
            maxLength: 60,
            capitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
            validator: validator,
          ),
          if (options.isNotEmpty) ...[
            const SizedBox(height: 10),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              clipBehavior: Clip.none,
              child: Row(
                spacing: 8,
                children: [
                  for (final option in options)
                    ExpressiveFilterChip(
                      label: option,
                      shape: categoryStyle(option).shape,
                      icon: categoryStyle(option).icon,
                      selected: current == option,
                      onSelected: () {
                        if (!enabled) return;
                        controller.text = option;
                      },
                    ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 14),
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 8),
            child: Text(
              current.isEmpty ? 'Ikon kategori' : 'Ikon untuk “$current”',
              style: context.text.labelLarge?.copyWith(color: context.colors.onSurfaceVariant),
            ),
          ),
          SizedBox(
            height: 84,
            child: ListView(
              scrollDirection: Axis.horizontal,
              clipBehavior: Clip.none,
              children: [
                for (final MapEntry(key: key, value: p) in categoryIconPresets.entries)
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: _IconChoice(
                      icon: p.icon,
                      shape: p.shape,
                      label: p.label,
                      selected: key == iconKey,
                      onTap: enabled ? () => onIcon(key) : null,
                    ),
                  ),
              ],
            ),
          ),
        ],
      );
    },
  );
}

/// One icon preset: the shape badge (primary when picked, tonal otherwise)
/// with its label; squashes while held and announces its state.
class _IconChoice extends StatelessWidget {
  const _IconChoice({
    required this.icon,
    required this.shape,
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final IconData icon;
  final ExpressiveShape shape;
  final String label;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colors;
    return Semantics(
      button: true,
      selected: selected,
      label: 'Ikon $label',
      excludeSemantics: true,
      child: PressSpring(
        enabled: onTap != null,
        scale: .92,
        child: Material(
          color: selected ? scheme.secondaryContainer : Colors.transparent,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(selected ? 16 : 20)),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap == null
                ? null
                : () {
                    HapticFeedback.selectionClick();
                    onTap!();
                  },
            child: SizedBox(
              width: 68,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  ShapeIcon(
                    icon: icon,
                    shape: shape,
                    size: 44,
                    fill: selected ? scheme.primary : scheme.surfaceContainerHighest,
                    foreground: selected ? scheme.onPrimary : scheme.onSurfaceVariant,
                    iconScale: .5,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.text.labelSmall?.copyWith(
                      color: selected ? scheme.onSecondaryContainer : scheme.onSurfaceVariant,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
