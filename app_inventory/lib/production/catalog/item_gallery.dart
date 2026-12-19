import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/api.dart';
import '../../ui/springs.dart';
import '../../ui/tokens.dart';

/// Server path of one description photo.
String galleryPath(String id) => '/api/images/$id/';

/// An item's description photos as a Material 3 Expressive carousel: the
/// lead photo large and the next ones narrowing toward the edge (corners
/// 28), snapping one by one. A single photo shows as one wide card. Tapping
/// opens [showGalleryViewer] at that photo.
class ItemGallery extends StatelessWidget {
  const ItemGallery({required this.ids, required this.api, required this.picture, super.key});
  final List<String> ids;
  final ApiClient api;
  final Widget Function(String) picture;

  @override
  Widget build(BuildContext context) {
    if (ids.isEmpty) return const SizedBox.shrink();
    final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(28));
    Widget photo(int i) => Semantics(
      image: true,
      button: true,
      label: 'Foto ${i + 1} dari ${ids.length}. Ketuk untuk memperbesar.',
      child: picture(galleryPath(ids[i])),
    );
    if (ids.length == 1) {
      return AspectRatio(
        aspectRatio: 16 / 10,
        child: PressSpring(
          scale: .98,
          child: Material(
            shape: shape,
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => showGalleryViewer(context, ids: ids, api: api),
              child: photo(0),
            ),
          ),
        ),
      );
    }
    return SizedBox(
      height: 196,
      child: CarouselView.weighted(
        flexWeights: ids.length == 2 ? const [3, 2] : const [3, 2, 1],
        itemSnapping: true,
        shape: shape,
        padding: const EdgeInsets.symmetric(horizontal: 3),
        onTap: (i) {
          HapticFeedback.selectionClick();
          showGalleryViewer(context, ids: ids, api: api, initial: i);
        },
        children: [for (var i = 0; i < ids.length; i++) photo(i)],
      ),
    );
  }
}

/// Full-screen photo viewer: swipe between photos, pinch to zoom, a
/// counter pill and a round close button.
Future<void> showGalleryViewer(
  BuildContext context, {
  required List<String> ids,
  required ApiClient api,
  int initial = 0,
}) => Navigator.of(context).push(
  PageRouteBuilder<void>(
    opaque: false,
    barrierColor: const Color(0xF2000000),
    transitionDuration: reducedMotion(context) ? Duration.zero : const Duration(milliseconds: 260),
    pageBuilder: (_, _, _) => _GalleryViewer(ids: ids, api: api, initial: initial),
    transitionsBuilder: (_, animation, _, child) => FadeTransition(
      opacity: animation,
      child: ScaleTransition(
        scale: Tween(begin: .94, end: 1.0).animate(CurvedAnimation(parent: animation, curve: Curves.easeOutCubic)),
        child: child,
      ),
    ),
  ),
);

class _GalleryViewer extends StatefulWidget {
  const _GalleryViewer({required this.ids, required this.api, required this.initial});
  final List<String> ids;
  final ApiClient api;
  final int initial;

  @override
  State<_GalleryViewer> createState() => _GalleryViewerState();
}

class _GalleryViewerState extends State<_GalleryViewer> {
  late final _pages = PageController(initialPage: widget.initial);
  late int _index = widget.initial;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Stack(
        children: [
          PageView.builder(
            controller: _pages,
            itemCount: widget.ids.length,
            onPageChanged: (i) {
              HapticFeedback.selectionClick();
              setState(() => _index = i);
            },
            itemBuilder: (context, i) => InteractiveViewer(
              maxScale: 4,
              child: Center(
                child: Image.network(
                  widget.api.imageUrl(galleryPath(widget.ids[i])),
                  headers: widget.api.authHeaders,
                  fit: BoxFit.contain,
                  semanticLabel: 'Foto ${i + 1} dari ${widget.ids.length}',
                  loadingBuilder: (context, child, progress) =>
                      progress == null ? child : const Center(child: CircularProgressIndicator(color: Colors.white)),
                  errorBuilder: (_, _, _) =>
                      const Icon(Icons.image_not_supported_outlined, color: Colors.white70, size: 48),
                ),
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
              child: Row(
                children: [
                  IconButton.filledTonal(
                    tooltip: 'Tutup',
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded),
                  ),
                  const Spacer(),
                  if (widget.ids.length > 1)
                    DecoratedBox(
                      decoration: const ShapeDecoration(color: Colors.white24, shape: StadiumBorder()),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                        child: Text(
                          '${_index + 1} / ${widget.ids.length}',
                          style: text.labelLarge?.copyWith(color: Colors.white, fontFeatures: tabular),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
