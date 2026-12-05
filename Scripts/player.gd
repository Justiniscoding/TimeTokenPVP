extends CharacterBody2D

var playerNumber: int = 1
var myPosition
var theirPosition

var last_melee_hit_frame = -1000
var recent_hits = []
var backing_off = false

var hammersmash = load("res://Sound Effects/hammersmash.mp3")
var swordswipe  = load("res://Sound Effects/swordswipe.mp3")
var jumpsound  = load("res://Sound Effects/lumora_studios-pixel-jump-319167.mp3")

var fireballScene = preload("res://Scenes/fireball.tscn")
var lightningScene = preload("res://Scenes/lightning.tscn")
var lightningSuperScene = preload("res://Scenes/lightningsuper.tscn")
var icicleScene = preload("res://Scenes/icicle.tscn")
var arrowScene = preload("res://Scenes/crossbow_arrow.tscn")
var iceSuper = preload("res://Scenes/ice_super.tscn")
var gravity = 800
var speed = 250.0
var jump = -400
var doubleJumpSize = jump * 0.75

var addToSpriteName = ""

var canDoubleJump = false

var pnum

var misses = 0

class timer:
	var time = 0

	func update(delta: float):
		if time > 0:
			time -= delta

	func reset(frames: int):
		time = frames / 60.0

	func can() -> bool:
		return time <= 0

# fighting system stuff
var startup = timer.new() 
var active = timer.new()
var end = timer.new()

var stun = timer.new()

enum Attacks {
	NONE,
	SHORT,
	RANGED,
	SUPER
}

var facing = -1

var ai_disabled = true
var ai_jump_stop = true

var ai_inputs = {
	up = 0,
	right = 0,
	left = 0,
	short = 0,
	range = 0,
}

var hasTime = false

var currentAttack = Attacks.NONE

enum WeaponState{
	READY,
	CHARGING,
	ATTACKING,
	COOLDOWN
}

var weapons = {
	short2 = {
		charge = 7.5,
		attack = 10,
		cooldown = 15,
		damage = 4.5
	},
	short1 = {
		charge = 5,
		attack = 15,
		cooldown = 5,
		damage = 4
	},
	range2 = {
		charge = 3,
		attack = 12,
		cooldown = 30
	},
	range1 = {
		charge = 7,
		attack = 24,
		cooldown = 10,
		damage = 3.0
	},
	short3 = {
		charge = 5,
		attack = 15,
		cooldown = 5,
		damage = 3#4
	},
	range3 = {
		charge = 3,
		attack = 12,
		cooldown = 30
	},
	short4 = {
		charge = 15,
		attack = 15,
		cooldown = 10,
		damage = 4
	},
	range4 = {
		charge = 7.75,
		attack = 2.5,
		cooldown = 50,
		damage = 6
	}
}

var targetVel := Vector2.ZERO

var weaponState = WeaponState.READY
var didAttack = false
var isLanding = false

var forcedDirection = 0

var inputNum = str(1)
var inNum = 1


func _ready() -> void:
	if name == "Player2" and Global.p2IsAI:
		ai_disabled = false
	else:
		ai_disabled = true 

	if not Global.isMultiplayer:
		if name == "Player":
			inputNum = str(1)
			inNum = 1
			playerNumber = Global.playerNumber
			facing = 1
		else:
			inputNum = str(2)
			inNum = 2
			playerNumber = Global.player2Number
			addToSpriteName = "2"
	
	if Global.isMultiplayer:
		inputNum = str(1)
		inNum = 1
		playerNumber = Global.playerNumber
		facing = 1
	
	pnum = str(playerNumber)
	
	if playerNumber == 3:
		$AnimatedSprite2D.position.x = -4
		$AnimatedSprite2D.position.y = -16

		$"Weapon/Spear".disabled = false
	else:
		if playerNumber == 4:
			$AnimatedSprite2D.position.x = 2
			$AnimatedSprite2D.position.y = -0.5
		else:
			$AnimatedSprite2D.position.x = 7
			$AnimatedSprite2D.position.y = 0

		$"Weapon/Short Melee 1".disabled = false
		$"Weapon/Short Melee 2".disabled = false
		$"Weapon/Short Melee 3".disabled = false

	# fix for p1 starting on wrong side
	if name == "Player":
		$AnimatedSprite2D.flip_h = true
		$Weapon.scale.x = -1
		$Weapon.position.x = 18
		facing = 1

		if playerNumber == 3:
			$AnimatedSprite2D.position.x = 22

		if playerNumber == 4:
			$AnimatedSprite2D.offset.x = 15
		else:
			$AnimatedSprite2D.offset.x = 5
	
	if pnum == "4" and inputNum == "2":
		$AnimatedSprite2D.offset.y = -7.5
	
	# fixes shader param issue
	$AnimatedSprite2D.material = $AnimatedSprite2D.material.duplicate()

	$AnimatedSprite2D.play("idle" + pnum + addToSpriteName)

	set_physics_process(false)
	
	$"Intro Top".visible = true
	$"Intro Base".visible = true

	$"Intro Top".play(pnum)
	$"Intro Base".play("default")

	# to fix landing animation
	$AnimatedSprite2D.connect("animation_finished", func ():
		isLanding = false)

	await $"Intro Base".animation_finished

	$"Intro Top".queue_free()
	$"Intro Base".queue_free()

	set_physics_process(true)


func getCollider():
	if $Weapon.has_overlapping_bodies():
		for body in $Weapon.get_overlapping_bodies():
			if body is CharacterBody2D and body != self:
				return body

	return null

	
	
func doAI():
	var isOnFloat = false
	var isNotOnPLatform = false
	var isUnderPLatform = false
	var attackMode = 0 #0=push, 1=range
	var waitAndStrike = false
	var continueRange
	ai_inputs.up = 0
	ai_inputs.right = 0
	ai_inputs.left = 0
	ai_inputs.short = 0
	ai_inputs.range = 0

	
	myPosition = position
	theirPosition = get_parent().get_node("Player").position
	
	var deltaX = theirPosition.x - myPosition.x
	var deltaY = theirPosition.y - myPosition.y
	
	var map = $"../Map 1"
	var x = position.x - map.position.x
	var y = position.y - map.position.y
	
	var deltaToLeftMap  = x - (-280)   
	var deltaToRightMap = 310 - x


	if y > 0 and ((x > -233 and x < -124) or (x > 181 and x < 292)):
		isUnderPLatform = true
	
	if myPosition.x > 415 or myPosition.x < -225:
		isNotOnPLatform = true
	
	if abs(deltaX) > 50 and playerNumber == 4:
		attackMode = 1
	
	var now = Engine.get_physics_frames()
	if now - last_melee_hit_frame <= 1:
		if recent_hits.is_empty() or recent_hits.back() != last_melee_hit_frame:
			recent_hits.append(last_melee_hit_frame)
	recent_hits = recent_hits.filter(func(f): return now - f < 120)

	if recent_hits.size() >= 2 and playerNumber == 2:
		backing_off = true

	if backing_off:
		attackMode = 1
		
	if playerNumber == 1 and abs(deltaX) > 100:
		attackMode = 1
	var them = get_parent().get_node("Player")
	var my_vx = velocity.x
	var their_vx = them.velocity.x

	var chasing = abs(my_vx) > 20 and sign(deltaX) == sign(my_vx)         
	var same_direction = sign(their_vx) == sign(my_vx)
	var same_speed = abs(abs(their_vx) - abs(my_vx)) < 15
	var will_run_into_it = abs(deltaX) < 150 and abs(deltaY) < 20           

	if playerNumber == 2 and weaponState == 0 and chasing and same_direction and same_speed and will_run_into_it:
		waitAndStrike = true
	
	if isNotOnPLatform:
		ai_inputs.up = 1
		if myPosition.x > 0 :
			ai_inputs.left = 1
		else:
			ai_inputs.right = 1
	else:	
		for projectilesIncoming in get_tree().get_nodes_in_group("projectiles"):
			if projectilesIncoming.player == self:
				continue
			
			var XVelo = 0
			if projectilesIncoming is RigidBody2D:
				XVelo = projectilesIncoming.linear_velocity.x	
			elif "speed" in projectilesIncoming:
				XVelo = projectilesIncoming.direction + projectilesIncoming.speed
				
			var dx = position.x - projectilesIncoming.position.x
			var dy = position.y - projectilesIncoming.position.y
			
			var coming_at_me = XVelo != 0 and sign(XVelo) == sign(dx)
			var level_with_me = abs(dy) < 30
			if coming_at_me and level_with_me:
				var frames_away = abs(dx) / abs(XVelo) * 60   
				if frames_away < 20:
					ai_inputs.up = 1  
			
		#if isUnderPLatform:
			#if position.x > 0:
				#ai_inputs.left = 1
			#else :	
				#ai_inputs.right = 1
		if waitAndStrike:
			ai_inputs.left = 0
			ai_inputs.right = 0
			ai_inputs.range = 1.0
		elif attackMode == 0:
			if deltaY < -10 and !isUnderPLatform:
				ai_inputs.up = 1
	
			if deltaX > 10:
				ai_inputs.right = 1
			elif deltaX < -10:
				ai_inputs.left = 1
		
			if (abs(deltaX) < 40 and weaponState == 0) or (playerNumber == 3 and abs(deltaX) < 60 and weaponState == 0):
				if deltaX > 0:
					ai_inputs.right = 0.1
				else:
					ai_inputs.left = 0.1
				ai_inputs.short = 1.0
			elif playerNumber == 2 and abs(deltaX) > 130 and abs(deltaX) < 170:
				ai_inputs.range = 1.0
			elif playerNumber == 3 and abs(deltaX) > 100 and abs(deltaX) < 170 and !isUnderPLatform:
				ai_inputs.range = 1.0
		else:
			if playerNumber == 1:
				if deltaY < -10 and !isUnderPLatform:
					ai_inputs.up = 1
				if abs(deltaY) <= 12:
					if deltaX > 0:
						ai_inputs.right = 0.1
					elif deltaX < 0:
						ai_inputs.left = 0.1
					ai_inputs.range = 1
			if playerNumber == 4:
				if deltaY < -10 and !isUnderPLatform:
					ai_inputs.up = 1
				if abs(deltaY) < 10:
					if deltaX > 0:
						ai_inputs.right = 0.1
					elif deltaX < 0:
						ai_inputs.left = 0.1
					ai_inputs.range = 1
				if deltaX < 75 and deltaX > 0 and deltaToLeftMap > 10:
					ai_inputs.left = 1
				elif deltaX > -75 and deltaX < 0 and deltaToRightMap > 10:
					ai_inputs.right = 1
			if playerNumber == 2:
				var room_behind = deltaToLeftMap if deltaX > 0 else deltaToRightMap
				if abs(deltaX) < 200 and room_behind > 30:
					if deltaX > 0:
						ai_inputs.left = 1
					else:
						ai_inputs.right = 1
				else:
					backing_off = false
					recent_hits.clear()
				
				
	
func fight():
	# print("offset pos")
	# print($AnimatedSprite2D.offset)
	# print($AnimatedSprite2D.position)
	if currentAttack == Attacks.NONE and weaponState == WeaponState.READY:
		if ai_disabled and Input.is_action_just_pressed("short" + inputNum) or ai_inputs.short > 0.5:
			$AnimatedSprite2D.play("short" + pnum + addToSpriteName)
			startup.reset(weapons["short" + pnum].charge)
			currentAttack = Attacks.SHORT
			weaponState = WeaponState.CHARGING
			forcedDirection = 1 if $AnimatedSprite2D.flip_h else -1

		if ai_disabled and Input.is_action_just_pressed("range" + inputNum) or ai_inputs.range > 0.5:
			$AnimatedSprite2D.play("range" + pnum + addToSpriteName)
			startup.reset(weapons["range" + pnum].charge)
			forcedDirection = 1 if $AnimatedSprite2D.flip_h else -1
			currentAttack = Attacks.RANGED
			weaponState = WeaponState.CHARGING

		if Input.is_action_just_pressed("super" + inputNum) and not Global.isMultiplayer and get_parent().get_node("CanvasLayer/Super" + inputNum).can_super():
			get_parent().get_node("CanvasLayer/Super" + inputNum).did_super()
			
			if playerNumber == 3:
				$AnimatedSprite2D.play("short" + pnum + addToSpriteName)
			else:
				$AnimatedSprite2D.play("range" + pnum + addToSpriteName)
			
			startup.reset(weapons["range" + pnum].charge)

			forcedDirection = 1 if $AnimatedSprite2D.flip_h else -1
			currentAttack = Attacks.SUPER
			weaponState = WeaponState.CHARGING
	
	if weaponState == WeaponState.CHARGING and startup.can():
		weaponState = WeaponState.ATTACKING
		if currentAttack == Attacks.SHORT:
			active.reset(weapons["short" + pnum].attack)
			var audio = AudioStreamPlayer.new()
			audio.bus = "SFX"
			if playerNumber == 1:
				audio.stream = swordswipe
				audio.volume_db = 5

			else:
				audio.stream = hammersmash
			add_child(audio)
			audio.play()
			audio.connect("finished", func():
				audio.queue_free())
		else:
			active.reset(weapons["range" + pnum].attack)

	if weaponState == WeaponState.ATTACKING:
		if currentAttack == Attacks.SHORT:
			var player = getCollider()

			if not player == null and not currentAttack == Attacks.NONE and not didAttack:
				didAttack = true

				if Global.isMultiplayer:
					var id = player.name
					Global.emit("hitPlayer", Global.room_name, 3, 1500 if $AnimatedSprite2D.flip_h else -1500, -1500, 0)
				else:
					Global.remove_hp(1 if inNum == 2 else 2, weapons["short" + pnum].damage)
					player.targetVel.y = -1500
					player.targetVel.x = 1500 if $AnimatedSprite2D.flip_h else -1500
					player.last_melee_hit_frame = Engine.get_physics_frames()
		elif currentAttack == Attacks.RANGED:
			if not didAttack:
				didAttack = true
				if playerNumber == 1:
					var fireball = fireballScene.instantiate()
					fireball.player = self
					get_parent().add_child(fireball)

					fireball.position = position + Vector2(facing * 20, -10)
					fireball.damage = weapons["range" + pnum].damage

					fireball.direction = facing
				elif playerNumber == 2:
					var lightning = lightningScene.instantiate()
					lightning.player = self
					get_parent().add_child(lightning)

					lightning.position = position + Vector2(facing * 150, -30)
				elif playerNumber == 3:
					await get_tree().create_timer(0.1).timeout
					var icicle = icicleScene.instantiate()
					icicle.shootDirection = -facing

					icicle.position = position + Vector2(icicle.shootDirection * -8, -20)
					icicle.player = self

					if icicle.shootDirection < 0:
						icicle.position.x += 20

					get_parent().add_child(icicle)
				elif playerNumber == 4:
					var arrow = arrowScene.instantiate()
					arrow.direction = facing
					arrow.damage = weapons["range4"].damage

					get_parent().add_child(arrow)
					
					arrow.player = self

					arrow.position = position + Vector2(facing * 25, -4.5)

					if facing == 1:
						arrow.position.x += 17
		elif currentAttack == Attacks.SUPER:
			if not didAttack:
				didAttack = true
				
				if playerNumber == 1:
					for i in range(7):
						if is_on_floor() and i > 3:
							continue

						var fireball = fireballScene.instantiate()
						fireball.player = self
						get_parent().add_child(fireball)

						fireball.position = position + Vector2(facing * 20, -10)
						fireball.damage = 10

						fireball.direction = facing
						fireball.angle = (i - 3) * PI / 12.0
				elif playerNumber == 4:
					for i in range(5):
						var arrow = arrowScene.instantiate()
						arrow.direction = facing
						arrow.damage = 12

						arrow.angle = (i - 2) * PI / 20

						get_parent().add_child(arrow)
						
						arrow.player = self

						arrow.position = position + Vector2(facing * 25, -4.5)

						if facing == 1:
							arrow.position.x += 17
				elif playerNumber == 2:
					var lightningSuper = lightningSuperScene.instantiate()
					lightningSuper.player = self
					get_parent().add_child(lightningSuper)

					lightningSuper.position = position + Vector2(facing * 150, -30)
				
				elif playerNumber == 3:
					var iceSuperObject = iceSuper.instantiate()
					iceSuperObject.player = self
					Global.iceSuperDirection = -facing
					get_parent().add_child(iceSuperObject)
					
					stun.reset(65)
					
					iceSuperObject.position = position + Vector2(facing * 80, -30)
	
	if weaponState == WeaponState.ATTACKING and active.can():
		if not didAttack:
			misses += 1
		didAttack = false
		weaponState = WeaponState.COOLDOWN
		if currentAttack == Attacks.SHORT:
			end.reset(weapons["short" + pnum].cooldown)
		else:
			end.reset(weapons["range" + pnum].cooldown)
	
	if weaponState == WeaponState.COOLDOWN and end.can():
		weaponState = WeaponState.READY
		currentAttack = Attacks.NONE


var isJumping = false

func _physics_process(delta: float) -> void:
	startup.update(delta)
	end.update(delta)
	active.update(delta)
	stun.update(delta)

	if !ai_disabled:
		doAI()
	
	if stun.can():
		fight()

	var direction = (ai_inputs.right - ai_inputs.left) * speed

	if ai_disabled:
		direction = Input.get_axis("left" + inputNum, "right" + inputNum) * speed 

	if not stun.can():
		direction = 0

	if not is_on_floor():
		direction *= 0.75

		if $"Land Cast".is_colliding() and velocity.y > 200 and not isLanding and currentAttack == Attacks.NONE and weaponState == WeaponState.READY:
			$AnimatedSprite2D.play("land" + pnum + addToSpriteName)
			isLanding = true

	if currentAttack == Attacks.NONE or weaponState == WeaponState.READY or weaponState == WeaponState.COOLDOWN:
		forcedDirection = 0

	targetVel = lerp(targetVel, Vector2.ZERO, 0.2)

	if direction != 0:
		if is_on_floor() and currentAttack == Attacks.NONE and weaponState == WeaponState.READY and not didAttack and not isLanding:
			$AnimatedSprite2D.play("run" + pnum + addToSpriteName)
		velocity.x = lerp(velocity.x, direction, 0.15)
	else:
		if is_on_floor() and currentAttack == Attacks.NONE and weaponState == WeaponState.READY and not didAttack and not isLanding:
			$AnimatedSprite2D.play("idle" + pnum + addToSpriteName)
		velocity.x = lerp(velocity.x, 0.0, 0.15)

	if direction > 0 and forcedDirection != -1:
		$AnimatedSprite2D.flip_h = true
		$Weapon.scale.x = -1
		$Weapon.position.x = 18
		facing = 1

		if playerNumber == 3:
			$AnimatedSprite2D.position.x = 22

		if playerNumber == 4:
			$AnimatedSprite2D.offset.x = 15
		else:
			$AnimatedSprite2D.offset.x = 5

	elif direction < 0 and forcedDirection != 1:
		$AnimatedSprite2D.flip_h = false
		$AnimatedSprite2D.offset.x = -7
		facing = -1
		if playerNumber == 3:
			$AnimatedSprite2D.position.x = -4
		$Weapon.scale.x = 1
		$Weapon.position.x = -4


	if ai_disabled and Input.is_action_just_pressed("up" + inputNum) or ai_inputs.up > 0.5:
		if is_on_floor() or canDoubleJump:
			ai_jump_stop = true
			var audio = AudioStreamPlayer.new()
			audio.bus = "SFX"
			audio.stream = jumpsound
			add_child(audio)
			audio.play()
			audio.connect("finished", func():
				audio.queue_free())

		if is_on_floor():
			isJumping = true
			if weaponState == WeaponState.READY and currentAttack == Attacks.NONE:
				$AnimatedSprite2D.play("jump" + pnum + addToSpriteName)
			canDoubleJump = true
			velocity.y = jump
		elif canDoubleJump:
			if weaponState == WeaponState.READY and currentAttack == Attacks.NONE:
				$AnimatedSprite2D.play("double_jump" + pnum + addToSpriteName)
			canDoubleJump = false
			velocity.y = doubleJumpSize

	if not is_on_floor() and (Input.is_action_just_released("up" + inputNum) and ai_disabled or not ai_disabled and ai_inputs.up < 0.5 and ai_jump_stop) and canDoubleJump:
		ai_jump_stop = false
		velocity.y *= 0.5

	velocity.y += gravity * delta

	velocity += targetVel

	move_and_slide()

	velocity -= targetVel

	fight()
