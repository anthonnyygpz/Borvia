class_name HorrorRulesData
extends RefCounted


static func get_rules() -> Array[Dictionary]:
	return [
		{
			"id": "rule_bathroom_water",
			"number": 1,
			"title": "REGLA #1 — EL AGUA EN EL BAÑO",
			"description": "Si escuchas el agua correr sola en el baño, ve por el pasillo y cierra la llave. PERO si al entrar al pasillo se apaga la luz, NO cierres el agua y sal del pasillo de inmediato; quedarte ahí drenará tu cordura.",
			"penalty": 28.0,
		},
	]
