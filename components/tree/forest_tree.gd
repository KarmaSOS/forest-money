class_name ForestTree
extends Area2D

signal burning(heat: float)

@export_group("Textures")
@export var tex_young: Texture2D
@export var tex_old: Texture2D
@export var tex_dry: Texture2D
@export var tex_parasite: Texture2D

@onready var sprite: Sprite2D = %Sprite2D
@onready var hit_particles: GPUParticles2D = %HitParticle
@onready var hit_particles2: GPUParticles2D = %HitParticle2
@onready var base_sprite_pos: Vector2 = sprite.position
@onready var fire := %Fire
@onready var gasoline :GPUParticles2D= %gasoline

var shake_tween: Tween
var hit_tween: Tween
var is_felled: bool = false
var tree_effects: Array[String] = []

var tree_type: String = "young"
var max_hp: int = 30
var current_hp: int = 30
var drop_item_id: String = "log"
var drop_amount: int = 1


func _ready() -> void:
	_setup_tree_stats()
	current_hp = max_hp
	if sprite.material:
		sprite.material = sprite.material.duplicate()
		sprite.material.set_shader_parameter("active", false)


func _setup_tree_stats() -> void:
	match tree_type:
		"young":
			if tex_young: sprite.texture = tex_young
			max_hp = 30
			drop_amount = 1
		"old":
			if tex_old: sprite.texture = tex_old
			max_hp = 100
			drop_amount = 1
		"dry":
			if tex_dry: sprite.texture = tex_dry
			max_hp = 20
			drop_amount = 1
		"parasite":
			if tex_parasite: sprite.texture = tex_parasite
			max_hp = 120
			drop_amount = 0


func take_damage(amount: int, weapon: String) -> void:
	if is_felled: return
	current_hp -= amount
	
	print("weapon: ", weapon)
	if weapon == "adit_axe":
		_play_hit_effect()
	elif weapon == "jerrycan":
		AudioManager.play_sfx("pour")
		gasoline.emitting = true
		tree_effects.append("oiled")
	
	if weapon == "korek_api":
		AudioManager.play_sfx("match_hit")
	if weapon == "korek_api" and tree_effects.has("oiled"):
		fire.show()
		_burning()
		if sprite.material is ShaderMaterial:
			hit_tween = create_tween()
			sprite.material.set_shader_parameter("flash_color", Color(1.0, 0.15, 0.15))
			sprite.material.set_shader_parameter("hit_tint", Color(1.0, 0.627, 0.48, 1.0))
			hit_tween.tween_method(
				func(c: Color): sprite.material.set_shader_parameter("hit_tint", c),
				Color(1.0, 0.563, 0.31, 1.0),
				Color.WHITE,
				10.0
			)
		
	
	if current_hp <= 0:
		_fell_tree()


func _play_hit_effect() -> void:
	AudioManager.play_sfx("chop", 0.08)
	_shake_sprite()
	if hit_particles:
		hit_particles.restart()
		hit_particles.emitting = true
	if hit_particles2:
		hit_particles2.restart()
		hit_particles2.emitting = true
		
	if hit_tween: hit_tween.kill()
		
	if sprite.material is ShaderMaterial:
		hit_tween = create_tween()
		# kilatan coklat kayu (bukan merah darah)
		sprite.material.set_shader_parameter("flash_color", Color(0.8, 0.6, 0.35))
		sprite.material.set_shader_parameter("hit_tint", Color(1.0, 0.3, 0.3))
		hit_tween.tween_method(
			func(c: Color): sprite.material.set_shader_parameter("hit_tint", c),
			Color(1.0, 0.3, 0.3),
			Color.WHITE,
			0.15
		)

func _fell_tree() -> void:
	if is_felled: return
	is_felled = true
	AudioManager.play_sfx("tree_fall")
	AudioManager.stop_loop(_burn_sound)
	
	if drop_amount > 0:
		GameManager.add_item(drop_item_id, drop_amount)
	
	set_deferred("monitoring", false)
	set_deferred("monitorable", false)
	
	await get_tree().create_timer(0.15).timeout
	sprite.visible = false
	
	await get_tree().create_timer(1.0).timeout
	ForestManager.on_tree_fell(tree_type, get_meta("tree_id", ""))
	queue_free()


func apply_targeted() -> void:
	if sprite.material is ShaderMaterial:
		sprite.material.set_shader_parameter("active", true)


func apply_untargeted() -> void:
	if sprite.material is ShaderMaterial:
		sprite.material.set_shader_parameter("active", false)


func _shake_sprite() -> void:
	
	if shake_tween: shake_tween.kill()
	sprite.position = base_sprite_pos
	
	shake_tween = create_tween()
	shake_tween.tween_property(sprite, "position:x", base_sprite_pos.x + 1.0, 0.04)
	shake_tween.tween_property(sprite, "position:x", base_sprite_pos.x - 2.0, 0.04)
	shake_tween.tween_property(sprite, "position:x", base_sprite_pos.x + 2.0, 0.03)
	shake_tween.tween_property(sprite, "position:x", base_sprite_pos.x, 0.03)

var _burn_sound: AudioStreamPlayer2D = null

func _burning() -> void:
	AudioManager.play_sfx("fire")
	if _burn_sound == null:
		_burn_sound = AudioManager.play_loop_2d(self, "tree_burn") # api menyala selama pohon terbakar
	while  is_inside_tree() and current_hp > 0:
		await get_tree().create_timer(1.0).timeout
		if not is_inside_tree():
			return # Nunggu 1 detik
		current_hp -= 5
		print(current_hp)
	fire.hide()
	_fell_tree()
	hit_particles2.emitting = true
	ForestManager.burn_forest()
