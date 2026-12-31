extends Node2D
var p = Vector2(150,390)
var v = Vector2.ZERO
var cam = 0.0
var camera_target = 0.0
var face = 1.0
var fingers = {}
var collected = []
var level = 1
var hp = 3
var boss_hp = 5
var cooldown = 0.0
var t = 0.0
var won = false
var walk_art: Array[Texture2D] = []
var movement_art = {}
var character_art = {}
const FRIENDS_ENABLED = false
var env_art = {}
func load_environment():
 for kind in ["land_sky","land_forest","pink_tree","pink_tree_small","balloon","mushrooms","land_bush","land_arch","land_cave","waterfall","bridge","land_ground","land_platform","land_water","shore","water_sky","water_ruins","water_dark","water_platform","water_ground","coral","seaweed","water_arch","crystal_cave","boss_gate","bubbles","seabed","water_rock"]:
  var path = "res://assets/environments/%s.png" % kind
  if ResourceLoader.exists(path): env_art[kind]=load(path)
func scenery(kind: String, rect: Rect2):
 if env_art.has(kind): draw_texture_rect(env_art[kind],rect,false)
func scenery_repeat(kind: String, y: float, w: float, h: float, scroll: float):
 var offset = fposmod(scroll,w)
 for i in range(int(ceil(960.0/w))+1):
  scenery(kind,Rect2(i*w-offset,y,w,h))
func ground_art(start: float, finish: float):
 var x = start
 while x<finish:
  var w = minf(360,finish-x)
  scenery("land_ground",Rect2(x-cam,390,w,150))
  x+=w
func draw_land_environment():
 # A single panorama covers the entire camera travel; no rectangular forest overlay.
 scenery("land_sky",Rect2(-cam*0.16,0,1240,390))
 for i in range(13):
  var x = i*245-cam*0.72
  scenery("pink_tree" if i%2==0 else "pink_tree_small",Rect2(x,125,230 if i%2==0 else 145,265))
 # Temporarily omit contaminated balloon sprite until clean artwork is available.
 scenery("waterfall",Rect2(1100-cam,210,220,180))
 scenery("land_arch",Rect2(1640-cam,210,180,180))
 scenery("land_cave",Rect2(2260-cam,190,240,200))
 draw_rect(Rect2(-cam,390,680,150),Color("83a95b"))
 draw_rect(Rect2(1350-cam,390,1200,150),Color("83a95b"))
 draw_rect(Rect2(680-cam,390,670,150),Color("58a9c5"))
 ground_art(0,680)
 ground_art(1350,2550)
 scenery("land_water",Rect2(680-cam,390,670,150))
 for x in [220,480,1450,1850]:
  scenery("mushrooms",Rect2(x-cam,310,130,80))
 for x in [80,590,1550,2100]:
  scenery("land_bush",Rect2(x-cam,345,100,45))
func draw_water_environment():
 scenery("water_sky",Rect2(-cam*0.25,0,1360,540))
 if env_art.has("water_ruins"):
  var blend = smoothstep(650.0,1350.0,cam)
  draw_texture_rect(env_art["water_ruins"],Rect2(-cam*0.25,0,1360,540),false,Color(1,1,1,blend))
 for i in range(8):
  var x = i*340-cam
  scenery("seabed",Rect2(x,490,340,50))
  scenery("coral",Rect2(x+35,425,95,85))
  scenery("seaweed",Rect2(x+180,390+sin(t+i)*4,60,125))
  scenery("bubbles",Rect2(x+110,260-fposmod(t*22+i*30,120),45,100))
 scenery("water_arch",Rect2(800-cam,320,220,180))
 scenery("crystal_cave",Rect2(1450-cam,350,230,150))
 scenery("boss_gate",Rect2(1900-cam,140,330,350))

var boss_hurt = 0.0
var boss_defeat = 0.0
var boss_attack = 0.0
var boss_clock = 0.0
var attack_kind = ""
var giraffe_motion = 0.0
var giraffe_jump = 0.0
var giraffe_vy = 0.0
func load_character_art():
 for spec in [["fish_swim",8],["fish_idle",4],["fish_happy",4],["fish_scared",6],["giraffe_walk",8],["giraffe_run",8],["giraffe_jump",8],["giraffe_idle",4],["octopus_idle",8],["octopus_attack",8],["octopus_hurt",4],["octopus_defeat",6],["land_enemy",4],["water_enemy",4]]:
  var frames = []
  for i in range(spec[1]):
   var path = "res://assets/characters/%s_%d.png" % [spec[0],i]
   if ResourceLoader.exists(path): frames.append(load(path))
  if frames.size()==spec[1]: character_art[spec[0]]=frames
 for kind in ["dragon_fire","fish_attack","giraffe_kick","giraffe_neck"]:
  var path = "res://assets/characters/%s.png" % kind
  var frames = []
  for i in range(8):
   var frame_path = "res://assets/characters/%s_%d.png" % [kind,i]
   if ResourceLoader.exists(frame_path): frames.append(load(frame_path))
  if frames.size()>1: character_art[kind]=frames
  elif ResourceLoader.exists(path): character_art[kind]=[load(path)]
func character_sprite(kind: String, pos: Vector2, size: float, frame: int, flip: float = 1.0) -> bool:
 if not character_art.has(kind): return false
 var frames = character_art[kind]
 var tex: Texture2D = frames[posmod(frame,frames.size())]
 draw_set_transform(pos,0,Vector2(flip,1))
 var dims = tex.get_size() * (size / maxf(tex.get_width(),tex.get_height()))
 var phase = 0.0
 var angle = 0.0
 var stretch = Vector2.ONE
 if kind in ["dragon_fire","fish_attack","giraffe_kick","giraffe_neck"]:
  phase = clampf((0.45-attack_timer)/0.45,0,1)
  if frames.size()==1:
   var pulse = sin(phase*PI)
   angle = -0.08*pulse if kind=="giraffe_kick" else 0.06*pulse
   stretch = Vector2(1.0+0.12*pulse,1.0-0.06*pulse)
   draw_set_transform(pos,angle*flip,Vector2(flip,1)*stretch)
  else:
   tex = frames[clampi(int(phase*frames.size()),0,frames.size()-1)]
   dims = tex.get_size() * (size / maxf(tex.get_width(),tex.get_height()))
 draw_texture_rect(tex,Rect2(Vector2(-dims.x/2,-dims.y),dims),false)
 draw_set_transform(Vector2.ZERO)
 return true

var jump_elapsed = 0.0
var menu_art: Texture2D
var menu_open = true
func menu_rect(i: int) -> Rect2:
 if menu_page==0 and menu_art!=null:
  return [Rect2(423,208,239,62),Rect2(423,277,239,54),Rect2(423,337,239,53),Rect2(423,395,239,52)][i]
 return Rect2(330,155+i*65,400,54)

var menu_index = 0
var menu_page = 0
var menu_latch = false
var pad = -1
func menu_select():
 if menu_page != 0:
  if menu_page == 1 and menu_index < 2:
   level = menu_index+1
   p = Vector2(150,390 if level==1 else 300)
   spawn_enemies()
   menu_open = false
  menu_page = 0
  menu_index = 0
  return
 match menu_index:
  0: menu_open = false
  1: menu_page = 1
  2: menu_page = 2
  3: menu_page = 3
 menu_index = 0
func menu_labels():
 match menu_page:
  1: return ["Enchanted landscape","Underwater adventure","Back"]
  2: return ["Gamepad deadzone: 20%","Back"]
  3: return ["Based on original Rabarber drawings","Back"]
 return ["Play","Select level","Settings","Credits"]
func draw_menu():
 if menu_page==0 and menu_art!=null:
  draw_texture_rect(menu_art,Rect2(0,0,960,540),false)
  draw_rect(menu_rect(menu_index).grow(4),Color("fff3a0"),false,4)
  return
 draw_rect(Rect2(0,0,960,540),Color("f8dfad"))
 for i in range(7):
  oval(Vector2(i*170,390),Vector2(145,125),Color("85a777"))
 for x in [80,210,820,920]:
  draw_rect(Rect2(x,160,20,245),Color("80513f"))
  oval(Vector2(x,145),Vector2(85,65),Color("e28bb0"))
 draw_rect(Rect2(0,425,960,115),Color("65b1c7"))
 dragon(Vector2(175,420))
 var font = ThemeDB.fallback_font
 draw_string(font,Vector2(0,100),"RABARBER",HORIZONTAL_ALIGNMENT_CENTER,960,72,Color("a82e39"))
 var labels = menu_labels()
 for i in range(labels.size()):
  var rect = Rect2(330,155+i*65,400,54)
  draw_rect(rect,Color("8b5637"))
  draw_rect(rect.grow(-4),Color("ffd65c") if i==menu_index else Color("fff0cb"))
  draw_string(font,Vector2(330,190+i*65),labels[i],HORIZONTAL_ALIGNMENT_CENTER,400,24,Color("403326"))

var pad_deadzone = 0.2
var pad_active = false
var paused = false
var start_held = false
var neck_attack = false
var attack_timer = 0.0
var shots = []
var enemies = []
var giraffe_x = 460.0
var strike = 0.0
func _ready():
 load_environment()
 load_character_art()
 for i in range(8):
  var path = "res://assets/characters/rabarber_walk_%d.png" % i
  if ResourceLoader.exists(path): walk_art.append(load(path))
 for kind in ["run","jump","swim"]:
  var frames: Array[Texture2D] = []
  for i in range(8):
   var path = "res://assets/characters/rabarber_%s_%d.png" % [kind,i]
   if ResourceLoader.exists(path): frames.append(load(path))
  if frames.size()==8: movement_art[kind]=frames
 if ResourceLoader.exists("res://assets/menu/start.jpg"):
  menu_art = load("res://assets/menu/start.jpg")
 spawn_enemies()
func spawn_enemies():
 enemies.clear()
 boss_hurt=0.0
 boss_defeat=0.0
 boss_attack=0.0
 boss_clock=0.0
 var positions = [Vector2(580,350),Vector2(1500,350),Vector2(1800,275),Vector2(2200,350)] if level==1 else [Vector2(500,420),Vector2(850,240),Vector2(1200,350),Vector2(1550,190)]
 for i in range(positions.size()):
  enemies.append({"pos":positions[i],"kind":i,"hp":2 if i==3 else 1})
func wet():
 return level==2 or (p.x>680 and p.x<1350 and p.y>=390)
func combat(dt, attack, assist):
 attack_timer = maxf(0,attack_timer-dt)
 strike = maxf(0,strike-dt)
 boss_hurt = maxf(0,boss_hurt-dt)
 boss_attack = maxf(0,boss_attack-dt)
 if won: boss_defeat += dt
 elif level==2 and p.x>1700:
  boss_clock += dt
  if boss_clock>=2.4:
   boss_clock=0.0
   boss_attack=0.9
   if p.distance_to(Vector2(2050,300+sin(t*2)*65))<240 and cooldown==0:
    hp-=1
    cooldown=1.2
 if attack_timer==0 and (attack or assist) and not won:
  attack_timer=0.45
  if assist and not wet():
   strike=0.45
   attack_kind = "giraffe_neck" if neck_attack else "giraffe_kick"
   for e in enemies:
    if abs(e.pos.x-giraffe_x)<(190 if neck_attack else 110) and abs(e.pos.y-350)<100: e.hp=0
  else:
   attack_kind = "fish_attack" if wet() and FRIENDS_ENABLED else "dragon_fire"
   var origin = p+Vector2(-95*face,25) if wet() and FRIENDS_ENABLED else p+Vector2(72*face,-73)
   shots.append({"pos":origin,"vel":Vector2(face*520,0),"life":1.5,"water":wet() and FRIENDS_ENABLED})
 for j in range(shots.size()-1,-1,-1):
  var shot=shots[j]
  shot.pos+=shot.vel*dt
  shot.life-=dt
  for e in enemies:
   if e.hp>0 and shot.pos.distance_to(e.pos)<40:
    e.hp-=1
    shot.life=0
    break
  if level==2 and not won and shot.life>0 and shot.pos.distance_to(Vector2(2050,300+sin(t*2)*65))<85:
   boss_hp-=1
   boss_hurt=0.45
   shot.life=0
   if boss_hp<=0: won=true
  if shot.life<=0: shots.remove_at(j)
 for e in enemies:
  if e.hp<=0: continue
  e.pos.x+=sin(t*2+e.kind)*45*dt
  if e.pos.distance_to(p+Vector2(0,-35))<50 and cooldown==0:
   hp-=1
   cooldown=1.2
   # Keep world position stable on contact; flash the player instead.
 if hp<=0:
  hp=3
  boss_hp=5
  p=Vector2(150,300 if level==2 else 390)
  cam=0.0
  camera_target=0.0
  shots.clear()
  spawn_enemies()

var items = [Vector2(350,350),Vector2(550,350),Vector2(850,460),Vector2(1100,480),Vector2(1500,350),Vector2(1900,350)]
func _input(e):
 if menu_open and e is InputEventScreenTouch and e.pressed:
  for i in range(menu_labels().size()):
   if menu_rect(i).has_point(e.position):
    menu_index=i
    menu_select()
    break
  return
 if e is InputEventScreenTouch and e.pressed: pad_active = false
 if e is InputEventJoypadButton and e.pressed: pad_active = true
 if e is InputEventJoypadMotion and absf(e.axis_value)>pad_deadzone: pad_active = true
 if e is InputEventScreenTouch:
  if e.pressed: fingers[e.index] = e.position
  else: fingers.erase(e.index)
 if e is InputEventScreenDrag: fingers[e.index] = e.position
func _process(dt):
 var pads = Input.get_connected_joypads()
 if not pads.has(pad):
  pad = pads[0] if not pads.is_empty() else -1
  pad_active = pad != -1
  start_held = false
 if menu_open:
  var mu = Input.is_physical_key_pressed(KEY_UP) or (pad!=-1 and (Input.is_joy_button_pressed(pad,JOY_BUTTON_DPAD_UP) or Input.get_joy_axis(pad,JOY_AXIS_LEFT_Y)<-0.5))
  var md = Input.is_physical_key_pressed(KEY_DOWN) or (pad!=-1 and (Input.is_joy_button_pressed(pad,JOY_BUTTON_DPAD_DOWN) or Input.get_joy_axis(pad,JOY_AXIS_LEFT_Y)>0.5))
  var ok = Input.is_physical_key_pressed(KEY_ENTER) or (pad!=-1 and Input.is_joy_button_pressed(pad,JOY_BUTTON_A))
  if not menu_latch:
   if mu: menu_index=posmod(menu_index-1,menu_labels().size())
   elif md: menu_index=posmod(menu_index+1,menu_labels().size())
   elif ok: menu_select()
  menu_latch=mu or md or ok
  queue_redraw()
  return
 var start_now = pad != -1 and Input.is_joy_button_pressed(pad,JOY_BUTTON_START)
 if start_now and not start_held: paused = not paused
 start_held = start_now
 if paused:
  queue_redraw()
  return
 t += dt
 cooldown = maxf(0,cooldown-dt)
 var dir = float(Input.is_physical_key_pressed(KEY_RIGHT))-float(Input.is_physical_key_pressed(KEY_LEFT))
 var up = Input.is_physical_key_pressed(KEY_SPACE) or Input.is_physical_key_pressed(KEY_UP)
 var down = Input.is_physical_key_pressed(KEY_DOWN)
 var attack = Input.is_physical_key_pressed(KEY_X)
 var assist = Input.is_physical_key_pressed(KEY_C)
 var running = Input.is_physical_key_pressed(KEY_SHIFT)
 neck_attack = Input.is_physical_key_pressed(KEY_V)
 if pad != -1:
  var axis = Input.get_joy_axis(pad,JOY_AXIS_LEFT_X)
  if absf(axis)>pad_deadzone: dir = axis
  if Input.is_joy_button_pressed(pad,JOY_BUTTON_DPAD_LEFT): dir = -1
  if Input.is_joy_button_pressed(pad,JOY_BUTTON_DPAD_RIGHT): dir = 1
  up = up or Input.is_joy_button_pressed(pad,JOY_BUTTON_A)
  down = down or Input.is_joy_button_pressed(pad,JOY_BUTTON_B)
  attack = attack or Input.is_joy_button_pressed(pad,JOY_BUTTON_X)
  assist = assist or Input.is_joy_button_pressed(pad,JOY_BUTTON_Y)
  neck_attack = neck_attack or Input.is_joy_button_pressed(pad,JOY_BUTTON_RIGHT_SHOULDER)
  running = running or Input.get_joy_axis(pad,JOY_AXIS_TRIGGER_RIGHT)>0.5
 assist = assist or neck_attack
 for f in fingers.values():
  if f.y > 430:
   if f.x < 110: dir -= 1
   elif f.x < 230: dir += 1
   elif f.x > 800: up = true
   elif f.x > 680: down = true
   elif f.x > 530: attack = true
   elif f.x > 400: assist = true
   elif f.x > 290:
    assist = true
    neck_attack = true
   elif f.x > 230: running = true
 var water = wet()
 v.x = clampf(dir,-1,1)*(340 if running and not water else 240)
 if dir != 0: face = sign(dir)
 if water:
  v.y = move_toward(v.y,(-180.0 if up else (180.0 if down else 35.0)),dt*650)
 else:
  v.y += 900*dt
  if up and p.y >= 389 and not (level==1 and p.x>680 and p.x<1350): v.y = -460
 p += v*dt
 p.x = clampf(p.x,45,2450)
 var over_lake = level==1 and p.x>680 and p.x<1350
 p.y = clampf(p.y,85,490 if water or over_lake else 390)
 if not water and not over_lake and p.y >= 390: v.y = 0
 if not water and p.y < 389: jump_elapsed += dt
 else: jump_elapsed = 0.0
 if not water and FRIENDS_ENABLED:
  var old_g = giraffe_x
  giraffe_x = move_toward(giraffe_x,p.x-100*face,dt*340)
  giraffe_motion = absf(giraffe_x-old_g)/maxf(dt,0.001)
  if up and giraffe_jump<=0: giraffe_vy=380
  giraffe_vy-=900*dt
  giraffe_jump=maxf(0,giraffe_jump+giraffe_vy*dt)
  if giraffe_jump==0: giraffe_vy=0
 else:
  giraffe_motion=0
  giraffe_jump=0
 combat(dt,attack,assist and FRIENDS_ENABLED)
 if level == 1:
  for i in range(items.size()):
   if not i in collected and p.distance_to(items[i]) < 65: collected.append(i)
  if p.x > 2350:
   level = 2
   p = Vector2(150,300)
   cam=0.0
   camera_target=0.0
   shots.clear()
   spawn_enemies()
 else:
  var boss = Vector2(2050,300+sin(t*2)*65)
  if p.distance_to(boss) < 125 and cooldown == 0 and not won:
   cooldown = 1.0
   hp -= 1
   # Boss contact does not abruptly shift the camera.
   if boss_hp <= 0: won = true
   if hp <= 0:
    hp = 3
    boss_hp = 5
    p = Vector2(150,300)
 var screen_x = p.x-camera_target
 if screen_x>420: camera_target=p.x-420
 elif screen_x<300: camera_target=p.x-300
 camera_target=clampf(camera_target,0,1550)
 cam=lerpf(cam,camera_target,1.0-exp(-8.0*dt))
 queue_redraw()
func oval(pos:Vector2, size:Vector2, c:Color):
 var pts = PackedVector2Array()
 for i in range(40):
  var a = TAU*i/40
  pts.append(pos+Vector2(cos(a),sin(a))*size)
 draw_colored_polygon(pts,c)
func dragon(pos:Vector2):
 if not menu_open and not wet() and attack_timer>0 and attack_kind=="dragon_fire":
  if character_sprite("dragon_fire",pos,165,0,face): return
 if walk_art.size()==8:
  var frame = int(t*10)%8 if abs(v.x)>1 and not menu_open else 0
  draw_set_transform(pos,0,Vector2(face,1))
  var tex: Texture2D = walk_art[frame]
  if not menu_open:
   if wet() and movement_art.has("swim"):
    tex = movement_art["swim"][int(t*9)%8]
   elif not wet() and p.y<389 and movement_art.has("jump"):
    tex = movement_art["jump"][clampi(int(jump_elapsed*8),0,7)]
   elif abs(v.x)>250 and movement_art.has("run"):
    tex = movement_art["run"][int(t*13)%8]
  var size = tex.get_size() * (145.0 / tex.get_height())
  draw_texture_rect(tex,Rect2(Vector2(-size.x/2,-size.y+8),size),false)
  draw_set_transform(Vector2.ZERO)
  return
 draw_set_transform(pos,0,Vector2(face,1))
 var green = Color("b6c66b")
 var ink = Color("39352b")
 var bob = sin(t*12)*3 if abs(v.x)>1 else sin(t*3)*1.5
 for i in range(4):
  var x = -30+i*18
  var swing = sin(t*12+i*PI)*7 if abs(v.x)>1 else 0.0
  draw_line(Vector2(x,-17),Vector2(x+swing,0),ink,15,true)
  draw_line(Vector2(x,-17),Vector2(x+swing,-2),green,11,true)
 draw_polyline(PackedVector2Array([Vector2(-20,-24),Vector2(-60,-25),Vector2(-82,-42)]),ink,18,true)
 draw_polyline(PackedVector2Array([Vector2(-20,-24),Vector2(-60,-25),Vector2(-82,-42)]),green,13,true)
 oval(Vector2(-5,-28+bob),Vector2(43,23),ink)
 oval(Vector2(-5,-28+bob),Vector2(40,20),green)
 draw_line(Vector2(24,-28),Vector2(37,-78+bob),ink,29,true)
 draw_line(Vector2(24,-28),Vector2(37,-78+bob),green,24,true)
 for i in range(5):
  var x = -48+i*14
  draw_colored_polygon(PackedVector2Array([Vector2(x,-42),Vector2(x+6,-59),Vector2(x+13,-42)]),Color("733c78"))
 oval(Vector2(47,-80+bob),Vector2(32,19),ink)
 oval(Vector2(47,-80+bob),Vector2(29,16),green)
 for x in [30,45]:
  draw_colored_polygon(PackedVector2Array([Vector2(x,-94+bob),Vector2(x+9,-94+bob),Vector2(x+4,-118+bob)]),Color("d75c37"))
 draw_circle(Vector2(43,-83+bob),7,Color.WHITE)
 draw_circle(Vector2(45,-83+bob),3,ink)
 draw_line(Vector2(58,-73+bob),Vector2(72,-73+bob),ink,2)
 for x in [-25,0,18]: draw_circle(Vector2(x,-32+bob),6,Color("839c50"))
 draw_set_transform(Vector2.ZERO)
func _draw():
 if menu_open:
  draw_menu()
  return
 draw_rect(Rect2(0,0,960,540),Color("f6dfc6") if level==1 else Color("72b9c9"))
 if level == 1:
  if env_art.has("land_sky") and env_art.has("land_ground"):
   draw_land_environment()
  else:
   for i in range(9):
    oval(Vector2(i*220-fmod(cam*0.25,220),330),Vector2(160,115),Color("82a77a"))
   for i in range(15):
    var x = i*190-cam*0.65
    draw_rect(Rect2(x,230,18,160),Color("80513f"))
    oval(Vector2(x+9,215),Vector2(66,60),Color("d77ca4"))
   draw_rect(Rect2(-cam,390,680,150),Color("83a95b"))
   draw_rect(Rect2(1350-cam,390,1200,150),Color("83a95b"))
   draw_rect(Rect2(680-cam,390,670,150),Color("58a9c5"))
  for i in range(items.size()):
   if not i in collected: draw_circle(items[i]-Vector2(cam,0),10,Color("f8c64f"))
  if FRIENDS_ENABLED:
   var g = Vector2(giraffe_x-cam,390-giraffe_jump)
   var gkind = attack_kind if strike>0 else ("giraffe_jump" if giraffe_jump>0 else ("giraffe_run" if giraffe_motion>250 else ("giraffe_walk" if giraffe_motion>1 else "giraffe_idle")))
   if not character_sprite(gkind,g,155,int(t*9),face):
    draw_line(g+Vector2(0,-10),g+Vector2(65*face if strike>0 else 10,-75 if strike>0 else -95),Color("e9b63b"),20,true)
    oval(g+Vector2(0,-20),Vector2(28,16),Color("e9b63b"))
    oval(g+Vector2(18,-98),Vector2(18,13),Color("e9b63b"))
    for x in [-18,18]: draw_line(g+Vector2(x,-15),g+Vector2(x,0),Color("9a693c"),8)
 else:
  if env_art.has("water_sky"):
   draw_water_environment()
  else:
   for i in range(30):
    var x = i*100-cam
    draw_line(Vector2(x,540),Vector2(x+sin(t+i)*20,420),Color("448e82"),12,true)
  if not won or boss_defeat<2.0:
   var b = Vector2(2050-cam,300+sin(t*2)*65)
   var bkind = "octopus_defeat" if won else ("octopus_hurt" if boss_hurt>0 else ("octopus_attack" if boss_attack>0 else "octopus_idle"))
   var bf = mini(5,int(boss_defeat*8)) if won else (mini(3,int((0.45-boss_hurt)*9)) if boss_hurt>0 else (mini(7,int((0.9-boss_attack)*9)) if boss_attack>0 else int(t*8)))
   if not character_sprite(bkind,b+Vector2(0,100),230,bf):
    for i in range(8):
     var a = PI*i/7
     draw_line(b, b+Vector2(cos(a)*105,sin(a)*90),Color("839c65"),20,true)
    oval(b,Vector2(65,75),Color("a9b980"))
    draw_circle(b+Vector2(0,-8),18,Color("d83b40"))
    for x in [-24,24]:
     draw_circle(b+Vector2(x,-30),12,Color.WHITE)
     draw_circle(b+Vector2(x,-30),4,Color.BLACK)
 var fish = Vector2(p.x-95*face-cam, minf(480,p.y+25+sin(t*4)*8))
 if FRIENDS_ENABLED and (level==2 or (p.x>680 and p.x<1350)):
  var fkind = "fish_happy" if won else ("fish_attack" if attack_timer>0 and attack_kind=="fish_attack" else ("fish_scared" if level==2 and p.x>1750 else ("fish_idle" if abs(v.x)<1 and abs(v.y)<40 else "fish_swim")))
  if not character_sprite(fkind,fish+Vector2(0,30),70,int(t*9),face):
   oval(fish,Vector2(20,13),Color("d9ddd0"))
   draw_colored_polygon(PackedVector2Array([fish+Vector2(-15,0),fish+Vector2(-33,-12),fish+Vector2(-33,12)]),Color("819d91"))
   draw_circle(fish+Vector2(9,-4),5,Color.BLACK)
   if level==2 and p.x>1750 and not won:
    draw_circle(fish+Vector2(8,-6),7,Color.WHITE)
    draw_circle(fish+Vector2(8,-6),2,Color.BLACK)
    oval(fish+Vector2(12,5),Vector2(8,9),Color.BLACK)
 for e in enemies:
  if e.hp<=0: continue
  var ep = e.pos-Vector2(cam,0)
  if character_sprite("land_enemy" if level==1 else "water_enemy",ep+Vector2(0,25),65,e.kind): continue
  var colors = [Color("c75b48"),Color("82a340"),Color("9d71ae"),Color("e4b54e")]
  oval(ep,Vector2(24,22),colors[e.kind])
  for x in [-8,8]:
   draw_circle(ep+Vector2(x,-5),5,Color.WHITE)
   draw_circle(ep+Vector2(x,-5),2,Color.BLACK)
 for shot in shots:
  var sp = shot.pos-Vector2(cam,0)
  draw_circle(sp,12,Color("53cfff") if shot.water else Color("f47727"))
  draw_circle(sp,6,Color("d4f7ff") if shot.water else Color("ffe36a"))
 if cooldown<=0 or int(cooldown*12)%2==0:
  dragon(p-Vector2(cam,0))
 var font = ThemeDB.fallback_font
 draw_string(font,Vector2(20,32),"Rabarber   |   Level %d   |   Stars %d   |   Lives %d" % [level,collected.size(),hp],HORIZONTAL_ALIGNMENT_LEFT,-1,23,Color("283b35"))
 if level==2: draw_string(font,Vector2(20,60),"Boss: %d / 5 - use attacks" % boss_hp)
 if won and boss_defeat>0.8: draw_string(font,Vector2(300,220),"Adventure complete!",HORIZONTAL_ALIGNMENT_LEFT,-1,38,Color.WHITE)
 if paused:
  draw_rect(Rect2(0,0,960,540),Color(0,0,0,0.5))
  draw_string(font,Vector2(360,250),"Paused - press Start",HORIZONTAL_ALIGNMENT_LEFT,-1,30,Color.WHITE)
 if pad_active and pad != -1:
  draw_string(font,Vector2(20,510),"Gamepad connected",HORIZONTAL_ALIGNMENT_LEFT,-1,18,Color.WHITE)
  return
 for pair in [[Vector2(65,485),"<"],[Vector2(175,485),">"],[Vector2(260,485),"RUN"],[Vector2(595,485),"ATK"],[Vector2(735,485),"DOWN"],[Vector2(875,485),"UP"]]:
  draw_circle(pair[0],42,Color(0.1,0.2,0.2,0.55))
  draw_string(font,pair[0]+Vector2(-20,6),pair[1],HORIZONTAL_ALIGNMENT_LEFT,-1,20,Color.WHITE)
