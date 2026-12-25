# AGENTS.md —— sglang-omni-mars

## 1. 仓库概述

- 项目：SGLang-Omni（多阶段 omni/语音/TTS 服务运行时）的 Mars HTHPCC 移植。
- 上游：[sgl-project/sglang-omni](https://github.com/sgl-project/sglang-omni) **v0.3.0**
  （官方 tag，commit `178efb5`；官方源码直移，无厂商 patch 树）。
- **Mars 版本标识**：`sglang-omni0.3.0-hpcc3.10.2.6`（wheel 本地版本段同此，
  载体：`sglang_omni/__init__.py` 的 `__version__`）。
- 目标栈：Mars HTHPCC（htcore 架构），SDK 3.10.2.6，Python 3.12。
- 分支布局：`main`（基线）+ `0.3.0`（版本分支）；孤儿单提交发布。
- wheel：纯 Python（`sglang_omni` 包），无设备端编译产物。

## 2. 迁移规则与工具

- 命名转换规则参照本地技能 `mars-hpcc-convert`（scan/apply/verify CLI 与规则表）。
- 本仓特殊性：上游为**官方中立源码**，全树厂商标识扫描仅 1 处子串误报
  （见 §5-1），无批量符号替换需求；移植工作量集中在依赖适配与发布规范。
- 发布规范（commit/README/Release/红线审计）一律按 `mars-hpcc-github` 技能执行。

## 3. 目录结构

| 目录 | 说明 |
|---|---|
| `sglang_omni/` | 运行时主包：pipeline/scheduling/relay/serve/models/platforms 等 |
| `sglang_omni/platforms/` | 平台适配层，包装 `sglang.srt.platforms`（Mars 上经 CUDA 兼容面解析，见 §7-4） |
| `sglang_omni/relay/` | stage 间传输后端：shm/nccl/cuda_ipc 保留；nixl/mooncake 可选休眠 |
| `sglang_omni/vendor/` | 对 flashinfer/sglang 上游模块的轻量包装（非第三方源码搬运） |
| `sglang_omni_router/` | Rust 路由组件（独立二进制，不随 wheel 打包，本移植不构建） |
| `sglang_omni_mlx/` | Apple Silicon MLX 后端（不随 wheel 打包；含 CI golden 数据，见 §5-1） |
| `tests/` `examples/` `benchmarks/` `playground/` `docs/` `docker/` | 上游测试与文档，原样保留 |
| `pyproject*.toml` | 主构建配置 + 各非 CUDA 后端变体（cpu/musa/npu/rocm/xpu，未使用） |

已从上游树移除：`.github/`（CI，零 CI 铁律）、`_secbot-gate.yml`、`Voxt/`
（macOS 桌面应用，53MB 含 third_party 预编译二进制，与 Mars Linux GPU 栈无关）、
上游 `AGENTS.md`/`CLAUDE.md`/`.claude/`（上游开发配置，由本文件取代）。

## 4. 构建指南

纯 Python 包，无编译器参与：

```bash
# 主机栈先就位（时代匹配，独立 venv）：
#   sglang-mars 1.0.0（sglang-1.0.0+mars3.10.2.6 wheel）、torch-mars、hcoplib、
#   transformers 5.19.0、cache-dit、openai 2.8.0 等离线 wheel
pip install --no-build-isolation .        # 或 python -m build --wheel
```

- **时代匹配硬约束**（vllm-omni 教训）：omni 版本线必须配套时代一致的 host sglang-mars。
  0.3.0 线配 sglang 1.0.0；`sglang==1.0.0` pin 由本地版本段 wheel 直接满足
  （PEP 440 `==` 忽略 local segment）。
- 依赖 pin 策略：上游 pin 原样保留（sglang-mars 先例），离线安装走显式 wheel 清单
  （`--no-index --find-links`），不做全量依赖解析。仅 2 处主动改动（见 §5-3）。
- 本地检查一律 `PYTHONDONTWRITEBYTECODE=1`；推送前核验文件数/pyc=0/红线=0（含二进制）。

## 5. 已知问题与规避

1. **红线扫描唯一命中为 base64 随机串**：`sglang_omni_mlx/native/ci/golden/sortformer-4spk-v2.1.json`
   第 580 行 base64 数据含子串 `Mxcc`——随机编码误报（与 ggml 十六进制表同类），
   不改 golden 数据；audit 时人工确认放行。`macaron`（cohere_asr_v2 模型结构术语）
   在 audit.sh 已知误报清单内。
2. **`pyproject.toml` 依赖改动 2 处**：
   - `nixl-cu13` / `mooncake-transfer-engine-cuda13` 从基础依赖移入可选 extra
     `relay-cuda13`——CUDA-13 专用二进制在 Mars 上结构性不可安装；relay 代码本就
     try/except 守护（`MOONCAKE_AVAILABLE` 等），缺失时休眠，核心服务不受影响。
   - `cache-dit==1.3.0` → `cache-dit>=1.3.0`——Mars wheelhouse 现有 1.5.0（纯 Python）。
3. **版本标识落位**：`sglang_omni/__init__.py` `__version__` 携带 local segment；
   该值仅被 FastAPI title 消费（已核查无版本比较逻辑），无副作用。
4. **推送卫生**：参照 vllm-omni-mars 首次推送被 `__pycache__` 污染的教训——
   本地测试/编译检查后核验无 pyc 混入再提交。

## 6. 验证状态

- [x] 真机探针：独立 venv（sglang-venv）`import sglang_omni`（0.3.0+sglang-omni0.3.0-hpcc3.10.2.6）
  + sglang 1.0.0+mars + torch 2.13+mars 导入全绿 + `sgl-omni --help` CLI 挂载
  （2026-12-25 runner env/cli 步 rc=0）。**环境链硬约束**：LD_LIBRARY_PATH 须含
  `${HPCC_PATH}/htgpu_llvm/lib`（libhtomp.so；模型注册表导入链 fish_realtime→
  streaming_cascade→speaker_transcription→torchaudio.compliance.kaldi 触发）。
- [ ] 生成循环 e2e：真机无 sglang-omni 族模型（omni030-e2e-model 属 vllm-omni 系，
  架构注册表不可解析——2026-12-25 serve 冒烟定界，非移植缺陷）；待取得族模型后
  重跑 serve 冒烟 + /v1/chat/completions（runner serve 步已就绪，SG_OMNI_MODEL 注入）。
- [ ] 单测：`pytest tests/ -m "not accelerator and not multi_gpu and not benchmark"`（待做）
- 一键 runner：`bash mars/tests/run_all.sh`（env/CLI/serve 冒烟 + teardown 释放 GPU；
  2026-12-25 真机终验 RESULT: ALL PASS，serve 记环境性 SKIP）。
- 验证门禁参照 vllm-omni-mars 0.30 线 SOP：探针全绿 + 生成循环 e2e 通过。

## 7. 已知限制 / 边界

1. **flashinfer 版本差距**：上游 pin `flashinfer_python[cu13]==0.7.4`；Mars 现有
   flashinfer-mars 线为 0.2.6 旧命名 wheel。`sglang_omni/vendor/flashinfer/norm.py`
   硬 import `flashinfer.norm`——真机阶段需确认模块在位性与 API 对齐，必要时降级
   相关路径。
2. **torchaudio==2.11.0 / torchcodec==0.17.0**：Mars 栈现有 torchaudio 2.4.1、
   torchcodec 0.6.0（torch2.13 线）。torchaudio 硬 import 位于 higgs_tts/ming_omni/
   minicpm_o/fun_cosyvoice3 等模型路径；torchcodec import 在 `preprocessing/video.py`
   与 `utils/audio.py`（函数内）。重采样有 `supports_torchaudio_resample()` 平台门控。
   逐模型定性后再定取舍。
3. **onnxruntime-gpu**（Smart Turn 模型 CUDAExecutionProvider）：Mars 侧以 CPU
   provider 或缺省路径兜底，真机定性。
4. **平台分派**：`sglang.srt` 平台解析在 Mars 上经 hcPyTorch torch.cuda 兼容面落到
   `CudaSRTPlatform` → omni 侧选中 `CUDAOmniPlatform`；按平台分派的模型会选中
   NVIDIA CUDA 融合层（有 native 兜底但未验证），覆盖矩阵逐模型定性
   （同 vllm-omni-mars 注意事项）。
5. **torch_memory_saver==0.0.10**：仅 LLaDA2-Uni/AuK offload 路径硬校验；代码内
   `None` 守护已就位，未装时相关 offload 功能休眠。
6. **Rust 路由组件不构建**：`sglang_omni_router`（Cargo）保留源码不发布二进制；
   服务面经 Python CLI 即可运行。
7. **relay 传输面**：NCCL 经 torch.distributed 兼容面（hccl 映射）；shm/cuda_ipc
   保留；nixl/mooncake 休眠（§5-2）。

## 8. 相关技能

- `mars-hpcc-github`：发布规范（本仓发布一律按其 SOP 与审计脚本执行）
- `mars-hpcc-sglang`：主机 sglang-mars 栈维护
- `mars-hpcc-vllm-omni`：omni 类插件移植与时代匹配/e2e 门禁经验参照
- `mars-hpcc-convert`：命名转换规则参照
- `mars-hpcc-offline-build`：离线真卡机部署 runbook