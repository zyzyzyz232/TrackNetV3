#!/usr/bin/env bash
# Bootstrap TrackNetV3 Python environment (venv name: TrackNet_V3)
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$ROOT_DIR"

VENV_NAME="TrackNet_V3"
PYTHON_BIN="${PYTHON_BIN:-}"

if [[ -z "$PYTHON_BIN" ]]; then
  if command -v python3.9 >/dev/null 2>&1; then
    PYTHON_BIN="python3.9"
  elif command -v python3 >/dev/null 2>&1; then
    PYTHON_BIN="python3"
  else
    echo "Error: Python 3.9+ not found. Install Python 3.9 first." >&2
    exit 1
  fi
fi

PY_VERSION="$("$PYTHON_BIN" -c 'import sys; print(f"{sys.version_info.major}.{sys.version_info.minor}")')"
case "$PY_VERSION" in
  3.7|3.8|3.9) ;;
  *)
    echo "Warning: TrackNetV3 is tested with Python 3.7.9–3.9.x (got $PY_VERSION)." >&2
    echo "Prefer Python 3.9 for tensorflow<2.11 compatibility." >&2
    ;;
esac

if [[ -d "$VENV_NAME" ]]; then
  echo "Removing existing $VENV_NAME ..."
  rm -rf "$VENV_NAME"
fi

echo "Creating virtualenv $VENV_NAME with $PYTHON_BIN ($PY_VERSION) ..."
"$PYTHON_BIN" -m venv "$VENV_NAME"
# shellcheck disable=SC1091
source "$VENV_NAME/bin/activate"

python -m pip install --upgrade pip setuptools wheel

# Prefer CUDA 11.7 PyTorch when an NVIDIA GPU is present; otherwise CPU wheels.
if command -v nvidia-smi >/dev/null 2>&1 && nvidia-smi >/dev/null 2>&1; then
  echo "NVIDIA GPU detected — installing PyTorch (CUDA 11.7) ..."
  pip install torch torchvision torchaudio --index-url https://download.pytorch.org/whl/cu117
else
  echo "No NVIDIA GPU detected — installing PyTorch (CPU) ..."
  pip install torch torchvision torchaudio --index-url https://download.pytorch.org/whl/cpu
fi

echo "Installing TensorFlow < 2.11 ..."
pip install "tensorflow<2.11"

echo "Installing remaining dependencies ..."
pip install -r requirements.txt
# tensorflow 2.10 is built against NumPy 1.x
pip install "numpy>=1.20,<2"

echo
echo "Verifying imports ..."
python - <<'PY'
import torch
import tensorflow as tf
import cv2
import numpy as np
print(f"torch={torch.__version__} cuda={torch.cuda.is_available()}")
print(f"tensorflow={tf.__version__}")
print(f"numpy={np.__version__} opencv={cv2.__version__}")
PY

echo
echo "Done. Activate with:"
echo "  source $ROOT_DIR/$VENV_NAME/bin/activate"
