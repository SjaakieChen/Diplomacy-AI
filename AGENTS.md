# AGENTS.md

## Cursor Cloud specific instructions

### Environment overview

This repository wraps [facebookresearch/diplomacy_cicero](https://github.com/facebookresearch/diplomacy_cicero) as a git submodule at `diplomacy_cicero/`. The core product is an AI system for the board game Diplomacy, combining strategic planning (Monte Carlo Tree Search) with language models for negotiation.

### Runtime prerequisites

- **Conda env**: `diplomacy_cicero` (Python 3.7) at `/home/ubuntu/miniconda3/envs/diplomacy_cicero`
- **Activate**: `export PATH="/home/ubuntu/miniconda3/envs/diplomacy_cicero/bin:$PATH"`
- **Critical**: Always set `LD_PRELOAD=/usr/lib/x86_64-linux-gnu/libstdc++.so.6` before running any Python command that imports `pydipcc` or `rela`. The system's `libglog` requires `GLIBCXX_3.4.32` which is not in conda's bundled libstdc++.
- **Compilers**: Use `CC=gcc-9 CXX=g++-9` for all C++ builds (nest, pydipcc, rela). The newer system GCC (14) has incompatible pybind11 headers.

### Key commands

All commands should be run from `/workspace/diplomacy_cicero` with the conda env active and `LD_PRELOAD` set.

| Task | Command |
|------|---------|
| Run game (1 turn) | `python run.py --adhoc --cfg conf/c01_ag_cmp/cmp.prototxt max_turns=1 max_year=1902 use_shared_agent=1` |
| Run full game | `python run.py --adhoc --cfg conf/c01_ag_cmp/cmp.prototxt use_shared_agent=1` |
| Unit tests | `python -m pytest unit_tests/test_pydipcc.py -v` |
| C++ tests | `./build/selfplay/prioritized_replay_test` |
| Lint (black) | `black --check .` |
| Compile protos | `protoc conf/*.proto --python_out ./ --mypy_out ./ && python heyhi/bin/patch_protos.py conf/*pb2.py` |

### Build artifacts location

- `fairdiplomacy/pydipcc.*.so` — C++ Diplomacy game engine Python bindings
- `fairdiplomacy/selfplay/rela.*.so` — Reinforcement learning replay buffer module
- `models/blueprint.pt` — Pre-trained base strategy model (282 MB)

### Known gotchas

- The `postman` Python package (full gRPC-based RPC) is only needed for distributed selfplay; `nest` alone suffices for agent comparison and basic game simulation.
- PyTorch 1.7.1's CMake config injects `-std=c++14` which overrides target `CXX_STANDARD 17`. The selfplay CMakeLists.txt has been patched with `target_compile_options(... PRIVATE -std=c++17)` to fix this.
- The dipcc profiling binaries need `${PYTHON_LIBRARIES}` linked; this fix is applied in `dipcc/CMakeLists.txt`.
- conda's linker at `compiler_compat/ld` must be symlinked to `/usr/bin/ld` on Ubuntu 24.04 or linking will fail.
- Game runs (~6 min for 1 turn with searchbot) write results to `~/diplomacy_experiments/`.
