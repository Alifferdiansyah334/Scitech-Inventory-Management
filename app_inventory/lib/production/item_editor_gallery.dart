part of 'item_editor.dart';

/// Most description photos one item carries (matches the server check).
const _galleryLimit = 8;

/// One description photo in the editor: already on the server ([id]) or
/// picked on this device and uploaded on save ([file]).
class _GalleryEntry {
  _GalleryEntry.saved(String this.id) : file = null, bytes = null;
  _GalleryEntry.picked(XFile this.file) : id = null, bytes = file.readAsBytes();
  final String? id;
  final XFile? file;
  final Future<Uint8List>? bytes;
}

/// Extra photos for the description, as an M3E group: a shaped badge, the
/// title and an `n/8` pill, then a row of 104 px photo tiles (corners 24,
/// each with a remove disc, new ones marked 'Baru') and a tonal add tile
/// that squashes while held.
class _GalleryField extends StatelessWidget {
  const _GalleryField({
    required this.entries,
    required this.state,
    required this.enabled,
    required this.onAdd,
    required this.onRemove,
  });
  final List<_GalleryEntry> entries;
  final AppState state;
  final bool enabled;
  final VoidCallback onAdd;
  final ValueChanged<int> onRemove;

  Widget _photo(BuildContext context, _GalleryEntry entry) {
    final scheme = context.colors;
    final placeholder = ColoredBox(color: scheme.surfaceContainerHighest);
    if (entry.bytes != null) {
      return FutureBuilder<Uint8List>(
        future: entry.bytes,
        builder: (context, snap) =>
            snap.hasData ? Image.memory(snap.data!, fit: BoxFit.cover, cacheWidth: 320) : placeholder,
      );
    }
    return Image.network(
      state.api.imageUrl(galleryPath(entry.id!)),
      headers: state.api.authHeaders,
      fit: BoxFit.cover,
      cacheWidth: 320,
      errorBuilder: (_, _, _) =>
          Center(child: Icon(Icons.image_not_supported_outlined, color: scheme.onSurfaceVariant)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = context.colors;
    final text = context.text;
    final full = entries.length >= _galleryLimit;
    const side = 104.0;
    return Material(
      color: AppColors.low,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadii.xxl)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                ShapeIcon(
                  icon: Icons.photo_library_outlined,
                  shape: ExpressiveShape.gem,
                  size: 40,
                  fill: AppColors.secondary,
                  foreground: AppColors.onSecondary,
                  iconScale: .5,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Foto deskripsi', style: text.titleMedium),
                      Text(
                        'Detail, kelengkapan, atau kondisi barang',
                        style: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                DecoratedBox(
                  decoration: ShapeDecoration(color: AppColors.secondary, shape: const StadiumBorder()),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                    child: Text(
                      '${entries.length}/$_galleryLimit',
                      style: text.labelMedium?.copyWith(
                        color: AppColors.onSecondary,
                        fontWeight: FontWeight.w700,
                        fontFeatures: tabular,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            SizedBox(
              height: side,
              child: ListView(
                scrollDirection: Axis.horizontal,
                clipBehavior: Clip.none,
                children: [
                  if (!full)
                    Semantics(
                      button: true,
                      label: 'Tambah foto deskripsi, ${_galleryLimit - entries.length} tersisa',
                      excludeSemantics: true,
                      child: PressSpring(
                        enabled: enabled,
                        scale: .94,
                        squash: .05,
                        child: Material(
                          color: AppColors.high,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                          clipBehavior: Clip.antiAlias,
                          child: InkWell(
                            onTap: enabled ? tactileTap(onAdd) : null,
                            enableFeedback: false,
                            child: SizedBox.square(
                              dimension: side,
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  ShapeIcon(
                                    icon: Icons.add_photo_alternate_outlined,
                                    shape: ExpressiveShape.cookie9,
                                    size: 44,
                                    fill: scheme.primaryContainer,
                                    foreground: scheme.onPrimaryContainer,
                                    iconScale: .5,
                                  ),
                                  const SizedBox(height: 6),
                                  Text('Tambah', style: text.labelLarge),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  for (var i = 0; i < entries.length; i++)
                    Padding(
                      padding: EdgeInsets.only(left: i == 0 && full ? 0 : 8),
                      child: Semantics(
                        image: true,
                        label: 'Foto deskripsi ${i + 1}${entries[i].file != null ? ', baru' : ''}',
                        child: SizedBox.square(
                          dimension: side,
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              ClipRRect(borderRadius: BorderRadius.circular(24), child: _photo(context, entries[i])),
                              if (entries[i].file != null)
                                Positioned(
                                  left: 8,
                                  bottom: 8,
                                  child: DecoratedBox(
                                    decoration: ShapeDecoration(color: scheme.primary, shape: const StadiumBorder()),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                      child: Text('Baru', style: text.labelSmall?.copyWith(color: scheme.onPrimary)),
                                    ),
                                  ),
                                ),
                              Positioned(
                                top: 2,
                                right: 2,
                                child: IconButton.filled(
                                  tooltip: 'Hapus foto ${i + 1}',
                                  visualDensity: VisualDensity.compact,
                                  style: IconButton.styleFrom(
                                    backgroundColor: scheme.inverseSurface.withValues(alpha: .78),
                                    foregroundColor: scheme.onInverseSurface,
                                  ),
                                  onPressed: enabled ? () => onRemove(i) : null,
                                  icon: const Icon(Icons.close_rounded, size: 18),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
