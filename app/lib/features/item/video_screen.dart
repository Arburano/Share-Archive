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

/// `1x`, `1.25x`, `0.5x`.
String formatSpeed(double speed) {
  final s = speed == speed.roundToDouble()
      ? speed.toStringAsFixed(0)
      : speed.toString();
  return '${s}x';
}

/// Full-screen player: tap the left or right third to jump 10 s back or
/// forward, tap the middle to show or hide controls, drag the bar to seek,
/// pick the speed next to the volume button.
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
  static const speeds = [0.5, 0.75, 1.0, 1.25, 1.5, 2.0];
  static const jumpSeconds = 10;

  bool _controls = true;
  bool _failed = false;
  Timer? _hide;

  /// The side just tapped (-10 or +10), shown for a moment.
  int? _flash;
  Timer? _flashTimer;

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
    setState(() => _flash = seconds);
    _flashTimer?.cancel();
    _flashTimer = Timer(const Duration(milliseconds: 700), () {
      if (mounted) setState(() => _flash = null);
    });
    if (_controls) _scheduleHide();
    final v = _c.value;
    var to = v.position + Duration(seconds: seconds);
    if (to < Duration.zero) to = Duration.zero;
    if (v.duration > Duration.zero && to > v.duration) to = v.duration;
    await _c.seekTo(to);
  }

  Future<void> _setSpeed(double speed) async {
    await _c.setPlaybackSpeed(speed);
    _scheduleHide();
  }

  @override
  void dispose() {
    _hide?.cancel();
    _flashTimer?.cancel();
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
              else ...[
                Center(
                  child: AspectRatio(
                    aspectRatio: v.aspectRatio,
                    child: VideoPlayer(_c),
                  ),
                ),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _zone(() => unawaited(_jump(-jumpSeconds))),
                    _zone(_toggleControls),
                    _zone(() => unawaited(_jump(jumpSeconds))),
                  ],
                ),
                _sideLabel(-jumpSeconds, Alignment.centerLeft),
                _sideLabel(jumpSeconds, Alignment.centerRight),
              ],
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

  static Widget _zone(VoidCallback onTap) => Expanded(
    child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: onTap),
  );

  /// "-10" / "+10" on a side: while controls show, and after a tap there.
  Widget _sideLabel(int seconds, Alignment side) {
    final visible = _controls || _flash == seconds;
    return IgnorePointer(
      child: Align(
        alignment: side,
        child: AnimatedOpacity(
          opacity: visible ? 1 : 0,
          duration: const Duration(milliseconds: 150),
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: AppSpace.xl),
            padding: const EdgeInsets.all(AppSpace.l),
            decoration: BoxDecoration(
              color: _flash == seconds
                  ? const Color(0xCC000000)
                  : const Color(0x66000000),
              shape: BoxShape.circle,
            ),
            child: Text(
              seconds < 0 ? '$seconds' : '+$seconds',
              style: AppType.title.copyWith(color: AppColors.white),
            ),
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
              PopupMenuButton<double>(
                tooltip: context.l10n.playbackSpeed,
                initialValue: v.playbackSpeed,
                onSelected: (s) => unawaited(_setSpeed(s)),
                itemBuilder: (_) => [
                  for (final s in speeds)
                    PopupMenuItem(value: s, child: Text(formatSpeed(s))),
                ],
                child: Padding(
                  padding: const EdgeInsets.all(AppSpace.m),
                  child: Text(
                    formatSpeed(v.playbackSpeed),
                    style: AppType.label.copyWith(color: AppColors.white),
                  ),
                ),
              ),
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
