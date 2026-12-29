class_name FXFactory
extends Node3D

## Real GPUParticles3D visual effects factory (fires, embers, wisps, healing motes,
## portal vortexes, and ground contact shadow rings) for rich dark-fantasy atmosphere.


static func make_fire_particles(pos: Vector3, color_start: Color, color_end: Color, scale_mult: float = 1.0) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.position = pos
	p.amount = 22
	p.lifetime = 0.85
	p.randomness = 0.4

	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 22.0
	pm.initial_velocity_min = 0.9 * scale_mult
	pm.initial_velocity_max = 2.0 * scale_mult
	pm.gravity = Vector3(0, 0.4, 0)
	pm.scale_min = 0.14 * scale_mult
	pm.scale_max = 0.30 * scale_mult
	var grad := Gradient.new()
	grad.set_color(0, color_start)
	grad.set_color(1, Color(color_end.r, color_end.g, color_end.b, 0.0))
	var gt := GradientTexture1D.new()
	gt.gradient = grad
	pm.color_ramp = gt
	p.process_material = pm

	var sm := SphereMesh.new()
	sm.radius = 0.45
	sm.height = 0.9
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.emission_enabled = true
	mat.emission = color_start
	mat.emission_energy_multiplier = 2.8
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.material = mat
	p.draw_pass_1 = sm
	return p


static func make_ambient_motes(center: Vector3, spread: float, col: Color, count: int = 26) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.position = center
	p.amount = count
	p.lifetime = 4.2
	p.preprocess = 2.0

	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(spread, 2.2, spread)
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 45.0
	pm.initial_velocity_min = 0.15
	pm.initial_velocity_max = 0.55
	pm.gravity = Vector3(0, 0.05, 0)
	pm.scale_min = 0.04
	pm.scale_max = 0.09
	var grad := Gradient.new()
	grad.set_color(0, Color(col.r, col.g, col.b, 0.0))
	grad.add_point(0.25, col)
	grad.set_color(2, Color(col.r, col.g, col.b, 0.0))
	var gt := GradientTexture1D.new()
	gt.gradient = grad
	pm.color_ramp = gt
	p.process_material = pm

	var sm := SphereMesh.new()
	sm.radius = 0.5
	sm.height = 1.0
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = 3.2
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.material = mat
	p.draw_pass_1 = sm
	return p


static func make_portal_vortex(pos: Vector3, col: Color) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.position = pos
	p.amount = 34
	p.lifetime = 1.2
	p.preprocess = 1.0

	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	pm.emission_ring_axis = Vector3(0, 0, 1)
	pm.emission_ring_radius = 1.05
	pm.emission_ring_inner_radius = 0.25
	pm.emission_ring_height = 0.15
	pm.orbit_velocity_min = 0.45
	pm.orbit_velocity_max = 0.95
	pm.gravity = Vector3.ZERO
	pm.scale_min = 0.08
	pm.scale_max = 0.16
	pm.color = col
	p.process_material = pm

	var sm := SphereMesh.new()
	sm.radius = 0.45
	sm.height = 0.9
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = 3.4
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.material = mat
	p.draw_pass_1 = sm
	return p


static func make_ground_ring(radius: float, col: Color) -> MeshInstance3D:
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = radius * 0.86
	tm.outer_radius = radius
	tm.rings = 28
	tm.ring_segments = 8
	ring.mesh = tm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = 1.8
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring.material_override = mat
	ring.position = Vector3(0, 0.04, 0)
	ring.scale = Vector3(1.0, 0.25, 1.0)
	return ring
