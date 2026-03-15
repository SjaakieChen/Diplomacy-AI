# Cicero setup notes

The upstream repository was cloned to:

- `/workspace/diplomacy_cicero`

The working Python environment was created with Miniforge at:

- `~/miniforge3`
- env name: `diplomacy_cicero`

## What was installed

This setup follows the repo README and CircleCI config as closely as possible, with a few CPU-only adjustments:

- Python 3.7 conda env
- CPU-only PyTorch 1.7.1
- protobuf 3.19.1
- pybind11
- go
- repo Python requirements
- `nest` from the bundled postman submodule
- generated protobuf config files
- built `fairdiplomacy/pydipcc*.so`
- downloaded and decrypted the minimal model needed for the easiest self-play demo:
  - `/workspace/diplomacy_cicero/models/blueprint.pt`

## Simplest working demo

From the workspace root:

```bash
./run_cicero_demo.sh
```

That runs a short 6-turn shared-agent self-play match using the `base_strategy_model` blueprint agent and writes the game JSON to:

- `/workspace/diplomacy_cicero/outputs/demo_base_strategy_selfplay.json`

You can change the turn limit or output path:

```bash
./run_cicero_demo.sh 12
./run_cicero_demo.sh 12 /workspace/diplomacy_cicero/outputs/demo_12_turns.json
```

## Equivalent manual command

```bash
source "$HOME/miniforge3/etc/profile.d/conda.sh"
conda activate diplomacy_cicero
export PYTHONPATH=/workspace/diplomacy_cicero
export LD_LIBRARY_PATH="$CONDA_PREFIX/lib:${LD_LIBRARY_PATH:-}"
cd /workspace/diplomacy_cicero
python run.py \
  --adhoc \
  --cfg conf/c01_ag_cmp/cmp.prototxt \
  Iagent_one=agents/base_strategy_model.prototxt \
  use_shared_agent=1 \
  power_one=TURKEY \
  max_turns=6 \
  out=/workspace/diplomacy_cicero/outputs/demo_base_strategy_selfplay.json
```

## Notes

- `run.py` works.
- The short self-play demo completed successfully on CPU.
- The `make dipcc` target still reports failures for optional profiling executables, but the required Python extension `pydipcc` built correctly and imports successfully.
- There is a non-fatal `RequestsDependencyWarning` from the old pinned stack.
