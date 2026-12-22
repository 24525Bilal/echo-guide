from django.core.management.base import BaseCommand
from django.db import transaction
from buildings.models import Building, Floor, Node, Edge


class Command(BaseCommand):
    help = 'Seed the database with a sample building for demo/testing'

    @transaction.atomic
    def handle(self, *args, **options):
        name = 'Tech College - Main Block'
        if Building.objects.filter(name=name).exists():
            self.stdout.write('Demo building already exists. No changes made.')
            return

        building = Building.objects.create(
            name=name,
            voice_published=True,
            address='123 University Road, Bangalore',
            latitude=12.9716,
            longitude=77.5946,
        )
        self.stdout.write(f'Created building: {building.name}')

        # Ground Floor
        floor_0 = Floor.objects.create(
            building=building,
            floor_number=0,
            floor_name='Ground Floor',
        )

        # First Floor
        floor_1 = Floor.objects.create(
            building=building,
            floor_number=1,
            floor_name='First Floor',
        )

        # ======== Ground Floor Nodes ========
        entrance = Node.objects.create(
            floor=floor_0, name='Main Entrance', node_type='entrance',
            x_position=400, y_position=50,
            mag_x=25.3, mag_y=-12.7, mag_z=40.1,
            signboard_text='Main Entrance',
        )
        junction_g1 = Node.objects.create(
            floor=floor_0, name='Ground Lobby', node_type='junction',
            x_position=400, y_position=200,
            mag_x=28.1, mag_y=-10.2, mag_z=38.5,
        )
        reception = Node.objects.create(
            floor=floor_0, name='Reception', node_type='room',
            x_position=250, y_position=200,
            mag_x=30.5, mag_y=-8.9, mag_z=42.3,
            signboard_text='Reception Desk',
        )
        canteen = Node.objects.create(
            floor=floor_0, name='Canteen', node_type='shop',
            x_position=550, y_position=200,
            mag_x=22.7, mag_y=-15.1, mag_z=36.8,
            signboard_text='College Canteen',
        )
        junction_g2 = Node.objects.create(
            floor=floor_0, name='Corridor Junction', node_type='junction',
            x_position=400, y_position=400,
            mag_x=26.9, mag_y=-11.4, mag_z=39.2,
        )
        restroom_g = Node.objects.create(
            floor=floor_0, name='Ground Floor Restroom', node_type='restroom',
            x_position=250, y_position=400,
            mag_x=31.2, mag_y=-9.5, mag_z=43.7,
            signboard_text='Restroom',
        )
        staircase = Node.objects.create(
            floor=floor_0, name='Main Staircase', node_type='staircase',
            x_position=550, y_position=400,
            mag_x=20.4, mag_y=-16.8, mag_z=35.2,
            signboard_text='Staircase',
        )
        lab_g = Node.objects.create(
            floor=floor_0, name='Computer Lab', node_type='room',
            x_position=400, y_position=550,
            mag_x=24.6, mag_y=-13.3, mag_z=37.9,
            signboard_text='Computer Lab 001',
        )
        exit_node = Node.objects.create(
            floor=floor_0, name='Emergency Exit', node_type='emergency_exit',
            x_position=100, y_position=550,
            mag_x=33.1, mag_y=-7.2, mag_z=44.5,
            signboard_text='Emergency Exit',
        )

        # ======== First Floor Nodes ========
        staircase_1 = Node.objects.create(
            floor=floor_1, name='First Floor Staircase', node_type='staircase',
            x_position=550, y_position=400,
            mag_x=18.9, mag_y=-18.2, mag_z=33.6,
        )
        junction_f1 = Node.objects.create(
            floor=floor_1, name='First Floor Corridor', node_type='junction',
            x_position=400, y_position=400,
            mag_x=21.3, mag_y=-14.7, mag_z=36.1,
        )
        room_301 = Node.objects.create(
            floor=floor_1, name='Room 301', node_type='room',
            x_position=250, y_position=400,
            mag_x=27.5, mag_y=-11.9, mag_z=40.8,
            signboard_text='Room 301 - Physics Lab',
        )
        room_302 = Node.objects.create(
            floor=floor_1, name='Room 302', node_type='room',
            x_position=400, y_position=250,
            mag_x=23.8, mag_y=-13.6, mag_z=38.4,
            signboard_text='Room 302 - Library',
        )
        room_303 = Node.objects.create(
            floor=floor_1, name='Room 303', node_type='room',
            x_position=550, y_position=250,
            mag_x=19.6, mag_y=-17.1, mag_z=34.9,
            signboard_text='Room 303 - Staff Room',
        )
        restroom_1 = Node.objects.create(
            floor=floor_1, name='First Floor Restroom', node_type='restroom',
            x_position=250, y_position=250,
            mag_x=29.4, mag_y=-10.8, mag_z=41.6,
            signboard_text='Restroom',
        )

        self.stdout.write(f'Created {Node.objects.filter(floor__building=building).count()} nodes')

        # ======== Ground Floor Edges ========
        edges_data = [
            # Ground Floor paths
            (entrance, junction_g1, 10.5, 15, 'straight', 'Walk straight for 15 steps to the lobby'),
            (junction_g1, reception, 7.0, 10, 'left', 'Turn left and walk 10 steps to Reception'),
            (junction_g1, canteen, 7.0, 10, 'right', 'Turn right and walk 10 steps to the Canteen'),
            (junction_g1, junction_g2, 14.0, 20, 'straight', 'Walk straight for 20 steps down the corridor'),
            (junction_g2, restroom_g, 7.0, 10, 'left', 'Turn left and walk 10 steps to the Restroom'),
            (junction_g2, staircase, 7.0, 10, 'right', 'Turn right and walk 10 steps to the Staircase'),
            (junction_g2, lab_g, 10.5, 15, 'straight', 'Walk straight for 15 steps to the Computer Lab'),
            (lab_g, exit_node, 21.0, 30, 'left', 'Turn left and walk 30 steps to the Emergency Exit'),
            # Cross-floor: staircase connection
            (staircase, staircase_1, 3.5, 20, 'up_stairs', 'Go up the stairs, 20 steps to the First Floor'),
            # First Floor paths
            (staircase_1, junction_f1, 7.0, 10, 'left', 'Turn left and walk 10 steps into the corridor'),
            (junction_f1, room_301, 7.0, 10, 'left', 'Turn left and walk 10 steps to Room 301'),
            (junction_f1, room_302, 10.5, 15, 'straight', 'Walk straight for 15 steps to Room 302 - Library'),
            (room_302, room_303, 7.0, 10, 'right', 'Turn right and walk 10 steps to Room 303'),
            (room_302, restroom_1, 7.0, 10, 'left', 'Turn left and walk 10 steps to the Restroom'),
        ]

        for from_node, to_node, dist_m, dist_s, direction, instruction in edges_data:
            Edge.objects.create(
                from_node=from_node,
                to_node=to_node,
                distance_meters=dist_m,
                distance_steps=dist_s,
                direction=direction,
                instruction=instruction,
                is_accessible=(direction not in ['up_stairs', 'down_stairs']),
            )

        self.stdout.write(f'Created {len(edges_data)} edges')
        self.stdout.write(self.style.SUCCESS(
            f'\nSeeded successfully!'
            f'\n   Building: {building.name}'
            f'\n   Floors: {building.floors.count()}'
            f'\n   Nodes: {Node.objects.count()}'
            f'\n   Edges: {len(edges_data)}'
            f'\n\n   API endpoints:'
            f'\n   GET  /api/buildings/          - List buildings'
            f'\n   GET  /api/buildings/{building.pk}/map/     - Full map download'
            f'\n   POST /api/auth/register/       - Register user'
            f'\n   POST /api/auth/login/          - Get JWT token'
        ))
