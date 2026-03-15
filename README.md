# Diplomacy AI - Cicero Agent Simulation

This project sets up Facebook Research's [Diplomacy Cicero](https://github.com/facebookresearch/diplomacy_cicero) environment so AI agents can play the board game Diplomacy against each other.

Diplomacy is a strategic board game set in 1914 Europe where seven Great Powers (Austria-Hungary, England, France, Germany, Italy, Russia, and Turkey) compete to control supply centers across the map.

## Quick Start

### 1. Run the setup script (first time only)

```bash
bash setup.sh
```

This installs all dependencies (Miniconda, Python 3.7, PyTorch, C++ components) and downloads the baseline AI model (~280MB).

### 2. Activate the environment

```bash
eval "$($HOME/miniconda3/bin/conda shell.bash hook)"
conda activate diplomacy
```

### 3. Run an AI vs AI game

```bash
bash run_game.sh
```

This runs a full game of Diplomacy with the base strategy model playing all 7 powers. The game runs on CPU and typically completes in under 30 seconds.

## Game Runner Options

```bash
# See all options
bash run_game.sh --help

# Pick which power is agent_one and set a random seed
bash run_game.sh --power FRANCE --seed 42

# Use shared agent mode (less memory)
bash run_game.sh --shared --power GERMANY

# Use the search-based agent (stronger but slower, needs more model files)
bash run_game.sh --agent1 agents/searchbot --agent6 agents/base_strategy_model --power RUSSIA
```

### Available Powers

`AUSTRIA`, `ENGLAND`, `FRANCE`, `GERMANY`, `ITALY`, `RUSSIA`, `TURKEY`

### Available Agents

| Agent | Config | Description |
|-------|--------|-------------|
| Base Strategy Model | `agents/base_strategy_model` | Fast imitation-learning baseline. Only needs `blueprint.pt` |
| SearchBot | `agents/searchbot` | Search-based agent with rollouts. Needs `blueprint.pt` |
| Diplodocus (High) | `agents/diplodocus_high` | RL-trained no-press agent (needs extra model files) |
| Diplodocus (Low) | `agents/diplodocus_low` | RL-trained no-press agent (needs extra model files) |
| Cicero | `agents/cicero` | Full agent with dialogue (needs all model files, ~50GB+) |

## Understanding the Output

When a game finishes, you'll see output like:

```
Scores: {'AUSTRIA': 5, 'ENGLAND': 1, 'FRANCE': 8, 'GERMANY': 5, 'ITALY': 7, 'RUSSIA': 8, 'TURKEY': 0}
Winner: NONE
```

- **Scores** show how many supply centers each power controls at game end
- A power with 0 SCs has been eliminated
- A power needs 18+ SCs (majority) to win outright
- Games end early if a power is eliminated or after 5 years of stalemate

Game replays are saved as JSON files in the experiment output directory (printed at the start of each run).

## Downloading All Model Files

To use the full Cicero agent or Diplodocus agents, download all models:

```bash
cd diplomacy_cicero
bash bin/download_model_files.sh 'dbEmG*yo@fuWzb79cx_pN7.TRm4cqk'
```

**Warning:** This downloads ~50GB+ of model files and requires significant time and disk space.

## Project Structure

```
/workspace/
  setup.sh              # One-time environment setup
  run_game.sh           # Game runner with options
  README.md             # This file
  diplomacy_cicero/     # The cloned Cicero repository
    run.py              # Main entry point
    conf/               # Configuration files
    fairdiplomacy/      # Core game logic and agents
    parlai_diplomacy/   # Language model integration
    models/             # Downloaded model checkpoints
    dipcc/              # C++ Diplomacy engine
```

## Requirements

- Ubuntu Linux (tested on 24.04)
- 16GB+ RAM recommended
- ~5GB disk space (minimal setup) or ~60GB (full models)
- No GPU required (CPU-only mode supported)

## References

- [Cicero Paper (Science 2022)](https://www.science.org/doi/10.1126/science.ade9097): "Human-Level Play in the Game of Diplomacy by Combining Language Models with Strategic Reasoning"
- [Diplodocus Paper (ICLR 2023)](https://arxiv.org/abs/2210.05492): "Mastering the Game of No-Press Diplomacy via Human-Regularized Reinforcement Learning and Planning"
