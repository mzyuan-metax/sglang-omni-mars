[中文版](README_CN.md)

# sglang-omni-mars

## 1. Overview

SGLang-Omni is a multi-stage serving runtime for omni, speech and TTS models:
generation is decomposed into heterogeneous stages (preprocessing, encoders,
autoregressive engine, talker, decoder, vocoder), with the runtime owning
pipeline topology, stage lifecycles and inter-stage transport.

It exposes an OpenAI-compatible service surface (multimodal chat,
`/v1/audio/speech`, `/v1/audio/transcriptions`, `/v1/realtime`, ...) and
composes SGLang for high-performance autoregressive scheduling where
applicable. This repository ports it to the Mars HTHPCC platform.

> Upstream source: [sgl-project/sglang-omni](https://github.com/sgl-project/sglang-omni) (Apache-2.0).
> Version line and release identifiers (incl. SDK version) live in
> [AGENTS.md](AGENTS.md) and tags.

### Versions

| Branch | Version | Highlights |
|---|---|---|
| `main` | 0.3.0 | Current line: multi-stage runtime + TTS-as-a-tool + SPG topology |
| `0.3.0` | 0.3.0 | Same content as main (version branch) |

## 2. Features

**Supported**:
1. Multi-stage omni/speech/TTS serving runtime (pipeline topology, stage
   scheduling, inter-stage relay);
2. OpenAI-compatible API: multimodal chat, speech generation (batch/streaming/
   voice clone), transcription, realtime conversation;
3. Relay data plane: shared-memory / NCCL (via torch.distributed compat) /
   CUDA IPC; NIXL and Mooncake backends as optional extra (`relay-cuda13`,
   dormant when absent);
4. Pure-Python wheel (setuptools), offline-installable with the host
   sglang-mars stack;
5. Model families match upstream (Qwen3-Omni, Qwen3-TTS/ASR, MiniCPM-o,
   Higgs Audio, MOSS-TTS, Fish Audio, MiniMax Music, Ming-Omni, ...;
   per-model real-machine verification status in AGENTS.md).

**Not supported / known limitations**:
1. Apple Silicon (MLX/MPS) and the Voxt desktop component are out of scope
   (removed from tree / not packaged);
2. NIXL / Mooncake relay transport not enabled (CUDA-13-only wheels,
   platform-inapplicable);
3. Some dependency pins (flashinfer, torchaudio, torchcodec, ...) differ from
   the Mars stack; affected model paths need per-model real-machine triage
   (AGENTS.md §7).

## 3. Functionality

Core capabilities: multi-stage omni/speech/TTS inference serving with an
OpenAI-compatible surface; stage transport over shm/NCCL/CUDA-IPC;
model-family registry with config resolution.

**Test coverage** (real-machine verified; four-state list in
[mars/reports/](mars/reports/), itemized in [AGENTS.md](AGENTS.md) §6,
reproducible via [mars/tests/run_all.sh](mars/tests/run_all.sh)):

1. Service API (gate-probed surface): package import + version carrier and
   CLI mount **2/2 = 100%**; the full endpoint matrix is pending-deep-dive
   (⏳, excluded from denominator) because no sglang-omni-family model exists
   on the real machine yet (serve-smoke bounding in
   [mars/reports/service-api-coverage.md](mars/reports/service-api-coverage.md)).
2. Operators: not a separate category for this repo (runtime orchestrates
   sglang engines; kernel coverage lives in the host sglang-mars stack).

## 4. Prompt

```text
Port SGLang-Omni to Mars HTHPCC.
Build: pure-Python wheel (pip install --no-build-isolation .).
Verify: bash mars/tests/run_all.sh  (env + CLI + optional serve smoke)
```

Full prompt and constraints: [mars/QUICK_START.md](mars/QUICK_START.md).

## 5. Build

```bash
pip install --no-build-isolation .        # or: python -m build --wheel
```

Host-stack era match (hard constraint): the 0.3.0 line pairs with
sglang-mars 1.0.0. Full environment and offline wheel list:
[mars/QUICK_START.md](mars/QUICK_START.md) §1 + AGENTS.md §4.

## 6. Verify

```bash
bash mars/tests/run_all.sh
```

Details: [mars/QUICK_START.md](mars/QUICK_START.md) §2.

## 7. Run (Demo)

```bash
sgl-omni serve --model-path <sglang-omni-model> --port 30000
curl http://127.0.0.1:30000/health
```

Model must be of a registered sglang-omni family (fish_realtime /
streaming_cascade / higgs_tts / ming_omni / minicpm_o / fun_cosyvoice3 ...);
vllm-omni-lineage models do not resolve (bounding documented in
[mars/reports/service-api-coverage.md](mars/reports/service-api-coverage.md)).

## 8. Requirements

1. Hardware: Mars GPU (serve smoke; contract suite runs GPU-free);
2. Software floor: HTHPCC SDK ≥ 3.10.2.6; Python 3.12; host sglang-mars 1.0.0
   (era match);
3. Key dependencies:

| Dependency | Version | Notes |
|---|---|---|
| sglang (host) | 1.0.0+mars | era-matched host stack |
| torch | 2.13.0+mars | via host stack |
| torchaudio | 2.4.1+mars | runtime lib chain needs `${HPCC_PATH}/htgpu_llvm/lib` on LD_LIBRARY_PATH |

Dependency file: [mars/QUICK_START.md](mars/QUICK_START.md) §1 (pin strategy
in AGENTS.md §4–§5).

## 9. Release

1. Tag `v0.3.0` + GitHub Release (pure-Python wheel); Releases page:
   https://github.com/mzyuan-metax/sglang-omni-mars/releases;
2. License: Apache-2.0 (upstream sglang-omni).

## Disclaimer

本仓库代码基于上游开源项目适配修改，仅供研究测试使用。运行产生的任何系统异常、GPU 硬件损坏、数据丢失等风险，均由使用者自行承担，仓库维护者不承担相关责任。使用即表示同意本声明。联系邮箱：labelnet@foxmail.com。

The code in this repository is adapted from upstream open-source projects for research and testing only. Users shall bear all risks including system exceptions, GPU hardware damage, data loss, etc. The maintainers are not liable for any damages. By using this code, you agree to this disclaimer. Contact: labelnet@foxmail.com.
