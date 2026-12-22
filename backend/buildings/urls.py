from django.urls import path, include
from rest_framework.routers import DefaultRouter
from .views import BuildingViewSet, FloorViewSet, NodeViewSet, EdgeViewSet

router = DefaultRouter()
router.register(r'buildings', BuildingViewSet)
router.register(r'floors', FloorViewSet, basename='floor')
router.register(r'nodes', NodeViewSet, basename='node')
router.register(r'edges', EdgeViewSet)

urlpatterns = [
    path('', include(router.urls)),
    # Nested routes for convenience
    path('buildings/<int:building_pk>/floors/',
         FloorViewSet.as_view({'get': 'list', 'post': 'create'}),
         name='building-floors'),
    path('buildings/<int:building_pk>/map/',
         BuildingViewSet.as_view({'get': 'map'}),
         name='building-map'),
    path('floors/<int:floor_pk>/nodes/',
         NodeViewSet.as_view({'get': 'list', 'post': 'create'}),
         name='floor-nodes'),
    path('floors/<int:floor_pk>/nodes/batch-update/',
         NodeViewSet.as_view({'post': 'batch_update'}),
         name='floor-nodes-batch-update'),
]
