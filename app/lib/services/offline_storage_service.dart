import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as p;
import '../models/building.dart';
import 'api_service.dart';

/// Offline-first storage: downloads building maps from API and caches in SQLite.
/// On subsequent loads, serves from cache instantly, then optionally syncs.
class OfflineStorageService extends ChangeNotifier {
  static Database? _db;
  bool isSyncing = false;

  Future<Database> get database async {
    if (_db != null) return _db!;
    final dbPath = await getDatabasesPath();
    _db = await openDatabase(
      p.join(dbPath, 'echoguide_maps.db'),
      version: 2,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE buildings (
            id INTEGER PRIMARY KEY,
            name TEXT NOT NULL,
            address TEXT DEFAULT '',
            data TEXT NOT NULL,
            downloaded_at TEXT NOT NULL,
            updated_at TEXT
          )
        ''');
        await db.execute('''
          CREATE TABLE node_images (
            node_id INTEGER PRIMARY KEY,
            feature_descriptors TEXT NOT NULL,
            image_paths TEXT NOT NULL
          )
        ''');
      },
    );
    return _db!;
  }

  // ─── SAVE ───────────────────────────────────────────────

  /// Save a full building map to local SQLite
  Future<void> saveBuilding(Building building) async {
    final db = await database;
    await db.insert(
      'buildings',
      {
        'id': building.id,
        'name': building.name,
        'address': building.address,
        'data': jsonEncode(building.toJson()),
        'downloaded_at': DateTime.now().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    debugPrint('💾 Saved building "${building.name}" to offline cache');
  }

  // ─── LOAD ───────────────────────────────────────────────

  /// Load building from local cache (instant, no network)
  Future<Building?> getCachedBuilding(int buildingId) async {
    final db = await database;
    final results = await db.query(
      'buildings',
      where: 'id = ?',
      whereArgs: [buildingId],
    );
    if (results.isEmpty) return null;

    try {
      final building =
          Building.fromJson(jsonDecode(results.first['data'] as String));
      debugPrint(
          '📦 Loaded building "${building.name}" from offline cache');
      return building;
    } catch (e) {
      debugPrint('Error loading cached building: $e');
      return null;
    }
  }

  /// Get all cached building summaries (for offline building list)
  Future<List<Map<String, dynamic>>> getCachedBuildingList() async {
    final db = await database;
    final results = await db.query('buildings',
        columns: ['id', 'name', 'address', 'downloaded_at']);
    return results;
  }

  /// Check if a building is cached
  Future<bool> isCached(int buildingId) async {
    final db = await database;
    final results = await db.query('buildings',
        where: 'id = ?', whereArgs: [buildingId], columns: ['id']);
    return results.isNotEmpty;
  }

  // ─── DOWNLOAD + CACHE ──────────────────────────────────

  /// Download from API and save to SQLite (returns the building)
  Future<Building> downloadAndCache(int buildingId) async {
    isSyncing = true;
    notifyListeners();

    try {
      final api = ApiService();
      final building = await api.downloadMap(buildingId);
      await saveBuilding(building);
      return building;
    } finally {
      isSyncing = false;
      notifyListeners();
    }
  }

  /// Smart load: try cache first, fall back to API, always cache
  Future<Building?> loadBuilding(int buildingId) async {
    // 1. Try cached version first (instant)
    Building? cached = await getCachedBuilding(buildingId);
    if (cached != null) {
      // Background sync: try to update from API silently
      _backgroundSync(buildingId);
      return cached;
    }

    // 2. No cache — download from API
    try {
      return await downloadAndCache(buildingId);
    } catch (e) {
      debugPrint('No cache and API failed: $e');
      return null;
    }
  }

  /// Background sync without blocking the UI
  Future<void> _backgroundSync(int buildingId) async {
    try {
      final api = ApiService();
      final building = await api.downloadMap(buildingId);
      await saveBuilding(building);
      debugPrint('🔄 Background sync complete for building $buildingId');
    } catch (e) {
      // Silent fail — we already have cached data
      debugPrint('Background sync failed (using cache): $e');
    }
  }

  // ─── DELETE ─────────────────────────────────────────────

  /// Remove a building from cache
  Future<void> deleteCachedBuilding(int buildingId) async {
    final db = await database;
    await db.delete('buildings', where: 'id = ?', whereArgs: [buildingId]);
  }

  /// Clear all cached data
  Future<void> clearAll() async {
    final db = await database;
    await db.delete('buildings');
    await db.delete('node_images');
  }
}
