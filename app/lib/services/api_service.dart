import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/building.dart';
import '../config/constants.dart';

/// Handles all HTTP communication with the Django backend
/// Person B owns this file
class ApiService {
  /// Get list of all buildings
  Future<List<Building>> getBuildings() async {
    final response = await http.get(Uri.parse('$API_BASE_URL/buildings/'));
    if (response.statusCode == 200) {
      List<dynamic> data = json.decode(response.body);
      return data.map((b) => Building.fromJson(b)).toList();
    }
    throw Exception('Failed to load buildings');
  }

  /// Search buildings by name
  Future<List<Building>> searchBuildings(String query) async {
    final response = await http.get(
      Uri.parse('$API_BASE_URL/buildings/?search=$query'),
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
      Uri.parse('$API_BASE_URL/buildings/$buildingId/map/'),
    );
    if (response.statusCode == 200) {
      return Building.fromJson(json.decode(response.body));
    }
    throw Exception('Failed to download map');
  }

  /// Upload a new building (admin)
  Future<int> createBuilding(Map<String, dynamic> buildingData) async {
    final response = await http.post(
      Uri.parse('$API_BASE_URL/buildings/'),
      headers: {'Content-Type': 'application/json'},
      body: json.encode(buildingData),
    );
    if (response.statusCode == 201) {
      return json.decode(response.body)['id'];
    }
    throw Exception('Failed to create building');
  }

  /// Upload nodes and edges for a floor (admin)
  Future<void> uploadFloorData(
      int buildingId, Map<String, dynamic> floorData) async {
    final response = await http.post(
      Uri.parse('$API_BASE_URL/buildings/$buildingId/floors/'),
      headers: {'Content-Type': 'application/json'},
      body: json.encode(floorData),
    );
    if (response.statusCode != 201) {
      throw Exception('Failed to upload floor data');
    }
  }
}
