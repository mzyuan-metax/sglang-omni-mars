# sglang-omni-mars

[English](README.md)

## 1. 概述

SGLang-Omni 是面向 omni、语音与 TTS 模型的多阶段（multi-stage）服务运行时：生成过程被拆解为预处理、编码器、自回归引擎、talker、解码器、声码器等异构 stage，由运行时负责 pipeline 拓扑、stage 生命周期与 stage 间传输。

它提供 OpenAI 兼容服务面（多模态对话、`/v1/audio/speech`、`/v1/audio/transcriptions`、`/v1/realtime` 等），并在适用处组合 SGLang 完成高性能自回归调度。本仓库将其移植到 Mars HTHPCC 平台。

> 上游源：[sgl-project/sglang-omni](https://github.com/sgl-project/sglang-omni)（Apache-2.0）。
> 版本线与发布标识（含 SDK 版本）见 [AGENTS.md](AGENTS.md) 与 tags。

### 版本与分支

| 分支 | 版本 | 特性要点 |
|---|---|---|
| `main` | 0.3.0 | 当前版本线：多阶段运行时 + TTS-as-a-tool + SPG 拓扑 |
| `0.3.0` | 0.3.0 | 与 main 同内容（版本分支） |

## 2. 特性

**支持**：

1. 多阶段 omni/语音/TTS 服务运行时（pipeline 拓扑、stage 调度、stage 间 relay）；
2. OpenAI 兼容 API：多模态 chat、语音生成（batch/streaming/voice clone）、转录、实时对话；
3. relay 数据面：shared-memory / NCCL（经 torch.distributed 兼容面）/ CUDA IPC；NIXL 与 Mooncake 后端为可选 extra（`relay-cuda13`，缺失时自动休眠）；
4. 纯 Python wheel（setuptools），随主机 sglang-mars 栈离线安装；
5. 模型族覆盖与上游一致（Qwen3-Omni、Qwen3-TTS/ASR、MiniCPM-o、Higgs Audio、MOSS-TTS、Fish Audio、MiniMax Music、Ming-Omni 等；逐模型真机验证状态见 AGENTS.md）。

**不支持 / 已知限制**（详见 AGENTS.md）：

1. Apple Silicon（MLX/MPS）与 Voxt 桌面组件不在本移植范围（已从树中移除/不打包）；
2. NIXL / Mooncake relay 传输未启用（CUDA-13 专用 wheel，平台不适用）；
3. 部分依赖 pin（flashinfer、torchaudio、torchcodec 等）与 Mars 栈版本存在差距，相关模型路径需真机逐一定性（AGENTS.md §7）。

## 3. 功能

核心能力：多阶段 omni/语音/TTS 推理服务（OpenAI 兼容服务面）；stage 间传输（shm/NCCL/CUDA-IPC）；模型族注册与配置解析。

**测试覆盖**（真机验证；四态清单在 [mars/reports/](mars/reports/)、逐项明细在 [AGENTS.md](AGENTS.md) §6、经 [mars/tests/run_all.sh](mars/tests/run_all.sh) 可复现）：

1. 服务 API（门禁探测面）：包导入 + 版本载体与 CLI 挂载 **2/2 = 100%**；完整端点矩阵待深挖（⏳，不计入分母）——真机暂无 sglang-omni 系模型（serve-smoke 定界见 [mars/reports/service-api-coverage.md](mars/reports/service-api-coverage.md)）；
2. 算子：本仓无独立算子类目（运行时编排 sglang 引擎；内核覆盖在主机 sglang-mars 栈）。

## 4. 提示词

```text
Port SGLang-Omni to Mars HTHPCC.
Build: pure-Python wheel (pip install --no-build-isolation .).
Verify: bash mars/tests/run_all.sh  (env + CLI + optional serve smoke)
```

完整提示词与约束：[mars/QUICK_START.md](mars/QUICK_START.md)。

## 5. 编译

前置条件：Mars HTHPCC 栈（SDK + torch + sglang-mars 主机 wheel）就绪的 Python 3.12 环境；纯 Python 包，无设备端编译。

```bash
pip install --no-build-isolation .        # 或：python -m build --wheel
```

1. 主机栈时代匹配（硬约束）：0.3.0 线配 sglang-mars 1.0.0；
2. 完整构建环境与离线依赖轮清单：[mars/QUICK_START.md](mars/QUICK_START.md) §1 + AGENTS.md §4。

## 6. 验证

```bash
bash mars/tests/run_all.sh
```

测试条件：Mars GPU 真机 + 主机栈 wheel 在位；逐项测试数据在 [AGENTS.md](AGENTS.md) §6、细节见 [mars/QUICK_START.md](mars/QUICK_START.md) §2。

## 7. 运行 Demo

```bash
sgl-omni serve --model-path <sglang-omni-model> --port 30000
curl http://127.0.0.1:30000/health
```

1. 模型须为注册的 sglang-omni 族（fish_realtime / streaming_cascade / higgs_tts / ming_omni / minicpm_o / fun_cosyvoice3 ...）；vllm-omni 谱系模型不可解析（定界见 [mars/reports/service-api-coverage.md](mars/reports/service-api-coverage.md)）；
2. Demo 案例：上游 `examples/` 与 `docs/`（cookbook）中的 TTS/ASR/omni 服务示例；
3. 本包为服务运行时、无独立算子库（编译算子由主机栈 hcoplib 提供）。

## 8. Requirements

1. 硬件：Mars GPU（serve smoke；契约套件可无 GPU 运行）；
2. 软件底线：HTHPCC SDK ≥ 3.10.2.6；Python 3.12；主机 sglang-mars 1.0.0（时代匹配）；
3. 关键依赖：

| 依赖 | 版本 | 说明 |
|---|---|---|
| sglang（主机） | 1.0.0+mars | 时代匹配的主机栈 |
| torch | 2.13.0+mars | 经主机栈 |
| torchaudio | 2.4.1+mars | 运行时库链需 `${HPCC_PATH}/htgpu_llvm/lib` 入 LD_LIBRARY_PATH |

依赖清单：[mars/QUICK_START.md](mars/QUICK_START.md) §1（pin 策略见 AGENTS.md §4–§5）。

## 9. Release 情况

1. 已发布 tag：`v0.3.0` + GitHub Release（纯 Python wheel 附件）；Releases 页：https://github.com/mzyuan-metax/sglang-omni-mars/releases；
2. 许可：Apache-2.0（上游 sglang-omni）；若对您的研究有帮助，请引用原始工作（bibtex 见 [CITATION.cff](CITATION.cff)）。

## 10. 免责声明

本仓库代码基于上游开源项目适配修改，仅供研究测试使用。运行产生的任何系统异常、GPU 硬件损坏、数据丢失等风险，均由使用者自行承担，仓库维护者不承担相关责任。使用即表示同意本声明。联系邮箱：labelnet@foxmail.com。

The code in this repository is adapted from upstream open-source projects for research and testing only. Users shall bear all risks including system exceptions, GPU hardware damage, data loss, etc. The maintainers are not liable for any damages. By using this code, you agree to this disclaimer. Contact: labelnet@foxmail.com.
