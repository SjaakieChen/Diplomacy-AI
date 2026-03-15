# Diplomacy Cicero - AI Agents Playing Diplomacy

This repo sets up Meta's [Cicero](https://github.com/facebookresearch/diplomacy_cicero) — the first AI to achieve human-level performance in the board game Diplomacy — and runs AI agents playing against each other.

## What This Does

Cicero uses a combination of:
- **Language models** for communication and negotiation
- **Strategic planning via search** for decision making
- **Reinforcement learning** to improve over time

The `diplomacy_cicero` directory is the original research code from Facebook Research (added as a git submodule).

## Quick Start

### 1. Run Setup

```bash
bash setup.sh
```

This will:
- Install system dependencies (cmake, libglog, gpg, etc.)
- Install Miniconda with Python 3.7
- Create a `diplomacy_cicero` conda environment
- Install PyTorch 1.7.1 (CPU-only)
- Build the C++ game engine (`pydipcc`)
- Build the selfplay module (`rela`)
- Compile protobuf configs
- Download and decrypt the `blueprint.pt` model (~280MB)

### 2. Run a Game

```bash
bash run_game.sh
```

This runs a game with one searchbot agent (as Austria) against six base_strategy_model agents.

Or manually:

```bash
export PATH="$HOME/miniconda3/envs/diplomacy_cicero/bin:$PATH"
export LD_PRELOAD="/usr/lib/x86_64-linux-gnu/libstdc++.so.6"
cd diplomacy_cicero

# Base strategy model agents (fastest, no search):
python run.py \
    --adhoc \
    --cfg conf/c01_ag_cmp/cmp.prototxt \
    Iagent_one=agents/base_strategy_model.prototxt \
    Iagent_six=agents/base_strategy_model.prototxt \
    use_shared_agent=1 \
    seed=42 \
    out=game_output.json

# Full Cicero vs imitation agents (requires all model files):
# bash diplomacy_cicero/bin/download_model_files.sh "dbEmG*yo@fuWzb79cx_pN7.TRm4cqk"
# python run.py --adhoc --cfg conf/c01_ag_cmp/cmp.prototxt \
#     Iagent_one=agents/cicero.prototxt \
#     Iagent_six=agents/ablations/cicero_imitation_only.prototxt \
#     power_one=TURKEY
```

## Architecture Notes

The setup handles several Ubuntu 24.04 / Python 3.7 compatibility issues:

1. **Conda linker fix**: Replaced the old conda linker with the system `/usr/bin/ld` to avoid incompatibility with Ubuntu 24.04's newer glibc.

2. **CPU-only PyTorch**: Installed `torch==1.7.1+cpu` to avoid CUDA dependency issues on CPU-only machines.

3. **LD_PRELOAD fix**: The system's `libglog.so` requires `GLIBCXX_3.4.32` which is missing from conda's older `libstdc++.so.6`. Preloading the system's version fixes this.

4. **C++17 selfplay build**: Added explicit `-std=c++17` compile option to the selfplay `rela` module's CMakeLists.txt to override PyTorch's conflicting `-std=c++14` flag.

## Agent Types

| Agent | Description | Speed | Requires |
|-------|-------------|-------|----------|
| `base_strategy_model` | Direct policy network (no search) | Fast | `blueprint.pt` |
| `searchbot` | Policy + MCTS rollouts | Slow (needs multi-core) | `blueprint.pt` |
| `cicero` | Full Cicero (policy + search + dialogue LM) | Very slow | All models |
| `diplodocus_high` | Diplodocus RL agent | Slow | `diplodocus_high_rl_policy.ckpt` |

## Game Output

The game output is a JSON file containing the full game state for each phase. It can be visualized using the tools in `fairdiplomacy_external/`.

## Model Files License

Model weights are licensed under [CC-BY-NC 4.0](https://creativecommons.org/licenses/by-nc/4.0/) — **non-commercial use only**.

Password for model files: `dbEmG*yo@fuWzb79cx_pN7.TRm4cqk`
