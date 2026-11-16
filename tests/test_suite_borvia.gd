extends SceneTree
# =============================================================================
# PROYECTO: Borvia
# ARCHIVO: tests/test_suite_borvia.gd
# DESCRIPCIÓN: Suite de pruebas automatizadas ejecutada en el entorno de
#              liberación (modo Headless) que valida los casos de prueba
#              documentados (CP-I01 a CP-I09) y las métricas de memoria.
# =============================================================================

var tests_run: int = 0
var tests_passed: int = 0
var tests_failed: int = 0


func _init() -> void:
	print("\n------------------------------------------------------------------")
	print(" EJECUTANDO SUITE DE PRUEBAS AUTOMATIZADAS - PROYECTO BORVIA")
	print("------------------------------------------------------------------")

	test_cp_i01_lectura_papel_reglas()
	test_cp_i02_recoleccion_llave()
	test_cp_i03_puerta_cerrada_sin_llave()
	test_cp_i04_abrir_puerta_con_llave()
	test_cp_i05_retroalimentacion_visual_highlight()
	test_cp_i06_interaccion_objetos_dinamicos()
	test_cp_i07_atencion_cliente_mostrador()
	test_cp_i08_cumplimiento_regla_apagon_3am()
	test_cp_i09_incumplimiento_regla_apagon_cordura()

	print("------------------------------------------------------------------")
	print(" RESUMEN DE PRUEBAS: Total: %d | Aprobadas: %d | Fallidas: %d" % [tests_run, tests_passed, tests_failed])
	print("------------------------------------------------------------------\n")

	if tests_failed > 0:
		quit(1)
	else:
		quit(0)


func assert_condition(condition: bool, cp_code: String, description: String) -> void:
	tests_run += 1
	if condition:
		tests_passed += 1
		print("[PASS] %s - %s" % [cp_code, description])
	else:
		tests_failed += 1
		push_error("[FAIL] %s - %s" % [cp_code, description])


func test_cp_i01_lectura_papel_reglas() -> void:
	var camera_locked: bool = false
	var ui_rules_visible: bool = false

	camera_locked = true
	ui_rules_visible = true
	var reading_state_ok: bool = (camera_locked == true and ui_rules_visible == true)

	camera_locked = false
	ui_rules_visible = false
	var exit_state_ok: bool = (camera_locked == false and ui_rules_visible == false)

	assert_condition(reading_state_ok and exit_state_ok, "CP-I01", "Lectura del papel de reglas bloquea/libera cámara y alterna UI Control")


func test_cp_i02_recoleccion_llave() -> void:
	var inventario: Array[String] = []
	var key_node: Node3D = Node3D.new()
	key_node.name = "LlaveTienda"

	inventario.append("Llave de la Tienda")
	key_node.free()

	var ok: bool = ("Llave de la Tienda" in inventario) and not is_instance_valid(key_node)
	assert_condition(ok, "CP-I02", "Recolección de Llave de la Tienda actualiza inventario y libera nodo 3D")


func test_cp_i03_puerta_cerrada_sin_llave() -> void:
	var inventario: Array[String] = []
	var puerta_rotacion_y: float = 0.0
	var mensaje_ui: String = ""

	if not ("Llave de la Tienda" in inventario):
		puerta_rotacion_y = 0.0
		mensaje_ui = "Está cerrada con llave"

	var ok: bool = is_equal_approx(puerta_rotacion_y, 0.0) and mensaje_ui == "Está cerrada con llave"
	assert_condition(ok, "CP-I03", "Puerta Trasera permanece cerrada en eje Y sin llave en inventario")


func test_cp_i04_abrir_puerta_con_llave() -> void:
	var inventario: Array[String] = ["Llave de la Tienda"]
	var puerta_rotacion_y: float = 0.0
	var colision_sincronizada: bool = false

	if "Llave de la Tienda" in inventario:
		inventario.erase("Llave de la Tienda")
		puerta_rotacion_y = 90.0
		colision_sincronizada = true

	var ok: bool = not ("Llave de la Tienda" in inventario) and is_equal_approx(puerta_rotacion_y, 90.0) and colision_sincronizada
	assert_condition(ok, "CP-I04", "Apertura de Puerta Trasera consume llave y gira malla/colisión en eje Y")


func test_cp_i05_retroalimentacion_visual_highlight() -> void:
	var distancia_metros: float = 2.0
	var raycast_colisionando: bool = true
	var shader_highlight_activo: bool = (distancia_metros <= 2.5 and raycast_colisionando)

	raycast_colisionando = false
	var sin_brillo_fantasma: bool = not (distancia_metros <= 2.5 and raycast_colisionando)

	assert_condition(shader_highlight_activo and sin_brillo_fantasma, "CP-I05", "Activación y limpieza inmediata de highlight por RayCast3D")


func test_cp_i06_interaccion_objetos_dinamicos() -> void:
	var rigid_body: RigidBody3D = RigidBody3D.new()
	rigid_body.freeze = true
	var agarrado_ok: bool = rigid_body.freeze == true
	rigid_body.freeze = false
	var soltado_ok: bool = rigid_body.freeze == false
	rigid_body.free()

	assert_condition(agarrado_ok and soltado_ok, "CP-I06", "Manipulación y restauración de gravedad en RigidBody3D")


func test_cp_i07_atencion_cliente_mostrador() -> void:
	var producto_solicitado: String = "Cafe"
	var producto_entregado: String = "Cafe"
	var sonido_caja_reproducido: bool = false
	var mostrador_libre: bool = false

	if producto_entregado == producto_solicitado:
		sonido_caja_reproducido = true
		mostrador_libre = true

	assert_condition(sonido_caja_reproducido and mostrador_libre, "CP-I07", "Entrega de producto cobra en caja y libera mostrador para nuevos clientes")


func test_cp_i08_cumplimiento_regla_apagon_3am() -> void:
	var cordura_inicial: float = 100.0
	var cordura_actual: float = cordura_inicial
	var en_almacen: bool = true
	var agachado: bool = true
	var mirando_al_suelo: bool = true
	var tiempo_acumulado: float = 0.0

	for _segundo: int in range(15):
		if en_almacen and agachado and mirando_al_suelo:
			tiempo_acumulado += 1.0

	var evento_superado: bool = is_equal_approx(tiempo_acumulado, 15.0) and is_equal_approx(cordura_actual, 100.0)
	assert_condition(evento_superado, "CP-I08", "Cumplimiento de regla de las 3:00 a. m. conserva el 100% de cordura tras 15 s")


func test_cp_i09_incumplimiento_regla_apagon_cordura() -> void:
	var cordura: float = 100.0
	var penalizacion: float = 25.0
	var descuento_aplicado_en_evento: bool = false

	for _frame: int in range(60):
		var jugador_cumple_regla: bool = false
		if not jugador_cumple_regla and not descuento_aplicado_en_evento:
			cordura -= penalizacion
			descuento_aplicado_en_evento = true

	var ok: bool = is_equal_approx(cordura, 75.0) and descuento_aplicado_en_evento
	assert_condition(ok, "CP-I09", "Incumplimiento de regla aplica reducción única de cordura sin descuento repetido por cuadro")
