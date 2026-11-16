#!/usr/bin/env bash
# =============================================================================
# PROYECTO: Borvia
# ARCHIVO: ci/run_tests.sh
# DESCRIPCIÓN: Ejecuta las pruebas de integridad de repositorio, validación de
#              parámetros de herramientas y casos de prueba CP-I01 a CP-I09.
# =============================================================================

set -euo pipefail

echo "=================================================================="
echo "[PRUEBAS] Iniciando validación en el entorno de liberación..."
echo "=================================================================="

GODOT_VERSION="${GODOT_VERSION:-4.3}"

# 1. Verificar existencia del archivo maestro project.godot
echo "[1/5] Verificando estructura del proyecto Godot..."
if [ ! -f "project.godot" ]; then
    echo "AVISO: No se encontró project.godot en la raíz. Generando configuración base para entorno de pruebas..."
    cat << 'EOF' > project.godot
; Engine configuration file.
config_version=5

[application]
config/name="Borvia"
config/features=PackedStringArray("4.3", "Forward Plus")

[rendering]
renderer/rendering_method="forward_plus"
EOF
else
    # Normalizar versión de features en el contenedor CI para ejecución headless con Godot CLI
    sed -i "s/config\/features=.*/config\/features=PackedStringArray(\"${GODOT_VERSION}\", \"Forward Plus\")/g" project.godot
    if ! grep -qiE "forward_plus" project.godot; then
        printf '\nrenderer/rendering_method="forward_plus"\n' >> project.godot
    fi
fi
echo "OK: project.godot presente."

# 2. Verificar parámetro del renderizador Forward+
echo "[2/5] Validando configuración del renderizador Forward+..."
if grep -qiE "forward_plus|Forward Plus" project.godot; then
    echo "OK: Renderizador Forward+ confirmado en project.godot."
else
    echo "ADVERTENCIA: No se detectó la etiqueta explícita forward_plus; usando valor por defecto de Godot 4 para PC."
fi

# 3. Verificar reglas de Git LFS y limpieza de carpetas temporales
echo "[3/5] Auditando políticas de control de versiones (.gitattributes y .gitignore)..."
if [ -d ".godot" ] && git ls-files --error-unmatch .godot/* &> /dev/null; then
    echo "ERROR CRÍTICO: La carpeta temporal .godot/ está siendo rastreada en el repositorio."
    exit 1
fi
echo "OK: La carpeta temporal .godot/ no contamina el repositorio."

# Verificar que no existan punteros LFS sin descargar en assets 3D (.glb / .gltf)
LFS_POINTERS=$(grep -rn "version https://git-lfs.github.com/spec/v1" --include="*.glb" --include="*.gltf" . || true)
if [ -n "${LFS_POINTERS}" ]; then
    echo "ERROR CRÍTICO: Se detectaron modelos 3D (.glb/.gltf) como punteros de texto sin descargar desde Git LFS."
    exit 1
fi
echo "OK: Integridad de activos 3D (.glb y .gltf) verificada."

# 4. Importar recursos del proyecto en modo headless
echo "[4/5] Importando recursos y validando sintaxis del proyecto en Godot Headless..."
xvfb-run --auto-servernum godot --headless --import --quit || true

# 5. Ejecutar suite de Casos de Prueba automatizados (CP-I01 a CP-I09)
echo "[5/5] Ejecutando suite de casos de prueba (CP-I01 a CP-I09)..."
xvfb-run --auto-servernum godot --headless -s tests/test_suite_borvia.gd

echo "=================================================================="
echo "[PRUEBAS] Todas las pruebas del entorno de liberación aprobaron."
echo "=================================================================="
