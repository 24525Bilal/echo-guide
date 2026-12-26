import uuid

from rest_framework import serializers
from .models import Building, Floor, Node, Edge


class NodeSerializer(serializers.ModelSerializer):
    floor_id = serializers.IntegerField(read_only=True)

    class Meta:
        model = Node
        fields = ['id', 'floor_id', 'name', 'node_type', 'x_position', 'y_position',
                  'mag_x', 'mag_y', 'mag_z',
                  'mag_magnitude', 'mag_variance', 'mag_std_dev',
                  'image_paths', 'feature_descriptors', 'expected_heading',
                  'signboard_text']


class EdgeSerializer(serializers.ModelSerializer):
    def get_fields(self):
        fields = super().get_fields()
        request = self.context.get("request")
        if request and request.user.is_authenticated:
            stops = Node.objects.filter(floor__building__owner=request.user)
            fields["from_node"].queryset = stops
            fields["to_node"].queryset = stops
        return fields

    def validate(self, attrs):
        start = attrs.get("from_node") or self.instance.from_node
        end = attrs.get("to_node") or self.instance.to_node
        building = start.floor.building
        if (building.owner_id != self.context["request"].user.pk
                or end.floor.building_id != building.pk):
            raise serializers.ValidationError("Both stops must belong to the same building you own.")
        return attrs

    class Meta:
        model = Edge
        fields = ['id', 'from_node', 'to_node', 'distance_meters',
                  'distance_steps', 'direction', 'instruction', 'is_accessible']


class PlanPointSerializer(serializers.Serializer):
    x = serializers.FloatField(min_value=0, max_value=1)
    y = serializers.FloatField(min_value=0, max_value=1)

    def validate(self, attrs):
        if not all(0 <= attrs[key] <= 1 for key in ("x", "y")):
            raise serializers.ValidationError("Select a point inside the plan.")
        return attrs


class PlanPathSerializer(serializers.Serializer):
    origin = serializers.CharField(max_length=100)
    # The first point is the start. The destination pin completes the path.
    points = PlanPointSerializer(many=True, min_length=1, max_length=100)


class DirectoryPlaceSerializer(PlanPointSerializer):
    name = serializers.CharField(max_length=100)
    keywords = serializers.CharField(max_length=200, allow_blank=True, default="")
    path = PlanPathSerializer(required=False)


class DirectoryFloorSerializer(serializers.ModelSerializer):
    floor_plan_image = serializers.ReadOnlyField(source="plan_url")
    directory_places = DirectoryPlaceSerializer(many=True, max_length=500)
    directory_listed = serializers.BooleanField(required=True)

    class Meta:
        model = Floor
        fields = ["id", "floor_number", "floor_name", "floor_plan_image",
                  "directory_places", "directory_listed"]
        read_only_fields = ["floor_number", "floor_name", "floor_plan_image"]

    def validate(self, attrs):
        if (any(pin.get("path") for pin in self.instance.directory_places)
                and self.initial_data.get("path_format") != 1):
            raise serializers.ValidationError("Update the mapper before editing a floor with paths.")
        if not self.instance.floor_plan_image:
            raise serializers.ValidationError("Upload a floor plan first.")
        if attrs.get("directory_listed") and not attrs.get("directory_places"):
            raise serializers.ValidationError("Add a place before listing the floor.")
        return attrs


class FloorDetailSerializer(serializers.ModelSerializer):
    floor_plan_image = serializers.ImageField(required=False, allow_null=True, write_only=True)

    def to_representation(self, instance):
        return {**super().to_representation(instance), "floor_plan_image": instance.plan_url}

    nodes = NodeSerializer(many=True, read_only=True)
    edges = serializers.SerializerMethodField()

    class Meta:
        model = Floor
        fields = ['id', 'floor_number', 'floor_name', 'floor_plan_image', 'nodes', 'edges']

    def get_edges(self, obj):
        node_ids = obj.nodes.values_list('id', flat=True)
        edges = Edge.objects.filter(from_node_id__in=node_ids)
        return EdgeSerializer(edges.filter(to_node__floor__building_id=obj.building_id), many=True).data

    def update(self, instance, validated_data):
        if "floor_plan_image" in validated_data:
            # A replacement image no longer has the same pin coordinates.
            validated_data.update(plan_revision=uuid.uuid4(), directory_listed=False, directory_places=[])
        return super().update(instance, validated_data)


class FloorSummarySerializer(serializers.ModelSerializer):
    floor_plan_image = serializers.ReadOnlyField(source="plan_url")

    node_count = serializers.IntegerField(source='nodes.count', read_only=True)

    class Meta:
        model = Floor
        fields = ['id', 'floor_number', 'floor_name', 'floor_plan_image', 'node_count']


class BuildingListSerializer(serializers.ModelSerializer):
    floor_count = serializers.IntegerField(source='floors.count', read_only=True)
    floors = FloorSummarySerializer(many=True, read_only=True)

    class Meta:
        model = Building
        fields = ['id', 'name', 'address', 'latitude', 'longitude', 'visitor_code', 'voice_published', 'floor_count', 'floors']


class BuildingMapSerializer(serializers.ModelSerializer):
    """Full map download — includes all floors, nodes, edges, fingerprints"""
    floors = FloorDetailSerializer(many=True, read_only=True)

    class Meta:
        model = Building
        fields = ['id', 'name', 'address', 'latitude', 'longitude', 'visitor_code', 'voice_published', 'floors']


class PublicBuildingSerializer(serializers.ModelSerializer):
    class Meta:
        model = Building
        fields = ["id", "name", "address"]


class VoiceMapSerializer(BuildingMapSerializer):
    def to_representation(self, instance):
        data = super().to_representation(instance)
        data.pop("visitor_code", None)
        for floor in data["floors"]:
            floor.pop("floor_plan_image", None)
            for node in floor["nodes"]:
                node.pop("image_paths", None)
        return data
