import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:photo_view/photo_view.dart';

import 'app_button.dart';

/// Looks up a larger version of the image at [url] (e.g. the full-size
/// profile photo for an avatar thumbnail): `null` when there is none.
typedef FullSizeImageResolver = Future<String?> Function(String url);

/// Provides the [FullSizeImageResolver] used by [PreviewableImage]s with
/// `findFullSize`. The app installs one above its router; without one,
/// previews show the image they were given.
class FullSizeImageScope extends InheritedWidget {
  const FullSizeImageScope({
    super.key,
    required this.resolve,
    required super.child,
  });

  final FullSizeImageResolver resolve;

  static FullSizeImageResolver? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<FullSizeImageScope>()?.resolve;

  @override
  bool updateShouldNotify(FullSizeImageScope oldWidget) =>
      resolve != oldWidget.resolve;
}

/// Opens [url] full screen over everything (including the bottom bar):
/// pinch or double-tap to zoom, close with the button or back.
///
/// [placeholderUrl] is shown while [url] loads, e.g. an already cached
/// thumbnail while the full-size photo downloads. [title] (e.g. the person's
/// name) is shown next to the close button.
///
/// With [fullSizeUrl], [url] is shown while it resolves and is replaced by
/// the larger image if it resolves to one.
Future<void> showImagePreview(
  BuildContext context, {
  required String url,
  String? placeholderUrl,
  String? title,
  Future<String?>? fullSizeUrl,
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
      fullSizeUrl: fullSizeUrl,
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
    this.fullSizeUrl,
  });

  final String url;
  final String? placeholderUrl;
  final String? title;

  /// A larger image shown instead of [url] once it resolves (see
  /// [showImagePreview]).
  final Future<String?>? fullSizeUrl;

  void _close(BuildContext context) =>
      Navigator.of(context, rootNavigator: true).pop();

  @override
  Widget build(BuildContext context) {
    final title = this.title;
    final fullSize = fullSizeUrl;
    return Material(
      type: MaterialType.transparency,
      child: Stack(
        children: [
          Positioned.fill(
            child: Semantics(
              image: true,
              label: title == null ? 'Photo' : 'Photo of $title',
              child: fullSize == null
                  ? _ZoomablePhoto(url: url, placeholderUrl: placeholderUrl)
                  : FutureBuilder<String?>(
                      future: fullSize,
                      builder: (context, snapshot) {
                        final larger = snapshot.data;
                        // Still looking, failed or none: keep showing [url].
                        if (larger == null || larger.isEmpty) {
                          return _ZoomablePhoto(
                            url: url,
                            placeholderUrl: placeholderUrl,
                          );
                        }
                        // The image shown so far stays up while it loads.
                        return _ZoomablePhoto(url: larger, placeholderUrl: url);
                      },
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

/// Pinch / double-tap zoomable [url], showing [placeholderUrl] (or a
/// spinner) while it loads.
class _ZoomablePhoto extends StatelessWidget {
  const _ZoomablePhoto({required this.url, this.placeholderUrl});

  final String url;
  final String? placeholderUrl;

  @override
  Widget build(BuildContext context) {
    final placeholder = placeholderUrl;
    return PhotoView(
      // A new image starts at the default zoom.
      key: ValueKey(url),
      backgroundDecoration: const BoxDecoration(color: Colors.transparent),
      imageProvider: CachedNetworkImageProvider(url),
      minScale: PhotoViewComputedScale.contained,
      maxScale: PhotoViewComputedScale.covered * 3,
      initialScale: PhotoViewComputedScale.contained,
      loadingBuilder: (_, __) =>
          placeholder == null || placeholder.isEmpty || placeholder == url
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
    );
  }
}

/// [resolve]s [url], treating any failure as "no larger image".
Future<String?> _lookUp(FullSizeImageResolver resolve, String url) async {
  try {
    return await resolve(url);
  } catch (_) {
    return null;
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
    this.findFullSize = false,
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

  /// Whether to look up a larger version of [url] with the
  /// [FullSizeImageScope]'s resolver when opened, and show it once found.
  final bool findFullSize;

  @override
  Widget build(BuildContext context) {
    final url = this.url;
    if (!enabled || url == null || url.isEmpty) return child;
    final resolve = findFullSize ? FullSizeImageScope.maybeOf(context) : null;
    void open() => showImagePreview(
          context,
          url: url,
          placeholderUrl: placeholderUrl,
          title: title,
          fullSizeUrl: resolve == null ? null : _lookUp(resolve, url),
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
