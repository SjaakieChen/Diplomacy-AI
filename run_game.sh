#!/bin/bash
#
# Run a Diplomacy game with AI agents playing each other.
# Uses the base_strategy_model (blueprint.pt) for all 7 players.
#
# Usage: bash run_game.sh [--power POWER] [--seed SEED]
#
CICERO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/diplomacy_cicero"
CONDA_ENV_DIR="$HOME/miniconda3/envs/diplomacy_cicero"

export PATH="$CONDA_ENV_DIR/bin:$PATH"
# Required: preload system libstdc++ to satisfy libglog's GLIBCXX_3.4.32 dependency
export LD_PRELOAD="/usr/lib/x86_64-linux-gnu/libstdc++.so.6"

cd "$CICERO_DIR"

POWER_ONE="${1:-AUSTRIA}"
SEED="${2:-42}"

echo "=== Running Diplomacy Game ==="
echo "Agent configuration: base_strategy_model (blueprint.pt) - all powers"
echo "Self-play mode: 1 searchbot agent vs 6 base_strategy_model agents"
echo ""

python run.py \
    --adhoc \
    --cfg conf/c01_ag_cmp/cmp.prototxt \
    Iagent_one=common/agents/searchbot.prototxt \
    Iagent_six=common/agents/base_strategy_model.prototxt \
    power_one="$POWER_ONE" \
    seed="$SEED" \
    out="output_game_${POWER_ONE}_seed${SEED}.json"

echo ""
echo "Game complete! Results saved to: $CICERO_DIR/output_game_${POWER_ONE}_seed${SEED}.json"
