# QUICK_START — sglang-omni-mars

> 根目录 README「编译/验证/运行」三节只留可复制代码块；详细步骤与注意事项
> 统一在此。环境口径见 [ENV.md](ENV.md)；约束与踩坑见根目录 AGENTS.md §5–§7。

## 1. 构建（纯 Python wheel）

```bash
# 主机栈时代匹配（0.3.0 线配 sglang-mars 1.0.0）：
pip install --no-index --find-links <wheelhouse> --no-build-isolation .
# 或产 wheel：
python -m build --wheel     # → sglang_omni-0.3.0+sglang.omni0.3.0.hpcc3.10.2.6-py3-none-any.whl
```

依赖 pin 策略：上游 pin 原样；nixl/mooncake 移入可选 extra `relay-cuda13`
（CUDA-13 专用二进制 Mars 不可安装，relay 代码 try/except 守护休眠）；
`cache-dit>=1.3.0`（wheelhouse 1.5.0）。

## 2. 验证（功能测试闭环）

```bash
bash mars/tests/run_all.sh                      # env + CLI + serve 冒烟（可选模型）
SG_OMNI_SKIP_SERVE=1 bash mars/tests/run_all.sh # 仅契约套件（无兼容模型时）
SG_OMNI_MODEL=/path/to/sglang-omni-model bash mars/tests/run_all.sh
```

- 步骤：env 探针（sglang_omni/sglang/torch 导入 + GPU）→ CLI（sgl-omni --help）→
  serve 冒烟（/health 轮询，模型加载上限 SG_OMNI_SERVE_TIMEOUT，超时记 SKIP 不失败）→
  teardown（精确 kill，ht-smi 复核释放；trap 保障）。
- **环境链硬约束**：LD_LIBRARY_PATH 须含 `${HPCC_PATH}/htgpu_llvm/lib`
  （libhtomp.so；模型注册表导入链经 torchaudio 触发）。
- serve 冒烟需 sglang-omni 族模型（fish_realtime/streaming_cascade/higgs_tts/
  ming_omni/minicpm_o/fun_cosyvoice3）；vllm-omni 系模型架构不可解析（定界见
  [../reports/service-api-coverage.md](../reports/service-api-coverage.md)）。

## 3. 运行（服务）

```bash
sgl-omni serve --model-path <sglang-omni-model> --port 30000
curl http://127.0.0.1:30000/health
```
