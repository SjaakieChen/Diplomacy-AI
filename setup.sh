#!/bin/bash
set -e

echo "============================================"
echo "Diplomacy Cicero - Environment Setup Script"
echo "============================================"

REPO_DIR=/workspace/diplomacy_cicero

# 1. System dependencies
echo "[1/8] Installing system dependencies..."
sudo apt-get update -qq
sudo apt-get install -y -qq wget bzip2 ca-certificates curl git build-essential \
    autoconf libtool pkg-config libgoogle-glog-dev gpg g++ clang-format 2>/dev/null

# 2. Install Miniconda (if not present)
if [ ! -d "$HOME/miniconda3" ]; then
    echo "[2/8] Installing Miniconda..."
    wget --quiet https://repo.anaconda.com/miniconda/Miniconda3-py39_24.9.2-0-Linux-x86_64.sh -O ~/miniconda.sh
    /bin/bash ~/miniconda.sh -b -p $HOME/miniconda3
    rm ~/miniconda.sh
else
    echo "[2/8] Miniconda already installed, skipping..."
fi

eval "$($HOME/miniconda3/bin/conda shell.bash hook)"

# 3. Create conda environment
if ! conda env list | grep -q "diplomacy"; then
    echo "[3/8] Creating conda environment (Python 3.7)..."
    conda create --yes -n diplomacy python=3.7
else
    echo "[3/8] Conda environment 'diplomacy' already exists, skipping..."
fi
conda activate diplomacy

# 4. Install PyTorch (CPU-only)
echo "[4/8] Installing PyTorch 1.7.1 (CPU)..."
pip install -q torch==1.7.1+cpu torchvision==0.8.2+cpu -f https://download.pytorch.org/whl/torch_stable.html

# 5. Install conda packages
echo "[5/8] Installing conda packages (pybind11, Go, protobuf)..."
conda install --yes -q pybind11
conda install --yes -q go protobuf=3.19.1 -c conda-forge

# 6. Install Python requirements and package
echo "[6/8] Installing Python requirements..."
cd "$REPO_DIR"
pip install -q -r requirements.txt
pip install -e ./thirdparty/github/fairinternal/postman/nest/
pip install -e . -q

# Ensure libstdc++ symlink exists for C++ compilation
if [ ! -f /usr/lib/x86_64-linux-gnu/libstdc++.so ]; then
    GCC_VER=$(ls /usr/lib/gcc/x86_64-linux-gnu/ | head -1)
    sudo ln -sf /usr/lib/gcc/x86_64-linux-gnu/$GCC_VER/libstdc++.so /usr/lib/x86_64-linux-gnu/libstdc++.so
fi

# 7. Compile C++ components
echo "[7/8] Compiling C++ components (dipcc, protobuf)..."
protoc conf/*.proto --python_out ./ --mypy_out ./
python heyhi/bin/patch_protos.py conf/*pb2.py
CC=gcc CXX=g++ PYDIPCC_OUT_DIR=$(realpath ./fairdiplomacy) SKIP_TESTS=1 bash ./dipcc/compile.sh

# 8. Download and decrypt the blueprint model
if [ ! -f "$REPO_DIR/models/blueprint.pt" ]; then
    echo "[8/8] Downloading blueprint model..."
    MODEL_PASSWORD='dbEmG*yo@fuWzb79cx_pN7.TRm4cqk'
    mkdir -p "$REPO_DIR/models_encrypted" "$REPO_DIR/models"
    wget -q https://dl.fbaipublicfiles.com/diplomacy_cicero/models/blueprint.pt.gpg \
        -O "$REPO_DIR/models_encrypted/blueprint.pt.gpg"
    gpg --batch --yes --passphrase "$MODEL_PASSWORD" \
        --output "$REPO_DIR/models/blueprint.pt" \
        -d "$REPO_DIR/models_encrypted/blueprint.pt.gpg"
else
    echo "[8/8] Blueprint model already present, skipping..."
fi

echo ""
echo "============================================"
echo "Setup complete!"
echo ""
echo "To activate the environment:"
echo "  eval \"\$(\$HOME/miniconda3/bin/conda shell.bash hook)\""
echo "  conda activate diplomacy"
echo ""
echo "To run a game, see: bash run_game.sh --help"
echo "============================================"
