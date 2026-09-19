# Generates fringe_room_07.tscn (Snare Pit Gauntlet).
# Grid: 64 wide (x 0..63), 22 tall (y 0..21), 32px tiles -> 2048 x 704.
#
# Kept in sync with the committed scene: it emits the bridge platforms, the
# PlayerSpawnRight marker and the ReverseExitTrigger as well, because the
# committed .tscn has drifted from an earlier version of this script and a
# blind re-run would have deleted all three.
OUT = "C:/Users/ADMIN/Documents/Game/anansi-biloko/scenes/levels/fringe_of_whispers/fringe_room_07.tscn"

cells = {}
def put(x, y): cells[(x, y)] = True
W, H = 64, 22

for x in range(0, W): put(x, 0)          # top border
for y in range(1, H):                    # side borders
    put(0, y); put(W - 1, y)
for y in range(18, 22):                  # flat floor, 4 rows thick
    for x in range(1, W - 1): put(x, y)
for x in (52, 53):                        # vertical wall-crawl pillar
    for y in range(6, 18): put(x, y)
for x in range(54, 63):                   # upper ledge (thread + exit)
    for y in (6, 7): put(x, y)

ints = []
for (x, y) in cells.keys():
    ints.append((y << 16) | (x & 0xFFFF)); ints.append(0); ints.append(0)
tile_data = ", ".join(str(i) for i in ints)

# Bridge platforms: the climb that makes the room completable without the
# wall-crawl. Tops step 576 -> 480 -> 384 -> 288 -> 240 -> 192 (the ledge).
# Each slab is 80x16, so its top surface is position.y - 8. The last one ends
# flush with the pillar face at x=1664; a wider final gap is what made this
# room impassable, because rise and distance compete for the same arc.
BRIDGES = [(1280, 488), (1408, 392), (1536, 296), (1624, 248)]

bridge_nodes = ""
for i, (bx, by) in enumerate(BRIDGES, start=1):
    bridge_nodes += f'''
[node name="BridgePlatform{i}" type="StaticBody2D" parent="."]
position = Vector2({bx}, {by})
collision_mask = 0

[node name="CollisionShape2D" type="CollisionShape2D" parent="BridgePlatform{i}"]
shape = SubResource("RectangleShape2D_bridge")

[node name="PathVisual" type="ColorRect" parent="BridgePlatform{i}"]
offset_left = -40.0
offset_top = -8.0
offset_right = 40.0
offset_bottom = 8.0
color = Color(0.29, 0.227, 0.149, 1)
'''

scene = f'''[gd_scene load_steps=17 format=3 uid="uid://fringe_room_07_placeholder"]

[ext_resource type="Texture2D" path="res://assets/art/environment/fringe_tile.svg" id="1_tile"]
[ext_resource type="PackedScene" path="res://scenes/characters/enemies/bell_stalker.tscn" id="2_stalker"]
[ext_resource type="Script" path="res://scripts/levels/exit_trigger.gd" id="4_exit"]
[ext_resource type="PackedScene" path="res://scenes/objects/tall_grass.tscn" id="5_grass"]
[ext_resource type="PackedScene" path="res://scenes/objects/snare_pit.tscn" id="6_snare"]
[ext_resource type="PackedScene" path="res://scenes/objects/bell_tripwire.tscn" id="7_tripwire"]
[ext_resource type="PackedScene" path="res://scenes/objects/firefly_pool.tscn" id="8_firefly"]
[ext_resource type="Script" path="res://scripts/objects/story_thread_collectible.gd" id="9_thread_gd"]
[ext_resource type="Texture2D" path="res://assets/art/collectibles/story_thread.svg" id="10_thread_tex"]

[sub_resource type="TileSetAtlasSource" id="TileSetAtlasSource_r7"]
texture = ExtResource("1_tile")
texture_region_size = Vector2i(32, 32)
0:0/0 = 0
0:0/0/physics_layer_0/polygon_0/points = PackedVector2Array(-16, -16, 16, -16, 16, 16, -16, 16)

[sub_resource type="TileSet" id="TileSet_r7"]
tile_size = Vector2i(32, 32)
physics_layer_0/collision_layer = 1
physics_layer_0/collision_mask = 0
sources/0 = SubResource("TileSetAtlasSource_r7")

[sub_resource type="RectangleShape2D" id="RectangleShape2D_bridge"]
size = Vector2(80, 16)

[sub_resource type="CircleShape2D" id="CircleShape2D_thread"]
radius = 18.0

[sub_resource type="RectangleShape2D" id="RectangleShape2D_exit"]
size = Vector2(64, 128)

[sub_resource type="RectangleShape2D" id="RectangleShape2D_reverse_exit"]
size = Vector2(32, 128)

[node name="FringeRoom07" type="Node2D"]

[node name="TileMap" type="TileMap" parent="."]
tile_set = SubResource("TileSet_r7")
format = 2
layer_0/tile_data = PackedInt32Array({tile_data})
{bridge_nodes}
[node name="PlayerSpawn" type="Marker2D" parent="."]
position = Vector2(96, 544)

[node name="FireflyPool" parent="." instance=ExtResource("8_firefly")]
position = Vector2(160, 528)

[node name="TallGrass1" parent="." instance=ExtResource("5_grass")]
position = Vector2(352, 544)

[node name="TallGrass2" parent="." instance=ExtResource("5_grass")]
position = Vector2(544, 544)

[node name="TallGrass3" parent="." instance=ExtResource("5_grass")]
position = Vector2(768, 544)

[node name="TallGrass4" parent="." instance=ExtResource("5_grass")]
position = Vector2(960, 544)

[node name="TallGrass5" parent="." instance=ExtResource("5_grass")]
position = Vector2(1184, 544)

[node name="TallGrass6" parent="." instance=ExtResource("5_grass")]
position = Vector2(1408, 544)

[node name="SnarePit1" parent="." instance=ExtResource("6_snare")]
position = Vector2(352, 568)

[node name="SnarePit2" parent="." instance=ExtResource("6_snare")]
position = Vector2(768, 568)

[node name="SnarePit3" parent="." instance=ExtResource("6_snare")]
position = Vector2(960, 568)

[node name="SnarePit4" parent="." instance=ExtResource("6_snare")]
position = Vector2(1408, 568)

[node name="PatrolGroupA" type="Node2D" parent="."]

[node name="PatrolStart" type="Marker2D" parent="PatrolGroupA"]
position = Vector2(480, 550)

[node name="PatrolEnd" type="Marker2D" parent="PatrolGroupA"]
position = Vector2(800, 550)

[node name="BellStalkerA" parent="PatrolGroupA" instance=ExtResource("2_stalker")]
position = Vector2(640, 550)
patrol_start = NodePath("../PatrolStart")
patrol_end = NodePath("../PatrolEnd")

[node name="PatrolGroupB" type="Node2D" parent="."]

[node name="PatrolStart" type="Marker2D" parent="PatrolGroupB"]
position = Vector2(1000, 550)

[node name="PatrolEnd" type="Marker2D" parent="PatrolGroupB"]
position = Vector2(1300, 550)

[node name="BellStalkerB" parent="PatrolGroupB" instance=ExtResource("2_stalker")]
position = Vector2(1120, 550)
patrol_start = NodePath("../PatrolStart")
patrol_end = NodePath("../PatrolEnd")

[node name="StoryThread_03" type="Area2D" parent="."]
position = Vector2(1760, 156)
collision_layer = 0
script = ExtResource("9_thread_gd")

[node name="CollisionShape2D" type="CollisionShape2D" parent="StoryThread_03"]
shape = SubResource("CircleShape2D_thread")

[node name="Sprite2D" type="Sprite2D" parent="StoryThread_03"]
texture = ExtResource("10_thread_tex")

[node name="BellTripwire1" parent="." instance=ExtResource("7_tripwire")]
position = Vector2(1920, 186)

[node name="ExitTrigger" type="Area2D" parent="."]
position = Vector2(1968, 128)
collision_layer = 0
script = ExtResource("4_exit")
target_scene_path = "res://scenes/levels/fringe_of_whispers/fringe_room_08.tscn"

[node name="CollisionShape2D" type="CollisionShape2D" parent="ExitTrigger"]
shape = SubResource("RectangleShape2D_exit")

[node name="PlayerSpawnRight" type="Marker2D" parent="."]
position = Vector2(1872, 128)

[node name="ReverseExitTrigger" type="Area2D" parent="."]
position = Vector2(48, 544)
collision_layer = 0
script = ExtResource("4_exit")
target_scene_path = "res://scenes/levels/fringe_of_whispers/fringe_room_06.tscn"
spawn_marker_name = "PlayerSpawnRight"
spawn_facing = -1.0

[node name="CollisionShape2D" type="CollisionShape2D" parent="ReverseExitTrigger"]
shape = SubResource("RectangleShape2D_reverse_exit")
'''

with open(OUT, "w", newline="\n") as f:
    f.write(scene)
print("WROTE", OUT)
print("cells:", len(cells), "ints:", len(ints), "bridges:", len(BRIDGES), "scene_bytes:", len(scene))
