# sglang-omni-mars

## 概述

SGLang-Omni 是一个面向 omni、语音与 TTS 模型的多阶段（multi-stage）服务运行时：
生成过程被拆解为预处理、编码器、自回归引擎、talker、解码器、声码器等异构 stage，
由运行时负责 pipeline 拓扑、stage 生命周期、stage 间传输与 OpenAI 兼容服务面
（多模态对话、`/v1/audio/speech`、`/v1/audio/transcriptions`、`/v1/realtime` 等），
并在适用处组合 SGLang 完成高性能自回归调度。本仓库将其移植到 Mars HTHPCC 平台。

> 上游源：[sgl-project/sglang-omni](https://github.com/sgl-project/sglang-omni)（Apache-2.0）。
> **Mars 版本**：`sglang-omni0.3.0-hpcc3.10.2.6`——本仓发布版本标识；
> 其余版本线信息见 tags 与 [AGENTS.md](AGENTS.md)。

## 特性

**支持**：
- 多阶段 omni/语音/TTS 服务运行时（pipeline 拓扑、stage 调度、stage 间 relay）
- OpenAI 兼容 API：多模态 chat、语音生成（batch/streaming/voice clone）、转录、实时对话
- relay 数据面：shared-memory / NCCL（经 torch.distributed 兼容面）/ CUDA IPC；
  NIXL 与 Mooncake 后端为可选 extra（`relay-cuda13`，缺失时自动休眠）
- 纯 Python wheel（setuptools），随主机 sglang-mars 栈离线安装
- 模型族覆盖与上游一致（Qwen3-Omni、Qwen3-TTS/ASR、MiniCPM-o、Higgs Audio、
  MOSS-TTS、Fish Audio、MiniMax Music、Ming-Omni 等；逐模型真机验证状态见 AGENTS.md）

**不支持 / 已知限制**：
- Apple Silicon（MLX/MPS）与 Voxt 桌面组件不在本移植范围（已从树中移除/不打包）
- NIXL / Mooncake relay 传输未启用（CUDA-13 专用 wheel，平台不适用）
- 部分依赖 pin（flashinfer、torchaudio、torchcodec 等）与 Mars 栈版本存在差距，
  相关模型路径需真机逐一定性（见 AGENTS.md §7）

**分支与版本特性**：

| 分支 | 版本 | 特性要点 |
|---|---|---|
| `main` | 0.3.0 | 当前版本线：多阶段运行时 + TTS-as-a-tool + SPG 拓扑 |
| `0.3.0` | 0.3.0 | 与 main 同内容（版本分支） |

## 编译

前置条件：Mars HTHPCC 栈（SDK + torch + sglang-mars 主机 wheel）就绪的 Python 3.12 环境；
纯 Python 包，无设备端编译。

```bash
pip install --no-build-isolation .
```

完整构建环境、离线依赖轮与实机注意事项见 [AGENTS.md](AGENTS.md)。

## 验证

```bash
python -c "import sglang_omni; print(sglang_omni.__version__)"
pytest tests/ -m "not accelerator and not multi_gpu and not benchmark"
```

测试条件：Mars GPU 真机 + 主机栈 wheel 在位；逐项测试数据在 [AGENTS.md](AGENTS.md) §6。

## 运行

```bash
sgl-omni serve --model-path <model> --port 30000
```

- Demo 案例：上游 `examples/` 与 `docs/`（cookbook）中的 TTS/ASR/omni 服务示例
- 模型：以上游模型族为准，真机验证覆盖见 AGENTS.md §6
- 算子性能：本包为服务运行时，无独立算子库（编译算子由主机栈 hcoplib 提供）

## Release 情况

各版本以 tag 发布，预编译 wheel 见附件；见 [Releases](../../releases) 页。
许可与引用：见 [LICENSE](LICENSE)（Apache-2.0）；若对您的研究有帮助，请引用原始工作
（bibtex 见 [CITATION.cff](CITATION.cff)）。

## Disclaimer / 免责声明

本仓库代码基于上游开源项目适配修改，仅供研究测试使用。运行产生的任何系统异常、GPU 硬件损坏、数据丢失等风险，均由使用者自行承担，仓库维护者不承担相关责任。使用即表示同意本声明。联系邮箱：labelnet@foxmail.com。

The code in this repository is adapted from upstream open-source projects for research and testing only. Users shall bear all risks including system exceptions, GPU hardware damage, data loss, etc. The maintainers are not liable for any damages. By using this code, you agree to this disclaimer. Contact: labelnet@foxmail.com.