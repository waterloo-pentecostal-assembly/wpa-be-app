import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import '../tokens.dart';
import 'image_preview.dart';

/// Colour pairs (background, foreground) for initials avatars.
List<(Color, Color)> _tones(AppPalette c) => [
      (c.sageSoft, c.sage),
      (c.amberPale, c.amberDeep),
      (c.lavender, c.lavenderDeep),
      (c.mist, c.mistDeep),
    ];

/// Up to two initials from a display name ("Ada Lovelace" -> "AL").
String initialsOf(String name) {
  final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
  final letters = parts.take(2).map((p) => p.characters.first.toUpperCase());
  return letters.join();
}

/// Round user photo.
///
/// Without a photo it shows the [name]'s initials on a soft tone (stable per
/// name), or the placeholder image when there is no name either.
///
/// Tapping a photo opens it full screen ([showImagePreview]), showing
/// [previewUrl] (e.g. the full-size profile photo) when given. Otherwise it
/// shows [imageUrl] and swaps in the full-size photo once the
/// [FullSizeImageScope] finds it (avatars only have the thumbnail).
/// Initials and the placeholder aren't tappable. Turn it off with
/// [previewable] where the avatar is purely decorative.
class AppAvatar extends StatelessWidget {
  const AppAvatar({
    super.key,
    this.imageUrl,
    this.size = AppSizes.avatar,
    this.name,
    this.borderColor,
    this.previewUrl,
    this.previewable = true,
  });

  final String? imageUrl;
  final double size;

  /// Larger image to open on tap; defaults to [imageUrl].
  final String? previewUrl;

  /// Whether tapping the photo opens it full screen.
  final bool previewable;

  /// Used for the initials fallback.
  final String? name;

  /// Optional ring (e.g. in overlapping stacks).
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final url = imageUrl;
    final fallback = _fallback(context);
    final avatar = ClipOval(
      child: SizedBox(
        height: size,
        width: size,
        child: url == null || url.isEmpty
            ? fallback
            : CachedNetworkImage(
                imageUrl: url,
                fit: BoxFit.cover,
                placeholder: (_, __) => fallback,
                errorWidget: (_, __, ___) => fallback,
              ),
      ),
    );
    final ring = borderColor;
    final framed = ring == null
        ? avatar
        : Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: ring, width: 2),
            ),
            child: avatar,
          );
    final hasPhoto = url != null && url.isNotEmpty;
    final preview = previewUrl;
    final name = this.name?.trim();
    final hasName = name != null && name.isNotEmpty;
    final hasPreview = preview != null && preview.isNotEmpty;
    return PreviewableImage(
      enabled: previewable && hasPhoto,
      url: hasPreview ? preview : url,
      placeholderUrl: url,
      findFullSize: !hasPreview,
      title: hasName ? name : null,
      semanticLabel: hasName ? 'View photo of $name' : 'View photo',
      child: framed,
    );
  }

  Widget _fallback(BuildContext context) {
    final initials = initialsOf(name ?? '');
    if (initials.isEmpty) {
      return Image.asset(AppAssets.profilePlaceholder, fit: BoxFit.cover);
    }
    final tones = _tones(context.colors);
    final (bg, fg) = tones[name!.hashCode.abs() % tones.length];
    return ColoredBox(
      color: bg,
      child: Center(
        child: Text(
          initials,
          maxLines: 1,
          textScaler: TextScaler.noScaling,
          style: TextStyle(
            fontFamily: 'DM Sans',
            fontWeight: FontWeight.w700,
            fontSize: size * 0.32,
            color: fg,
          ),
        ),
      ),
    );
  }
}

/// Overlapping avatars ("faces"), with a `+N` bubble for the rest.
///
/// A summary, so the faces don't open previews: they overlap, which makes
/// each one an ambiguous, tiny tap target. The group page lists members
/// individually, with previewable avatars.
class FacePile extends StatelessWidget {
  const FacePile({
    super.key,
    required this.people,
    this.size = 30,
    this.max = 4,
    this.ringColor,
    this.overflowCount,
  });

  /// (photo url, name) pairs.
  final List<(String?, String?)> people;
  final double size;
  final int max;

  /// Ring around each face; defaults to [AppPalette.surface].
  final Color? ringColor;

  /// Shown as `+N` after the faces. Defaults to the people not shown.
  final int? overflowCount;

  @override
  Widget build(BuildContext context) {
    final shown = people.take(max).toList();
    final rest = overflowCount ?? (people.length - shown.length);
    final step = size * 0.72;
    final count = shown.length + (rest > 0 ? 1 : 0);
    if (count == 0) return const SizedBox.shrink();
    final outer = size + 4;
    final ring = ringColor ?? context.colors.surface;
    return SizedBox(
      height: outer,
      width: outer + step * (count - 1),
      child: Stack(
        children: [
          for (var i = 0; i < shown.length; i++)
            Positioned(
              left: step * i,
              child: AppAvatar(
                imageUrl: shown[i].$1,
                name: shown[i].$2,
                size: size,
                borderColor: ring,
                previewable: false,
              ),
            ),
          if (rest > 0)
            Positioned(
              left: step * shown.length,
              child: Container(
                width: outer,
                height: outer,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: context.colors.sagePale,
                  border: Border.all(color: ring, width: 2),
                ),
                child: Text(
                  '+$rest',
                  textScaler: TextScaler.noScaling,
                  style: TextStyle(
                    fontFamily: 'DM Sans',
                    fontWeight: FontWeight.w700,
                    fontSize: size * 0.3,
                    color: context.colors.sage,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Network image with a soft placeholder while loading.
class AppNetworkImage extends StatelessWidget {
  const AppNetworkImage({
    super.key,
    required this.url,
    this.height,
    this.width,
    this.fit = BoxFit.cover,
  });

  final String url;
  final double? height;
  final double? width;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    Widget placeholder(BuildContext _, String __) => Container(
          height: height,
          width: width,
          color: context.colors.placeholder,
          alignment: Alignment.center,
          child: Icon(
            Icons.menu_book_outlined,
            color: context.colors.inkFaint,
          ),
        );
    if (url.isEmpty) return placeholder(context, url);
    return CachedNetworkImage(
      imageUrl: url,
      height: height,
      width: width,
      fit: fit,
      placeholder: placeholder,
      errorWidget: (c, u, _) => placeholder(c, u),
    );
  }
}
