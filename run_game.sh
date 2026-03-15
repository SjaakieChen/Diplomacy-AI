#!/bin/bash
set -e

show_help() {
    cat << 'EOF'
Diplomacy AI vs AI Game Runner
==============================

Usage: bash run_game.sh [OPTIONS]

Options:
  --power POWER     Power for agent_one (default: TURKEY)
                    Valid: AUSTRIA, ENGLAND, FRANCE, GERMANY, ITALY, RUSSIA, TURKEY
  --seed N          Random seed for the game (default: 0)
  --agent1 CFG      Config for agent_one (default: agents/base_strategy_model)
  --agent6 CFG      Config for agent_six (default: agents/base_strategy_model)
  --shared          Use shared agent (single model in self-play)
  --help            Show this help message

Examples:
  # Basic game: base_strategy_model vs itself
  bash run_game.sh

  # Play as France with seed 42
  bash run_game.sh --power FRANCE --seed 42

  # Shared agent mode (uses less memory)
  bash run_game.sh --shared --power GERMANY

  # Run searchbot vs base_strategy_model
  bash run_game.sh --agent1 agents/searchbot --agent6 agents/base_strategy_model --power RUSSIA

EOF
}

POWER="TURKEY"
SEED=0
AGENT1="agents/base_strategy_model"
AGENT6="agents/base_strategy_model"
SHARED=0

while [[ $# -gt 0 ]]; do
    case $1 in
        --power) POWER="$2"; shift 2 ;;
        --seed) SEED="$2"; shift 2 ;;
        --agent1) AGENT1="$2"; shift 2 ;;
        --agent6) AGENT6="$2"; shift 2 ;;
        --shared) SHARED=1; shift ;;
        --help) show_help; exit 0 ;;
        *) echo "Unknown option: $1"; show_help; exit 1 ;;
    esac
done

eval "$($HOME/miniconda3/bin/conda shell.bash hook)"
conda activate diplomacy

cd /workspace/diplomacy_cicero

echo "Starting Diplomacy game..."
echo "  Agent 1 (power $POWER): $AGENT1"
if [ "$SHARED" -eq 1 ]; then
    echo "  Agent 6: shared (same as agent 1)"
    echo "  Seed: $SEED"
    echo ""
    python run.py --adhoc --cfg conf/c01_ag_cmp/cmp.prototxt \
        "Iagent_one=$AGENT1" \
        use_shared_agent=1 \
        "power_one=$POWER" \
        "seed=$SEED"
else
    echo "  Agent 6: $AGENT6"
    echo "  Seed: $SEED"
    echo ""
    python run.py --adhoc --cfg conf/c01_ag_cmp/cmp.prototxt \
        "Iagent_one=$AGENT1" \
        "Iagent_six=$AGENT6" \
        "power_one=$POWER" \
        "seed=$SEED"
fi
