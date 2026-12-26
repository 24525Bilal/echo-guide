from io import BytesIO, StringIO
from tempfile import TemporaryDirectory

from django.contrib.auth import get_user_model
from django.core.files.uploadedfile import SimpleUploadedFile
from PIL import Image
from rest_framework.test import APIClient

from django.core.management import call_command
from django.test import TestCase, TransactionTestCase
from django.db import connection
from django.db.migrations.executor import MigrationExecutor

from .models import Building, Edge


class DemoMapTests(TestCase):
    def setUp(self):
        self.client = APIClient()
        self.owner = get_user_model().objects.create_user("mapper")
        self.client.force_authenticate(self.owner)
        self.original = Building.objects.create(name="Community map")
        call_command("seed_data", stdout=StringIO())
        self.demo = Building.objects.get(name="Tech College - Main Block")

        self.demo.owner = self.owner
        self.demo.save()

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
        self.owner = get_user_model().objects.create_user("mapper")
        self.client.force_authenticate(self.owner)
        building = Building.objects.create(name="Hospital", owner=self.owner)
        self.building = building
        self.listing = f"/api/buildings/{building.pk}/directory/"
        response = self.client.post(
            f"/api/buildings/{building.pk}/floors/",
            {"floor_name": "Ground", "floor_number": 0, "floor_plan_image": self.plan()},
        )
        self.assertEqual(response.status_code, 201)
        self.floor = f"/api/floors/{response.json()['id']}/"
        self.edit = self.floor + "directory/"
        draft = self.client.get(self.edit)
        self.assertEqual(draft.headers["X-Echo-Path-Format"], "1")
        self.data = draft.json()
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

    def test_paths_follow_publication_and_survive_older_editors(self):
        pin = self.data["directory_places"][0]
        pin["path"] = {"origin": "Entrance", "points": [
            {"x": 0.5, "y": 0.9}, {"x": 0.5, "y": 0.7}
        ]}
        self.data["directory_listed"] = True
        response = self.client.put(self.edit, self.data, format="json")
        self.assertEqual(response.status_code, 200)
        self.assertEqual(APIClient().get(self.listing).json(), [self.data])
        del pin["path"]
        self.assertEqual(self.client.put(self.edit, self.data, format="json").status_code, 400)
        self.data["path_format"] = 1
        self.assertEqual(self.client.put(self.edit, self.data, format="json").status_code, 200)
        self.assertNotIn("path", self.client.get(self.edit).json()["directory_places"][0])

    def test_invalid_paths_do_not_change_the_saved_floor(self):
        for points in [[], [{"x": -1, "y": .9}], [{"x": .2, "y": .3}] * 101]:
            self.data["directory_places"][0]["path"] = {"origin": "Lobby", "points": points}
            self.assertEqual(self.client.put(self.edit, self.data, format="json").status_code, 400)
        self.assertEqual(self.client.get(self.edit).json()["directory_places"], [])

    def test_rejects_invalid_or_empty_listing(self):
        self.data["directory_listed"] = True
        self.data["directory_places"][0]["x"] = 1.4
        self.assertEqual(self.client.put(self.edit, self.data, format="json").status_code, 400)
        self.data["directory_places"] = []
        self.assertEqual(self.client.put(self.edit, self.data, format="json").status_code, 400)

    def test_publication_controls_discovery_and_image_access(self):
        public = APIClient()
        url = self.data["floor_plan_image"]
        lookup = "/api/buildings/?directory=1&code=" + self.building.visitor_code
        self.assertEqual(public.get(url).status_code, 404)
        self.assertEqual(public.get(lookup).json(), [])
        self.assertEqual(public.get(self.edit).status_code, 401)
        self.data["directory_listed"] = True
        self.client.put(self.edit, self.data, format="json")
        self.assertEqual(public.get(lookup).json(), [
            {"id": self.building.pk, "name": "Hospital", "address": ""}
        ])
        self.assertEqual(public.get(self.listing).json(), [self.data])
        response = public.get(url)
        response.close()
        self.assertEqual(response.status_code, 200)
        self.assertEqual(public.get("/api/buildings/").json(), [])
        self.data["directory_listed"] = False
        self.client.put(self.edit, self.data, format="json")
        self.assertEqual(public.get(url).status_code, 404)
        self.assertEqual(public.get(lookup).json(), [])

    def test_other_mapper_cannot_update_or_read_a_draft(self):
        other = APIClient()
        other.force_authenticate(get_user_model().objects.create_user("second"))
        self.assertEqual(other.get("/api/buildings/").json(), [])
        self.assertEqual(other.get(self.data["floor_plan_image"]).status_code, 404)
        self.assertEqual(other.put(self.edit, self.data, format="json").status_code, 404)
        self.assertEqual(other.delete(self.floor).status_code, 404)
        self.assertEqual(other.post(f"/api/buildings/{self.building.id}/floors/",
                                    {"floor_name": "Test"}).status_code, 404)


class OwnerTests(TestCase):
    def test_registration_login_and_publication(self):
        client = APIClient()
        self.assertEqual(client.post("/api/buildings/", {"name": "Hall"}).status_code, 401)
        account = {"username": "testowner", "password": "A local sample for tests 452"}
        result = client.post("/api/auth/register/", {**account, "role": "admin"})
        self.assertEqual(result.status_code, 201)
        self.assertEqual(result.json()["role"], "volunteer")
        token = client.post("/api/auth/login/", account).json()["access"]
        client.credentials(HTTP_AUTHORIZATION="Bearer " + token)
        created = client.post("/api/buildings/", {"name": "Hall"}).json()
        url = f"/api/buildings/{created['id']}/"
        visitor = APIClient()
        self.assertEqual(visitor.get(url + "map/").status_code, 404)
        client.patch(url, {"voice_published": True}, format="json")
        self.assertEqual(visitor.get(url + "map/").status_code, 200)
        client.patch(url, {"voice_published": False}, format="json")
        self.assertEqual(visitor.get(url + "map/").status_code, 404)

    def test_batch_changes_and_connections_stay_in_one_building(self):
        client = APIClient()
        user = get_user_model().objects.create_user("owner")
        client.force_authenticate(user)
        call_command("seed_data", stdout=StringIO())
        edge = Edge.objects.first()
        building = Building.objects.create(name="Owned", owner=user)
        floor = building.floors.create(floor_name="Lobby")
        node = floor.nodes.create(name="Desk", node_type="shop", x_position=0, y_position=0)
        batch = [{"id": node.id, "name": "Moved"}, {"id": edge.from_node_id, "name": "Other"}]
        result = client.post(f"/api/floors/{floor.id}/nodes/batch-update/", batch, format="json")
        self.assertEqual(result.status_code, 404)
        node.refresh_from_db()
        self.assertEqual(node.name, "Desk")
        result = client.post("/api/edges/", {
            "from_node": node.pk, "to_node": edge.from_node_id, "distance_steps": 2,
            "distance_meters": 1, "direction": "left", "instruction": "Left",
        })
        self.assertEqual(result.status_code, 400)


class UpgradeTests(TransactionTestCase):
    def test_old_maps_are_retained_for_owner_review(self):
        before = [("buildings", "0004_visitor_directory")]
        executor = MigrationExecutor(connection)
        latest = executor.loader.graph.leaf_nodes()
        executor.migrate(before)
        try:
            apps = executor.loader.project_state(before).apps
            old = apps.get_model("buildings", "Building")
            old.objects.create(name="Shop")
            hospital = old.objects.create(name="Hospital")
            pins = [{"name": "Lab", "x": .5, "y": .6}]
            hospital.floors.create(floor_name="Lobby", directory_listed=True, directory_places=pins)
        finally:
            MigrationExecutor(connection).migrate(latest)
        buildings = Building.objects.all()
        self.assertEqual(len(set(buildings.values_list("visitor_code", flat=True))), 2)
        self.assertFalse(buildings.filter(voice_published=True).exists())
        floor = buildings.get(name="Hospital").floors.get()
        self.assertFalse(floor.directory_listed)
        self.assertEqual(floor.directory_places, pins)
        self.assertIsNone(floor.building.owner_id)
