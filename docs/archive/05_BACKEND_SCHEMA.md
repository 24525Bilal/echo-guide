# NavAid — Backend Schema Document

**Version:** 1.0  
**Date:** February 22, 2026  

---

## 1. Database: PostgreSQL (Production) / SQLite (Development & Demo)

---

## 2. Entity Relationship Diagram

```
┌──────────────┐       ┌──────────────┐       ┌──────────────┐
│   Building   │       │    Floor     │       │     Node     │
├──────────────┤       ├──────────────┤       ├──────────────┤
│ id (PK)      │──1:N──│ id (PK)      │──1:N──│ id (PK)      │
│ name         │       │ building(FK) │       │ floor (FK)   │
│ address      │       │ floor_number │       │ name         │
│ latitude     │       │ floor_name   │       │ node_type    │
│ longitude    │       │ floor_plan   │       │ x_position   │
│ created_at   │       │ created_at   │       │ y_position   │
│ updated_at   │       └──────────────┘       │ mag_x        │
└──────────────┘                              │ mag_y        │
                                              │ mag_z        │
                       ┌──────────────┐       │ signboard_txt│
                       │     Edge     │       │ created_at   │
                       ├──────────────┤       └──────────────┘
                       │ id (PK)      │            ▲   ▲
                       │ from_node(FK)│────────────┘   │
                       │ to_node (FK) │────────────────┘
                       │ distance_m   │
                       │ distance_stp │
                       │ direction    │
                       │ instruction  │
                       │ is_accessible│
                       │ created_at   │
                       └──────────────┘

┌──────────────┐
│     User     │
├──────────────┤
│ id (PK)      │
│ email        │
│ password     │
│ role         │   (admin / volunteer)
│ created_at   │
└──────────────┘
```

---

## 3. Model Definitions (Django)

### 3.1 Building

```python
# buildings/models.py

class Building(models.Model):
    name = models.CharField(max_length=200)
    address = models.TextField(blank=True)
    latitude = models.FloatField(null=True, blank=True)
    longitude = models.FloatField(null=True, blank=True)
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)

    def __str__(self):
        return self.name
```

| Field | Type | Required | Description |
|---|---|---|---|
| `name` | CharField(200) | Yes | Building display name |
| `address` | TextField | No | Full address |
| `latitude` | Float | No | GPS latitude (for "nearby" search) |
| `longitude` | Float | No | GPS longitude |
| `created_at` | DateTime | Auto | When created |
| `updated_at` | DateTime | Auto | Last modified |

### 3.2 Floor

```python
class Floor(models.Model):
    building = models.ForeignKey(Building, on_delete=models.CASCADE, related_name='floors')
    floor_number = models.IntegerField(default=0)
    floor_name = models.CharField(max_length=100)  # "Ground Floor", "1st Floor"
    floor_plan_image = models.ImageField(upload_to='floor_plans/', null=True, blank=True)
    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        ordering = ['floor_number']
        unique_together = ['building', 'floor_number']

    def __str__(self):
        return f"{self.building.name} - {self.floor_name}"
```

| Field | Type | Required | Description |
|---|---|---|---|
| `building` | FK → Building | Yes | Parent building |
| `floor_number` | Integer | Yes | 0 = Ground, 1 = 1st floor, -1 = basement |
| `floor_name` | CharField(100) | Yes | Display name |
| `floor_plan_image` | ImageField | No | Uploaded floor plan (JPG/PNG) |

### 3.3 Node

```python
class Node(models.Model):
    NODE_TYPES = [
        ('entrance', 'Entrance'),
        ('exit', 'Exit'),
        ('junction', 'Junction'),
        ('room', 'Room'),
        ('shop', 'Shop'),
        ('restroom', 'Restroom'),
        ('elevator', 'Elevator'),
        ('staircase', 'Staircase'),
        ('emergency_exit', 'Emergency Exit'),
    ]

    floor = models.ForeignKey(Floor, on_delete=models.CASCADE, related_name='nodes')
    name = models.CharField(max_length=200)
    node_type = models.CharField(max_length=20, choices=NODE_TYPES)
    x_position = models.FloatField()  # Position on floor plan image (pixels)
    y_position = models.FloatField()
    mag_x = models.FloatField(null=True, blank=True)  # Magnetic fingerprint X (μT)
    mag_y = models.FloatField(null=True, blank=True)  # Magnetic fingerprint Y (μT)
    mag_z = models.FloatField(null=True, blank=True)  # Magnetic fingerprint Z (μT)
    signboard_text = models.CharField(max_length=200, blank=True)  # For OCR matching
    created_at = models.DateTimeField(auto_now_add=True)

    def __str__(self):
        return f"{self.name} ({self.node_type})"
```

| Field | Type | Required | Description |
|---|---|---|---|
| `floor` | FK → Floor | Yes | Which floor this node is on |
| `name` | CharField(200) | Yes | Display name ("KFC", "Room 301") |
| `node_type` | CharField(20) | Yes | One of the NODE_TYPES choices |
| `x_position` | Float | Yes | X pixel position on floor plan image |
| `y_position` | Float | Yes | Y pixel position on floor plan image |
| `mag_x` | Float | No | Averaged magnetic field X component (μT) |
| `mag_y` | Float | No | Averaged magnetic field Y component (μT) |
| `mag_z` | Float | No | Averaged magnetic field Z component (μT) |
| `signboard_text` | CharField(200) | No | Text on the store's signboard (for OCR) |

### 3.4 Edge

```python
class Edge(models.Model):
    DIRECTIONS = [
        ('straight', 'Walk Straight'),
        ('left', 'Turn Left'),
        ('right', 'Turn Right'),
        ('slight_left', 'Turn Slightly Left'),
        ('slight_right', 'Turn Slightly Right'),
        ('up_stairs', 'Go Up Stairs'),
        ('down_stairs', 'Go Down Stairs'),
        ('up_elevator', 'Take Elevator Up'),
        ('down_elevator', 'Take Elevator Down'),
    ]

    from_node = models.ForeignKey(Node, on_delete=models.CASCADE, related_name='edges_from')
    to_node = models.ForeignKey(Node, on_delete=models.CASCADE, related_name='edges_to')
    distance_meters = models.FloatField()
    distance_steps = models.IntegerField()
    direction = models.CharField(max_length=20, choices=DIRECTIONS)
    instruction = models.TextField()  # "Walk straight for 20 steps"
    is_accessible = models.BooleanField(default=True)  # Wheelchair accessible?
    created_at = models.DateTimeField(auto_now_add=True)

    def __str__(self):
        return f"{self.from_node.name} → {self.to_node.name}"
```

| Field | Type | Required | Description |
|---|---|---|---|
| `from_node` | FK → Node | Yes | Starting node of this edge |
| `to_node` | FK → Node | Yes | Ending node of this edge |
| `distance_meters` | Float | Yes | Real distance in meters |
| `distance_steps` | Integer | Yes | Distance in walking steps |
| `direction` | CharField(20) | Yes | Turn direction from the from_node |
| `instruction` | TextField | Yes | Voice instruction read to user |
| `is_accessible` | Boolean | Yes | Wheelchair-friendly path? |

### 3.5 User (for admin auth)

```python
# accounts/models.py
from django.contrib.auth.models import AbstractUser

class User(AbstractUser):
    ROLES = [
        ('admin', 'Admin'),
        ('volunteer', 'Volunteer'),
    ]
    role = models.CharField(max_length=20, choices=ROLES, default='volunteer')
```

---

## 4. API Endpoints

### 4.1 Buildings API

| Method | Endpoint | Description | Auth Required |
|---|---|---|---|
| `GET` | `/api/buildings/` | List all buildings | No |
| `GET` | `/api/buildings/?search=phoenix` | Search buildings by name | No |
| `GET` | `/api/buildings/?lat=12.98&lng=80.22` | Find nearby buildings | No |
| `POST` | `/api/buildings/` | Create new building | Yes (Admin) |
| `GET` | `/api/buildings/{id}/` | Get building details | No |
| `PUT` | `/api/buildings/{id}/` | Update building | Yes (Admin) |
| `DELETE` | `/api/buildings/{id}/` | Delete building | Yes (Admin) |

### 4.2 Floors API

| Method | Endpoint | Description | Auth Required |
|---|---|---|---|
| `GET` | `/api/buildings/{id}/floors/` | List floors of a building | No |
| `POST` | `/api/buildings/{id}/floors/` | Add a floor | Yes |
| `PUT` | `/api/floors/{id}/` | Update floor | Yes |

### 4.3 Map Download API (Most Important)

| Method | Endpoint | Description | Auth Required |
|---|---|---|---|
| `GET` | `/api/buildings/{id}/map/` | Download complete map (all floors, nodes, edges, fingerprints) | No |

**Response format:**

```json
{
  "building": {
    "id": 1,
    "name": "Phoenix Mall",
    "address": "Velachery, Chennai",
    "latitude": 12.9829,
    "longitude": 80.2194
  },
  "floors": [
    {
      "id": 1,
      "floor_number": 0,
      "floor_name": "Ground Floor",
      "floor_plan_url": "/media/floor_plans/ground.png",
      "nodes": [
        {
          "id": 1,
          "name": "Main Entrance",
          "node_type": "entrance",
          "x_position": 500.0,
          "y_position": 50.0,
          "mag_x": 25.3,
          "mag_y": -12.1,
          "mag_z": 44.7,
          "signboard_text": ""
        },
        {
          "id": 2,
          "name": "KFC",
          "node_type": "shop",
          "x_position": 700.0,
          "y_position": 300.0,
          "mag_x": 30.2,
          "mag_y": -7.9,
          "mag_z": 37.1,
          "signboard_text": "KFC"
        }
      ],
      "edges": [
        {
          "id": 1,
          "from_node": 1,
          "to_node": 2,
          "distance_meters": 10.5,
          "distance_steps": 15,
          "direction": "straight",
          "instruction": "Walk straight for 15 steps",
          "is_accessible": true
        }
      ]
    }
  ]
}
```

### 4.4 Nodes & Edges API

| Method | Endpoint | Description | Auth Required |
|---|---|---|---|
| `POST` | `/api/floors/{id}/nodes/` | Add node to floor | Yes |
| `PUT` | `/api/nodes/{id}/` | Update node (including magnetic data) | Yes |
| `DELETE` | `/api/nodes/{id}/` | Delete node | Yes |
| `POST` | `/api/floors/{id}/edges/` | Add edge between nodes | Yes |
| `DELETE` | `/api/edges/{id}/` | Delete edge | Yes |

### 4.5 Auth API

| Method | Endpoint | Description |
|---|---|---|
| `POST` | `/api/auth/register/` | Register admin/volunteer |
| `POST` | `/api/auth/login/` | Login → returns JWT tokens |
| `POST` | `/api/auth/refresh/` | Refresh JWT access token |

---

## 5. Serializers

```python
# buildings/serializers.py

class NodeSerializer(serializers.ModelSerializer):
    class Meta:
        model = Node
        fields = ['id', 'name', 'node_type', 'x_position', 'y_position',
                  'mag_x', 'mag_y', 'mag_z', 'signboard_text']


class EdgeSerializer(serializers.ModelSerializer):
    class Meta:
        model = Edge
        fields = ['id', 'from_node', 'to_node', 'distance_meters',
                  'distance_steps', 'direction', 'instruction', 'is_accessible']


class FloorDetailSerializer(serializers.ModelSerializer):
    nodes = NodeSerializer(many=True, read_only=True)
    edges = serializers.SerializerMethodField()

    class Meta:
        model = Floor
        fields = ['id', 'floor_number', 'floor_name', 'floor_plan_image',
                  'nodes', 'edges']

    def get_edges(self, obj):
        # Get all edges where from_node is on this floor
        node_ids = obj.nodes.values_list('id', flat=True)
        edges = Edge.objects.filter(from_node_id__in=node_ids)
        return EdgeSerializer(edges, many=True).data


class BuildingListSerializer(serializers.ModelSerializer):
    floor_count = serializers.IntegerField(source='floors.count', read_only=True)

    class Meta:
        model = Building
        fields = ['id', 'name', 'address', 'latitude', 'longitude', 'floor_count']


class BuildingMapSerializer(serializers.ModelSerializer):
    """Full map download — all floors, nodes, edges, fingerprints"""
    floors = FloorDetailSerializer(many=True, read_only=True)

    class Meta:
        model = Building
        fields = ['id', 'name', 'address', 'latitude', 'longitude', 'floors']
```

---

## 6. Local Database (SQLite on Phone)

The Flutter app caches downloaded maps locally using `sqflite`:

```sql
-- Same structure, simplified for SQLite

CREATE TABLE buildings (
    id INTEGER PRIMARY KEY,
    name TEXT NOT NULL,
    address TEXT,
    latitude REAL,
    longitude REAL,
    downloaded_at TEXT
);

CREATE TABLE floors (
    id INTEGER PRIMARY KEY,
    building_id INTEGER REFERENCES buildings(id),
    floor_number INTEGER,
    floor_name TEXT,
    floor_plan_path TEXT  -- Local file path to cached image
);

CREATE TABLE nodes (
    id INTEGER PRIMARY KEY,
    floor_id INTEGER REFERENCES floors(id),
    name TEXT NOT NULL,
    node_type TEXT NOT NULL,
    x_position REAL,
    y_position REAL,
    mag_x REAL,
    mag_y REAL,
    mag_z REAL,
    signboard_text TEXT
);

CREATE TABLE edges (
    id INTEGER PRIMARY KEY,
    from_node_id INTEGER REFERENCES nodes(id),
    to_node_id INTEGER REFERENCES nodes(id),
    distance_meters REAL,
    distance_steps INTEGER,
    direction TEXT,
    instruction TEXT,
    is_accessible INTEGER  -- 0 or 1
);
```
