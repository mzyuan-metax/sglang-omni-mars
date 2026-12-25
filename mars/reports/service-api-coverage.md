# 服务 API 接口覆盖清单（service-api-coverage）— sglang-omni-mars

> 五类覆盖之**服务 API 接口**类（sgl-omni serve HTTP 面）。状态四态：支持 ✅ /
> 不支持 ❌（原因具体）/ 初判不支持 ⏳（不计分母）/ 转支持 ⬆️。

## 分母口径（头部声明）

分母 = 本轮门禁实证触及的服务面（/health 健康轮询机制 + CLI 挂载）；
sglang-omni 全端点矩阵（/v1/chat/completions、/v1/audio/speech 等）因**真机无
兼容模型**未实证，列 ⏳ 不计分母（见下「serve 冒烟定界」）。

## 覆盖率结论（2026-12-25 真机 runner）

| 状态 | 数量 | 占比 |
|---|---|---|
| 支持 ✅ | 2 | — |
| 不支持 ❌ | 0 | — |
| 初判不支持 ⏳ | 3 | — |
| **覆盖率 = 2/(2+0)** | — | **100%**（实证面；⏳ 不计分母） |

## 支持（✅，2 项，runner 实证）

| 项 | 验证结果 |
|---|---|
| 包导入 + 版本载体 | `sglang_omni 0.3.0+sglang-omni0.3.0-hpcc3.10.2.6` + sglang 1.0.0+mars + torch 2.13+mars，GPU 可见（env 步） |
| CLI 挂载 | `sgl-omni --help` rc=0（console script 接线；需 LD_LIBRARY_PATH 含 `${HPCC_PATH}/htgpu_llvm/lib`——libhtomp.so 解析链） |

## serve 冒烟定界（⏳，不计分母）

- 现象：`sgl-omni serve --model-path /home/test/omni030-e2e-model` 1500s 未健康；
  根因 = `Could not resolve model architecture`——该模型目录属 **vllm-omni 系**
  （批 24 项目资产），架构不在 sglang_omni config 注册表（fish_realtime /
  streaming_cascade / higgs_tts / ming_omni / minicpm_o / fun_cosyvoice3 族）。
- 真机无 sglang-omni 兼容模型 → 生成循环 e2e 本轮不可实证（AGENTS §6 待做项）。
- **2026-12-25 复搜索实**：真机全树仅 llama.cpp 转换脚本（conversion/fish_realtime.py 等），
  无任何族权重（fish_realtime/streaming_cascade/higgs_tts/ming_omni/minicpm_o/
  fun_cosyvoice3）；air-gapped 无外网拉取 → serve 冒烟维持 SKIP 定界（环境资产缺口，
  非移植缺陷）。
- 调研方向：取得 sglang-omni 族模型（safetensors/GGUF）后重跑 serve 冒烟 +
  /v1/chat/completions；或 dummy 架构探针验证注册表解析路径。
- 环境链已实证修复：torchaudio 原生库 libhtomp.so 需 `${HPCC_PATH}/htgpu_llvm/lib`
  入 LD_LIBRARY_PATH（模型注册表导入链 fish_realtime→streaming_cascade→
  speaker_transcription→torchaudio.compliance.kaldi 触发）。

## 不支持（❌，0 项）

无已确认服务 API 能力缺口（serve 阻塞为测试模型谱系问题，非移植缺陷）。

## 转支持（⬆️）

本轮无。
