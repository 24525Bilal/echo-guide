import 'package:flutter/material.dart';
import '../../models/node.dart';

/// Stores a temporary edge between two nodes (before saving to backend)
class TempEdge {
  final int? serverId;
  bool isAccessible;
  final Node fromNode;
  final Node toNode;
  final double distanceMeters;
  final int distanceSteps;
  final String direction;
  final String instruction;

  TempEdge({
    this.serverId,
    required this.isAccessible,
    required this.fromNode,
    required this.toNode,
    required this.distanceMeters,
    required this.distanceSteps,
    required this.direction,
    required this.instruction,
  });
}

/// Custom painter that draws nodes and edges on top of a floor plan
class MapPainter extends CustomPainter {
  final List<Node> nodes;
  final List<TempEdge> edges;
  final Node? firstNodeForEdge;

  MapPainter({required this.nodes, required this.edges, this.firstNodeForEdge});

  @override
  void paint(Canvas canvas, Size size) {
    final paintLine = Paint()
      ..color = Colors.blue
      ..strokeWidth = 3.0
      ..style = PaintingStyle.stroke;

    final paintNode = Paint()
      ..color = Colors.redAccent
      ..style = PaintingStyle.fill;

    final paintSelectedNode = Paint()
      ..color = Colors.greenAccent
      ..style = PaintingStyle.fill;

    final paintNodeBorder = Paint()
      ..color = Colors.white
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke;

    // Draw Edges (Paths)
    for (var edge in edges) {
      canvas.drawLine(
        Offset(edge.fromNode.xPosition, edge.fromNode.yPosition),
        Offset(edge.toNode.xPosition, edge.toNode.yPosition),
        paintLine,
      );

      // Draw distance label at midpoint
      final midX = (edge.fromNode.xPosition + edge.toNode.xPosition) / 2;
      final midY = (edge.fromNode.yPosition + edge.toNode.yPosition) / 2;
      final textPainter = TextPainter(
        text: TextSpan(
          text: '${edge.distanceSteps}s',
          style: const TextStyle(
              color: Colors.white,
              fontSize: 10,
              backgroundColor: Colors.black54),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      textPainter.paint(canvas,
          Offset(midX - textPainter.width / 2, midY - textPainter.height / 2));
    }

    // Draw Nodes
    for (var node in nodes) {
      bool isSelected = node == firstNodeForEdge;
      canvas.drawCircle(
        Offset(node.xPosition, node.yPosition),
        isSelected ? 10.0 : 7.0,
        isSelected ? paintSelectedNode : paintNode,
      );
      canvas.drawCircle(
        Offset(node.xPosition, node.yPosition),
        isSelected ? 10.0 : 7.0,
        paintNodeBorder,
      );

      // Draw node name label
      final textPainter = TextPainter(
        text: TextSpan(
          text: node.name,
          style: const TextStyle(
              color: Colors.white,
              fontSize: 9,
              backgroundColor: Colors.black87),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      textPainter.paint(canvas,
          Offset(node.xPosition - textPainter.width / 2, node.yPosition + 12));
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
