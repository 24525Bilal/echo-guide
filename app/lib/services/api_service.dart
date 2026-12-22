import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import '../models/building.dart';
import '../models/directory.dart';
import '../config/constants.dart';

/// Handles all HTTP communication with the Django backend
class ApiService {
  Future<List<DirectoryFloor>> directory(int buildingId) async {
    final result = await http
        .get(Uri.parse('$apiBaseUrl/buildings/$buildingId/directory/'))
        .timeout(const Duration(seconds: 10));
    if (result.statusCode != 200) throw Exception('Directory unavailable');
    return [
      for (final floor in jsonDecode(utf8.decode(result.bodyBytes)))
        DirectoryFloor.fromJson(floor)
    ];
  }

  Future<DirectoryFloor> directoryFloor(int floorId) async {
    final result = await http
        .get(Uri.parse('$apiBaseUrl/floors/$floorId/directory/'))
        .timeout(const Duration(seconds: 10));
    if (result.statusCode != 200) throw Exception('Floor unavailable');
    return DirectoryFloor.fromJson(jsonDecode(utf8.decode(result.bodyBytes)));
  }

  Future<void> saveDirectory(
      DirectoryFloor floor, List<Place> places, bool listed) async {
    final result = await http
        .put(Uri.parse('$apiBaseUrl/floors/${floor.id}/directory/'),
            headers: {'Content-Type': 'application/json; charset=utf-8'},
            body: jsonEncode({
              'floor_plan_image': floor.image,
              'directory_places': places,
              'directory_listed': listed
            }))
        .timeout(const Duration(seconds: 15));
    if (result.statusCode != 200)
      throw Exception(
          'Check your connection and reload the current floor plan.');
  }

  Future<void> setPathAccess(int id, bool accessible) async {
    final response = await http.patch(Uri.parse('$apiBaseUrl/edges/$id/'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({'is_accessible': accessible}));
    if (response.statusCode != 200) {
      throw Exception('Could not update path $id');
    }
  }

  /// Get list of all buildings
  Future<List<Building>> getBuildings() async {
    final response = await http.get(Uri.parse('$apiBaseUrl/buildings/'));
    if (response.statusCode == 200) {
      List<dynamic> data = json.decode(utf8.decode(response.bodyBytes));
      return data.map((b) => Building.fromJson(b)).toList();
    }
    throw Exception('Failed to load buildings');
  }

  /// Search buildings by name
  Future<List<Building>> searchBuildings(String query) async {
    final response = await http.get(
      Uri.parse('$apiBaseUrl/buildings/?search=$query'),
    );
    if (response.statusCode == 200) {
      List<dynamic> data = json.decode(response.body);
      return data.map((b) => Building.fromJson(b)).toList();
    }
    throw Exception('Search failed');
  }

  /// Download complete map for a building (all floors, nodes, edges)
  Future<Building> downloadMap(int buildingId) async {
    final response = await http.get(
      Uri.parse('$apiBaseUrl/buildings/$buildingId/map/'),
    );
    if (response.statusCode == 200) {
      return Building.fromJson(json.decode(response.body));
    }
    throw Exception('Failed to download map');
  }

  /// Upload a new building (admin)
  Future<int> createBuilding(Map<String, dynamic> buildingData) async {
    final response = await http.post(
      Uri.parse('$apiBaseUrl/buildings/'),
      headers: {'Content-Type': 'application/json'},
      body: json.encode(buildingData),
    );
    if (response.statusCode == 201) {
      return json.decode(response.body)['id'];
    }
    throw Exception('Failed to create building');
  }

  /// Update an existing building (admin)
  Future<void> updateBuilding(int id, Map<String, dynamic> data) async {
    final response = await http.patch(
      Uri.parse('$apiBaseUrl/buildings/$id/'),
      headers: {'Content-Type': 'application/json'},
      body: json.encode(data),
    );
    if (response.statusCode != 200) {
      throw Exception('Failed to update building: ${response.body}');
    }
  }

  /// Upload nodes and edges for a floor (admin)
  Future<void> uploadFloorData(
      int buildingId, Map<String, dynamic> floorData) async {
    final response = await http.post(
      Uri.parse('$apiBaseUrl/buildings/$buildingId/floors/'),
      headers: {'Content-Type': 'application/json'},
      body: json.encode(floorData),
    );
    if (response.statusCode != 201) {
      throw Exception('Failed to upload floor data');
    }
  }

  /// Upload floor plan image (admin)
  /// Returns the created floor ID
  Future<int> uploadFloorPlan(int buildingId, int floorNumber, String floorName,
      String imagePath) async {
    var request = http.MultipartRequest(
      'POST',
      Uri.parse('$apiBaseUrl/buildings/$buildingId/floors/'),
    );
    request.fields['floor_number'] = floorNumber.toString();
    request.fields['floor_name'] = floorName;
    request.files
        .add(await http.MultipartFile.fromPath('floor_plan_image', imagePath));

    var response = await request.send();
    if (response.statusCode == 201) {
      final respStr = await response.stream.bytesToString();
      return json.decode(respStr)['id'];
    }
    throw Exception('Failed to upload floor plan');
  }

  /// Upload floor plan using raw bytes (works on web + mobile)
  Future<int> uploadFloorPlanBytes(int buildingId, int floorNumber,
      String floorName, Uint8List? imageBytes, String? imageName) async {
    if (imageBytes != null) {
      var request = http.MultipartRequest(
        'POST',
        Uri.parse('$apiBaseUrl/buildings/$buildingId/floors/'),
      );
      request.fields['floor_number'] = floorNumber.toString();
      request.fields['floor_name'] = floorName;
      request.files.add(http.MultipartFile.fromBytes(
        'floor_plan_image',
        imageBytes,
        filename: imageName ?? 'floor_plan.jpg',
      ));

      var response = await request.send();
      if (response.statusCode == 201) {
        final respStr = await response.stream.bytesToString();
        return json.decode(respStr)['id'];
      }
      throw Exception('Failed to upload floor plan');
    } else {
      // No image — just create the floor record
      final response = await http.post(
        Uri.parse('$apiBaseUrl/buildings/$buildingId/floors/'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'floor_number': floorNumber,
          'floor_name': floorName,
        }),
      );
      if (response.statusCode == 201) {
        return json.decode(response.body)['id'];
      }
      throw Exception('Failed to create floor: ${response.body}');
    }
  }

  /// Batch create nodes for a floor
  Future<List<Map<String, dynamic>>> uploadNodes(
      int floorId, List<Map<String, dynamic>> nodes) async {
    final response = await http.post(
      Uri.parse('$apiBaseUrl/floors/$floorId/nodes/'),
      headers: {'Content-Type': 'application/json'},
      body: json.encode(nodes),
    );
    if (response.statusCode == 201) {
      return List<Map<String, dynamic>>.from(json.decode(response.body));
    }
    // Handle single object creation if DRF doesn't handle list automaticaly without many=True
    // But usually we can iterate or the backend handles it.
    throw Exception('Failed to upload nodes');
  }

  /// Update an existing floor (admin)
  Future<void> updateFloor(int buildingId, int floorId, int floorNumber,
      String floorName, Uint8List? imageBytes, String? imageName) async {
    var request = http.MultipartRequest(
      'PATCH',
      Uri.parse('$apiBaseUrl/floors/$floorId/'),
    );
    request.fields['floor_number'] = floorNumber.toString();
    request.fields['floor_name'] = floorName;
    if (imageBytes != null) {
      request.files.add(http.MultipartFile.fromBytes(
        'floor_plan_image',
        imageBytes,
        filename: imageName ?? 'floor_plan.jpg',
      ));
    }

    var response = await request.send();
    if (response.statusCode != 200) {
      final respStr = await response.stream.bytesToString();
      throw Exception('Failed to update floor: $respStr');
    }
  }

  /// Batch update existing nodes (e.g. magnetic data)
  Future<void> updateNodes(
      int floorId, List<Map<String, dynamic>> nodes) async {
    final response = await http.post(
      Uri.parse('$apiBaseUrl/floors/$floorId/nodes/batch-update/'),
      headers: {'Content-Type': 'application/json'},
      body: json.encode(nodes),
    );
    if (response.statusCode != 200) {
      throw Exception('Failed to update nodes');
    }
  }

  /// Create edges
  Future<void> uploadEdges(List<Map<String, dynamic>> edges) async {
    final response = await http.post(
      Uri.parse('$apiBaseUrl/edges/'),
      headers: {'Content-Type': 'application/json'},
      body: json.encode(edges),
    );
    if (response.statusCode != 201) {
      throw Exception('Failed to upload edges');
    }
  }
}
