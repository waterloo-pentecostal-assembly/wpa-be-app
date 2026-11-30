import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../application/audio_player/audio_player_cubit.dart';
import '../../../domain/audio/entities.dart';
import '../../design_system/components.dart';
import '../../foundation/navigation/app_navigator.dart';
import 'audio_player_card.dart';

/// Compact player floating above the navigation while a track is loaded:
/// progress, artwork, title, play/pause and close (stops playback).
/// Tapping it opens the content the track was started from.
class MiniPlayer extends StatelessWidget {
  const MiniPlayer({super.key});

  @override
  Widget build(BuildContext context) {
    final track = context.select((AudioPlayerCubit c) => c.state.track);
    return AnimatedSize(
      duration: AppDurations.fast,
      alignment: Alignment.topCenter,
      child: track == null
          ? const SizedBox(width: double.infinity)
          : _MiniPlayerBar(track: track),
    );
  }
}

class _MiniPlayerBar extends StatelessWidget {
  const _MiniPlayerBar({required this.track});

  final AudioTrack track;

  void _open(BuildContext context) {
    final origin = track.origin;
    if (origin == null) return;
    context.navigator.openContent(
      seriesId: origin.seriesId,
      contentId: origin.contentId,
      contentType: origin.contentType,
    );
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<AudioPlayerCubit>();
    final state = context.watch<AudioPlayerCubit>().state;
    final duration = state.duration.inMilliseconds;
    final progress =
        duration > 0 ? state.position.inMilliseconds / duration : 0.0;
    final artwork = track.artworkUrl;
    final subtitle = track.subtitle;

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 6, 10, 8),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: kReadingMaxWidth),
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppRadii.lg),
                boxShadow: context.colors.shadowRaised,
              ),
              child: Material(
                color: context.colors.sageDark,
                borderRadius: BorderRadius.circular(AppRadii.lg),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: track.origin == null ? null : () => _open(context),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(10, 8, 4, 6),
                        child: Row(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(AppRadii.sm),
                              child: artwork == null
                                  ? Container(
                                      width: 40,
                                      height: 40,
                                      color: context.colors.sageFill,
                                      child: const Icon(
                                        Icons.headphones_outlined,
                                        size: 20,
                                        color: Colors.white,
                                      ),
                                    )
                                  : AppNetworkImage(
                                      url: artwork,
                                      width: 40,
                                      height: 40,
                                    ),
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: Semantics(
                                label: 'Now playing',
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      track.title,
                                      style: context.text.titleSmall
                                          ?.copyWith(color: Colors.white),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    if (subtitle != null)
                                      Text(
                                        subtitle,
                                        style: context.text.bodySmall?.copyWith(
                                          color: Colors.white
                                              .withValues(alpha: 0.7),
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                  ],
                                ),
                              ),
                            ),
                            PlayPauseButton(
                              isPlaying: state.isPlaying,
                              isLoading: state.isLoading,
                              size: 40,
                              onPressed: () => cubit.toggle(track),
                            ),
                            IconButton(
                              tooltip: 'Stop',
                              color: Colors.white,
                              icon: const Icon(Icons.close_rounded),
                              onPressed: cubit.stop,
                            ),
                          ],
                        ),
                      ),
                      LinearProgressIndicator(
                        value: progress.clamp(0.0, 1.0),
                        minHeight: 3,
                        color: context.colors.onHeroSoft,
                        backgroundColor: Colors.white.withValues(alpha: 0.12),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
