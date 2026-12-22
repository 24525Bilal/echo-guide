import 'dart:math';
import 'dart:typed_data';
import 'package:image/image.dart' as img;
import '../models/node.dart';

/// Visual positioning service — extracts color/edge features from camera frames
/// and matches against stored node reference images using cosine similarity.
class ImageMatcherService {
  /// Extract a 65-element feature vector from an image:
  /// - 16 bins × 3 channels (R,G,B) = 48 color histogram values
  /// - 16 bins grayscale histogram = 16 values
  /// - 1 edge density value
  /// Total = 65 features (rotation-invariant visual fingerprint)
  static Future<List<double>> extractFeatures(Uint8List imageBytes) async {
    final image = img.decodeImage(imageBytes);
    if (image == null) return List.filled(65, 0.0);

    // Resize to 128×128 for consistent feature extraction
    final resized = img.copyResize(image, width: 128, height: 128);

    final rHist = List.filled(16, 0.0);
    final gHist = List.filled(16, 0.0);
    final bHist = List.filled(16, 0.0);
    final grayHist = List.filled(16, 0.0);
    double edgePixels = 0;

    for (int y = 1; y < resized.height - 1; y++) {
      for (int x = 1; x < resized.width - 1; x++) {
        final p = resized.getPixel(x, y);
        final r = p.r.toDouble();
        final g = p.g.toDouble();
        final b = p.b.toDouble();

        rHist[(r / 16).floor().clamp(0, 15)] += 1;
        gHist[(g / 16).floor().clamp(0, 15)] += 1;
        bHist[(b / 16).floor().clamp(0, 15)] += 1;

        final luma = (0.299 * r + 0.587 * g + 0.114 * b);
        grayHist[(luma / 16).floor().clamp(0, 15)] += 1;

        // Edge detection (simple Sobel-like gradient)
        final px1 = resized.getPixel(x + 1, y);
        final py1 = resized.getPixel(x, y + 1);
        final lumaX1 = 0.299 * px1.r.toDouble() +
            0.587 * px1.g.toDouble() +
            0.114 * px1.b.toDouble();
        final lumaY1 = 0.299 * py1.r.toDouble() +
            0.587 * py1.g.toDouble() +
            0.114 * py1.b.toDouble();
        if (sqrt(pow(lumaX1 - luma, 2) + pow(lumaY1 - luma, 2)) > 20) {
          edgePixels++;
        }
      }
    }

    final totalPixels = (resized.width - 2) * (resized.height - 2);
    final features = <double>[];
    for (int i = 0; i < 16; i++) {
      features.addAll([
        rHist[i] / totalPixels,
        gHist[i] / totalPixels,
        bHist[i] / totalPixels,
        grayHist[i] / totalPixels,
      ]);
    }
    features.add(edgePixels / totalPixels);

    return features;
  }

  /// Cosine similarity between two feature vectors (0.0 = no match, 1.0 = identical)
  static double cosineSimilarity(List<double> a, List<double> b) {
    if (a.length != b.length || a.isEmpty) return 0.0;

    double dot = 0, normA = 0, normB = 0;
    for (int i = 0; i < a.length; i++) {
      dot += a[i] * b[i];
      normA += a[i] * a[i];
      normB += b[i] * b[i];
    }
    if (normA == 0 || normB == 0) return 0.0;
    return dot / (sqrt(normA) * sqrt(normB));
  }

  /// Match a live camera frame against all nodes with stored feature descriptors.
  /// Returns the best matching node and its confidence score (0.0 - 1.0).
  /// Only returns matches with score >= minScore (default 0.80).
  static Future<VisualMatch?> findBestMatch(
    Uint8List liveImageBytes,
    List<Node> nodes, {
    double minScore = 0.80,
  }) async {
    final liveFeatures = await extractFeatures(liveImageBytes);

    Node? bestNode;
    double bestScore = -1;
    double runnerUp = -1;

    for (final node in nodes) {
      if (node.featureDescriptors.isEmpty) continue;

      final score = cosineSimilarity(liveFeatures, node.featureDescriptors);
      if (score > bestScore) {
        runnerUp = bestScore;
        bestScore = score;
        bestNode = node;
      } else if (score > runnerUp) {
        runnerUp = score;
      }
    }

    if (bestNode != null &&
        bestScore >= minScore &&
        bestScore - runnerUp >= 0.03) {
      return VisualMatch(node: bestNode, confidence: bestScore);
    }
    return null;
  }
}

/// Result of a visual position match
class VisualMatch {
  final Node node;
  final double confidence; // 0.0 - 1.0

  VisualMatch({required this.node, required this.confidence});

  @override
  String toString() =>
      'VisualMatch(${node.name}, confidence=${confidence.toStringAsFixed(2)})';
}
