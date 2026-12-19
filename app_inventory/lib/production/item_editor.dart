import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import '../core/app_state.dart';
import '../models.dart';
import '../ui/button_feedback.dart';
import '../ui/components.dart';
import '../ui/controls.dart';
import '../ui/physics.dart';
import '../ui/shapes.dart';
import '../ui/springs.dart';
import '../ui/theme.dart';
import '../ui/tokens.dart';
import 'catalog/item_gallery.dart';

part 'item_editor_fields.dart';
part 'item_editor_gallery.dart';
part 'item_editor_inputs.dart';
part 'item_editor_toggle.dart';

/// Opens the item editor as a full page; resolves to true after a save.
Future<bool?> openItemEditor(BuildContext context, AppState state, [InventoryItem? item]) =>
    Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => ItemEditor(state: state, item: item),
      ),
    );

/// Add or change an inventory item, after AgroLens' article editor: app bar
/// title, a 16:9 cover photo, the name, the category field with quick
/// chips, the description with up to eight description photos, the total
/// in the expressive stepper and the 'Bisa dipinjam' toggle card; one wide
/// 'Simpan barang' button at the bottom.
class ItemEditor extends StatefulWidget {
  const ItemEditor({required this.state, this.item, super.key});
  final AppState state;
  final InventoryItem? item;
  @override
  State<ItemEditor> createState() => _ItemEditorState();
}

class _ItemEditorState extends State<ItemEditor> {
  final form = GlobalKey<FormState>();
  final _saveKey = GlobalKey();
  late final name = TextEditingController(text: widget.item?.name),
      description = TextEditingController(text: widget.item?.description);
  late final category = TextEditingController(text: widget.item?.category),
      total = TextEditingController(text: '${widget.item?.total ?? 1}'),
      code = TextEditingController(text: widget.item?.code);
  late bool enabled = widget.item?.enabled ?? true;

  /// Preset icon picked for the category; null keeps its current icon.
  String? iconKey;

  /// Icon stored for the category name now in the field.
  String? get _storedIcon => categoryIcons[category.text.trim().toLowerCase()];
  bool saving = false;
  XFile? photo;
  Future<Uint8List>? photoBytes;
  late final List<_GalleryEntry> gallery = [
    for (final id in widget.item?.galleryIds ?? const <String>[]) _GalleryEntry.saved(id),
  ];
  String? error;

  int get reserved => widget.item?.reserved ?? 0;

  @override
  void initState() {
    super.initState();
    iconKey = _storedIcon;
    category.addListener(_syncIcon);
  }

  /// Switching to an existing category shows its saved icon; a new name
  /// keeps whatever was picked.
  void _syncIcon() {
    final stored = _storedIcon;
    if (stored != null && stored != iconKey) setState(() => iconKey = stored);
  }

  @override
  void dispose() {
    category.removeListener(_syncIcon);
    for (final c in [name, description, category, total, code]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> save() async {
    if (saving) return;
    if (!form.currentState!.validate()) {
      HapticFeedback.heavyImpact();
      return;
    }
    setState(() {
      saving = true;
      error = null;
    });
    try {
      final count = int.parse(total.text.trim());
      var imageId = widget.item?.imageId;
      if (photo != null) {
        imageId = await widget.state.api.upload(photo!, bucket: 'item-images');
      }
      // In display order; new photos upload one at a time so a slow link
      // does not hold several 2 MB bodies at once.
      final galleryIds = <String>[
        for (final entry in gallery) entry.id ?? await widget.state.api.upload(entry.file!, bucket: 'item-images'),
      ];
      final categoryName = category.text.trim();
      if (iconKey != null && iconKey != _storedIcon) {
        await widget.state.saveCategoryIcon(categoryName, iconKey!);
      }
      await widget.state.mutate(
        widget.item == null ? 'api/items' : 'api/items/${widget.item!.id}',
        method: widget.item == null ? 'POST' : 'PATCH',
        data: {
          'name': name.text.trim(),
          'description': description.text.trim(),
          'category': categoryName,
          'code': code.text.trim().toUpperCase(),
          'quantity_total': count,
          'quantity_available': count - reserved,
          'is_available': enabled,
          'image_id': imageId ?? '',
          'gallery_image_ids': galleryIds,
        },
      );
      if (mounted) {
        HapticFeedback.mediumImpact();
        final origin = _saveKey.currentContext;
        if (origin != null && origin.mounted) {
          final scheme = context.colors;
          ShapeBurst.show(
            context,
            origin: ShapeBurst.centerOf(origin),
            count: 22,
            colors: [scheme.primary, scheme.tertiary, scheme.secondary, context.palette.hero],
          );
        }
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        HapticFeedback.heavyImpact();
        setState(() => error = e.toString());
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Future<void> pickPhoto() async {
    final picked = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 1600, imageQuality: 75);
    if (mounted && picked != null) {
      setState(() {
        photo = picked;
        photoBytes = picked.readAsBytes();
      });
    }
  }

  Future<void> pickGallery() async {
    final remaining = _galleryLimit - gallery.length;
    if (remaining <= 0) return;
    final picker = ImagePicker();
    // The platform multi-picker needs a limit of at least 2.
    final picked = remaining == 1
        ? [?await picker.pickImage(source: ImageSource.gallery, maxWidth: 1600, imageQuality: 75)]
        : await picker.pickMultiImage(maxWidth: 1600, imageQuality: 75, limit: remaining);
    if (!mounted || picked.isEmpty) return;
    setState(() => gallery.addAll(picked.take(remaining).map(_GalleryEntry.picked)));
  }

  String? _required(String? value) => (value?.trim().isEmpty ?? true) ? 'Kolom ini wajib diisi.' : null;

  String? _total(String? value) {
    final count = int.tryParse(value?.trim() ?? '');
    if (value?.trim().isEmpty ?? true) return 'Kolom ini wajib diisi.';
    if (count == null || count < 0) return 'Masukkan stok 0 atau lebih.';
    if (count < reserved) return 'Minimal $reserved unit masih digunakan.';
    return null;
  }

  /// Optional; when given, starts with a letter or digit, up to 16 of
  /// A–Z, 0–9 and '-', unique among the items already loaded.
  String? _code(String? value) {
    final text = value?.trim().toUpperCase() ?? '';
    if (text.isEmpty) return null;
    if (!RegExp(r'^[A-Z0-9][A-Z0-9-]{0,15}$').hasMatch(text)) {
      return 'Kode hanya huruf, angka, dan tanda hubung (maks. 16).';
    }
    final taken = widget.state.items.any((i) => i.id != widget.item?.id && i.code?.toUpperCase() == text);
    return taken ? 'Kode barang sudah dipakai barang lain.' : null;
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.item != null;
    final scheme = context.colors;
    final categories = {
      for (final item in widget.state.items)
        if (item.category.trim().isNotEmpty) item.category.trim(),
    }.toList()..sort((x, y) => x.toLowerCase().compareTo(y.toLowerCase()));
    Widget limit(Widget child) => Align(
      alignment: Alignment.topCenter,
      heightFactor: 1,
      child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 720), child: child),
    );
    return PopScope(
      canPop: !saving,
      child: Scaffold(
        appBar: AppBar(title: Text(editing ? 'Ubah barang' : 'Barang baru')),
        body: Form(
          key: form,
          child: limit(
            ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
              children: [
                _CoverPicker(
                  photo: photoBytes,
                  current: widget.item?.imageUrl ?? '',
                  state: widget.state,
                  onTap: saving ? null : pickPhoto,
                ),
                const SizedBox(height: 20),
                ExpressiveTextField(
                  controller: name,
                  label: 'Nama barang',
                  icon: Icons.inventory_2_outlined,
                  shape: ExpressiveShape.cookie9,
                  enabled: !saving,
                  maxLength: 160,
                  capitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  validator: _required,
                ),
                const SizedBox(height: 12),
                ExpressiveTextField(
                  controller: code,
                  label: 'Kode barang',
                  icon: Icons.tag_rounded,
                  shape: ExpressiveShape.gem,
                  hint: 'mis. KAM-01 (opsional; kosong = ID otomatis)',
                  enabled: !saving,
                  maxLength: 16,
                  capitalization: TextCapitalization.characters,
                  textInputAction: TextInputAction.next,
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp('[A-Za-z0-9-]')),
                    TextInputFormatter.withFunction((_, v) => v.copyWith(text: v.text.toUpperCase())),
                  ],
                  validator: _code,
                ),
                const SizedBox(height: 12),
                _CategoryField(
                  controller: category,
                  options: categories,
                  enabled: !saving,
                  validator: _required,
                  iconKey: iconKey,
                  onIcon: (key) => setState(() => iconKey = key),
                ),
                const SizedBox(height: 12),
                ExpressiveTextField(
                  controller: description,
                  label: 'Deskripsi',
                  icon: Icons.notes_rounded,
                  shape: ExpressiveShape.sunny8,
                  hint: 'Kelengkapan, kondisi, atau cara pakai (opsional)',
                  enabled: !saving,
                  minLines: 4,
                  maxLines: 10,
                  maxLength: 2000,
                  keyboardType: TextInputType.multiline,
                  textInputAction: TextInputAction.newline,
                ),
                const SizedBox(height: 12),
                _GalleryField(
                  entries: gallery,
                  state: widget.state,
                  enabled: !saving,
                  onAdd: pickGallery,
                  onRemove: (i) => setState(() => gallery.removeAt(i)),
                ),
                const SizedBox(height: 12),
                GroupCard(
                  title: 'Jumlah total',
                  icon: Icons.numbers_rounded,
                  shape: ExpressiveShape.flower8,
                  value: reserved > 0 ? '$reserved dipakai' : null,
                  child: _CountStepper(controller: total, min: reserved, enabled: !saving, validator: _total),
                ),
                const SizedBox(height: 12),
                _LendableToggle(value: enabled, onChanged: saving ? null : (value) => setState(() => enabled = value)),
                if (error != null) ...[const SizedBox(height: 16), _ErrorNote(error!)],
              ],
            ),
          ),
        ),
        bottomNavigationBar: SafeArea(
          child: limit(
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: FilledButton.icon(
                key: _saveKey,
                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56)),
                onPressed: saving ? null : save,
                icon: saving
                    ? SizedBox.square(
                        dimension: 28,
                        child: ExpressiveLoadingIndicator(size: 28, color: scheme.onSurfaceVariant),
                      )
                    : ShapeIcon(
                        icon: Icons.check_rounded,
                        shape: ExpressiveShape.cookie9,
                        size: 28,
                        fill: scheme.onPrimary,
                        foreground: scheme.primary,
                        iconScale: .6,
                      ),
                label: Text(saving ? 'Menyimpan...' : 'Simpan barang'),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
