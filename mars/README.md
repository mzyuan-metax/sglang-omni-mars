# mars/ 目录说明 — sglang-omni-mars

移植新增文件总目录（上游源码树结构不动，只增不改；wheel 纯 Python 无设备产物）。
维护本目录所依赖的技能：`mars-hpcc-github`（目录/测试/发布规范）、
`mars-hpcc-sglang`（主机 sglang-mars 栈）、`mars-hpcc-vllm-omni`（omni 类插件
时代匹配/e2e 门禁参照）。（技能仅名字，不随仓推送。）

| 路径 | 用途 |
|---|---|
| `README.md` | 本文件（目录总说明） |
| `QUICK_START.md` | 详细构建/验证/运行步骤（根 README 三节只留代码块） |
| `ENV.md` | 真机环境快照（无 IP/凭据） |
| `reports/` | 五类覆盖清单（service-api-coverage，四态口径 + serve 冒烟定界） |
| `tests/` | 功能测试代码（runner：`run_all.sh` env/CLI/serve 冒烟 + teardown） |

与仓库根目录的分工：根 `README.md` / `README_CN.md` = 对外门面（十节）；
根 `AGENTS.md` = 约束/踩坑/验证数据全载体（§5 已知问题、§6 验证状态、§7 边界）；
本目录 = 可复现测试 + 覆盖率清单。
