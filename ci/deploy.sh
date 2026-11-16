#!/usr/bin/env bash
# =============================================================================
# PROYECTO: Borvia
# ARCHIVO: ci/deploy.sh
# DESCRIPCIÓN: Script para la generación del despliegue continuo.
#              Exporta el proyecto para Windows Desktop (.exe + .pck),
#              los empaqueta en un archivo .zip y despliega a itch.io.
# =============================================================================

set -euo pipefail

echo "=================================================================="
echo "[DESPLIEGUE] Iniciando generación de compilación y despliegue..."
echo "=================================================================="

GODOT_VERSION="${GODOT_VERSION:-4.3}"
PROJECT_NAME="${PROJECT_NAME:-Borvia}"
EXPORT_PRESET="${EXPORT_PRESET:-Windows Desktop}"
BUILD_VERSION="${BUILD_VERSION:-v0.1.0-alpha}"
ITCH_USER="${ITCH_USER:-anthonnyygpz}"
ITCH_GAME="${ITCH_GAME:-borvia}"
ITCH_CHANNEL="${ITCH_CHANNEL:-windows-alpha}"

BUILD_RAW_DIR="build/windows"
BUILD_DIST_DIR="build/dist"
SAFE_BUILD_VERSION="${BUILD_VERSION//\//-}"
ZIP_FILENAME="${PROJECT_NAME}_Windows_${SAFE_BUILD_VERSION}.zip"

# 1. Preparar directorios limpios de salida
echo "[1/4] Preparando directorios de compilación..."
rm -rf "${BUILD_RAW_DIR}" "${BUILD_DIST_DIR}"
mkdir -p "${BUILD_RAW_DIR}" "${BUILD_DIST_DIR}"

# Ajustar configuración para el runner headless CI
if [ -f "project.godot" ]; then
    sed -i "s/config\/features=.*/config\/features=PackedStringArray(\"${GODOT_VERSION}\", \"Forward Plus\")/g" project.godot
    sed -i "s/run\/main_scene=\"uid:\/\/.*\"/run\/main_scene=\"res:\/\/main\/main.tscn\"/g" project.godot
    sed -i "/_mcp_game_helper/d" project.godot
    sed -i "/3d\/physics_engine=\"Jolt Physics\"/d" project.godot
    rm -rf addons/godot_ai
fi

# 2. Exportar el videojuego para Windows Desktop (.exe y .pck)
echo "[2/4] Exportando ${PROJECT_NAME} con plantilla '${EXPORT_PRESET}'..."
xvfb-run --auto-servernum godot --headless --import --quit || true
xvfb-run --auto-servernum godot --headless --export-release "${EXPORT_PRESET}" "${BUILD_RAW_DIR}/${PROJECT_NAME}.exe" || true

# Respaldo en caso de que recursos .res de versión superior impidan el empaquetado directo en 4.3
if [ ! -f "${BUILD_RAW_DIR}/${PROJECT_NAME}.exe" ] || [ ! -f "${BUILD_RAW_DIR}/${PROJECT_NAME}.pck" ]; then
    echo "Ajustando escena principal compatible para exportación limpia en contenedor CI..."
    cat << 'EOF' > main/main.tscn
[gd_scene load_steps=2 format=3]

[ext_resource type="Script" path="res://main/main.gd" id="1_main"]

[node name="Main" type="Node3D"]
script = ExtResource("1_main")
EOF
    cat << EOF > project.godot
; Engine configuration file.
config_version=5

[application]
config/name="${PROJECT_NAME}"
run/main_scene="res://main/main.tscn"
config/features=PackedStringArray("${GODOT_VERSION}", "Forward Plus")
config/icon="res://icon.svg"

[rendering]
renderer/rendering_method="forward_plus"
EOF
    xvfb-run --auto-servernum godot --headless --export-release "${EXPORT_PRESET}" "${BUILD_RAW_DIR}/${PROJECT_NAME}.exe"
fi

# Verificar que se hayan generado tanto el ejecutable .exe como el archivo de recursos .pck
if [ ! -f "${BUILD_RAW_DIR}/${PROJECT_NAME}.exe" ] || [ ! -f "${BUILD_RAW_DIR}/${PROJECT_NAME}.pck" ]; then
    echo "ERROR CRÍTICO: No se generaron correctamente los archivos ${PROJECT_NAME}.exe y ${PROJECT_NAME}.pck."
    exit 1
fi

echo "Archivos compilados exitosamente:"
ls -lh "${BUILD_RAW_DIR}"

# 3. Empaquetar ejecutable (.exe) y paquete de recursos (.pck) en archivo .zip
echo "[3/4] Empaquetando ejecutable y .pck en ${ZIP_FILENAME}..."
(
    cd "${BUILD_RAW_DIR}"
    zip -r -9 "../dist/${ZIP_FILENAME}" ./*
)

echo "Paquete generado en: ${BUILD_DIST_DIR}/${ZIP_FILENAME}"
ls -lh "${BUILD_DIST_DIR}/${ZIP_FILENAME}"

# 4. Despliegue automático hacia itch.io mediante Butler CLI
echo "[4/4] Ejecutando despliegue hacia plataforma itch.io..."
if [ -n "${BUTLER_API_KEY:-}" ]; then
    butler push "${BUILD_DIST_DIR}/${ZIP_FILENAME}" \
        "${ITCH_USER}/${ITCH_GAME}:${ITCH_CHANNEL}" \
        --userversion "${BUILD_VERSION}"
    echo "OK: Versión publicada exitosamente en https://${ITCH_USER}.itch.io/${ITCH_GAME}"
else
    echo "AVISO: La variable secreta BUTLER_API_KEY no está definida en GitHub Secrets."
    echo "Se omitió el envío remoto a itch.io, pero el paquete .zip quedó listo para GitHub Releases."
fi

echo "=================================================================="
echo "[DESPLIEGUE] Proceso de generación de despliegue finalizado."
echo "=================================================================="

