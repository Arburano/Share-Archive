/// A topic's moodboard: `boards/<topicId>.json` (schemas/board.schema.json).
///
/// Only layout lives here: named groups (zones on the canvas) and where
/// each picture or video sits. The media themselves stay in their items;
/// a tile key is `<itemId>/<media file>`.
library;

import 'dart:math' as math;

class BoardGroup {
  const BoardGroup({
    required this.id,
    required this.name,
    required this.x,
    required this.y,
    this.w = 640,
    this.h = 440,
  });

  factory BoardGroup.fromJson(Map<String, Object?> j) => BoardGroup(
    id: j['id']! as String,
    name: j['name'] as String? ?? '',
    x: _d(j['x']),
    y: _d(j['y']),
    w: _d(j['w'], 640),
    h: _d(j['h'], 440),
  );

  final String id;
  final String name;
  final double x;
  final double y;
  final double w;
  final double h;

  bool contains(double px, double py) =>
      px >= x && px <= x + w && py >= y && py <= y + h;

  BoardGroup copyWith({
    String? name,
    double? x,
    double? y,
    double? w,
    double? h,
  }) => BoardGroup(
    id: id,
    name: name ?? this.name,
    x: x ?? this.x,
    y: y ?? this.y,
    w: w ?? this.w,
    h: h ?? this.h,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'x': x.roundToDouble(),
    'y': y.roundToDouble(),
    'w': w.roundToDouble(),
    'h': h.roundToDouble(),
  };
}

/// Where a tile sits on the canvas (top-left corner) and its width.
class TilePos {
  const TilePos(this.x, this.y, {this.w = Board.tileWidth});

  factory TilePos.fromJson(Map<String, Object?> j) =>
      TilePos(_d(j['x']), _d(j['y']), w: _d(j['w'], Board.tileWidth));

  final double x;
  final double y;
  final double w;

  /// Point that decides which group the tile belongs to.
  (double, double) get anchor => (x + w / 2, y + 24);

  Map<String, Object?> toJson() => {
    'x': x.roundToDouble(),
    'y': y.roundToDouble(),
    'w': w.roundToDouble(),
  };
}

class Board {
  const Board({
    required this.topicId,
    this.groups = const [],
    this.tiles = const {},
  });

  factory Board.fromJson(String topicId, Map<String, Object?> j) => Board(
    topicId: topicId,
    groups: [
      for (final g in (j['groups'] as List?) ?? const <Object?>[])
        if (g is Map && g['id'] is String)
          BoardGroup.fromJson(g.cast<String, Object?>()),
    ],
    tiles: {
      for (final e in ((j['tiles'] as Map?) ?? const {}).entries)
        if (e.key is String && e.value is Map)
          e.key as String: TilePos.fromJson(
            (e.value as Map).cast<String, Object?>(),
          ),
    },
  );

  static const schemaVersion = 1;
  static const tileWidth = 180.0;

  final String topicId;
  final List<BoardGroup> groups;
  final Map<String, TilePos> tiles;

  /// The group a tile at [pos] lies in: the topmost one under its anchor.
  BoardGroup? groupAt(TilePos pos) {
    final (ax, ay) = pos.anchor;
    for (final g in groups.reversed) {
      if (g.contains(ax, ay)) return g;
    }
    return null;
  }

  /// Lowest point used by groups and placed tiles.
  double get bottom => [
    0.0,
    for (final g in groups) g.y + g.h,
    for (final t in tiles.values) t.y + t.w,
  ].reduce(math.max);

  /// Places tiles that have no position yet in rows below everything else.
  Board withPlaced(Iterable<String> keys) {
    final missing = keys.where((k) => !tiles.containsKey(k)).toList();
    if (missing.isEmpty) return this;
    const perRow = 5;
    const step = tileWidth + 24;
    final top = tiles.isEmpty && groups.isEmpty ? 0.0 : bottom + 80;
    return copyWith(
      tiles: {
        ...tiles,
        for (var i = 0; i < missing.length; i++)
          missing[i]: TilePos(
            (i % perRow) * step,
            top + (i ~/ perRow) * (step + 40),
          ),
      },
    );
  }

  Board copyWith({List<BoardGroup>? groups, Map<String, TilePos>? tiles}) =>
      Board(
        topicId: topicId,
        groups: groups ?? this.groups,
        tiles: tiles ?? this.tiles,
      );

  Map<String, Object?> toJson(String updatedAt) => {
    'schemaVersion': schemaVersion,
    'topicId': topicId,
    'groups': [for (final g in groups) g.toJson()],
    'tiles': {for (final e in tiles.entries) e.key: e.value.toJson()},
    'updatedAt': updatedAt,
  };
}

double _d(Object? v, [double fallback = 0]) =>
    (v as num?)?.toDouble() ?? fallback;
