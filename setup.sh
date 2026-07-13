#!/usr/bin/env bash
set -e

echo "Updating packages..."
sudo apt update

echo "Installing system dependencies..."
sudo apt install -y \
    git \
    python3 \
    python3-pip \
    python3-venv \
    pipenv \
    build-essential \
    libsdl2-dev \
    libgl1-mesa-dev \
    libglib2.0-dev \
    libusb-1.0-0 \
    pkg-config \
    curl

echo "Installing Python tools..."
python3 -m pip install --user --break-system-packages \
    mpremote \
    ruff \
    pre-commit \
    ipython

echo "Adding ~/.local/bin to PATH (if required)..."
if ! grep -q 'HOME/.local/bin' ~/.bashrc; then
    echo 'export PATH="$HOME/.local/bin:$PATH"' >> ~/.bashrc
fi

echo ""
echo "========================================"
echo "Installation complete."
echo "Restart your terminal or run:"
echo ""
echo "source ~/.bashrc"
echo ""
echo "Then clone the Tildagon repository:"
echo ""
echo "git clone --recursive https://github.com/emfcamp/badge-2024-software.git"
echo "cd badge-2024-software"
echo "pipenv install"
echo "pipenv shell"
echo "========================================"