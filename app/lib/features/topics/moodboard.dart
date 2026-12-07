import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import '../../core/design/icons.dart';
import '../../core/design/tokens.dart';
import '../../vault/board.dart';
import '../../vault/item.dart';
import '../common/l10n.dart';
import '../common/providers.dart';
import '../common/states.dart';
import '../item/video_screen.dart';

/// A picture or video of a topic's items, shown on its moodboard.
class MoodTile {
  const MoodTile({
    required this.key,
    required this.itemId,
    required this.createdAt,
    this.imagePath,
    this.videoPath,
    this.mime,
  });

  /// `<itemId>/<media file>`: stable across devices (layout key).
  final String key;
  final String itemId;
  final DateTime createdAt;

  /// The picture, or the video's preview.
  final String? imagePath;

  /// The downloaded video; null for a picture or a video not downloaded.
  final String? videoPath;
  final String? mime;

  bool get isVideo => videoPath != null || imagePath == null;
}

/// Pictures and videos of [entries], newest first. A video shows its
/// preview; a video link that was not downloaded shows the preview too.
List<MoodTile> moodTiles(List<ItemEntry> entries) {
  final out = <MoodTile>[];
  for (final e in entries) {
    final item = e.item;
    final thumb = item.media.where((m) => m.role == 'thumbnail').firstOrNull;
    final videos = item.media.where((m) => m.isVideo).toList();
    for (final v in videos) {
      out.add(
        MoodTile(
          key: '${item.id}/${v.file}',
          itemId: item.id,
          createdAt: item.createdAt,
          imagePath: thumb?.absolutePath,
          videoPath: v.absolutePath,
          mime: v.mime,
        ),
      );
    }
    if (videos.isEmpty && thumb != null && item.kind == 'video') {
      out.add(
        MoodTile(
          key: '${item.id}/${thumb.file}',
          itemId: item.id,
          createdAt: item.createdAt,
          imagePath: thumb.absolutePath,
        ),
      );
      // Not downloaded: tapping opens the item.
    }
    for (final m in item.media) {
      if (!m.isImage || m.role == 'thumbnail') continue;
      out.add(
        MoodTile(
          key: '${item.id}/${m.file}',
          itemId: item.id,
          createdAt: item.createdAt,
          imagePath: m.absolutePath,
          mime: m.mime,
        ),
      );
    }
  }
  out.sort((a, b) => b.createdAt.compareTo(a.createdAt));
  return out;
}

final boardProvider = FutureProvider.autoDispose.family<Board, String>(
  (ref, topicId) async =>
      (await ref.watch(vaultProvider.future)).readBoard(topicId),
);

enum MoodFilter { all, photos, videos }

enum MoodOrder { date, group }

/// Moodboard of a topic: a feed (by date or by group) or a canvas with
/// named zones to sort pictures and videos into.
class Moodboard extends ConsumerStatefulWidget {
  const Moodboard({
    required this.topicId,
    required this.entries,
    required this.canvas,
    super.key,
  });

  final String topicId;
  final List<ItemEntry> entries;
  final bool canvas;

  @override
  ConsumerState<Moodboard> createState() => _MoodboardState();
}

class _MoodboardState extends ConsumerState<Moodboard> {
  Board? _board;
  MoodFilter _filter = MoodFilter.all;
  MoodOrder _order = MoodOrder.date;
  Timer? _save;

  @override
  void dispose() {
    if (_save?.isActive ?? false) {
      _save!.cancel();
      unawaited(_write());
    }
    super.dispose();
  }

  void _changed(Board b) {
    setState(() => _board = b);
    _save?.cancel();
    _save = Timer(const Duration(milliseconds: 600), _write);
  }

  Future<void> _write() async {
    final b = _board;
    if (b == null) return;
    await (await ref.read(vaultProvider.future)).writeBoard(b);
  }

  @override
  Widget build(BuildContext context) {
    final loaded = ref.watch(boardProvider(widget.topicId));
    final all = moodTiles(widget.entries);
    final base = _board ?? loaded.value;
    if (base == null) return const LoadingState();
    final board = base.withPlaced(all.map((t) => t.key));
    final tiles = [
      for (final t in all)
        if (_filter == MoodFilter.all ||
            (_filter == MoodFilter.videos) == t.isVideo)
          t,
    ];

    final l10n = context.l10n;
    final bar = Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.gutter,
        AppSpace.s,
        AppSpace.gutter,
        AppSpace.s,
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            for (final f in MoodFilter.values) ...[
              ChoiceChip(
                label: Text(switch (f) {
                  MoodFilter.all => l10n.moodAll,
                  MoodFilter.photos => l10n.moodPhotos,
                  MoodFilter.videos => l10n.moodVideos,
                }),
                selected: _filter == f,
                onSelected: (_) => setState(() => _filter = f),
              ),
              const SizedBox(width: AppSpace.s),
            ],
            if (!widget.canvas) ...[
              const SizedBox(width: AppSpace.s),
              ChoiceChip(
                avatar: const Icon(AppIcons.sortAscending, size: 16),
                label: Text(
                  _order == MoodOrder.date ? l10n.moodByDate : l10n.moodByGroup,
                ),
                selected: false,
                onSelected: (_) => setState(
                  () => _order = _order == MoodOrder.date
                      ? MoodOrder.group
                      : MoodOrder.date,
                ),
              ),
            ],
          ],
        ),
      ),
    );

    if (all.isEmpty) {
      return EmptyState(
        icon: AppIcons.imagesLight,
        title: l10n.moodEmptyTitle,
        body: l10n.moodEmptyBody,
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        bar,
        Expanded(
          child: widget.canvas
              ? BoardCanvas(board: board, tiles: tiles, onChanged: _changed)
              : _Feed(
                  board: board,
                  tiles: tiles,
                  byGroup: _order == MoodOrder.group,
                ),
        ),
      ],
    );
  }
}

/// Opens a tile: the player for a video, a full-screen view for a picture,
/// the item for a video that was not downloaded.
Future<void> openTile(BuildContext context, MoodTile t) async {
  if (t.videoPath != null) {
    return openVideo(context, t.videoPath!, mime: t.mime);
  }
  if (t.isVideo || t.imagePath == null) {
    await context.push('/item/${t.itemId}');
    return;
  }
  await Navigator.of(context, rootNavigator: true).push(
    MaterialPageRoute<void>(
      fullscreenDialog: true,
      builder: (ctx) => Scaffold(
        backgroundColor: AppColors.black,
        appBar: AppBar(
          backgroundColor: AppColors.black,
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(ctx);
                context.push('/item/${t.itemId}');
              },
              child: Text(ctx.l10n.openItem),
            ),
          ],
        ),
        body: InteractiveViewer(
          maxScale: 6,
          child: Center(child: Image.file(File(t.imagePath!))),
        ),
      ),
    ),
  );
}

class _TileImage extends StatelessWidget {
  const _TileImage(this.tile, {this.square = false});

  final MoodTile tile;
  final bool square;

  @override
  Widget build(BuildContext context) {
    final path = tile.imagePath;
    Widget image = path == null
        ? const AspectRatio(
            aspectRatio: 16 / 9,
            child: ColoredBox(color: AppColors.coal),
          )
        : Image.file(
            File(path),
            fit: square ? BoxFit.cover : BoxFit.fitWidth,
            cacheWidth: 480,
            errorBuilder: (_, _, _) => const AspectRatio(
              aspectRatio: 1,
              child: ColoredBox(color: AppColors.coal),
            ),
          );
    if (square) image = SizedBox.expand(child: image);
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.control),
      child: Stack(
        alignment: Alignment.center,
        children: [
          image,
          if (tile.isVideo)
            const DecoratedBox(
              decoration: BoxDecoration(
                color: Color(0x99000000),
                shape: BoxShape.circle,
              ),
              child: Padding(
                padding: EdgeInsets.all(AppSpace.s),
                child: Icon(
                  AppIcons.playFill,
                  size: 18,
                  color: AppColors.white,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Feed extends StatelessWidget {
  const _Feed({
    required this.board,
    required this.tiles,
    required this.byGroup,
  });

  final Board board;
  final List<MoodTile> tiles;
  final bool byGroup;

  @override
  Widget build(BuildContext context) {
    final sections = <(String?, List<MoodTile>)>[];
    if (!byGroup) {
      sections.add((null, tiles));
    } else {
      final groups = [...board.groups]
        ..sort((a, b) => a.y != b.y ? a.y.compareTo(b.y) : a.x.compareTo(b.x));
      final byId = <String?, List<MoodTile>>{};
      for (final t in tiles) {
        final pos = board.tiles[t.key];
        final g = pos == null ? null : board.groupAt(pos);
        (byId[g?.id] ??= []).add(t);
      }
      for (final g in groups) {
        final list = byId[g.id];
        if (list != null) {
          sections.add((
            g.name.isEmpty ? context.l10n.moodGroup : g.name,
            list,
          ));
        }
      }
      final rest = byId[null];
      if (rest != null) sections.add((context.l10n.moodUngrouped, rest));
    }
    return CustomScrollView(
      slivers: [
        for (final (title, list) in sections) ...[
          if (title != null)
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                AppSpace.gutter,
                AppSpace.l,
                AppSpace.gutter,
                AppSpace.s,
              ),
              sliver: SliverToBoxAdapter(
                child: Text('$title  ·  ${list.length}', style: AppType.title),
              ),
            ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.gutter),
            sliver: SliverGrid.count(
              crossAxisCount: 3,
              mainAxisSpacing: AppSpace.xs,
              crossAxisSpacing: AppSpace.xs,
              children: [
                for (final t in list)
                  GestureDetector(
                    onTap: () => openTile(context, t),
                    onLongPress: () => context.push('/item/${t.itemId}'),
                    child: _TileImage(t, square: true),
                  ),
              ],
            ),
          ),
        ],
        const SliverPadding(padding: EdgeInsets.only(bottom: AppSpace.huge)),
      ],
    );
  }
}

/// Free canvas: pinch to zoom, drag the background to move around, drag
/// tiles into named zones, drag a zone by its title, resize it by its
/// corner. Pointer handling is raw so drags never fight the canvas pan.
class BoardCanvas extends StatefulWidget {
  const BoardCanvas({
    required this.board,
    required this.tiles,
    required this.onChanged,
    super.key,
  });

  final Board board;
  final List<MoodTile> tiles;
  final ValueChanged<Board> onChanged;

  @override
  State<BoardCanvas> createState() => _BoardCanvasState();
}

class _BoardCanvasState extends State<BoardCanvas> {
  final _tc = TransformationController(Matrix4.diagonal3Values(0.55, 0.55, 1));
  Size _viewport = Size.zero;

  /// A drag on a tile or a group is in progress: the canvas stays still.
  bool _dragging = false;
  Offset _moved = Offset.zero;

  @override
  void dispose() {
    _tc.dispose();
    super.dispose();
  }

  Board get _b => widget.board;

  void _start(PointerDownEvent _) {
    _moved = Offset.zero;
    setState(() => _dragging = true);
  }

  /// Movement in canvas units (the event is already mapped through the
  /// zoom), while taps are told apart in screen pixels.
  Offset _delta(PointerMoveEvent e) {
    _moved += e.delta;
    return e.localDelta;
  }

  bool get _wasTap => _moved.distance < 8;

  void _end() => setState(() => _dragging = false);

  void _moveTile(String key, Offset d) {
    final t = _b.tiles[key]!;
    widget.onChanged(
      _b.copyWith(
        tiles: {
          ..._b.tiles,
          key: TilePos(t.x + d.dx, t.y + d.dy, w: t.w),
        },
      ),
    );
  }

  /// Tiles inside [g] when its drag starts move with it.
  List<String> _inside(BoardGroup g) => [
    for (final e in _b.tiles.entries)
      if (_b.groupAt(e.value)?.id == g.id) e.key,
  ];

  void _moveGroup(BoardGroup g, List<String> members, Offset d) {
    final current = _b.groups.firstWhere((x) => x.id == g.id);
    widget.onChanged(
      _b.copyWith(
        groups: [
          for (final x in _b.groups)
            x.id == g.id
                ? current.copyWith(x: current.x + d.dx, y: current.y + d.dy)
                : x,
        ],
        tiles: {
          ..._b.tiles,
          for (final k in members)
            k: TilePos(
              _b.tiles[k]!.x + d.dx,
              _b.tiles[k]!.y + d.dy,
              w: _b.tiles[k]!.w,
            ),
        },
      ),
    );
  }

  void _resizeGroup(BoardGroup g, Offset d) {
    widget.onChanged(
      _b.copyWith(
        groups: [
          for (final x in _b.groups)
            x.id == g.id
                ? x.copyWith(
                    w: math.max(240, x.w + d.dx),
                    h: math.max(180, x.h + d.dy),
                  )
                : x,
        ],
      ),
    );
  }

  /// Keeps everything at non-negative coordinates after a drag.
  void _normalize() {
    final minX = [
      0.0,
      for (final g in _b.groups) g.x,
      for (final t in _b.tiles.values) t.x,
    ].reduce(math.min);
    final minY = [
      0.0,
      for (final g in _b.groups) g.y,
      for (final t in _b.tiles.values) t.y,
    ].reduce(math.min);
    if (minX >= 0 && minY >= 0) return;
    final dx = -minX;
    final dy = -minY;
    widget.onChanged(
      _b.copyWith(
        groups: [
          for (final g in _b.groups) g.copyWith(x: g.x + dx, y: g.y + dy),
        ],
        tiles: {
          for (final e in _b.tiles.entries)
            e.key: TilePos(e.value.x + dx, e.value.y + dy, w: e.value.w),
        },
      ),
    );
    _tc.value = _tc.value.clone()..translateByDouble(-dx, -dy, 0, 1);
  }

  Future<void> _addGroup() async {
    final name = await _askName(context, '');
    if (name == null) return;
    final center = _tc.toScene(
      Offset(_viewport.width / 2, _viewport.height / 2),
    );
    widget.onChanged(
      _b.copyWith(
        groups: [
          ..._b.groups,
          BoardGroup(
            id: const Uuid().v7(),
            name: name,
            x: math.max(0, center.dx - 320),
            y: math.max(0, center.dy - 220),
          ),
        ],
      ),
    );
  }

  Future<void> _groupMenu(BoardGroup g) async {
    final l10n = context.l10n;
    final action = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(AppIcons.pencilSimple),
              title: Text(l10n.moodRenameGroup, style: AppType.title),
              onTap: () => Navigator.pop(ctx, 'rename'),
            ),
            ListTile(
              leading: const Icon(AppIcons.trash, color: AppColors.danger),
              title: Text(
                l10n.moodDeleteGroup,
                style: AppType.title.copyWith(color: AppColors.danger),
              ),
              subtitle: Text(
                l10n.moodDeleteGroupNote,
                style: AppType.meta.copyWith(color: AppColors.smoke),
              ),
              onTap: () => Navigator.pop(ctx, 'delete'),
            ),
            const SizedBox(height: AppSpace.l),
          ],
        ),
      ),
    );
    if (!mounted || action == null) return;
    if (action == 'delete') {
      widget.onChanged(
        _b.copyWith(groups: [..._b.groups]..removeWhere((x) => x.id == g.id)),
      );
      return;
    }
    final name = await _askName(context, g.name);
    if (name == null) return;
    widget.onChanged(
      _b.copyWith(
        groups: [
          for (final x in _b.groups) x.id == g.id ? x.copyWith(name: name) : x,
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final b = widget.board;
    final byKey = {for (final t in widget.tiles) t.key: t};
    final right = [
      1200.0,
      for (final g in b.groups) g.x + g.w,
      for (final t in b.tiles.values) t.x + t.w,
    ].reduce(math.max);
    final size = Size(right + 1200, b.bottom + 1200);

    return LayoutBuilder(
      builder: (context, constraints) {
        _viewport = constraints.biggest;
        return Stack(
          children: [
            InteractiveViewer(
              transformationController: _tc,
              constrained: false,
              minScale: 0.15,
              maxScale: 3,
              boundaryMargin: const EdgeInsets.all(400),
              panEnabled: !_dragging,
              scaleEnabled: !_dragging,
              child: SizedBox.fromSize(
                size: size,
                child: Stack(
                  children: [
                    for (final g in b.groups) _group(g),
                    for (final e in b.tiles.entries)
                      if (byKey[e.key] case final tile?) _tile(tile, e.value),
                  ],
                ),
              ),
            ),
            Positioned(
              right: AppSpace.gutter,
              bottom: AppSpace.xl,
              child: FloatingActionButton.extended(
                heroTag: 'mood-group',
                onPressed: _addGroup,
                icon: const Icon(AppIcons.plus),
                label: Text(context.l10n.moodAddGroup),
              ),
            ),
            if (b.groups.isEmpty)
              Positioned(
                left: AppSpace.gutter,
                right: AppSpace.gutter,
                top: AppSpace.s,
                child: Text(
                  context.l10n.moodCanvasHint,
                  style: AppType.meta.copyWith(color: AppColors.smoke),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _tile(MoodTile tile, TilePos pos) => Positioned(
    left: pos.x,
    top: pos.y,
    width: pos.w,
    child: Listener(
      onPointerDown: _start,
      onPointerMove: (e) => _moveTile(tile.key, _delta(e)),
      onPointerUp: (_) {
        final tap = _wasTap;
        _end();
        _normalize();
        if (tap) unawaited(openTile(context, tile));
      },
      onPointerCancel: (_) => _end(),
      child: _TileImage(tile),
    ),
  );

  /// Tiles moving with the group being dragged.
  List<String> _members = const [];

  Widget _group(BoardGroup g) {
    return Positioned(
      left: g.x,
      top: g.y,
      width: g.w,
      height: g.h,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.coal.withValues(alpha: 0.55),
          border: Border.all(color: AppColors.line, width: 2),
          borderRadius: BorderRadius.circular(AppRadius.sheet),
        ),
        child: Stack(
          children: [
            Positioned(
              left: 0,
              top: 0,
              right: 0,
              child: Listener(
                onPointerDown: (e) {
                  _members = _inside(g);
                  _start(e);
                },
                onPointerMove: (e) => _moveGroup(g, _members, _delta(e)),
                onPointerUp: (_) {
                  final tap = _wasTap;
                  _end();
                  _normalize();
                  if (tap) unawaited(_groupMenu(g));
                },
                onPointerCancel: (_) => _end(),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpace.l,
                    AppSpace.m,
                    AppSpace.l,
                    AppSpace.m,
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        AppIcons.dotsSixVertical,
                        size: 28,
                        color: AppColors.ash,
                      ),
                      const SizedBox(width: AppSpace.s),
                      Expanded(
                        child: Text(
                          g.name.isEmpty ? context.l10n.moodGroup : g.name,
                          style: AppType.headline.copyWith(fontSize: 34),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              right: 0,
              bottom: 0,
              child: Listener(
                onPointerDown: _start,
                onPointerMove: (e) => _resizeGroup(g, _delta(e)),
                onPointerUp: (_) => _end(),
                onPointerCancel: (_) => _end(),
                child: const Padding(
                  padding: EdgeInsets.all(AppSpace.m),
                  child: Icon(
                    AppIcons.arrowsOutSimple,
                    size: 32,
                    color: AppColors.ash,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Future<String?> _askName(BuildContext context, String initial) {
  final controller = TextEditingController(text: initial);
  final l10n = context.l10n;
  return showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(initial.isEmpty ? l10n.moodAddGroup : l10n.moodRenameGroup),
      content: TextField(
        controller: controller,
        autofocus: true,
        decoration: InputDecoration(hintText: l10n.moodGroupHint),
        onSubmitted: (v) => Navigator.pop(ctx, v.trim()),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: Text(l10n.cancel),
        ),
        TextButton(
          onPressed: () => Navigator.pop(ctx, controller.text.trim()),
          child: Text(l10n.save),
        ),
      ],
    ),
  );
}
