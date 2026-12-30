class_name Enemy
extends CharacterBody3D
## Ein Gegner: verfolgt, umkreist, holt sichtbar aus, schlägt zu. Höchstens
## EnemyData.MAX_ATTACKERS greifen gleichzeitig an. Aussehen: grunt_look.gd.

signal died(enemy: Enemy)

enum AI { SPAWN, CHASE, WINDUP, ATTACK, RECOVER, HURT, STUNNED, DEAD }

const GRAVITY := 30.0

var type_key := "grunt"
var data: Dictionary
var ai := AI.SPAWN
var hp := 1.0
var radius := 0.4
var time := 0.0
var player: Player
var look: GruntLook
var strafe := 0.0       # Seitschritt für die Animation

var _side := 1.0
var _think := 0.0
var _hit_done := false
var _cooldown := 0.0
var _stun := 0.0
var _stuck := 0.0


func setup(key: String, who: Player) -> void:
	type_key = key
	data = EnemyData.TYPES[key]
	hp = data.hp
	player = who


func _ready() -> void:
	add_to_group("enemies")
	collision_layer = 4
	collision_mask = 1 | 2 | 4
	var shape := CollisionShape3D.new()
	var caps := CapsuleShape3D.new()
	caps.radius = radius
	caps.height = 1.75
	shape.shape = caps
	shape.position.y = 0.875
	add_child(shape)
	look = GruntLook.new()
	add_child(look)
	_side = 1.0 if randf() < 0.5 else -1.0
	_cooldown = randf_range(0.4, 1.4)
	_face(1.0)
	Smoke.puff(GameFeel.fx_root, global_position + Vector3.UP * 0.9)


func is_alive() -> bool:
	return ai != AI.DEAD


func is_attacking() -> bool:
	return ai in [AI.WINDUP, AI.ATTACK]


func center() -> Vector3:
	return global_position + Vector3(0, 1.0, 0)


func facing() -> Vector3:
	return -global_basis.z


func _to(next: AI) -> void:
	ai = next
	time = 0.0


func _physics_process(delta: float) -> void:
	time += delta
	_cooldown -= delta
	var to := player.global_position - global_position
	to.y = 0.0
	var dist := to.length()
	match ai:
		AI.SPAWN:
			_brake(delta)
			if time > 0.7:
				_to(AI.CHASE)
		AI.CHASE:
			_chase(to, dist, delta)
		AI.WINDUP:
			_brake(delta)
			# Dreht noch mit, kurz vor dem Schlag nicht mehr: dann kann man ausweichen.
			if time < data.windup * 0.7:
				_face(1.0 - exp(-9.0 * delta))
			if time >= data.windup:
				_to(AI.ATTACK)
				_hit_done = false
				velocity = facing() * data.lunge
				Sfx.play("swing", 0.6)
		AI.ATTACK:
			_brake(delta, 14.0)
			if not _hit_done:
				_try_hit(to, dist)
			if ai == AI.ATTACK and time >= data.active:
				_to(AI.RECOVER)
		AI.RECOVER:
			_brake(delta)
			if time >= data.recover:
				_cooldown = randf_range(0.7, 1.8)
				_to(AI.CHASE)
		AI.HURT:
			_brake(delta, 16.0)
			if time > 0.38 and is_on_floor():
				_to(AI.CHASE)
		AI.STUNNED:
			_brake(delta)
			if time > _stun:
				_to(AI.CHASE)
		AI.DEAD:
			_brake(delta, 10.0)
			if time > 1.1:
				queue_free()
	velocity.y -= GRAVITY * delta
	if ai == AI.DEAD:
		velocity.y = maxf(velocity.y, -6.0)
	move_and_slide()
	look.animate(delta, self)


func _chase(to: Vector3, dist: float, delta: float) -> void:
	_face(1.0 - exp(-8.0 * delta))
	var dir := to.normalized()
	var tangent := dir.cross(Vector3.UP) * _side
	_think -= delta
	if _think <= 0.0:
		_think = randf_range(1.2, 2.8)
		if randf() < 0.4:
			_side = -_side
	var go := Vector3.ZERO
	var pace: float = data.speed
	var may := player.is_alive() and _cooldown <= 0.0 and _attackers() < EnemyData.MAX_ATTACKERS
	if may:
		go = dir
		if dist < data.attack_range:
			_to(AI.WINDUP)
			return
	else:
		var gap: float = dist - data.circle_distance
		go = tangent + dir * clampf(gap, -1.0, 1.0) * 1.2
		if gap < 1.5:
			pace *= 0.5
	# Abstand zu den anderen halten
	for e: Enemy in get_tree().get_nodes_in_group("enemies"):
		if e != self and e.is_alive():
			var d := global_position - e.global_position
			d.y = 0.0
			if d.length() < 1.7 and d.length() > 0.01:
				go += d.normalized() * (1.7 - d.length()) * 1.4
	go = go.limit_length(1.0) * pace
	# Hängt an einer Kiste oder Wand: seitlich vorbei.
	if is_on_wall() and go.length() > 0.5:
		_stuck += delta
		if _stuck > 0.25:
			go = (tangent * 1.4 + dir * 0.2).normalized() * pace
		if _stuck > 1.2:
			_side = -_side
			_stuck = 0.0
	else:
		_stuck = maxf(0.0, _stuck - delta)
	var flat := Vector3(velocity.x, 0, velocity.z).move_toward(go, 22.0 * delta)
	velocity.x = flat.x
	velocity.z = flat.z


func _attackers() -> int:
	var n := 0
	for e: Enemy in get_tree().get_nodes_in_group("enemies"):
		if e != self and e.is_attacking():
			n += 1
	return n


func _try_hit(to: Vector3, dist: float) -> void:
	var up := player.global_position.y - global_position.y
	if dist > data.hit_range or absf(up) > 1.5 or (dist > 0.6 and facing().angle_to(to) > deg_to_rad(data.hit_angle)):
		return
	_hit_done = true
	if player.take_hit(data.damage, self, data.knockback):
		stun(PlayerData.GUARD.parry_stun)
		velocity = -facing() * 5.0


func stun(duration: float) -> void:
	_stun = duration
	_to(AI.STUNNED)


## Schnittstelle wie im 2D-Spiel: Schaden, Stoß, kritisch.
func take_hit(damage: float, knockback: Vector3, crit := false) -> void:
	if ai == AI.DEAD:
		return
	hp -= damage
	velocity = knockback / float(data.weight)
	look.hit_flash()
	look.jolt(knockback)
	Sfx.play("crit" if crit else "hit")
	GameFeel.number(center() + Vector3.UP * 0.8, damage, crit)
	GameFeel.spark(center(), knockback, Color(1.0, 0.8, 0.45) if crit else Color(0.75, 0.9, 1.0), 1.3 if crit else 0.9)
	if hp <= 0.0:
		hp = 0.0
		remove_from_group("enemies")
		collision_layer = 0
		collision_mask = 1
		velocity = knockback.normalized() * 6.0 + Vector3.UP * 4.0
		_to(AI.DEAD)
		Sfx.play("enemy_die")
		died.emit(self)
	elif ai != AI.STUNNED:
		_cooldown = maxf(_cooldown, 0.35)
		_to(AI.HURT)


func _brake(delta: float, rate := 26.0) -> void:
	var flat := Vector3(velocity.x, 0, velocity.z).move_toward(Vector3.ZERO, rate * delta)
	velocity.x = flat.x
	velocity.z = flat.z


func _face(k: float) -> void:
	var to := player.global_position - global_position
	if Vector2(to.x, to.z).length() > 0.05:
		rotation.y = lerp_angle(rotation.y, atan2(-to.x, -to.z), k)
