class_name HorrorRulesData
extends RefCounted


static func get_rules() -> Array[Dictionary]:
	return [
		{
			"id": "rule_3am_blackout",
			"number": 1,
			"title": "REGLA #1 — EL TOQUE DE LAS 3:00 AM",
			"description": "Si dan las 3:00 AM, tocan la puerta de entrada y se va la luz al mismo tiempo: NO abras la ventanilla ni atiendas a nadie. Corre al almacén trasero y espera a que las luces regresen solas. Bajo ninguna circunstancia subas la palanca de luz tú mismo o perderás gran parte de tu cordura.",
			"penalty": 35.0,
		},
		{
			"id": "rule_anomalous_buyer",
			"number": 2,
			"title": "REGLA #2 — EL CLIENTE SIN ROSTRO",
			"description": "Si llega un cliente completamente oscuro y con ojos rojizos a la ventanilla, NO le entregues ningún pedido. Cierra la ventanilla de inmediato y aléjate del mostrador hasta que se marche.",
			"penalty": 28.0,
		},
		{
			"id": "rule_fridge_doors",
			"number": 3,
			"title": "REGLA #3 — LOS REFRIGERADORES NO RESPIRAN",
			"description": "Si escuchas que las puertas de los refrigeradores se abren solas, ciérralas antes de 15 segundos. A 'Él' le gusta salir por el frío cuando quedan abiertas.",
			"penalty": 20.0,
		},
		{
			"id": "rule_phantom_steps",
			"number": 4,
			"title": "REGLA #4 — PASOS DETRÁS DE TI",
			"description": "Si escuchas pasos pesados detrás de tu espalda, tienes unos segundos para soltar [Shift] y caminar normal (o detenerte) hasta que el eco se calme. Solo te hará daño si sigues corriendo sin parar durante varios segundos.",
			"penalty": 10.0,
		},
		{
			"id": "rule_shadow_stalker",
			"number": 5,
			"title": "REGLA #5 — EL ENTE OSCURO EN EL PASILLO",
			"description": "Si ves una silueta completamente negra e inmóvil observándote dentro de la tienda, APAGA tu linterna [F] y aparta la mirada de inmediato. Alumbrarlo o mirarlo fijamente drenará tu cordura rápidamente.",
			"penalty": 22.0,
		},
		{
			"id": "rule_dispenser_whisper",
			"number": 6,
			"title": "REGLA #6 — EL DISPENSADOR DE CROQUETAS",
			"description": "Si el dispensador de croquetas empieza a tirar comida solo a mitad de la noche, NO recojas croquetas durante los siguientes 10 segundos. No es comida para mascotas.",
			"penalty": 18.0,
		},
		{
			"id": "rule_bathroom_water",
			"number": 7,
			"title": "REGLA #7 — EL AGUA EN EL BAÑO",
			"description": "Si escuchas el agua correr sola en el baño, ve por el pasillo y cierra la llave. PERO si al entrar al pasillo se apaga la luz, NO cierres el agua y sal del pasillo de inmediato; quedarte ahí drenará tu cordura.",
			"penalty": 28.0,
		},
	]
