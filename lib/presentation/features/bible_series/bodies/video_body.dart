import 'package:material_ui/material_ui.dart';
import 'package:video_player/video_player.dart';
import 'package:youtube_player_flutter/youtube_player_flutter.dart';

import '../../../../domain/bible_series/entities.dart';
import '../../../design_system/components.dart';

/// YouTube links use the YouTube player; other links use video_player.
class VideoBodyView extends StatefulWidget {
  const VideoBodyView({super.key, required this.body});

  final VideoBody body;

  @override
  State<VideoBodyView> createState() => _VideoBodyViewState();
}

class _VideoBodyViewState extends State<VideoBodyView> {
  VideoPlayerController? _video;
  YoutubePlayerController? _youtube;
  bool _initialized = false;

  @override
  void initState() {
    super.initState();
    final url = widget.body.link;
    final youtubeId = YoutubePlayerController.convertUrlToId(url);
    if (youtubeId != null) {
      _youtube = YoutubePlayerController.fromVideoId(
        videoId: youtubeId,
        autoPlay: false,
        params: const YoutubePlayerParams(mute: false),
      );
      _initialized = true;
    } else {
      final uri = Uri.tryParse(url);
      if (uri == null) return;
      _video = VideoPlayerController.networkUrl(uri)
        ..initialize().then((_) {
          if (mounted) setState(() => _initialized = true);
        }).catchError((Object _) {});
    }
  }

  @override
  void dispose() {
    _video?.dispose();
    _youtube?.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.body.title.isNotEmpty) ...[
          Text(widget.body.title, style: context.text.titleLarge),
          const SizedBox(height: AppSpacing.md),
        ],
        DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: const BorderRadius.all(Radius.circular(AppRadii.xl)),
            boxShadow: context.colors.shadowSoft,
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppRadii.xl),
            child: _player(context),
          ),
        ),
      ],
    );
  }

  Widget _player(BuildContext context) {
    if (!_initialized) {
      return Container(
        height: 200,
        color: context.colors.sageDark,
        child: Center(
          child: CircularProgressIndicator(color: context.colors.sageSoft),
        ),
      );
    }
    if (_youtube != null) {
      return Theme(
        data: Theme.of(context).copyWith(
          extensions: [
            ...Theme.of(context).extensions.values,
            YoutubePlayerTheme(
              progressBarActiveColor: context.colors.sageSoft,
            ),
          ],
        ),
        child: YoutubePlayer(controller: _youtube!),
      );
    }
    return AspectRatio(
      aspectRatio: _video!.value.aspectRatio,
      child: Stack(
        alignment: Alignment.bottomCenter,
        children: [
          VideoPlayer(_video!),
          _ControlsOverlay(controller: _video!),
          VideoProgressIndicator(
            _video!,
            allowScrubbing: true,
            colors: VideoProgressColors(
              playedColor: context.colors.sageSoft,
              backgroundColor: context.colors.inkFaint,
              bufferedColor: context.colors.line,
            ),
          ),
        ],
      ),
    );
  }
}

class _ControlsOverlay extends StatelessWidget {
  const _ControlsOverlay({required this.controller});

  final VideoPlayerController controller;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<VideoPlayerValue>(
      valueListenable: controller,
      builder: (context, value, _) => GestureDetector(
        onTap: () => value.isPlaying ? controller.pause() : controller.play(),
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 50),
          reverseDuration: const Duration(milliseconds: 200),
          child: value.isPlaying
              ? const SizedBox.expand()
              : ColoredBox(
                  color: context.colors.sageDeep.withValues(alpha: 0.35),
                  child: Center(
                    child: Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withValues(alpha: 0.92),
                      ),
                      child: Icon(
                        Icons.play_arrow_rounded,
                        // On the white disc.
                        color: context.colors.sageFill,
                        size: 44,
                      ),
                    ),
                  ),
                ),
        ),
      ),
    );
  }
}
