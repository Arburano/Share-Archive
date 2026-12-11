import 'dart:async';
import 'dart:io';

import 'share_api.g.dart';

export 'share_api.g.dart' show SharePayload, SharedFile;

/// Receives Android Share intents. A no-op on other platforms.
class ShareBridge implements ShareFlutterApi {
  ShareBridge({ShareHostApi? host}) : _host = host ?? ShareHostApi();

  final ShareHostApi _host;
  final _controller = StreamController<SharePayload>.broadcast();

  static bool get supported => Platform.isAndroid;

  /// Payloads in arrival order: the launch intent first, then new ones.
  Stream<SharePayload> get payloads => _controller.stream;

  /// Starts listening and delivers the intent that launched the app, if any.
  Future<void> start() async {
    if (!supported) return;
    ShareFlutterApi.setUp(this);
    await _drain();
  }

  @override
  void onShareReceived() => unawaited(_drain());

  /// Sends the user back to the app they shared from.
  Future<void> finish() async {
    if (supported) await _host.finishShare();
  }

  Future<void> _drain() async {
    final payload = await _host.takePendingShare();
    if (payload != null) _controller.add(payload);
  }
}
