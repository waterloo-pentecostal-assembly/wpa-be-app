import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:photo_view/photo_view.dart';

import '../../../../application/completions/content_detail_cubit.dart';
import '../../../../domain/common/media_upload.dart';
import '../../../design_system/components.dart';
import '../../../foundation/platform/image_picking.dart';
import '../../../foundation/platform/picked_image.dart';

/// Photo response: pick, upload progress, preview (tap to zoom), remove.
class ImageInputBodyView extends StatelessWidget {
  const ImageInputBodyView({super.key, required this.bodyIndex});

  final int bodyIndex;

  @override
  Widget build(BuildContext context) {
    final key = '$bodyIndex';
    final upload =
        context.select((ContentDetailCubit c) => c.state.uploads[key]);
    final urls = context.select(
      (ContentDetailCubit c) => c.state.imageUrls[key] ?? const <String>[],
    );
    if (upload != null) return _UploadProgress(upload);
    if (urls.isNotEmpty) {
      return _UploadedImage(bodyIndex: bodyIndex, url: urls.first);
    }
    return _PickButton(bodyIndex: bodyIndex);
  }
}

/// Dashed-feel pale card inviting a photo.
class _Frame extends StatelessWidget {
  const _Frame({required this.child, this.onTap});

  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      color: context.colors.sagePale,
      borderColor: context.colors.sageLine,
      shadow: false,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      onTap: onTap,
      child: Center(child: child),
    );
  }
}

class _PickButton extends StatelessWidget {
  const _PickButton({required this.bodyIndex});

  final int bodyIndex;

  Future<void> _pick(BuildContext context) async {
    final cubit = context.read<ContentDetailCubit>();
    final image = await pickImageFromGallery();
    if (image != null) await cubit.uploadImage(bodyIndex, image);
  }

  @override
  Widget build(BuildContext context) {
    return _Frame(
      onTap: () => _pick(context),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircleIconButton(
            icon: Icons.add_a_photo,
            tooltip: 'Upload Photo',
            variant: CircleIconButtonVariant.filled,
            size: 52,
            iconSize: 24,
            onPressed: () => _pick(context),
          ),
          const SizedBox(height: AppSpacing.md),
          Text('Upload Photo!', style: context.text.titleMedium),
        ],
      ),
    );
  }
}

class _UploadProgress extends StatelessWidget {
  const _UploadProgress(this.upload);

  final UploadHandle upload;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<UploadProgress>(
      stream: upload.progress,
      builder: (context, snapshot) {
        final percent = snapshot.data?.percent ?? 0;
        return _Frame(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 280),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('$percent%', style: context.text.headlineSmall),
                const SizedBox(height: AppSpacing.md),
                AppProgressBar(value: percent / 100),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _UploadedImage extends StatelessWidget {
  const _UploadedImage({required this.bodyIndex, required this.url});

  final int bodyIndex;
  final String url;

  @override
  Widget build(BuildContext context) {
    final state = context.read<ContentDetailCubit>().state;
    final key = '$bodyIndex';
    final thumbnail = state.thumbnailUrls[key]?.firstOrNull;
    final local = state.localImages[key]?.firstOrNull;
    final Widget preview = thumbnail != null
        ? CachedNetworkImage(imageUrl: thumbnail, fit: BoxFit.cover)
        : local != null
            ? PickedImageView(image: local)
            : CachedNetworkImage(imageUrl: url);

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: FractionallySizedBox(
          widthFactor: 0.8,
          child: Stack(
            children: [
              GestureDetector(
                onTap: () => _showZoomable(context, url),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: const BorderRadius.all(Radius.circular(18)),
                    boxShadow: context.colors.shadowSoft,
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: preview,
                  ),
                ),
              ),
              Positioned(
                top: 10,
                right: 10,
                child: CircleIconButton(
                  icon: Icons.close_rounded,
                  tooltip: 'Remove photo',
                  variant: CircleIconButtonVariant.glass,
                  size: 36,
                  iconSize: 18,
                  onPressed: () =>
                      context.read<ContentDetailCubit>().deleteImage(bodyIndex),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static void _showZoomable(BuildContext context, String url) {
    showDialog<void>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.85),
      builder: (dialogContext) => Stack(
        children: [
          Center(
            child: FractionallySizedBox(
              widthFactor: 0.9,
              heightFactor: 0.8,
              child: PhotoView(
                backgroundDecoration:
                    const BoxDecoration(color: Colors.transparent),
                imageProvider: CachedNetworkImageProvider(url),
                minScale: PhotoViewComputedScale.contained * 0.8,
                maxScale: PhotoViewComputedScale.covered * 2,
                loadingBuilder: (_, __) => const Center(
                  child: CircularProgressIndicator(color: Colors.white),
                ),
              ),
            ),
          ),
          Positioned(
            left: 30,
            top: 30,
            child: SafeArea(
              child: CircleIconButton(
                icon: Icons.close_rounded,
                tooltip: 'Close',
                variant: CircleIconButtonVariant.glass,
                onPressed: () =>
                    Navigator.of(dialogContext, rootNavigator: true).pop(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
