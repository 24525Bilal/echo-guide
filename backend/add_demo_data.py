import os
os.environ['DJANGO_SETTINGS_MODULE'] = 'navaid.settings'
import django
django.setup()
from buildings.models import Building, Floor, Node, Edge

floor2 = Floor.objects.get(id=5)

# Clear existing second floor data to rebuild cleanly
Edge.objects.filter(from_node__floor=floor2).delete()
Edge.objects.filter(to_node__floor=floor2).delete()
Node.objects.filter(floor=floor2).delete()
print("Cleared old second floor data")

# Create a rich set of nodes for Second Floor
# (name, type, x, y, mag_magnitude, mag_std_dev)
nodes_data = [
    ('Staircase Landing', 'staircase', 100, 300, 48.2, 0.8),
    ('Second Floor Corridor', 'junction', 250, 300, 46.5, 1.2),
    ('Window', 'room', 250, 150, 52.1, 0.6),
    ('Staff Room', 'room', 400, 150, 44.8, 0.9),
    ('Computer Lab', 'room', 400, 300, 41.3, 1.1),
    ('Library', 'room', 550, 300, 39.7, 0.7),
    ('Corridor Junction 2F', 'junction', 550, 150, 43.2, 1.0),
    ('Kitchen', 'room', 700, 150, 55.4, 0.5),
    ('Restroom 2F', 'restroom', 700, 300, 50.9, 0.8),
    ('Balcony', 'room', 250, 450, 60.1, 1.5),
    ('Elevator 2F', 'elevator', 100, 150, 47.0, 0.6),
    ('Emergency Exit 2F', 'emergency_exit', 700, 450, 53.3, 1.0),
]

created = {}
for name, ntype, x, y, mag, std in nodes_data:
    n = Node.objects.create(
        floor=floor2, name=name, node_type=ntype,
        x_position=x, y_position=y,
        mag_x=mag * 0.6, mag_y=mag * 0.5, mag_z=mag * 0.4,
        mag_magnitude=mag, mag_variance=std * std, mag_std_dev=std
    )
    created[name] = n
    print(f"  + Node: {name} (id={n.id}, mag={mag} uT)")

print()

# Create edges (navigation paths)
# (from, to, direction, steps, meters)
edges_data = [
    ('Staircase Landing', 'Second Floor Corridor', 'straight', 15, 10.7),
    ('Staircase Landing', 'Elevator 2F', 'left', 8, 5.7),
    ('Second Floor Corridor', 'Window', 'left', 12, 8.6),
    ('Second Floor Corridor', 'Computer Lab', 'right', 12, 8.6),
    ('Second Floor Corridor', 'Balcony', 'straight', 15, 10.7),
    ('Window', 'Staff Room', 'straight', 15, 10.7),
    ('Staff Room', 'Computer Lab', 'right', 12, 8.6),
    ('Staff Room', 'Corridor Junction 2F', 'straight', 15, 10.7),
    ('Computer Lab', 'Library', 'straight', 15, 10.7),
    ('Library', 'Corridor Junction 2F', 'left', 12, 8.6),
    ('Library', 'Restroom 2F', 'straight', 10, 7.1),
    ('Corridor Junction 2F', 'Kitchen', 'straight', 15, 10.7),
    ('Corridor Junction 2F', 'Restroom 2F', 'right', 12, 8.6),
    ('Kitchen', 'Restroom 2F', 'right', 12, 8.6),
    ('Restroom 2F', 'Emergency Exit 2F', 'straight', 12, 8.6),
]

dir_labels = {
    'straight': 'Walk straight',
    'left': 'Turn left and walk',
    'right': 'Turn right and walk',
    'up_stairs': 'Go up the stairs',
    'down_stairs': 'Go down the stairs',
}

for fn, tn, direction, steps, meters in edges_data:
    label = dir_labels.get(direction, direction)
    instruction = f"{label} for {steps} steps to reach {tn}"
    Edge.objects.create(
        from_node=created[fn], to_node=created[tn],
        direction=direction, distance_steps=steps, distance_meters=meters,
        instruction=instruction, is_accessible=True
    )
    print(f"  + Edge: {fn} -> {tn} ({direction}, {steps} steps)")

# Connect Ground Floor staircase to Second Floor staircase
gf_stair = Node.objects.filter(floor_id=3, node_type='staircase').first()
if gf_stair:
    Edge.objects.create(
        from_node=gf_stair, to_node=created['Staircase Landing'],
        direction='up_stairs', distance_steps=20, distance_meters=6.0,
        instruction='Go up the stairs to the second floor. 20 steps.',
        is_accessible=True
    )
    print(f"\n  + Connected: Ground Floor Staircase -> Second Floor!")

node_count = Node.objects.filter(floor=floor2).count()
edge_count = Edge.objects.filter(from_node__floor=floor2).count()

print(f"\n{'='*50}")
print(f"Second Floor: {node_count} nodes, {edge_count} edges")
print(f"{'='*50}")
print()
print("DEMO ROUTE: Window -> Kitchen")
print("  Start at: Window")
print("  Step 1: Walk straight 15 steps -> Staff Room")
print("  Step 2: Walk straight 15 steps -> Corridor Junction 2F")
print("  Step 3: Walk straight 15 steps -> Kitchen")
print("  Total: 45 steps (~32 meters)")
print()
print("DEMO ROUTE: Window -> Restroom")
print("  Start at: Window")
print("  Step 1: Walk straight 15 steps -> Staff Room")
print("  Step 2: Walk straight 15 steps -> Corridor Junction 2F")
print("  Step 3: Turn right 12 steps -> Restroom 2F")
print("  Total: 42 steps (~30 meters)")
print()
print("Done! Hot restart the Flutter app to see the changes.")
