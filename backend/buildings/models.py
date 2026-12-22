import secrets
import uuid

from django.conf import settings
from django.db import models


def new_code():
    return secrets.token_hex(5).upper()


class Building(models.Model):
    """A building that has been mapped for indoor navigation"""
    owner = models.ForeignKey(settings.AUTH_USER_MODEL, null=True, blank=True,
                              on_delete=models.PROTECT, related_name="buildings")
    visitor_code = models.CharField(max_length=10, unique=True, default=new_code, editable=False)
    voice_published = models.BooleanField(default=False)
    name = models.CharField(max_length=200)
    address = models.TextField(blank=True, default='')
    latitude = models.FloatField(null=True, blank=True)
    longitude = models.FloatField(null=True, blank=True)
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)

    def __str__(self):
        return self.name


class Floor(models.Model):
    """A floor within a building"""
    building = models.ForeignKey(Building, on_delete=models.CASCADE, related_name='floors')
    floor_number = models.IntegerField(default=0)
    floor_name = models.CharField(max_length=100)
    floor_plan_image = models.ImageField(upload_to='floor_plans/', null=True, blank=True)
    plan_revision = models.UUIDField(default=uuid.uuid4, editable=False)

    @property
    def plan_url(self):
        if self.floor_plan_image:
            return f"/api/floors/{self.pk}/plan/{self.plan_revision}/"
        return None

    directory_places = models.JSONField(default=list, blank=True)
    directory_listed = models.BooleanField(default=False)
    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        ordering = ['floor_number']
        unique_together = ['building', 'floor_number']

    def __str__(self):
        return f"{self.building.name} - {self.floor_name}"


class Node(models.Model):
    """A location point on a floor (door, junction, shop, etc.)"""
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
    x_position = models.FloatField()
    y_position = models.FloatField()

    # Raw magnetic fingerprint (orientation-dependent, kept for reference)
    mag_x = models.FloatField(null=True, blank=True)
    mag_y = models.FloatField(null=True, blank=True)
    mag_z = models.FloatField(null=True, blank=True)

    # Smart magnetic fingerprint (rotation-invariant)
    mag_magnitude = models.FloatField(null=True, blank=True)   # √(x²+y²+z²) — rotation invariant
    mag_variance = models.FloatField(null=True, blank=True)    # How stable the reading is
    mag_std_dev = models.FloatField(null=True, blank=True)     # Standard deviation of magnitude samples

    # Visual features recorded at this waypoint.
    image_paths = models.JSONField(default=list, blank=True)
    feature_descriptors = models.JSONField(default=list, blank=True)
    expected_heading = models.FloatField(null=True, blank=True)

    signboard_text = models.CharField(max_length=200, blank=True, default='')
    created_at = models.DateTimeField(auto_now_add=True)

    def __str__(self):
        return f"{self.name} ({self.node_type})"


class Edge(models.Model):
    """A walkable path between two nodes"""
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
    instruction = models.TextField()  # Voice instruction: "Walk straight for 20 steps"
    is_accessible = models.BooleanField(default=True)
    created_at = models.DateTimeField(auto_now_add=True)

    def __str__(self):
        return f"{self.from_node.name} → {self.to_node.name}"
