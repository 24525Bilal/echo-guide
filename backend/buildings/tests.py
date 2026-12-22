from io import StringIO

from django.core.management import call_command
from django.test import TestCase

from .models import Building


class DemoMapTests(TestCase):
    def setUp(self):
        self.original = Building.objects.create(name="Community map")
        call_command("seed_data", stdout=StringIO())
        self.demo = Building.objects.get(name="Tech College - Main Block")

    def test_repeat_seed_preserves_existing_maps_and_edits(self):
        self.demo.floors.filter(floor_number=0).update(floor_name="Edited")
        call_command("seed_data", stdout=StringIO())
        self.assertEqual(Building.objects.count(), 2)
        self.original.refresh_from_db()
        self.assertTrue(self.demo.floors.filter(floor_name="Edited").exists())

    def test_map_contains_connected_references_and_floor_ids(self):
        response = self.client.get(f"/api/buildings/{self.demo.pk}/map/")
        self.assertEqual(response.status_code, 200)
        floors = response.json()["floors"]
        self.assertEqual(len(floors), 2)
        ids = {node["id"] for floor in floors for node in floor["nodes"]}
        self.assertEqual(len(ids), 15)
        edges = [edge for floor in floors for edge in floor["edges"]]
        self.assertEqual(len(edges), 14)
        for floor in floors:
            for node in floor["nodes"]:
                self.assertEqual(node["floor_id"], floor["id"])
        for edge in edges:
            self.assertIn(edge["from_node"], ids)
            self.assertIn(edge["to_node"], ids)
            self.assertGreater(edge["distance_steps"], 0)
