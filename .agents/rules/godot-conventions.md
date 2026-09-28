---
trigger: always_on
description: Reglas obligatorias de arquitectura y naming del proyecto Godot Borvia. Aplica a cualquier archivo .gd, .tscn, .tres, .tree, .import, recursos y carpetas.
---

# Convenciones del proyecto

## 1. No romper la arquitectura

Estructura vigente. Nada se crea fuera de este esquema sin preguntar antes:

```text
assets/audio      assets/fonts     assets/materials   assets/models
assets/images     assets/video
autoload/         singletons registrados en project.godot
core/             sistemas y singletons de dominio
entities/         entidades jugables / NPC
main/             escena de entrada del juego
resources/        Resource con datos compartidos
scenes/enviroment/  escenas de entorno
scenes/levels/      niveles
scenes/ui/          menús y HUD
```

Reglas:

- Un archivo nuevo va a la carpeta de su tipo, no a la raíz del proyecto.
- Si no existe la carpeta adecuada, crearla siguiendo el patrón existente; si duda, preguntar.
- No mover ni renombrar archivos con referencias en escenas, `.import` o `project.godot` sin actualizar todas las referencias en el mismo cambio.
- No introducir singletons nuevos en `autoload/` sin necesidad: preferir `class_name` estático o un nodo propio de la escena.

## 2. Sin código repetitivo

- Nada de copiar y pegar: si un bloque aparece dos veces, va a un `func`, un `Resource` o un nodo reutilizable.
- Animación de UI (hover, click, sonido) en funciones compartidas o un autoload, no repetida por botón.
- Constantes en un `Resource` o autoload; nunca números mágicos sueltos ni `load("res://...")` con rutas escritas a mano si la escena ya puede exponer un `@export`.
- Cargar assets tipado: `@export var stream: VideoStream` en vez de `load("res://ruta")` cuando el asset pertenece a una escena.

## 3. Código lo más limpio posible

- Tipado estático en toda variable y retorno: `var x: int = 0`, `func f() -> void:`.
- Sin comentarios que describan lo obvio; el código se explica solo con nombres y estructura.
- Funciones cortas, una responsabilidad por función, sin estado global de escena.
- Nombrar por intención, no por tipo: `slider_volume`, no `var s`.
- `class_name` para scripts reutilizables; evita acoplar por rutas.
- Nada de código muerto ni commented-out.

## 4. Archivos en `snake_case`

Extensiones cubiertas: `.gd`, `.tscn`, `.tres`, `.res`, `.godot`, `.import`, `.tree`, `.material`, `.json`, `.cfg`.

```text
✅ main_menu.gd      player_controller.gd     main_menu.tscn
❌ MainMenu.gd       PlayerController.gd      MainMenu.tscn
```

## 5. Carpetas en `snake_case`

Minúsculas, palabras separadas con `_`, sin espacios ni acentos.

```text
✅ scenes/enviroment/    core/save_system/
❌ Scenes/Environment/   core/SaveSystem/
```

## 6. Nodos siempre en `PascalCase`

Todos, 2D y 3D, sin importar el padre ni el tipo.

```text
✅ ButtonStart    PlayerCamera    MeshInstance3DGround    VBoxContainerMenu
❌ startButton    camera_player   mesh_instance3D         vbox_Menu
```

Al renombrar nodos, actualizar el `node name="..."` de la `.tscn` y cada ruta de escena, `$NodeName`, `%UniqueName` y los `NodePath` de animaciones y `AnimationPlayer`.
