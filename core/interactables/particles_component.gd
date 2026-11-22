@tool
class_name ParticlesComponent
extends InteractionComponent

@export var particles_prefab: PackedScene
@export var duration_particles: float = 2.0
@export var target_node: NodePath ## Nodo donde instanciar partículas (si vacío, usa el padre del Interactable)


func execute(_target: Node, _player: Node3D) -> void:
	if not particles_prefab:
		return

	var target: Node
	if target_node:
		target = get_node(target_node)
	else:
		target = _target

	if not target:
		return

	var particles: Node = particles_prefab.instantiate()
	target.add_child(particles)

	if particles is GPUParticles3D:
		var gpu_particles: GPUParticles3D = particles as GPUParticles3D
		gpu_particles.emitting = true
		gpu_particles.one_shot = true

	target.get_tree().create_timer(duration_particles).timeout.connect(particles.queue_free)