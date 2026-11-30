import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../application/audio_player/audio_player_cubit.dart';
import '../../../domain/audio/entities.dart';
import '../../design_system/components.dart';
import 'audio_seek_bar.dart';

/// Full player for one [track]: title, scrubbable progress, back 10 s,
/// play/pause, forward 30 s and playback speed. Controls other than play
/// are enabled once this track is the current one. Playback is app-wide, so
/// it continues when leaving the page or the app.
class AudioPlayerCard extends StatelessWidget {
  const AudioPlayerCard({super.key, required this.track});

  final AudioTrack track;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<AudioPlayerCubit>();
    final state = context.watch<AudioPlayerCubit>().state;
    final isCurrent = state.isCurrent(track.id);
    final isPlaying = isCurrent && state.isPlaying;
    final isLoading = isCurrent && state.isLoading;
    final error = isCurrent ? state.error : null;
    final subtitle = track.subtitle;

    return Container(
      margin: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 14),
      decoration: BoxDecoration(
        color: context.colors.sagePale,
        borderRadius: BorderRadius.circular(AppRadii.xl),
        border: Border.all(color: context.colors.sageSoft),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              IconTile(
                icon: Icons.headphones_outlined,
                background: context.colors.surface,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Eyebrow('Listen'),
                    const SizedBox(height: 3),
                    Text(track.title, style: context.text.titleLarge),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(subtitle, style: context.text.bodySmall),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              _SpeedButton(
                speed: isCurrent ? state.speed : 1.0,
                onPressed: isCurrent ? cubit.cycleSpeed : null,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          AudioSeekBar(
            position: isCurrent ? state.position : Duration.zero,
            duration: isCurrent ? state.duration : Duration.zero,
            bufferedPosition:
                isCurrent ? state.bufferedPosition : Duration.zero,
            onSeek: isCurrent ? cubit.seek : null,
          ),
          const SizedBox(height: AppSpacing.xs),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton(
                tooltip: 'Back 10 seconds',
                iconSize: 30,
                color: context.colors.sage,
                icon: const Icon(Icons.replay_10),
                onPressed: isCurrent ? cubit.skipBackward : null,
              ),
              const SizedBox(width: AppSpacing.lg),
              PlayPauseButton(
                isPlaying: isPlaying,
                isLoading: isLoading,
                size: 64,
                onPressed: () => cubit.toggle(track),
              ),
              const SizedBox(width: AppSpacing.lg),
              IconButton(
                tooltip: 'Forward 30 seconds',
                iconSize: 30,
                color: context.colors.sage,
                icon: const Icon(Icons.forward_30),
                onPressed: isCurrent ? cubit.skipForward : null,
              ),
            ],
          ),
          if (error != null)
            _ErrorRow(message: error, onRetry: () => cubit.play(track)),
        ],
      ),
    );
  }
}

/// Round sage play/pause button that shows a spinner while loading.
class PlayPauseButton extends StatelessWidget {
  const PlayPauseButton({
    super.key,
    required this.isPlaying,
    required this.isLoading,
    required this.onPressed,
    this.size = 48,
  });

  final bool isPlaying;
  final bool isLoading;
  final VoidCallback onPressed;
  final double size;

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return Container(
        width: size,
        height: size,
        padding: EdgeInsets.all(size * 0.3),
        decoration: BoxDecoration(
          color: context.colors.sageFill,
          shape: BoxShape.circle,
        ),
        child: const CircularProgressIndicator(
          strokeWidth: 2.5,
          color: Colors.white,
        ),
      );
    }
    return IconButton(
      tooltip: isPlaying ? 'Pause' : 'Play',
      onPressed: onPressed,
      icon: Icon(
        isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
        size: size * 0.5,
      ),
      style: IconButton.styleFrom(
        fixedSize: Size.square(size),
        minimumSize: Size.square(size),
        padding: EdgeInsets.zero,
        backgroundColor: context.colors.sageFill,
        foregroundColor: Colors.white,
        shape: const CircleBorder(),
        elevation: size >= 56 ? 2 : 0,
        shadowColor: context.colors.sageDark.withValues(alpha: 0.4),
      ),
    );
  }
}

class _SpeedButton extends StatelessWidget {
  const _SpeedButton({required this.speed, required this.onPressed});

  final double speed;
  final VoidCallback? onPressed;

  static String _label(double speed) {
    final text = speed == speed.roundToDouble()
        ? speed.toStringAsFixed(0)
        : speed.toString();
    return '${text}x';
  }

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        backgroundColor: context.colors.surface,
        disabledBackgroundColor: context.colors.surface.withValues(alpha: 0.6),
        minimumSize: const Size(52, 34),
        padding: const EdgeInsets.symmetric(horizontal: 10),
        shape: StadiumBorder(side: BorderSide(color: context.colors.sageSoft)),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      child: Semantics(
        label: 'Playback speed ${_label(speed)}',
        excludeSemantics: true,
        child: Text(
          _label(speed),
          style: context.textStyles.buttonSmall.copyWith(
            color: onPressed == null
                ? context.colors.inkFaint
                : context.colors.sage,
          ),
        ),
      ),
    );
  }
}

class _ErrorRow extends StatelessWidget {
  const _ErrorRow({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: AppSpacing.sm),
      padding: const EdgeInsets.fromLTRB(12, 4, 4, 4),
      decoration: BoxDecoration(
        color: context.colors.errorPale,
        borderRadius: BorderRadius.circular(AppRadii.md),
      ),
      child: Row(
        children: [
          Icon(
            Icons.error_outline_rounded,
            color: context.colors.error,
            size: 20,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(child: Text(message, style: context.text.bodySmall)),
          TextButton(onPressed: onRetry, child: const Text('Retry')),
        ],
      ),
    );
  }
}
