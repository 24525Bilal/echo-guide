from rest_framework import viewsets, status
from rest_framework.decorators import action
from rest_framework.response import Response
from .models import Building, Floor, Node, Edge
from .serializers import (
    BuildingListSerializer, BuildingMapSerializer,
    FloorDetailSerializer, NodeSerializer, EdgeSerializer
)


class BuildingViewSet(viewsets.ModelViewSet):
    queryset = Building.objects.all()

    def get_serializer_class(self):
        if self.action == 'list':
            return BuildingListSerializer
        return BuildingMapSerializer

    def get_queryset(self):
        queryset = Building.objects.all()
        search = self.request.query_params.get('search', None)
        if search:
            queryset = queryset.filter(name__icontains=search)
        return queryset

    @action(detail=True, methods=['get'])
    def map(self, request, pk=None):
        """Download complete map for a building (all floors, nodes, edges)"""
        building = self.get_object()
        serializer = BuildingMapSerializer(building)
        return Response(serializer.data)


class FloorViewSet(viewsets.ModelViewSet):
    serializer_class = FloorDetailSerializer

    def get_queryset(self):
        building_id = self.kwargs.get('building_pk')
        if building_id:
            return Floor.objects.filter(building_id=building_id)
        return Floor.objects.all()

    def perform_create(self, serializer):
        building_id = self.kwargs.get('building_pk')
        building = Building.objects.get(pk=building_id)
        serializer.save(building=building)


class NodeViewSet(viewsets.ModelViewSet):
    serializer_class = NodeSerializer

    def get_queryset(self):
        floor_id = self.kwargs.get('floor_pk')
        if floor_id:
            return Node.objects.filter(floor_id=floor_id)
        return Node.objects.all()

    def perform_create(self, serializer):
        floor_id = self.kwargs.get('floor_pk')
        floor = Floor.objects.get(pk=floor_id)
        serializer.save(floor=floor)


class EdgeViewSet(viewsets.ModelViewSet):
    serializer_class = EdgeSerializer
    queryset = Edge.objects.all()
