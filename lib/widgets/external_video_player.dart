import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

class ExternalVideoPlayer extends StatefulWidget {
  const ExternalVideoPlayer({
    super.key,
    required this.url,
    this.thumbnailUrl,
    required this.onOpenOriginal,
  });

  final String url;
  final String? thumbnailUrl;
  final VoidCallback onOpenOriginal;

  @override
  State<ExternalVideoPlayer> createState() => _ExternalVideoPlayerState();
}

class _ExternalVideoPlayerState extends State<ExternalVideoPlayer> {
  late final VideoPlayerController _controller;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _controller = VideoPlayerController.networkUrl(
      Uri.parse(widget.url),
      httpHeaders: const {
        'User-Agent':
            'Mozilla/5.0 (Linux; Android 14) AppleWebKit/537.36 Chrome/124 Mobile Safari/537.36',
      },
    );
    _initialize();
  }

  Future<void> _initialize() async {
    try {
      await _controller.initialize();
      await _controller.setLooping(false);
      if (mounted) setState(() {});
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: AspectRatio(
        aspectRatio: _controller.value.isInitialized
            ? _controller.value.aspectRatio
            : 16 / 9,
        child: Stack(
          fit: StackFit.expand,
          alignment: Alignment.center,
          children: [
            if (_controller.value.isInitialized)
              GestureDetector(
                onTap: () {
                  if (_controller.value.isPlaying) {
                    _controller.pause();
                  } else {
                    _controller.play();
                  }
                  setState(() {});
                },
                child: VideoPlayer(_controller),
              )
            else if (widget.thumbnailUrl != null)
              Image.network(
                widget.thumbnailUrl!,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) =>
                    ColoredBox(color: Colors.black),
              )
            else
              const ColoredBox(color: Colors.black),
            if (_failed)
              Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  child: Text(
                    'Não foi possível reproduzir este vídeo.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: Colors.white,
                    ),
                  ),
                ),
              )
            else if (!_controller.value.isInitialized)
              const Center(
                child: CircularProgressIndicator(color: Colors.white),
              )
            else ...[
              if (!_controller.value.isPlaying)
                Center(
                  child: IconButton.filled(
                    onPressed: () {
                      _controller.play();
                      setState(() {});
                    },
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.black.withValues(alpha: 0.62),
                      foregroundColor: Colors.white,
                    ),
                    iconSize: 34,
                    icon: const Icon(Icons.play_arrow_rounded),
                  ),
                ),
              Positioned(
                left: 8,
                right: 8,
                bottom: 4,
                child: VideoProgressIndicator(
                  _controller,
                  allowScrubbing: true,
                  colors: VideoProgressColors(
                    playedColor: theme.colorScheme.primary,
                    bufferedColor: Colors.white54,
                    backgroundColor: Colors.white30,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
