from io import BytesIO, StringIO
from tempfile import TemporaryDirectory

from django.core.files.uploadedfile import SimpleUploadedFile
from PIL import Image
from rest_framework.test import APIClient

from django.core.management import call_command
from django.test import TestCase

from .models import Building, Edge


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

    def test_marking_a_path_inaccessible_updates_the_map_in_place(self):
        edge = Edge.objects.filter(is_accessible=True).first()
        before = Edge.objects.count()
        response = self.client.patch(
            f"/api/edges/{edge.pk}/",
            {"is_accessible": False},
            content_type="application/json",
        )
        self.assertEqual(response.status_code, 200)
        floors = self.client.get(f"/api/buildings/{self.demo.pk}/map/").json()["floors"]
        saved = [e for f in floors for e in f["edges"] if e["id"] == edge.pk]
        self.assertEqual(len(saved), 1)
        self.assertFalse(saved[0]["is_accessible"])
        self.assertEqual(Edge.objects.count(), before)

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


class DirectoryTests(TestCase):
    def plan(self):
        data = BytesIO()
        Image.new("RGB", (40, 30)).save(data, "PNG")
        return SimpleUploadedFile("plan.png", data.getvalue(), "image/png")

    def setUp(self):
        media = self.enterContext(TemporaryDirectory())
        self.enterContext(self.settings(MEDIA_ROOT=media))
        self.client = APIClient()
        building = Building.objects.create(name="Hospital")
        self.listing = f"/api/buildings/{building.pk}/directory/"
        response = self.client.post(
            f"/api/buildings/{building.pk}/floors/",
            {"floor_name": "Ground", "floor_number": 0, "floor_plan_image": self.plan()},
        )
        self.assertEqual(response.status_code, 201)
        self.floor = f"/api/floors/{response.json()['id']}/"
        self.edit = self.floor + "directory/"
        self.data = self.client.get(self.edit).json()
        self.data.update(directory_places=[
            {"name": "Pharmacy", "x": 0.21, "y": 0.7, "keywords": "medicine"}
        ])

    def test_only_listed_floors_appear_without_navigation_data(self):
        self.assertEqual(self.client.put(self.edit, self.data, format="json").status_code, 200)
        self.assertEqual(self.client.get(self.listing).json(), [])
        self.data["directory_listed"] = True
        self.assertEqual(self.client.put(self.edit, self.data, format="json").status_code, 200)
        self.assertEqual(self.client.get(self.listing).json(), [self.data])
        self.assertNotIn("nodes", self.data)

    def test_replacement_unlists_floor_and_rejects_old_coordinates(self):
        self.data["directory_listed"] = True
        self.assertEqual(self.client.put(self.edit, self.data, format="json").status_code, 200)
        response = self.client.patch(self.floor, {"floor_plan_image": self.plan()})
        self.assertEqual(response.status_code, 200)
        self.assertEqual(self.client.get(self.listing).json(), [])
        self.assertEqual(self.client.get(self.edit).json()["directory_places"], [])
        self.assertEqual(self.client.put(self.edit, self.data, format="json").status_code, 409)

    def test_rejects_invalid_or_empty_listing(self):
        self.data["directory_listed"] = True
        self.data["directory_places"][0]["x"] = 1.4
        self.assertEqual(self.client.put(self.edit, self.data, format="json").status_code, 400)
        self.data["directory_places"] = []
        self.assertEqual(self.client.put(self.edit, self.data, format="json").status_code, 400)
