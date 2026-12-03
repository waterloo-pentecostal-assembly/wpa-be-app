import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:photo_view/photo_view.dart';

import 'app_button.dart';

/// Opens [url] full screen over everything (including the bottom bar):
/// pinch or double-tap to zoom, close with the button or back.
///
/// [placeholderUrl] is shown while [url] loads, e.g. an already cached
/// thumbnail while the full-size photo downloads. [title] (e.g. the person's
/// name) is shown next to the close button.
Future<void> showImagePreview(
  BuildContext context, {
  required String url,
  String? placeholderUrl,
  String? title,
}) {
  return showGeneralDialog<void>(
    context: context,
    useRootNavigator: true,
    barrierDismissible: false,
    barrierColor: Colors.black.withValues(alpha: 0.92),
    barrierLabel: 'Close photo',
    transitionDuration: const Duration(milliseconds: 180),
    transitionBuilder: (_, animation, __, child) =>
        FadeTransition(opacity: animation, child: child),
    pageBuilder: (_, __, ___) => ImagePreview(
      url: url,
      placeholderUrl: placeholderUrl,
      title: title,
    ),
  );
}

/// Full-screen zoomable image with a close button. Shown by
/// [showImagePreview]; use that rather than pushing this directly.
class ImagePreview extends StatelessWidget {
  const ImagePreview({
    super.key,
    required this.url,
    this.placeholderUrl,
    this.title,
  });

  final String url;
  final String? placeholderUrl;
  final String? title;

  void _close(BuildContext context) =>
      Navigator.of(context, rootNavigator: true).pop();

  @override
  Widget build(BuildContext context) {
    final placeholder = placeholderUrl;
    final title = this.title;
    return Material(
      type: MaterialType.transparency,
      child: Stack(
        children: [
          Positioned.fill(
            child: Semantics(
              image: true,
              label: title == null ? 'Photo' : 'Photo of $title',
              child: PhotoView(
                backgroundDecoration:
                    const BoxDecoration(color: Colors.transparent),
                imageProvider: CachedNetworkImageProvider(url),
                minScale: PhotoViewComputedScale.contained,
                maxScale: PhotoViewComputedScale.covered * 3,
                initialScale: PhotoViewComputedScale.contained,
                loadingBuilder: (_, __) => placeholder == null ||
                        placeholder.isEmpty ||
                        placeholder == url
                    ? const Center(
                        child: CircularProgressIndicator(color: Colors.white),
                      )
                    : Center(
                        child: CachedNetworkImage(
                          imageUrl: placeholder,
                          fit: BoxFit.contain,
                          errorWidget: (_, __, ___) => const SizedBox.shrink(),
                        ),
                      ),
                errorBuilder: (_, __, ___) => const Center(
                  child: Icon(
                    Icons.broken_image_outlined,
                    color: Colors.white70,
                    size: 48,
                  ),
                ),
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  CircleIconButton(
                    icon: Icons.close_rounded,
                    tooltip: 'Close',
                    variant: CircleIconButtonVariant.glass,
                    onPressed: () => _close(context),
                  ),
                  if (title != null && title.trim().isNotEmpty) ...[
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        title.trim(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: 'DM Sans',
                          fontWeight: FontWeight.w600,
                          fontSize: 16,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Makes [child] open [url] in [showImagePreview] when tapped.
///
/// Wrap any image that should be viewable full screen. Does nothing (returns
/// [child] as is) when [url] is null or empty, or [enabled] is false, so
/// callers can wrap unconditionally. A tap here wins over an enclosing
/// card's or list tile's tap.
class PreviewableImage extends StatelessWidget {
  const PreviewableImage({
    super.key,
    required this.url,
    required this.child,
    this.placeholderUrl,
    this.title,
    this.semanticLabel,
    this.enabled = true,
  });

  /// Image shown in the preview.
  final String? url;

  /// Shown while [url] loads (see [showImagePreview]).
  final String? placeholderUrl;

  /// Shown in the preview (see [showImagePreview]).
  final String? title;

  /// Screen-reader label of the tap target. Defaults to "View photo".
  final String? semanticLabel;

  final bool enabled;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final url = this.url;
    if (!enabled || url == null || url.isEmpty) return child;
    void open() => showImagePreview(
          context,
          url: url,
          placeholderUrl: placeholderUrl,
          title: title,
        );
    return Semantics(
      button: true,
      label: semanticLabel ?? 'View photo',
      onTap: open,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        onTap: open,
        child: MouseRegion(cursor: SystemMouseCursors.click, child: child),
      ),
    );
  }
}
