import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:open_filex/open_filex.dart';
import 'package:video_player/video_player.dart';

import '../../core/design/icons.dart';
import '../../core/design/tokens.dart';
import '../common/l10n.dart';
import 'item_media.dart';

/// Plays a saved video inside the app (Android). Elsewhere the system
/// player opens it.
Future<void> openVideo(BuildContext context, String path, {String? mime}) {
  if (!Platform.isAndroid) return OpenFilex.open(path, type: mime);
  return Navigator.of(context, rootNavigator: true).push(
    MaterialPageRoute<void>(
      fullscreenDialog: true,
      builder: (_) => VideoScreen(path: path, mime: mime),
    ),
  );
}

/// Full-screen player: tap to show or hide controls, double tap the sides
/// to jump 10 s, drag the bar to seek.
class VideoScreen extends StatefulWidget {
  const VideoScreen({required this.path, this.mime, super.key});

  final String path;
  final String? mime;

  @override
  State<VideoScreen> createState() => _VideoScreenState();
}

class _VideoScreenState extends State<VideoScreen> {
  late final VideoPlayerController _c = VideoPlayerController.file(
    File(widget.path),
  );
  bool _controls = true;
  bool _failed = false;
  Timer? _hide;

  @override
  void initState() {
    super.initState();
    _c.addListener(_changed);
    unawaited(_start());
  }

  Future<void> _start() async {
    try {
      await _c.initialize();
      await _c.setLooping(true);
      await _c.play();
      _scheduleHide();
    } on Object {
      if (mounted) setState(() => _failed = true);
    }
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  void _scheduleHide() {
    _hide?.cancel();
    _hide = Timer(const Duration(seconds: 3), () {
      if (mounted && _c.value.isPlaying) setState(() => _controls = false);
    });
  }

  void _toggleControls() {
    setState(() => _controls = !_controls);
    if (_controls) _scheduleHide();
  }

  Future<void> _togglePlay() async {
    _c.value.isPlaying ? await _c.pause() : await _c.play();
    _scheduleHide();
  }

  Future<void> _jump(int seconds) async {
    final to = _c.value.position + Duration(seconds: seconds);
    await _c.seekTo(to < Duration.zero ? Duration.zero : to);
  }

  @override
  void dispose() {
    _hide?.cancel();
    _c
      ..removeListener(_changed)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final v = _c.value;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.black,
        body: SafeArea(
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (_failed)
                Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(context.l10n.videoCannotPlay, style: AppType.body),
                      const SizedBox(height: AppSpace.m),
                      TextButton(
                        onPressed: () =>
                            OpenFilex.open(widget.path, type: widget.mime),
                        child: Text(context.l10n.openInOtherApp),
                      ),
                    ],
                  ),
                )
              else if (!v.isInitialized)
                const Center(child: CircularProgressIndicator())
              else
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: _toggleControls,
                  onDoubleTapDown: (d) {
                    final w = MediaQuery.sizeOf(context).width;
                    unawaited(_jump(d.localPosition.dx < w / 2 ? -10 : 10));
                  },
                  child: Center(
                    child: AspectRatio(
                      aspectRatio: v.aspectRatio,
                      child: VideoPlayer(_c),
                    ),
                  ),
                ),
              if (v.isInitialized && _controls) ..._overlay(v),
              Positioned(
                left: AppSpace.s,
                top: AppSpace.s,
                child: IconButton(
                  tooltip: MaterialLocalizations.of(context).closeButtonLabel,
                  icon: const Icon(AppIcons.x, color: AppColors.white),
                  onPressed: () => Navigator.pop(context),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _overlay(VideoPlayerValue v) => [
    Center(
      child: IconButton(
        iconSize: 56,
        style: IconButton.styleFrom(backgroundColor: const Color(0x99000000)),
        icon: Icon(
          v.isPlaying ? AppIcons.pauseFill : AppIcons.playFill,
          color: AppColors.white,
        ),
        onPressed: _togglePlay,
      ),
    ),
    Positioned(
      left: AppSpace.gutter,
      right: AppSpace.gutter,
      bottom: AppSpace.l,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          VideoProgressIndicator(
            _c,
            allowScrubbing: true,
            padding: const EdgeInsets.symmetric(vertical: AppSpace.m),
            colors: const VideoProgressColors(
              playedColor: AppColors.white,
              bufferedColor: AppColors.ash,
              backgroundColor: AppColors.graphite,
            ),
          ),
          Row(
            children: [
              Text(
                formatDuration(v.position.inMilliseconds / 1000),
                style: AppType.meta.copyWith(color: AppColors.white),
              ),
              const Spacer(),
              IconButton(
                icon: Icon(
                  v.volume == 0
                      ? AppIcons.speakerSimpleSlash
                      : AppIcons.speakerSimpleHigh,
                  color: AppColors.white,
                ),
                onPressed: () => _c.setVolume(v.volume == 0 ? 1 : 0),
              ),
              Text(
                formatDuration(v.duration.inMilliseconds / 1000),
                style: AppType.meta.copyWith(color: AppColors.white),
              ),
            ],
          ),
        ],
      ),
    ),
  ];
}
