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
    libgoogle-glog-dev protobuf-compiler \
    gcc-9 g++-9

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
echo ">>> Installing conda packages..."
conda install --yes pytorch=1.7.1=py3.7_cpu_0 torchvision=0.8.2=py37_cpu cpuonly -c pytorch
conda install --yes pybind11 -c conda-forge
conda install --yes go protobuf=3.19.1

##############################################################################
# 6. Install Python requirements
##############################################################################
echo ">>> Installing Python requirements..."
pip install --upgrade pip setuptools wheel
cd "$CICERO_DIR"
pip install -r requirements.txt

##############################################################################
# 7. Install local packages (nest from postman)
##############################################################################
echo ">>> Installing postman/nest package..."
CC=gcc-9 CXX=g++-9 pip install -e ./thirdparty/github/fairinternal/postman/nest/

##############################################################################
# 8. Apply C++17 compatibility fix for selfplay
##############################################################################
SELFPLAY_CMAKE="$CICERO_DIR/fairdiplomacy/selfplay/cc/CMakeLists.txt"
if ! grep -q "target_compile_options(rela PRIVATE -std=c++17)" "$SELFPLAY_CMAKE"; then
    echo ">>> Applying C++17 compatibility fix..."
    sed -i 's/set_target_properties(rela PROPERTIES CXX_STANDARD 17)/set_target_properties(rela PROPERTIES CXX_STANDARD 17)\ntarget_compile_options(rela PRIVATE -std=c++17)/' "$SELFPLAY_CMAKE"
    sed -i 's/set_target_properties(prioritized_replay_test PROPERTIES CXX_STANDARD 17)/set_target_properties(prioritized_replay_test PROPERTIES CXX_STANDARD 17)\ntarget_compile_options(prioritized_replay_test PRIVATE -std=c++17)/' "$SELFPLAY_CMAKE"
fi

##############################################################################
# 9. Apply dipcc profiling link fix
##############################################################################
DIPCC_CMAKE="$CICERO_DIR/dipcc/CMakeLists.txt"
if ! grep -q 'PYTHON_LIBRARIES' "$DIPCC_CMAKE"; then
    echo ">>> Applying dipcc profiling link fix..."
    sed -i 's/target_link_libraries(profile_dipcc dipcc glog pthread)/target_link_libraries(profile_dipcc dipcc glog pthread ${PYTHON_LIBRARIES})/' "$DIPCC_CMAKE"
    sed -i 's/target_link_libraries(profile_dipcc_late dipcc glog pthread)/target_link_libraries(profile_dipcc_late dipcc glog pthread ${PYTHON_LIBRARIES})/' "$DIPCC_CMAKE"
fi

##############################################################################
# 10. Build pydipcc (C++ game engine)
##############################################################################
echo ">>> Building pydipcc..."
export CC=gcc-9
export CXX=g++-9
export PYDIPCC_OUT_DIR="$CICERO_DIR/fairdiplomacy"
export CONDA_PREFIX="$CONDA_ENV_DIR"

cd "$CICERO_DIR/dipcc"
rm -rf build && mkdir -p build && cd build
cmake -DCMAKE_BUILD_TYPE=Release ..
make pydipcc -j4

##############################################################################
# 11. Compile protobuf files
##############################################################################
echo ">>> Compiling protobuf files..."
cd "$CICERO_DIR"
protoc conf/*.proto --python_out ./ --mypy_out ./
python heyhi/bin/patch_protos.py conf/*pb2.py

##############################################################################
# 12. Install main package
##############################################################################
echo ">>> Installing fairdiplomacy package..."
cd "$CICERO_DIR"
pip install -e . --no-deps

##############################################################################
# 13. Build selfplay rela module
##############################################################################
echo ">>> Building selfplay rela module..."
POSTMAN_DIR="$CICERO_DIR/thirdparty/github/fairinternal/postman"
mkdir -p "$CICERO_DIR/build/selfplay"
cd "$CICERO_DIR/build/selfplay"
cmake ../../fairdiplomacy/selfplay/cc \
    -DPOSTMAN_DIR="$POSTMAN_DIR" \
    -DCMAKE_LIBRARY_OUTPUT_DIRECTORY=../../fairdiplomacy/selfplay
make -j4

##############################################################################
# 14. Download model files
##############################################################################
MODEL_PASSWORD="dbEmG*yo@fuWzb79cx_pN7.TRm4cqk"
MODELS_DIR="$CICERO_DIR/models"
ENCRYPTED_DIR="$CICERO_DIR/models_encrypted"

if [ ! -f "$MODELS_DIR/blueprint.pt" ]; then
    echo ">>> Downloading and decrypting model files..."
    mkdir -p "$MODELS_DIR" "$ENCRYPTED_DIR"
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
echo "To run a game:"
echo "  export PATH=\"$CONDA_ENV_DIR/bin:\$PATH\""
echo "  export LD_PRELOAD=\"/usr/lib/x86_64-linux-gnu/libstdc++.so.6\""
echo "  cd $CICERO_DIR"
echo "  python run.py --adhoc --cfg conf/c01_ag_cmp/cmp.prototxt use_shared_agent=1"
