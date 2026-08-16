#!/usr/bin/env bash
# Idempotent environment bootstrap for the TrackNetV3 badminton-tracking project.
# Installs OpenCV/ffmpeg runtime libraries and creates a Python virtual
# environment with PyTorch, TensorFlow and the project requirements.
set -euo pipefail

VENV="${TRACKNET_VENV:-$HOME/.venv}"
REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

echo "[install] Installing system libraries (OpenCV runtime deps + ffmpeg)..."
export DEBIAN_FRONTEND=noninteractive
sudo apt-get update -qq
# python venv + OpenCV shared libraries + ffmpeg for video I/O
sudo apt-get install -y -qq python3-venv libgl1 ffmpeg
# GLib runtime for OpenCV: package name differs across Ubuntu releases
sudo apt-get install -y -qq libglib2.0-0t64 || sudo apt-get install -y -qq libglib2.0-0

echo "[install] Creating Python virtual environment at ${VENV} ..."
if [ ! -x "${VENV}/bin/python" ]; then
  python3 -m venv "${VENV}"
fi

"${VENV}/bin/pip" install --upgrade pip

echo "[install] Installing PyTorch (CPU build) ..."
# CPU wheels keep the image small; the cloud build VM has no GPU.
"${VENV}/bin/pip" install torch torchvision --index-url https://download.pytorch.org/whl/cpu

echo "[install] Installing TensorFlow (CPU) ..."
# dataset.py uses tf.keras.utils.load_img for training data loading.
"${VENV}/bin/pip" install tensorflow-cpu

echo "[install] Installing project requirements ..."
"${VENV}/bin/pip" install -r "${REPO_DIR}/requirements.txt"

# Auto-activate the venv in interactive shells for convenience (idempotent).
ACT_LINE="source \"${VENV}/bin/activate\""
if ! grep -qF "${ACT_LINE}" "${HOME}/.bashrc" 2>/dev/null; then
  echo "${ACT_LINE}" >> "${HOME}/.bashrc"
fi

echo "[install] Done. Python: $(${VENV}/bin/python --version)"
