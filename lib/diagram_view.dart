import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'domain_model.dart';

const double _cardWidth = 260;
const double _headerHeight = 40;
const double _rowHeight = 26;
const double _canvasSize = 3000;

/// Interactive diagram: pan/zoom the canvas, drag cards, tap to highlight.
class DiagramView extends StatefulWidget {
  const DiagramView({super.key, required this.model});

  final DomainModel model;

  @override
  State<DiagramView> createState() => _DiagramViewState();
}

class _DiagramViewState extends State<DiagramView> {
  final _transform = TransformationController();
  final Map<String, Offset> _positions = {};
  String? _selected;

  @override
  void dispose() {
    _transform.dispose();
    super.dispose();
  }

  Offset _positionOf(DomainNode node) =>
      _positions[node.name] ?? _defaultPosition(node);

  Offset _defaultPosition(DomainNode node) {
    // Value objects in the left column, entities in the right column.
    var y = 40.0;
    for (final n in widget.model.nodes) {
      if (n.kind != node.kind) continue;
      if (n.name == node.name) break;
      y += _estimateHeight(n) + 40;
    }
    return Offset(node.kind == NodeKind.valueObject ? 40 : 420, y);
  }

  double _estimateHeight(DomainNode n) {
    var h = _headerHeight + n.attributes.length * _rowHeight;
    for (final b in n.behaviors) {
      h += 22 + (b.description.length / 34).ceil() * 16 + 8;
    }
    return h + 12;
  }

  void _resetLayout() {
    setState(() {
      _positions.clear();
      _selected = null;
      _transform.value = Matrix4.identity();
    });
  }

  void _drag(DomainNode node, Offset screenDelta) {
    final scale = _transform.value.getMaxScaleOnAxis();
    setState(() {
      final p = _positionOf(node) + screenDelta / scale;
      _positions[node.name] = Offset(
        p.dx.clamp(0, _canvasSize - _cardWidth),
        p.dy.clamp(0, _canvasSize - 100),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final model = widget.model;
    final scheme = Theme.of(context).colorScheme;
    final edges = <_Edge>[];
    for (final node in model.nodes) {
      for (var i = 0; i < node.attributes.length; i++) {
        final target = model.byName(node.attributes[i].type);
        if (target == null) continue;
        edges.add(_Edge(
          from: node,
          attributeIndex: i,
          to: target,
          label: node.attributes[i].name,
        ));
      }
    }

    return Stack(
      children: [
        Positioned.fill(
          child: ClipRect(
            child: InteractiveViewer(
              transformationController: _transform,
              constrained: false,
              minScale: 0.3,
              maxScale: 2.5,
              boundaryMargin: const EdgeInsets.all(200),
              child: SizedBox(
                width: _canvasSize,
                height: _canvasSize,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => setState(() => _selected = null),
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: CustomPaint(
                          painter: _GridPainter(scheme.outlineVariant),
                        ),
                      ),
                      Positioned.fill(
                        child: IgnorePointer(
                          child: CustomPaint(
                            painter: _EdgePainter(
                              edges: edges,
                              positionOf: _positionOf,
                              selected: _selected,
                              color: scheme.outline,
                              highlight: scheme.primary,
                              textColor: scheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ),
                      for (final node in model.nodes)
                        Positioned(
                          left: _positionOf(node).dx,
                          top: _positionOf(node).dy,
                          width: _cardWidth,
                          child: _NodeCard(
                            node: node,
                            selected: _selected == node.name,
                            onTap: () => setState(() => _selected = node.name),
                            onDrag: (d) => _drag(node, d),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        Positioned(
          right: 12,
          top: 12,
          child: Tooltip(
            message: 'Reset layout and zoom',
            child: IconButton.filledTonal(
              onPressed: _resetLayout,
              icon: const Icon(Icons.restart_alt),
            ),
          ),
        ),
        if (model.nodes.isEmpty)
          const Center(child: Text('Nothing to show yet.')),
      ],
    );
  }
}

class _Edge {
  const _Edge({
    required this.from,
    required this.attributeIndex,
    required this.to,
    required this.label,
  });
  final DomainNode from;
  final int attributeIndex;
  final DomainNode to;
  final String label;
}

class _NodeCard extends StatelessWidget {
  const _NodeCard({
    required this.node,
    required this.selected,
    required this.onTap,
    required this.onDrag,
  });

  final DomainNode node;
  final bool selected;
  final VoidCallback onTap;
  final ValueChanged<Offset> onDrag;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final theme = Theme.of(context).textTheme;
    final isEntity = node.kind == NodeKind.entity;
    final headerColor =
        isEntity ? scheme.primaryContainer : scheme.tertiaryContainer;
    final headerText =
        isEntity ? scheme.onPrimaryContainer : scheme.onTertiaryContainer;

    return GestureDetector(
      onTap: onTap,
      onPanStart: (_) => onTap(),
      onPanUpdate: (d) => onDrag(d.delta),
      child: MouseRegion(
        cursor: SystemMouseCursors.grab,
        child: Container(
          decoration: BoxDecoration(
            color: scheme.surface,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: selected ? scheme.primary : scheme.outlineVariant,
              width: selected ? 2.5 : 1,
            ),
            boxShadow: const [
              BoxShadow(blurRadius: 6, color: Color(0x33000000), offset: Offset(0, 2)),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  height: _headerHeight,
                  color: headerColor,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  alignment: Alignment.centerLeft,
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          node.name,
                          overflow: TextOverflow.ellipsis,
                          style: theme.titleMedium
                              ?.copyWith(color: headerText, fontWeight: FontWeight.bold),
                        ),
                      ),
                      Text(
                        isEntity ? 'entity' : 'value object',
                        style: theme.labelSmall?.copyWith(color: headerText),
                      ),
                    ],
                  ),
                ),
                for (final a in node.attributes)
                  Container(
                    height: _rowHeight,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    alignment: Alignment.centerLeft,
                    child: Text.rich(
                      TextSpan(children: [
                        TextSpan(text: a.name),
                        if (a.type.isNotEmpty)
                          TextSpan(
                            text: ': ${a.type}',
                            style: TextStyle(color: scheme.primary),
                          ),
                      ]),
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontFamily: 'monospace', fontSize: 13),
                    ),
                  ),
                if (node.behaviors.isNotEmpty) ...[
                  const Divider(height: 1),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (final b in node.behaviors)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('${b.name}()',
                                    style: const TextStyle(
                                        fontFamily: 'monospace',
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600)),
                                if (b.description.isNotEmpty)
                                  Text(b.description,
                                      style: theme.bodySmall?.copyWith(
                                          color: scheme.onSurfaceVariant)),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                ] else
                  const SizedBox(height: 4),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _GridPainter extends CustomPainter {
  _GridPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color.withValues(alpha: 0.5);
    for (var x = 0.0; x < size.width; x += 40) {
      for (var y = 0.0; y < size.height; y += 40) {
        canvas.drawCircle(Offset(x, y), 1, paint);
      }
    }
  }

  @override
  bool shouldRepaint(_GridPainter old) => old.color != color;
}

class _EdgePainter extends CustomPainter {
  _EdgePainter({
    required this.edges,
    required this.positionOf,
    required this.selected,
    required this.color,
    required this.highlight,
    required this.textColor,
  });

  final List<_Edge> edges;
  final Offset Function(DomainNode) positionOf;
  final String? selected;
  final Color color;
  final Color highlight;
  final Color textColor;

  @override
  void paint(Canvas canvas, Size size) {
    for (final e in edges) {
      final active = selected == e.from.name || selected == e.to.name;
      final paint = Paint()
        ..color = active ? highlight : color
        ..style = PaintingStyle.stroke
        ..strokeWidth = active ? 2.5 : 1.6;

      final fromPos = positionOf(e.from);
      final toPos = positionOf(e.to);
      final rowY = fromPos.dy +
          _headerHeight +
          e.attributeIndex * _rowHeight +
          _rowHeight / 2;
      final targetY = toPos.dy + _headerHeight / 2;

      // Connect on the facing sides of the two cards.
      final fromIsLeft = fromPos.dx + _cardWidth < toPos.dx;
      final fromIsRight = toPos.dx + _cardWidth < fromPos.dx;
      late final double startX, endX, dir;
      if (fromIsLeft) {
        startX = fromPos.dx + _cardWidth;
        endX = toPos.dx;
        dir = 1;
      } else if (fromIsRight) {
        startX = fromPos.dx;
        endX = toPos.dx + _cardWidth;
        dir = -1;
      } else {
        // Overlapping horizontally: loop out on the right side.
        startX = fromPos.dx + _cardWidth;
        endX = toPos.dx + _cardWidth;
        dir = 1;
      }
      final start = Offset(startX, rowY);
      final end = Offset(endX, targetY);
      final reach = fromIsLeft || fromIsRight
          ? math.max(40.0, (end.dx - start.dx).abs() / 2)
          : 80.0;
      final path = Path()
        ..moveTo(start.dx, start.dy)
        ..cubicTo(start.dx + dir * reach, start.dy,
            end.dx - (fromIsLeft || fromIsRight ? dir : -1) * reach, end.dy,
            end.dx, end.dy);
      canvas.drawPath(path, paint);

      // Arrow head pointing at the target.
      final approach = (fromIsLeft || fromIsRight) ? dir : -1.0;
      final tip = end;
      final arrow = Path()
        ..moveTo(tip.dx, tip.dy)
        ..lineTo(tip.dx - approach * 10, tip.dy - 5)
        ..lineTo(tip.dx - approach * 10, tip.dy + 5)
        ..close();
      canvas.drawPath(arrow, paint..style = PaintingStyle.fill);

      // Source dot.
      canvas.drawCircle(start, 3.5, paint);

      // Label at the curve midpoint.
      final metric = path.computeMetrics().first;
      final mid = metric.getTangentForOffset(metric.length / 2)!.position;
      final tp = TextPainter(
        text: TextSpan(
          text: e.label,
          style: TextStyle(
            color: active ? highlight : textColor,
            fontSize: 11,
            backgroundColor: const Color(0xCCFFFFFF),
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, mid - Offset(tp.width / 2, tp.height / 2));
    }
  }

  @override
  bool shouldRepaint(_EdgePainter old) => true;
}
