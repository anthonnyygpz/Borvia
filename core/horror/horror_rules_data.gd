class_name HorrorRulesData
extends RefCounted


static func get_rules() -> Array[Dictionary]:
	return [
		{
			"id": "rule_bathroom_water",
			"number": 1,
			"title": "1. Si escuchas el agua en el baño",
			"description": "A veces la llave del baño se abre sola. Ve a cerrarla antes de que haga más ruido... pero si al entrar al pasillo se apaga la luz, NO sigas. Olvídate del agua y sal de ahí rápido. Yo me quedé unos segundos de más y todavía escucho esos susurros.",
			"penalty": 28.0,
		},
		{
			"id": "rule_pos_anomaly",
			"number": 2,
			"title": "2. Revisa siempre la pantalla de la caja",
			"description": "El jefe te va a decir que atiendas a todos, no le hagas caso. Antes de entregar cualquier bolsa, mira la pantalla de la caja: si pita raro o marca algo que no existe, cierra la ventanilla de golpe y no lo mires hasta que se vaya. Esas cosas no son clientes.",
			"penalty": 28.0,
		},
		{
			"id": "rule_coffee_machine",
			"number": 3,
			"title": "3. No toques el café si nadie lo puso",
			"description": "Si la cafetera empieza a hervir sola sin que tú la hayas prendido, ni se te ocurra acercarte ni agarrar el vaso. Quédate lejos hasta que se calle y se vaya el vapor. Solo quiere que te acerques al mostrador.",
			"penalty": 22.0,
		},
		{
			"id": "rule_fake_manager_call",
			"number": 4,
			"title": "4. El gerente no vuelve a llamar",
			"description": "El jefe solo llama cuando entras al turno. Si más tarde vuelve a sonar el teléfono o escuchas su voz llamándote desde el fondo de la tienda, no contestes y no vayas. Lo que vive aquí sabe imitar voces.",
			"penalty": 25.0,
		},
		{
			"id": "rule_microwave_anomaly",
			"number": 5,
			"title": "5. Si el microondas se prende solo",
			"description": "Si ves una luz roja dando vueltas dentro del microondas sin que hayas metido nada, no lo abras por ningún motivo. Aléjate del mostrador y espera a que deje de pitar. Te juro que lo que está adentro no es comida.",
			"penalty": 24.0,
		},
		{
			"id": "rule_stalker_steps",
			"number": 6,
			"title": "6. Si escuchas pasos detrás de ti",
			"description": "Cuando camines por los pasillos, pon atención. Si escuchas otros pasos copiando tu ritmo justo atrás de tu espalda, voltea a ver de inmediato para que se quede quieto. Nunca corras sin mirar atrás, porque si corres, él corre más rápido.",
			"penalty": 20.0,
		},
	]
