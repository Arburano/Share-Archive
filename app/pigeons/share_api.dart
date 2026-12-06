// Pigeon definition of the Android Share bridge.
// Regenerate: dart run pigeon --input pigeons/share_api.dart
import 'package:pigeon/pigeon.dart';

@ConfigurePigeon(
  PigeonOptions(
    dartOut: 'lib/platform/share_api.g.dart',
    dartPackageName: 'share_archive',
    kotlinOut:
        'android/app/src/main/kotlin/com/arburano/share_archive/ShareApi.g.kt',
    kotlinOptions: KotlinOptions(package: 'com.arburano.share_archive'),
  ),
)
/// A file received through Share, already copied into the app cache.
class SharedFile {
  SharedFile({required this.path, required this.name, this.mime, this.size});

  String path;
  String name;
  String? mime;
  int? size;
}

/// Everything one ACTION_SEND / ACTION_SEND_MULTIPLE intent carried.
class SharePayload {
  SharePayload({this.text, this.subject, required this.files});

  String? text;
  String? subject;
  List<SharedFile> files;
}

@HostApi()
abstract class ShareHostApi {
  /// Returns and clears the share intent waiting to be handled, if any.
  /// Content URIs are copied into the cache before returning.
  @async
  SharePayload? takePendingShare();

  /// Closes the activity and returns the user to the app they shared from.
  void finishShare();
}

@FlutterApi()
abstract class ShareFlutterApi {
  /// A new share intent arrived while the app was running.
  void onShareReceived();
}
