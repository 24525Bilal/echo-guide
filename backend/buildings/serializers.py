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
    class Meta:
        model = Edge
        fields = ['id', 'from_node', 'to_node', 'distance_meters',
                  'distance_steps', 'direction', 'instruction', 'is_accessible']


class FloorDetailSerializer(serializers.ModelSerializer):
    nodes = NodeSerializer(many=True, read_only=True)
    edges = serializers.SerializerMethodField()

    class Meta:
        model = Floor
        fields = ['id', 'floor_number', 'floor_name', 'floor_plan_image', 'nodes', 'edges']

    def get_edges(self, obj):
        node_ids = obj.nodes.values_list('id', flat=True)
        edges = Edge.objects.filter(from_node_id__in=node_ids)
        return EdgeSerializer(edges, many=True).data


class FloorSummarySerializer(serializers.ModelSerializer):
    """Lightweight floor serializer for building list — includes node/edge count"""
    node_count = serializers.IntegerField(source='nodes.count', read_only=True)

    class Meta:
        model = Floor
        fields = ['id', 'floor_number', 'floor_name', 'floor_plan_image', 'node_count']


class BuildingListSerializer(serializers.ModelSerializer):
    floor_count = serializers.IntegerField(source='floors.count', read_only=True)
    floors = FloorSummarySerializer(many=True, read_only=True)

    class Meta:
        model = Building
        fields = ['id', 'name', 'address', 'latitude', 'longitude', 'floor_count', 'floors']


class BuildingMapSerializer(serializers.ModelSerializer):
    """Full map download — includes all floors, nodes, edges, fingerprints"""
    floors = FloorDetailSerializer(many=True, read_only=True)

    class Meta:
        model = Building
        fields = ['id', 'name', 'address', 'latitude', 'longitude', 'floors']
