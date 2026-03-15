#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="/workspace/diplomacy_cicero"
ENV_NAME="diplomacy_cicero"
TURN_LIMIT="${1:-6}"
OUT_PATH="${2:-$REPO_DIR/outputs/demo_base_strategy_selfplay.json}"

source "$HOME/miniforge3/etc/profile.d/conda.sh"
conda activate "$ENV_NAME"

export PYTHONPATH="$REPO_DIR"
export LD_LIBRARY_PATH="$CONDA_PREFIX/lib:${LD_LIBRARY_PATH:-}"

mkdir -p "$(dirname "$OUT_PATH")"
cd "$REPO_DIR"

python run.py \
  --adhoc \
  --cfg conf/c01_ag_cmp/cmp.prototxt \
  Iagent_one=agents/base_strategy_model.prototxt \
  use_shared_agent=1 \
  power_one=TURKEY \
  max_turns="$TURN_LIMIT" \
  out="$OUT_PATH"

printf 'Saved self-play game to %s\n' "$OUT_PATH"
