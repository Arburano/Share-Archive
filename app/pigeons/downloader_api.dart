// Pigeon definition of the Android yt-dlp bridge (youtubedl-android).
// Regenerate: dart run pigeon --input pigeons/downloader_api.dart
import 'package:pigeon/pigeon.dart';

@ConfigurePigeon(
  PigeonOptions(
    dartOut: 'lib/platform/downloader_api.g.dart',
    dartPackageName: 'share_archive',
    kotlinOut:
        'android/app/src/main/kotlin/com/arburano/share_archive/DownloaderApi.g.kt',
    kotlinOptions: KotlinOptions(
      package: 'com.arburano.share_archive',
      errorClassName: 'DownloaderError',
    ),
  ),
)
/// Outcome of a yt-dlp run that exited normally.
class YtDlpRun {
  YtDlpRun({required this.exitCode, required this.out, required this.err});

  int exitCode;

  /// Last part of stdout.
  String out;

  /// Last part of stderr (warnings).
  String err;
}

@HostApi()
abstract class DownloaderHostApi {
  /// Unpacks Python, yt-dlp and ffmpeg on first use and returns the yt-dlp
  /// version. Updates yt-dlp when the last check is older than
  /// [updateAfterHours] (0: never).
  @async
  String prepare(int updateAfterHours);

  /// Updates yt-dlp now; returns `<status> <version>`.
  @async
  String update();

  /// Runs `yt-dlp <args> <url>`. Progress is reported through
  /// [DownloaderFlutterApi.onProgress] with [jobId].
  /// Fails with code `ytdlp` and stderr as the message.
  @async
  YtDlpRun run(String jobId, String url, List<String> args);

  /// Stops the run started with [jobId], if any.
  bool cancel(String jobId);

  /// True on mobile data or a metered Wi-Fi.
  bool isMetered();

  /// The in-app WebView's cookies for [url] as a `Cookie` header (HttpOnly
  /// ones included), after the user signed in to their own account there.
  String webCookies(String url);

  /// Forgets every cookie of the in-app WebView (sign out).
  @async
  void clearWebCookies();
}

@FlutterApi()
abstract class DownloaderFlutterApi {
  /// Download progress: [percent] 0–100, [etaSeconds] or -1.
  void onProgress(String jobId, double percent, int etaSeconds);
}
