import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import '../models/building.dart';
import '../models/directory.dart';
import '../config/constants.dart';

/// Handles all HTTP communication with the Django backend
class ApiService {
  final http.Client _client;
  ApiService() : _client = _public;
  ApiService._(this._client);
  static final _public = http.Client();
  static ApiService? _owner;
  static ApiService get owner =>
      _owner ?? (throw StateError('Sign in to the mapper again.'));

  static void signOut() {
    _owner?._client.close();
    _owner = null;
  }

  static Future<void> signIn(String username, String password,
      {required bool register}) async {
    final base = Uri.parse(apiBaseUrl);
    if (base.scheme != 'https' &&
        !['10.0.2.2', 'localhost', '127.0.0.1'].contains(base.host)) {
      throw const FormatException('Use HTTPS for a remote mapper server.');
    }
    final credentials = {'username': username, 'password': password};
    if (register) {
      final result = await _public
          .post(Uri.parse('$apiBaseUrl/auth/register/'), body: credentials)
          .timeout(const Duration(seconds: 12));
      if (result.statusCode != 201) {
        if (result.statusCode == 400) {
          final errors = jsonDecode(utf8.decode(result.bodyBytes));
          if (errors is Map &&
              errors.isNotEmpty &&
              errors.values.first is List) {
            throw FormatException(errors.values.first.join(' '));
          }
        }
        throw const FormatException(
            'Could not create this account. Check the server and try again.');
      }
    }
    final result = await _public
        .post(Uri.parse('$apiBaseUrl/auth/login/'), body: credentials)
        .timeout(const Duration(seconds: 12));
    if (result.statusCode != 200)
      throw const FormatException(
          'Could not sign in. Check your username and password.');
    final token = jsonDecode(result.body)['access'] as String;
    signOut();
    _owner = ApiService._(_OwnerClient(token));
  }

  Map<String, String> planHeaders(String url) {
    if (Uri.parse(url).origin != Uri.parse(apiBaseUrl).origin)
      throw StateError('Unexpected plan server');
    return (_client as _OwnerClient).headers;
  }

  Future<List<Building>> visitorBuildings({String? code}) async {
    final url = Uri.parse('$apiBaseUrl/buildings/').replace(
        queryParameters: {'directory': '1', if (code != null) 'code': code});
    final result = await _client.get(url).timeout(const Duration(seconds: 10));
    if (result.statusCode != 200) throw Exception('Directory unavailable');
    return [
      for (final b in jsonDecode(utf8.decode(result.bodyBytes)))
        Building.fromJson(b)
    ];
  }

  Future<List<DirectoryFloor>> directory(int buildingId) async {
    final result = await _client
        .get(Uri.parse('$apiBaseUrl/buildings/$buildingId/directory/'))
        .timeout(const Duration(seconds: 10));
    if (result.statusCode != 200) throw Exception('Directory unavailable');
    return [
      for (final floor in jsonDecode(utf8.decode(result.bodyBytes)))
        DirectoryFloor.fromJson(floor)
    ];
  }

  Future<DirectoryFloor> directoryFloor(int floorId) async {
    final result = await _client
        .get(Uri.parse('$apiBaseUrl/floors/$floorId/directory/'))
        .timeout(const Duration(seconds: 10));
    if (result.statusCode != 200) throw Exception('Floor unavailable');
    return DirectoryFloor.fromJson(jsonDecode(utf8.decode(result.bodyBytes)),
        supportsPaths: result.headers['x-echo-path-format'] == '1');
  }

  Future<void> saveDirectory(
      DirectoryFloor floor, List<Place> places, bool listed) async {
    final result = await _client
        .put(Uri.parse('$apiBaseUrl/floors/${floor.id}/directory/'),
            headers: {'Content-Type': 'application/json; charset=utf-8'},
            body: jsonEncode({
              'floor_plan_image': floor.image,
              'directory_places': places,
              'path_format': 1,
              'directory_listed': listed
            }))
        .timeout(const Duration(seconds: 15));
    if (result.statusCode != 200)
      throw Exception(
          'Check your connection and reload the current floor plan.');
  }

  Future<void> setPathAccess(int id, bool accessible) async {
    final response = await _client.patch(Uri.parse('$apiBaseUrl/edges/$id/'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({'is_accessible': accessible}));
    if (response.statusCode != 200) {
      throw Exception('Could not update path $id');
    }
  }

  /// Get list of all buildings
  Future<List<Building>> getBuildings() async {
    final response = await _client.get(Uri.parse('$apiBaseUrl/buildings/'));
    if (response.statusCode == 200) {
      List<dynamic> data = json.decode(utf8.decode(response.bodyBytes));
      return data.map((b) => Building.fromJson(b)).toList();
    }
    throw Exception('Failed to load buildings');
  }

  /// Search buildings by name
  Future<List<Building>> searchBuildings(String query) async {
    final response = await _client.get(
      Uri.parse('$apiBaseUrl/buildings/?search=$query'),
    );
    if (response.statusCode == 200) {
      List<dynamic> data = json.decode(utf8.decode(response.bodyBytes));
      return data.map((b) => Building.fromJson(b)).toList();
    }
    throw Exception('Search failed');
  }

  /// Download complete map for a building (all floors, nodes, edges)
  Future<Building> downloadMap(int buildingId) async {
    final response = await _client.get(
      Uri.parse('$apiBaseUrl/buildings/$buildingId/map/'),
    );
    if (response.statusCode == 200) {
      return Building.fromJson(json.decode(utf8.decode(response.bodyBytes)));
    }
    throw Exception('Failed to download map');
  }

  /// Upload a new building (admin)
  Future<int> createBuilding(Map<String, dynamic> buildingData) async {
    final response = await _client.post(
      Uri.parse('$apiBaseUrl/buildings/'),
      headers: {'Content-Type': 'application/json'},
      body: json.encode(buildingData),
    );
    if (response.statusCode == 201) {
      return json.decode(utf8.decode(response.bodyBytes))['id'];
    }
    throw Exception('Failed to create building');
  }

  /// Update an existing building (admin)
  Future<void> updateBuilding(int id, Map<String, dynamic> data) async {
    final response = await _client.patch(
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
    final response = await _client.post(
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

    var response = await _client.send(request);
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

      var response = await _client.send(request);
      if (response.statusCode == 201) {
        final respStr = await response.stream.bytesToString();
        return json.decode(respStr)['id'];
      }
      throw Exception('Failed to upload floor plan');
    } else {
      // No image — just create the floor record
      final response = await _client.post(
        Uri.parse('$apiBaseUrl/buildings/$buildingId/floors/'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'floor_number': floorNumber,
          'floor_name': floorName,
        }),
      );
      if (response.statusCode == 201) {
        return json.decode(utf8.decode(response.bodyBytes))['id'];
      }
      throw Exception('Failed to create floor: ${response.body}');
    }
  }

  /// Batch create nodes for a floor
  Future<List<Map<String, dynamic>>> uploadNodes(
      int floorId, List<Map<String, dynamic>> nodes) async {
    final response = await _client.post(
      Uri.parse('$apiBaseUrl/floors/$floorId/nodes/'),
      headers: {'Content-Type': 'application/json'},
      body: json.encode(nodes),
    );
    if (response.statusCode == 201) {
      return List<Map<String, dynamic>>.from(
          json.decode(utf8.decode(response.bodyBytes)));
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

    var response = await _client.send(request);
    if (response.statusCode != 200) {
      final respStr = await response.stream.bytesToString();
      throw Exception('Failed to update floor: $respStr');
    }
  }

  /// Batch update existing nodes (e.g. magnetic data)
  Future<void> updateNodes(
      int floorId, List<Map<String, dynamic>> nodes) async {
    final response = await _client.post(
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
    final response = await _client.post(
      Uri.parse('$apiBaseUrl/edges/'),
      headers: {'Content-Type': 'application/json'},
      body: json.encode(edges),
    );
    if (response.statusCode != 201) {
      throw Exception('Failed to upload edges');
    }
  }
}

class _OwnerClient extends http.BaseClient {
  final String token;
  final _inner = http.Client();
  _OwnerClient(this.token);
  Map<String, String> get headers => {'Authorization': 'Bearer $token'};
  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    if (request.url.origin != Uri.parse(apiBaseUrl).origin)
      throw StateError('Unexpected server');
    request.followRedirects = false;
    request.headers.addAll(headers);
    final response =
        await _inner.send(request).timeout(const Duration(seconds: 30));
    if (response.statusCode == 401) {
      await response.stream.drain();
      throw Exception(
          'Session expired. Reopen the building mapper and sign in again.');
    }
    return response;
  }

  @override
  void close() => _inner.close();
}
