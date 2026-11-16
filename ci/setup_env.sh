#!/usr/bin/env bash
# =============================================================================
# PROYECTO: Borvia
# ARCHIVO: ci/setup_env.sh
# DESCRIPCIÓN: Script para la generación del entorno de liberación continua.
#              Instala dependencias gráficas (Vulkan/Xvfb para Forward+),
#              motor Godot Headless, plantillas de exportación y Butler CLI.
# =============================================================================

set -euo pipefail

echo "=================================================================="
echo "[ENTORNO] Iniciando aprovisionamiento del entorno de liberación..."
echo "=================================================================="

GODOT_VERSION="${GODOT_VERSION:-4.3}"
GODOT_RELEASE="${GODOT_RELEASE_TYPE:-stable}"
GODOT_FULL_VER="${GODOT_VERSION}-${GODOT_RELEASE}"
TEMPLATES_DIR="${HOME}/.local/share/godot/export_templates/${GODOT_VERSION}.${GODOT_RELEASE}"
BIN_DIR="/usr/local/bin"

# 1. Instalación de paquetes base, Git LFS y servidor gráfico virtual (Xvfb + Vulkan)
echo "[1/4] Instalando dependencias del sistema operativo y soporte Forward+..."
sudo apt-get update -y
sudo apt-get install -y --no-install-recommends \
    ca-certificates \
    wget \
    unzip \
    zip \
    git-lfs \
    xvfb \
    libfontconfig1 \
    libgl1 \
    libxi6 \
    libxcursor1 \
    libxinerama1 \
    libxrandr2 \
    libxrender1 \
    libpulse0 \
    mesa-vulkan-drivers \
    vulkan-tools

sudo apt-get install -y --no-install-recommends libasound2t64 || sudo apt-get install -y --no-install-recommends libasound2 || true

git lfs install

# 2. Descarga e instalación del binario de Godot para ejecución desatendida (Headless)
echo "[2/4] Descargando motor Godot (${GODOT_FULL_VER}) para Linux x86_64..."
if ! command -v godot &> /dev/null; then
    wget -q "https://github.com/godotengine/godot/releases/download/${GODOT_FULL_VER}/Godot_v${GODOT_FULL_VER}_linux.x86_64.zip" -O /tmp/godot.zip
    unzip -q -o /tmp/godot.zip -d /tmp/
    sudo mv "/tmp/Godot_v${GODOT_FULL_VER}_linux.x86_64" "${BIN_DIR}/godot"
    sudo chmod +x "${BIN_DIR}/godot"
    rm -f /tmp/godot.zip
fi

echo "Versión de Godot instalada:"
godot --version

# 3. Descarga e instalación de plantillas oficiales de exportación (Windows Desktop)
echo "[3/4] Configurando plantillas de exportación oficiales de Godot..."
if [ ! -d "${TEMPLATES_DIR}" ]; then
    mkdir -p "${TEMPLATES_DIR}"
    wget -q "https://github.com/godotengine/godot/releases/download/${GODOT_FULL_VER}/Godot_v${GODOT_FULL_VER}_export_templates.tpz" -O /tmp/templates.tpz
    unzip -q -o /tmp/templates.tpz -d /tmp/templates_extracted
    mv /tmp/templates_extracted/templates/* "${TEMPLATES_DIR}/"
    rm -rf /tmp/templates.tpz /tmp/templates_extracted
fi

echo "Plantillas instaladas en: ${TEMPLATES_DIR}"
ls -la "${TEMPLATES_DIR}" | grep -E "windows"

# 4. Instalación de Butler CLI para despliegue continuo en itch.io
echo "[4/4] Instalando herramienta Butler CLI (itch.io deployment)..."
if ! command -v butler &> /dev/null; then
    wget -q "https://broth.itch.zone/butler/linux-amd64/LATEST/archive/default" -O /tmp/butler.zip
    unzip -q -o /tmp/butler.zip -d /tmp/butler_bin
    sudo mv /tmp/butler_bin/butler "${BIN_DIR}/butler"
    sudo chmod +x "${BIN_DIR}/butler"
    rm -rf /tmp/butler.zip /tmp/butler_bin
fi

butler -V

echo "=================================================================="
echo "[ENTORNO] Entorno de liberación generado exitosamente."
echo "=================================================================="
