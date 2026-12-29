class_name SlashVFX
extends Node3D

## Crisp melee crescent slash arc, impact sparks, bone shatter, and loot light beam helpers.


static func spawn_slash_arc(parent: Node, origin: Vector3, yaw: float, color: Color, radius: float = 2.6, wide: bool = false) -> void:
	var pivot := Node3D.new()
	pivot.position = origin + Vector3(0, 1.05, 0)
	pivot.rotation.y = yaw
	parent.add_child(pivot)

	var arc := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = radius * 0.58
	torus.outer_radius = radius
	torus.rings = 16
	torus.ring_segments = 10
	arc.mesh = torus
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(color.r, color.g, color.b, 0.85)
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 2.2
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	arc.material_override = mat
	arc.scale = Vector3(1.0, 0.14 if not wide else 0.22, 1.0)
	pivot.add_child(arc)

	var tw := pivot.create_tween()
	tw.set_parallel(true)
	tw.tween_property(arc, "scale", Vector3(1.25, 0.04, 1.25), 0.18)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.18)
	tw.chain().tween_callback(pivot.queue_free)


static func spawn_burst(parent: Node, origin: Vector3, color: Color, count: int = 10, spread: float = 4.2) -> void:
	for i in range(count):
		var p := MeshInstance3D.new()
		var bm := BoxMesh.new()
		var sz := randf_range(0.08, 0.20)
		bm.size = Vector3(sz, sz, sz)
		p.mesh = bm
		var mat := StandardMaterial3D.new()
		mat.albedo_color = color
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = 1.6
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		p.material_override = mat
		p.position = origin + Vector3(0, 0.7, 0)
		parent.add_child(p)

		var vel := Vector3(randf_range(-spread, spread), randf_range(1.8, 5.2), randf_range(-spread, spread))
		var dest := p.position + vel * 0.35 + Vector3(0, -0.5, 0)
		var tw := p.create_tween()
		tw.set_parallel(true)
		tw.tween_property(p, "position", dest, 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(p, "rotation", Vector3(randf() * 6.0, randf() * 6.0, randf() * 6.0), 0.42)
		tw.tween_property(mat, "albedo_color:a", 0.0, 0.42)
		tw.chain().tween_callback(p.queue_free)
