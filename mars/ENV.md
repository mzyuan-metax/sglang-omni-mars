# ENV — 真机环境快照 — sglang-omni-mars

> 真卡机环境事实口径（无 IP/凭据）。复现对照此文件；约束与过程见根目录
> AGENTS.md §5–§7。

| 项 | 值 |
|---|---|
| GPU | Mars GPU（本活动 GPU1；serve 前 CUDA_VISIBLE_DEVICES pin） |
| SDK | HTHPCC SDK 3.10.2.6（`/opt/hpcc`） |
| venv | `/home/test/sglang-venv`（sglang_omni 0.3.0+hpcc + sglang 1.0.0+mars + torch 2.13.0+mars + torchaudio 2.4.1+mars） |
| 主机栈时代匹配 | 0.3.0 线 ↔ sglang-mars 1.0.0（硬约束，vllm-omni 教训） |
| 模型供给 | sglang-omni 族模型（fish_realtime/streaming_cascade/higgs_tts/ming_omni/minicpm_o/fun_cosyvoice3）；真机现无（serve 冒烟 ⏳ 定界见 reports） |
| GPU 锁 | `flock -w 7200 ~/.gpu-test.lock`（runner 内置） |
| 资源纪律 | 测毕精确 kill serve（禁 pkill -f），ht-smi 复核释放 |

## 关键环境变量

```bash
export HPCC_PATH=/opt/hpcc
export LD_LIBRARY_PATH=$HPCC_PATH/ompi/lib:$HPCC_PATH/lib64:$HPCC_PATH/lib:$HPCC_PATH/htgpu_llvm/lib
#   ↑ htgpu_llvm/lib 必需（libhtomp.so；模型注册表导入链经 torchaudio 触发）
export CUDA_VISIBLE_DEVICES=<free>
```
