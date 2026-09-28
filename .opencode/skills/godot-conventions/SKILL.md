---
name: Godot Conventions
description: Reglas obligatorias de arquitectura y naming del proyecto Godot Borvia. Úsala en cualquier tarea que escriba, mueva o renombre archivos .gd, .tscn, .tres, .tree, .import o carpetas, y al añadir nodos a escenas 2D/3D.
---

# Convenciones del proyecto

Las reglas completas viven en un solo archivo, compartido con Antigravity:

```text
.agents/rules/godot-conventions.md
```

Léelo y aplícalo al completo antes de tocar cualquier archivo del proyecto. No dupliques sus reglas aquí: si cambian, se actualiza ese archivo.

Resumen de las 6 reglas que gobiernan cada cambio:

1. **No romper la arquitectura** — todo archivo nuevo va a la carpeta de su tipo según el esquema del proyecto; nada nuevo en la raíz ni singletons en `autoload/` sin necesidad.
2. **Sin código repetitivo** — bloque duplicado va a `func`, `Resource` o nodo reutilizable; assets por `@export`, no por `load("res://...")`.
3. **Código lo más limpio posible** — tipado estático, sin comentarios obvios, funciones cortas, `class_name` en vez de acoplar por rutas, cero código muerto.
4. **`snake_case` en archivos** — `.gd`, `.tscn`, `.tres`, `.res`, `.godot`, `.import`, `.tree`, `.material`, `.json`, `.cfg`.
5. **`snake_case` en carpetas** — minúsculas, con `_`, sin espacios ni acentos.
6. **`PascalCase` en nodos** — todos, 2D y 3D; al renombrar, actualizar `node name`, rutas, `%UniqueName` y `NodePath` de animaciones.
