#!/bin/bash
#
# Setup script for Diplomacy Cicero on Ubuntu 24.04 (CPU-only)
# This script sets up the full environment to run Cicero and related agents.
#
set -e

WORKSPACE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CICERO_DIR="$WORKSPACE_DIR/diplomacy_cicero"
CONDA_ENV_NAME="diplomacy_cicero"
CONDA_ROOT="$HOME/miniconda3"
CONDA_ENV_DIR="$CONDA_ROOT/envs/$CONDA_ENV_NAME"

echo "=== Diplomacy Cicero Setup Script ==="
echo "Workspace: $WORKSPACE_DIR"
echo "Cicero dir: $CICERO_DIR"
echo ""

##############################################################################
# 1. System dependencies
##############################################################################
echo ">>> Installing system dependencies..."
sudo apt-get update -qq
sudo apt-get install -y \
    wget bzip2 ca-certificates curl git \
    build-essential cmake \
    autoconf libtool pkg-config \
    libgoogle-glog-dev gpg

##############################################################################
# 2. Install Miniconda (if not present)
##############################################################################
if [ ! -f "$CONDA_ROOT/bin/conda" ]; then
    echo ">>> Installing Miniconda..."
    wget --quiet https://repo.anaconda.com/miniconda/Miniconda3-4.7.10-Linux-x86_64.sh -O ~/miniconda.sh
    /bin/bash ~/miniconda.sh -b -p "$CONDA_ROOT"
    rm ~/miniconda.sh
fi

export PATH="$CONDA_ROOT/bin:$PATH"

##############################################################################
# 3. Fix conda linker (Ubuntu 24.04 compatibility)
##############################################################################
if [ -f "$CONDA_ROOT/compiler_compat/ld" ] && [ ! -L "$CONDA_ROOT/compiler_compat/ld" ]; then
    echo ">>> Fixing conda linker for Ubuntu 24.04..."
    mv "$CONDA_ROOT/compiler_compat/ld" "$CONDA_ROOT/compiler_compat/ld.bak"
    ln -s /usr/bin/ld "$CONDA_ROOT/compiler_compat/ld"
fi

##############################################################################
# 4. Create conda environment with Python 3.7
##############################################################################
if ! conda env list | grep -q "^$CONDA_ENV_NAME "; then
    echo ">>> Creating conda environment '$CONDA_ENV_NAME' with Python 3.7..."
    conda create --yes -n "$CONDA_ENV_NAME" python=3.7
fi

source activate "$CONDA_ENV_NAME"

##############################################################################
# 5. Install conda packages
##############################################################################
echo ">>> Installing conda packages (pybind11, go, protobuf, xxhash)..."
conda install --yes pybind11 -c conda-forge
conda install --yes go protobuf=3.19.1
conda install --yes -c conda-forge xxhash

##############################################################################
# 6. Install CPU-only PyTorch 1.7.1
##############################################################################
echo ">>> Installing CPU-only PyTorch 1.7.1..."
pip install --upgrade pip setuptools wheel
pip install torch==1.7.1+cpu torchvision==0.8.2+cpu \
    -f https://download.pytorch.org/whl/torch_stable.html

##############################################################################
# 7. Install Python requirements
##############################################################################
echo ">>> Installing Python requirements..."
cd "$CICERO_DIR"
pip install -r requirements.txt

##############################################################################
# 8. Install local packages (nest from postman)
##############################################################################
echo ">>> Installing postman/nest package..."
pip install -e ./thirdparty/github/fairinternal/postman/nest/

##############################################################################
# 9. Build pydipcc (C++ game engine)
##############################################################################
echo ">>> Building pydipcc C++ game engine..."
export CC=gcc
export CXX=g++
export LIBRARY_PATH="/usr/lib/gcc/x86_64-linux-gnu/13:$LIBRARY_PATH"
export PYDIPCC_OUT_DIR="$CICERO_DIR/fairdiplomacy"
export CONDA_PREFIX="$CONDA_ENV_DIR"

cd "$CICERO_DIR/dipcc"
rm -rf build && mkdir -p build
cd build
cmake -DCMAKE_BUILD_TYPE=Release ..
make pydipcc -j4

##############################################################################
# 10. Compile protobuf files
##############################################################################
echo ">>> Compiling protobuf files..."
cd "$CICERO_DIR"
protoc conf/*.proto --python_out ./ --mypy_out ./
python heyhi/bin/patch_protos.py conf/*pb2.py

##############################################################################
# 11. Install main package
##############################################################################
echo ">>> Installing fairdiplomacy package..."
cd "$CICERO_DIR"
pip install -e . -vv

##############################################################################
# 12. Build selfplay rela module
##############################################################################
echo ">>> Building selfplay rela module..."

# Fix: PyTorch's cmake adds -std=c++14 which overrides the target's CXX_STANDARD=17.
# We explicitly add -std=c++17 as a compile option to override this.
SELFPLAY_CMAKE="$CICERO_DIR/fairdiplomacy/selfplay/cc/CMakeLists.txt"
if ! grep -q "target_compile_options(rela PRIVATE -std=c++17)" "$SELFPLAY_CMAKE"; then
    sed -i 's/set_target_properties(rela PROPERTIES CXX_STANDARD 17)/set_target_properties(rela PROPERTIES CXX_STANDARD 17)\ntarget_compile_options(rela PRIVATE -std=c++17)/' "$SELFPLAY_CMAKE"
    sed -i 's/set_target_properties(prioritized_replay_test PROPERTIES CXX_STANDARD 17)/set_target_properties(prioritized_replay_test PROPERTIES CXX_STANDARD 17)\ntarget_compile_options(prioritized_replay_test PRIVATE -std=c++17)/' "$SELFPLAY_CMAKE"
fi

POSTMAN_DIR="$CICERO_DIR/thirdparty/github/fairinternal/postman"
mkdir -p "$CICERO_DIR/build/selfplay"
cd "$CICERO_DIR/build/selfplay"
cmake ../../fairdiplomacy/selfplay/cc \
    -DPOSTMAN_DIR="$POSTMAN_DIR" \
    -DCMAKE_LIBRARY_OUTPUT_DIRECTORY=../../fairdiplomacy/selfplay
make rela -j4

##############################################################################
# 13. Download model files
##############################################################################
echo ">>> Downloading and decrypting model files..."
MODEL_PASSWORD="dbEmG*yo@fuWzb79cx_pN7.TRm4cqk"
MODELS_DIR="$CICERO_DIR/models"
ENCRYPTED_DIR="$CICERO_DIR/models_encrypted"

if [ ! -d "$MODELS_DIR" ]; then
    mkdir -p "$MODELS_DIR" "$ENCRYPTED_DIR"

    # Download the blueprint model (simplest no-press agent)
    echo "  Downloading blueprint.pt..."
    wget -q "https://dl.fbaipublicfiles.com/diplomacy_cicero/models/blueprint.pt.gpg" \
        -O "$ENCRYPTED_DIR/blueprint.pt.gpg"
    gpg --batch --yes --passphrase "$MODEL_PASSWORD" \
        --output "$MODELS_DIR/blueprint.pt" \
        -d "$ENCRYPTED_DIR/blueprint.pt.gpg"

    echo "  Model files downloaded successfully."
else
    echo "  Models directory already exists, skipping download."
fi

echo ""
echo "=== Setup Complete! ==="
echo ""
echo "To run a test game with AI agents, execute:"
echo "  source run_game.sh"
echo ""
echo "Or manually:"
echo "  export PATH=\"$CONDA_ENV_DIR/bin:\$PATH\""
echo "  export LD_PRELOAD=\"/usr/lib/x86_64-linux-gnu/libstdc++.so.6\""
echo "  cd $CICERO_DIR"
echo "  python run.py --adhoc --cfg conf/c01_ag_cmp/cmp.prototxt use_shared_agent=1"
