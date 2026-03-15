#!/bin/bash
#
# Run a Diplomacy game with AI agents playing each other.
# Uses the base_strategy_model (blueprint.pt) for all 7 players.
#
# Usage: bash run_game.sh [POWER] [SEED]
#
CICERO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/diplomacy_cicero"
CONDA_ENV_DIR="$HOME/miniconda3/envs/diplomacy_cicero"

export PATH="$CONDA_ENV_DIR/bin:$PATH"
export LD_PRELOAD="/usr/lib/x86_64-linux-gnu/libstdc++.so.6"

cd "$CICERO_DIR"

POWER="${1:-AUSTRIA}"
SEED="${2:-42}"

echo "=== Running Diplomacy Game ==="
echo "Power: $POWER  Seed: $SEED"
echo ""

python run.py \
    --adhoc \
    --cfg conf/c01_ag_cmp/cmp.prototxt \
    power_one="$POWER" \
    seed="$SEED" \
    use_shared_agent=1 \
    out="output_game_${POWER}_seed${SEED}.json"
