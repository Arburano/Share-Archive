import 'package:flutter/widgets.dart';

import '../../vault/item.dart';
import '../../core/design/icons.dart';

/// Glyph that tells where an item came from or what it is.
IconData kindIcon(Item item) {
  switch (item.platform) {
    case 'youtube':
      return AppIcons.youtubeLogo;
    case 'tiktok':
      return AppIcons.tiktokLogo;
    case 'instagram':
      return AppIcons.instagramLogo;
    case 'pinterest':
      return AppIcons.pinterestLogo;
    case 'reddit':
      return AppIcons.redditLogo;
    case 'x':
      return AppIcons.xLogo;
    case 'telegram':
      return AppIcons.telegramLogo;
    case 'ai_chat':
      return AppIcons.sparkle;
  }
  final media = item.media;
  if (media.isNotEmpty) return fileIcon(media.first);
  switch (item.kind) {
    case 'link':
    case 'article':
      return AppIcons.globe;
    case 'note':
      return AppIcons.note;
    default:
      return AppIcons.textAlignLeft;
  }
}

IconData fileIcon(MediaFile m) {
  if (m.isPdf) return AppIcons.filePdf;
  if (m.extension == '.md' || m.extension == '.markdown') {
    return AppIcons.fileMd;
  }
  if (m.isText) return AppIcons.fileText;
  if (m.isImage) return AppIcons.image;
  if (m.isVideo) return AppIcons.videoCamera;
  if ((m.mime ?? '').startsWith('audio/')) {
    return AppIcons.waveform;
  }
  return AppIcons.file;
}
