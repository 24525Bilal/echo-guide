from django.http import FileResponse
from django.shortcuts import get_object_or_404
from django.db import transaction
from rest_framework.permissions import AllowAny, IsAuthenticated
from rest_framework.exceptions import NotFound, ValidationError
from rest_framework import viewsets, status
from rest_framework.decorators import action
from rest_framework.response import Response
from .models import Building, Floor, Node, Edge
from .serializers import (
    BuildingListSerializer, BuildingMapSerializer,
    FloorDetailSerializer, NodeSerializer, EdgeSerializer, DirectoryFloorSerializer,
    PublicBuildingSerializer, VoiceMapSerializer
)


class BuildingViewSet(viewsets.ModelViewSet):
    queryset = Building.objects.all()

    def get_permissions(self):
        if self.action in ("list", "map", "directory"):
            return [AllowAny()]
        return [IsAuthenticated()]

    def perform_create(self, serializer):
        serializer.save(owner=self.request.user)

    @action(detail=True, methods=["get"])
    def directory(self, request, pk=None):
        floors = Floor.objects.filter(building_id=pk, directory_listed=True)
        return Response(DirectoryFloorSerializer(floors, many=True).data)

    def get_serializer_class(self):
        if not self.request.user.is_authenticated or (
                self.action == 'list' and self.request.query_params.get('directory') == '1'):
            return PublicBuildingSerializer
        if self.action == 'list':
            return BuildingListSerializer
        return BuildingMapSerializer

    def get_queryset(self):
        if self.action == 'list' and self.request.query_params.get('directory') == '1':
            queryset = Building.objects.filter(floors__directory_listed=True).distinct()
            code = self.request.query_params.get('code')
            if code is not None:
                queryset = queryset.filter(visitor_code=code.upper())
        elif self.request.user.is_authenticated:
            queryset = Building.objects.filter(owner=self.request.user)
        else:
            queryset = Building.objects.filter(voice_published=True)
        search = self.request.query_params.get('search', None)
        if search:
            queryset = queryset.filter(name__icontains=search)
        return queryset

    @action(detail=True, methods=['get'])
    def map(self, request, pk=None):
        """Download complete map for a building (all floors, nodes, edges)"""
        building = self.get_object()
        serializer = (BuildingMapSerializer if request.user.is_authenticated else VoiceMapSerializer)(building)
        return Response(serializer.data)


class FloorViewSet(viewsets.ModelViewSet):
    serializer_class = FloorDetailSerializer

    @action(detail=True, methods=["get"], permission_classes=[AllowAny],
            url_path=r"plan/(?P<revision>[0-9a-f-]+)")
    def plan(self, request, pk=None, revision=None):
        floor = get_object_or_404(Floor.objects.select_related("building"), pk=pk)
        owner = request.user.is_authenticated and floor.building.owner_id == request.user.id
        if (not owner and not floor.directory_listed) or not floor.floor_plan_image:
            raise NotFound()
        if str(floor.plan_revision) != revision:
            raise NotFound()
        response = FileResponse(floor.floor_plan_image.open("rb"), as_attachment=True)
        response["Cache-Control"] = "private, no-store"
        return response

    @action(detail=True, methods=["get", "put"])
    @transaction.atomic
    def directory(self, request, pk=None):
        floor = get_object_or_404(self.get_queryset().select_for_update(), pk=pk)
        if request.method == "GET":
            return Response(DirectoryFloorSerializer(floor).data,
                            headers={"X-Echo-Path-Format": "1"})
        if not floor.floor_plan_image or request.data.get("floor_plan_image") != floor.plan_url:
            return Response({"detail": "Reload the current plan."}, status=409)
        serializer = DirectoryFloorSerializer(floor, data=request.data)
        serializer.is_valid(raise_exception=True)
        serializer.save()
        return Response(serializer.data)

    def get_queryset(self):
        building_id = self.kwargs.get('building_pk')
        floors = Floor.objects.filter(building__owner=self.request.user)
        return floors.filter(building_id=building_id) if building_id else floors

    def perform_create(self, serializer):
        building = get_object_or_404(Building, pk=self.kwargs.get('building_pk'), owner=self.request.user)
        serializer.save(building=building)


class NodeViewSet(viewsets.ModelViewSet):
    serializer_class = NodeSerializer

    def get_queryset(self):
        floor_id = self.kwargs.get('floor_pk')
        nodes = Node.objects.filter(floor__building__owner=self.request.user)
        return nodes.filter(floor_id=floor_id) if floor_id else nodes

    def perform_create(self, serializer):
        floor = get_object_or_404(Floor, pk=self.kwargs.get('floor_pk'), building__owner=self.request.user)
        serializer.save(floor=floor)

    def get_serializer(self, *args, **kwargs):
        if isinstance(kwargs.get('data', {}), list):
            kwargs['many'] = True
        return super().get_serializer(*args, **kwargs)

    @action(detail=False, methods=['post'], url_path='batch-update')
    @transaction.atomic
    def batch_update(self, request, floor_pk=None):
        """Update multiple nodes at once (e.g., after magnetic recording)"""
        data = request.data
        if not isinstance(data, list):
            return Response({"error": "Expected a list of nodes"}, status=status.HTTP_400_BAD_REQUEST)

        updated_nodes = []
        for node_data in data:
            if not isinstance(node_data, dict) or not isinstance(node_data.get("id"), int):
                raise ValidationError("Each stop needs an ID.")
            node = get_object_or_404(self.get_queryset(), pk=node_data["id"])
            serializer = NodeSerializer(node, data=node_data, partial=True)
            serializer.is_valid(raise_exception=True)
            serializer.save()
            updated_nodes.append(serializer.data)
        return Response(updated_nodes)


class EdgeViewSet(viewsets.ModelViewSet):
    serializer_class = EdgeSerializer
    queryset = Edge.objects.all()

    def get_queryset(self):
        return Edge.objects.filter(from_node__floor__building__owner=self.request.user,
                                   to_node__floor__building__owner=self.request.user)

    def get_serializer(self, *args, **kwargs):
        if isinstance(kwargs.get('data', {}), list):
            kwargs['many'] = True
        return super().get_serializer(*args, **kwargs)
