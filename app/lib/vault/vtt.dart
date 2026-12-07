/// WebVTT helpers: `transcript.vtt` and subtitles saved by `fetch`.
library;

/// One timed line of a transcript.
class Cue {
  const Cue(this.start, this.end, this.text);

  final Duration start;
  final Duration end;
  final String text;
}

final _timing = RegExp(
  r'^\s*((?:\d+:)?\d{1,2}:\d{2}[.,]\d{3})\s+-->\s+((?:\d+:)?\d{1,2}:\d{2}[.,]\d{3})',
);

Duration _parseTime(String s) {
  final parts = s.replaceAll(',', '.').split(':');
  final sec = double.parse(parts.last);
  final min = int.parse(parts[parts.length - 2]);
  final hours = parts.length > 2 ? int.parse(parts[0]) : 0;
  return Duration(
    milliseconds: ((hours * 3600 + min * 60) * 1000 + sec * 1000).round(),
  );
}

/// Cues of a WebVTT (or SRT) document. Inline tags are removed and the
/// rolling repeats of auto-generated captions are collapsed.
List<Cue> parseVtt(String vtt) {
  final cues = <Cue>[];
  final lines = vtt.replaceAll('\r\n', '\n').split('\n');
  String? lastLine;
  for (var i = 0; i < lines.length; i++) {
    final m = _timing.firstMatch(lines[i]);
    if (m == null) continue;
    final start = _parseTime(m.group(1)!);
    final end = _parseTime(m.group(2)!);
    final text = <String>[];
    for (i++; i < lines.length && lines[i].trim().isNotEmpty; i++) {
      final clean = lines[i]
          .replaceAll(RegExp('<[^>]+>'), '')
          .replaceAll('&amp;', '&')
          .replaceAll('&lt;', '<')
          .replaceAll('&gt;', '>')
          .replaceAll('&nbsp;', ' ')
          .trim();
      // Auto captions repeat the previous line before adding a new one.
      if (clean.isEmpty || clean == lastLine) continue;
      text.add(clean);
      lastLine = clean;
    }
    if (text.isNotEmpty) cues.add(Cue(start, end, text.join(' ')));
  }
  return cues;
}

/// Transcript as readable paragraphs (a break after long pauses).
String vttToText(String vtt) {
  final b = StringBuffer();
  Cue? prev;
  for (final c in parseVtt(vtt)) {
    if (prev != null) {
      final pause = c.start - prev.end;
      b.write(pause > const Duration(seconds: 2) ? '\n\n' : ' ');
    }
    b.write(c.text);
    prev = c;
  }
  return b.toString().trim();
}

String _stamp(Duration d) {
  String two(int n) => n.toString().padLeft(2, '0');
  final ms = (d.inMilliseconds % 1000).toString().padLeft(3, '0');
  return '${two(d.inHours)}:${two(d.inMinutes % 60)}:'
      '${two(d.inSeconds % 60)}.$ms';
}

/// A WebVTT document from [cues].
String toVtt(Iterable<Cue> cues) {
  final b = StringBuffer('WEBVTT\n\n');
  for (final c in cues) {
    b
      ..writeln('${_stamp(c.start)} --> ${_stamp(c.end)}')
      ..writeln(c.text.trim())
      ..writeln();
  }
  return b.toString();
}
