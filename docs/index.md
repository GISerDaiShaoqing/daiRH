# DaiRH — RStudio LLM Agent 对话助手

![daiRH logo](reference/figures/logo.png)

| 项目    | 信息                                                         |
|:--------|:-------------------------------------------------------------|
| 作者    | Shaoqing Dai                                                 |
| 主页    | <https://gisersqdai.top/mycv/>                               |
| GitHub  | [@GISerDaiShaoqing](https://github.com/GISerDaiShaoqing)     |
| E-mail  | <dsq1993qingge@163.com>                                      |
| ORCID   | [0000-0003-0858-4728](https://orcid.org/0000-0003-0858-4728) |
| License | MIT                                                          |

把一个能**读写文件、运行代码、查文档**的对话式编程 Agent 直接装进
RStudio 的 Viewer 面板。

- 任何 **OpenAI 兼容**端点都能接：Ollama（本机/局域网）、DeepSeek、智谱
  GLM、Kimi、OpenAI、自建网关都只是”填 `base_url` + 模型名”的事
- 0.12 起内置 [magpie](https://github.com/yetone/magpie)
  本地网关：provider 单选里多一行
  `magpie`，网关地址自动发现，各家模型一张 `provider/model` 清单
- 底层流水线：[ellmer](https://ellmer.tidyverse.org)（对话/工具调用）+
  [shinychat](https://posit-dev.github.io/shinychat/)（流式聊天气泡）+
  [callr](https://callr.r-lib.org)（子进程隔离执行）

## 安装

\
`# 方式一：源码直装（推荐；注意 Windows 下对本地目录用 type="source"，`\
`# win.binary 的打包-解包路线在部分机器上会报 unzip 错误）`\
[`install.packages`](https://rdrr.io/r/utils/install.packages.html)`(``"path/to/daiRH"``, repos ``=`` ``NULL``, type ``=`` ``"source"``)`\
\
`# 想装进系统库而不是用户库，加 lib 参数：`\
`# install.packages("path/to/daiRH",`\
`#                  repos = NULL, type = "source",`\
`#                  lib = .Library)`\
\
`# 方式二：命令行`\
`# "R.exe" --vanilla CMD INSTALL --no-multiarch path/to/daiRH`\
\
`# 方式三：devtools`\
`devtools``::`[`install`](https://devtools.r-lib.org/reference/install.html)`(``"path/to/daiRH"``)`

## 使用

装好后重启 R 一次（让 RStudio 扫描 Addin），然后：

1.  **Tools → Addins → DaiRH Chat**：在 Viewer 面板打开对话助手
2.  **Tools → Addins → DaiRH Settings**：配置 provider / 模型 / Key
3.  **（强烈建议绑快捷键）Tools → Addins → daiRH Send
    Selection**：选中代码后 一键直发面板讲解（Tools → Modify Keyboard
    Shortcuts 搜 daiRH 绑定）。
    面板里的”讲解选中代码”按钮走快照式上下文，快照只在控制台**运行真实代码**
    时刷新（空回车不保证触发）
4.  面板标题栏从左到右：**模式按钮**（构建 ⇄
    计划，当场热切换，见下文）、 **📝 变更
    N**（0.10：本会话文件变更账本徽章，N 随每次 create/edit/delete
    实时增长，点开逐条看时间/路径/增删行数/diff，见下文）、 **🧹
    清空对话**（= 开新会话：重置 Agent 会话与
    单轮硬预算，不重启面板子进程；后台模式下当前会话先存入历史抽屉、可随时
    找回）和 **⚙ 设置**（模型·工具数就显示在标题栏）；
    **输入框下方的状态栏**显示**工作时长**（干活时每秒活跳「工作中」，结束冻结
    为「本轮用时」）、本会话累计
    token（输入/输出）、上下文容量（最近一次 请求的**完整
    prompt**，含缓存命中部分——压缩时机就看它；占用过阈值
    （`compact_hint`，默认 70%）读数变警示色并提示压缩）与最近一次
    请求的 **tok/s**；右侧是 **思考强度**
    循环按钮（关/低/中/高，透传给网关的 `reasoning_effort`）与
    **压缩上下文** 按钮（长会话一键压缩，见下文）； 聊天区左上角 **🕘
    历史抽屉**（后台模式）：多会话列表/搜索/切换，
    重开面板自动续接最近一次会话；四个快捷按钮：
    - **解释当前文件** / **讲解选中代码** / **审查当前文件** / **R
      文档问答**

### Agent 能做什么（示例指令）

    帮我写个分析iris的脚本 analysis.R：按种花瓣长度分箱统计，然后运行验证

Agent 会：`list_files` 看项目 → `create_file` 写脚本 → `run_r_code`
子进程跑 → 报错时读 `stdout/error` 自我修正 → 输出结论。`edit_file`
是**唯一匹配的精确替换**，
失败会自动重读原文修正；成功后在聊天里渲染变更片段（- 删除 / +
新增）并跳转到文件。 画完图让 Agent 调
`show_plot`：图片直接作为工具结果进入对话——聊天里内联渲染、
随会话历史重放，支持视觉的模型还能看图继续分析；leaflet 等交互地图用
`show_html` 在 RStudio Viewer 打开。

### 控制台 CLI（claude-code 风格）

不想开面板？控制台里直接跑：

\
`daiRH``::`[`dairh_cli`](https://gisersqdai.top/daiRH/reference/dairh_cli.md)`(``)`

ASCII 大字启动横幅（带动画）→ `daiRH ❯`
提示符循环：任务直接敲，模型流式输出、
工具调用过程实时回显，每轮结束报”工具调用 N 步 / 预算”。 `/help`
看命令，`/clear` 开新会话，`/plan` `/build`
切换计划/构建模式（当场生效）， `/compact` 压缩上下文，`/tools`
列工具，`/changes` 看本会话文件变更账本， `/model <名>`
切主模型、`/effort <档>` 切推理力度（0.11，均当场重建会话），`/exit`
退出。 运行期间控制台被占用（同 gadget 模式）；硬预算/钩子/trace
与面板完全同一套 harness。

### 关闭助手（运行模式说明）

- **后台模式（`run_mode = "bg"`，默认）**：面板跑在独立子进程里，控制台随时可继续写代码。
  **关掉面板的那个标签页/浏览器页即可**——最后一个页面关闭后，子进程几秒内自动退出
  （控制台会出现一行带时间戳的 `DaiRH 面板子进程已退出`）。
  启动/重启面板全程有进度反馈（“正在启动…（3~15 秒）” → “已就绪（用时 X
  秒）”）。 残留进程（含控制台 Restart R 之后句柄失效的孤儿面板）用
  [`daiRH::dairh_panel_stop()`](https://gisersqdai.top/daiRH/reference/dairh_panel_stop.md)
  一键清掉——它会按启动时的 pid 登记回收孤儿，且只回收命令行带 callr
  脚本标记的面板进程， 不会误伤其他 R 进程。
- **经典模式（`run_mode = "gadget"`）**：阻塞式，关掉窗口即结束，控制台在打开期间忙碌属正常。

## 配置

配置持久化在：

\
[`file.path`](https://rdrr.io/r/base/file.path.html)`(``tools``::`[`R_user_dir`](https://rdrr.io/r/tools/userdir.html)`(``"daiRH"``, ``"config"``)``, ``"config.json"``)`

| 字段 | 说明 |
|----|----|
| `provider` | 五选（0.12 起）：`ollama`（走 `chat_ollama`）、`openai_compatible`（Chat Completions：DeepSeek/GLM/Kimi/任意兼容网关）、`openai`（Responses 协议，请求 `{base_url}/responses`）、`anthropic`（Messages 协议，请求 `{base_url}/messages`）、`magpie`（本地网关：走它的 OpenAI 兼容入口，地址自动发现）；也接受网关模板 id（`opencode-go-chat/messages/responses` 自动归一） |
| `base_url` | 如 `http://localhost:11434`（本机 Ollama）、`https://api.deepseek.com`；provider 为 `magpie` 时留空 = 自动发现（填 `auto` 同义） |
| `model` | 模型名；设置里可”列出模型”自动发现（网关不支持时回退预设内置清单） |
| `context_window` | 模型上下文窗口（tokens，状态栏”上下文容量”的分母；留空 = 未知，只显示占用） |
| `reasoning_effort` | 思考强度（0.7）：`minimal/low/medium/high` 透传给网关，空 = 不发送；状态栏「思考:」按钮可循环切换 |
| `mode` | 新会话默认模式（0.7）：`build`（全工具）或 `plan`（只读调研）；面板头部按钮可热切 |
| `api_key` / `api_key_env` | key 直填，或写环境变量名（如 `DAI_API_KEY`）；Ollama 可留空；magpie 留空 = 公开占位符 |
| `temperature` | 采样温度；**留空 = 不发送**（0.9——Responses 推理模型等拒收该字段，网关 400 实测） |
| `run_mode` | `bg`（默认，后台运行，不占控制台）或 `gadget`（经典模式，控制台同步占用） |
| `max_steps` | Agent 单轮工具调用步数：提示词约束 + **硬预算**（超出即拦截，新消息自动重置） |
| `allow_edit` / `allow_run` | 安全开关：关掉后 `edit_file/create_file` / `run_r_code` 不会注册给模型 |
| `restrict_paths` | 文件工具是否限制在项目目录内（默认开） |
| `system_prompt_extra` | 追加到系统提示的个性化要求 |
| `bg_image` | 面板背景图（本地路径或 http(s) URL；留空 = 内置夜樱） |
| `mascot` | 面板左侧吉祥物图（0.8；本地路径或 http(s) URL；留空 = 内置 DaiRH 娘）。用第三方插画请保留作者署名并自行确认授权 |
| `project_brief` | 项目概览（0.8，默认开）：新会话系统提示自动带 git 快照/目录树/工作区摘要；无 git 或空项目自动降级 |
| `compact_hint` | 压缩触发提示阈值（0.9；占用/窗口，默认 0.7，0 = 关；过阈值读数变警示色并提示一次） |
| `title_model` | 轻量模型起标题（0.9；留空 = 主模型；填便宜模型名省起标题的账，用量账本按它分账） |
| `compact_model` | 压缩摘要用的模型（0.12；留空 = 主模型；填轻量模型省额度——压缩是一次真实的模型请求，用量账本按模型分账） |
| `show_thinking` | 是否显示模型思考过程（0.9；默认开；关 = 面板不渲染折叠思考块，重开面板生效） |
| `trace` | 是否记录工具调用轨迹（[`dairh_trace()`](https://gisersqdai.top/daiRH/reference/dairh_trace.md) 查看；默认开） |
| `trace_dir` | 工具轨迹目录（留空 = 默认 cache 目录；0.5 起可配） |
| `tools_profile` | 工具脚本路径（启动时 source，注册自定义工具/钩子；后台模式必经通道） |
| `history` | 会话历史抽屉（仅后台面板）：多会话切换、重开面板自动续接最近会话（默认开） |
| `history_dir` | 会话历史存储目录（留空 = 默认用户数据目录；0.5 起可配） |
| `history_title` | LLM 给会话自动起标题（看前两轮对话，多一次调用；默认开） |
| `allow_subagent` | 是否注册 `delegate_task` 子代理委派工具（默认开；深度锁 1 层） |
| `subagent_max_steps` | 子代理单轮硬步数（默认 8） |
| `delegate_concurrency` / `delegate_wall_s` | 并行委派（0.11）：并发槽位（默认 4，本地模型吞吐会被并发摊薄）与单次 fan-out 墙钟上限（默认 600 秒，超时杀掉剩余子代理、按 failed 收账） |
| `swarm_max_rounds` | 蜂群复盘轮上限（0.14，默认 2）：`/swarm` 执行完允许模型再补一轮的次数，超限后汇总直接总结交付；保存后即时生效 |
| `run_r_session` | `run_r_code` 的 R 会话（0.13）：`sub`（默认，仅子代理常驻）/ `on`（主代理也常驻）/ `off`（每段代码新进程，0.12 及以前的行为）。常驻时对象与已加载的包跨调用保留，不必每段重写 [`library()`](https://rdrr.io/r/base/library.html)；工具参数 `reset = TRUE` 取干净会话；worker 空闲 10 分钟自动退出 |
| `image_results` | 图片进对话（0.11，默认开）：关 = 纯文本模型模式——show_plot 只回文本（给出文件路径），图片不进对话/存档；历史会话不做启动剥离（界面显示保留，模型侧可用手动工具清理）；保存后即时生效 |
| `delegate_model` | 子代理用模型（0.7）：留空 = 主模型；填轻量模型省额度（usage 日志 model 字段自动跟随） |
| `confirm` / `confirm_timeout` / `confirm_tools` | 变更前批准门（0.10，默认 off）：on = create/edit/delete/run 四类工具执行前弹批准卡等你点头；超时自动拒绝（默认 120 秒）；受门清单可含自定义工具 |
| `review` / `review_model` / `review_tools` | 工具参数 LLM 审查（0.12，**默认关**）：开了之后名单内工具（默认 `create_file / edit_file / delete_file / run_r_code`）执行前先把”工具名 + 参数”发给一个模型判一次，判危险就拦截、理由回给模型。`review_model` 留空 = 主模型（建议填轻量模型，需走 OpenAI 兼容入口：Ollama / OpenAI 兼容 / OpenAI / magpie）。每次多一次模型请求（10 秒上限），可能误拦；审查失败、超时、回话看不懂一律放行 |
| `delegate_provider` / `delegate_base_url` / `delegate_api_key_env` | 子代理跨网关接入面（0.10；留空 = 跟主网关）；第二把 key 只经环境变量名 |
| `title_provider` / `title_base_url` / `title_api_key_env` | 起标题跨网关接入面（0.10；留空 = 跟主网关）；用量 JSONL 带 `base_url` 列分账 |
| `compact_provider` / `compact_base_url` / `compact_api_key_env` | 压缩摘要跨网关接入面（0.12；留空 = 跟主网关） |

保存设置时，**工具与提示词类**字段当场换到运行中的会话上，不用重开面板（0.12）：
`image_results`、`allow_edit` /
`allow_run`、`restrict_paths`、`allow_subagent` /
`subagent_max_steps`、`max_steps`、`review`、`run_r_session`、`swarm_max_rounds`、
`system_prompt_extra`、`project_brief`。
模型、网关、思考强度、批准门、起标题/压缩用的模型等仍需重开面板；会话正在回复时
保存，全部设置都等重开面板后生效。

> **本地网关路线（推荐给”多家订阅、多把
> key”的用户）**：[magpie](https://github.com/yetone/magpie) 把各家 API
> key、订阅额度与本地模型池成一张 `provider/model` 清单，本机同时说
> OpenAI Chat / Responses / Anthropic Messages 三种协议。daiRH 0.12
> 起内置它——设置里 provider 选 `magpie` 即可，网关地址自动发现。其他任意
> “web → OpenAI 兼容” 网关 照旧能接：provider 选
> `OpenAI 兼容`、`base_url` 指过去即可，插件零改动。

**OpenCode Go 套餐接入**：设置里选 `opencode.go` 预设（自动填
`https://opencode.ai/inference/go/openai/v1` + `glm-5.3-flash`）， **API
key 自己填**（key 直填，或填环境变量名——想和 codex 完全同源就在 “API
Key” 框里填 `env:变量名`）。该网关走 OpenAI 兼容协议（实测
`/chat/completions` 可用；未提供 `GET /models`，故”列出模型”在此预设下
回退到内置模型清单，点选回填、手填仍然可用）。网关要求
`x-opencode-session` 会话头，插件已自动 生成（每个面板一次会话
ID，无需配置）。注意额度按”次”计：面板每次成功 回复消耗 1 次。若报
`401 Invalid credential`，去 opencode.ai 控制台核对 Go 计划的 API
key（网页登录 cookie 不是 key）。

**magpie 本地网关接入**（0.12）：设置里 provider 选
`magpie`，两格都可以留空—— `base_url` **留空 = 自动发现**（daiRH 去读
magpie 自己的配置：官方环境变量
`MAGPIE_ADDR`、配置里的端口、网关启动记录，依次都读不到才退回它的公开默认地址
`127.0.0.1:3425`；全程只读本地文件，不发网络请求），`API Key` **留空 =
公开 占位符**（在 magpie 里自建过网关 key
的，填自己的）。点”列出模型”即见全部 `provider/model` 清单（自动路由组
`auto/…` 也在其中），照常点选回填。不写死地址 是因为 magpie 的默认端口
3425 在 Windows 上常落进系统保留段、被迫改掉——daiRH
每次构造客户端时才解析，magpie
换端口后重开面板即生效。要指到另一台机器上的 magpie 时，`base_url`
填具体地址即为手动覆盖。安装与订阅添加见 [magpie
文档](https://usemagpie.ai/docs/start)。

想让 daiRH 出现在 magpie 的 **Agent 页**（在 magpie 里给 daiRH
选模型、按 agent 记账）：

\
`p`` ``<-`` ``daiRH``::`[`dairh_magpie_plugin`](https://gisersqdai.top/daiRH/reference/dairh_magpie_plugin.md)`(``)``    ``# 生成本机的 Agent 插件文件`\
[`cat`](https://rdrr.io/r/base/cat.html)`(`[`attr`](https://rdrr.io/r/base/attr.html)`(``p``, ``"command"``)``, ``"\n"``)``        ``# 复制到终端执行：magpie plugin add "<路径>"`

之后在 magpie 的 Agent 页给 daiRH 选模型，magpie 会把
`provider`、`model` 与 daiRH 专属的网关 key 写进 daiRH 的
config.json（在 magpie 里切回自己的模型或
断开时原样还原），重开面板生效；面板用的已安装 daiRH 需 ≥ 0.12。magpie
是 第三方项目（MIT 开源），与 daiRH 无关联；它把订阅额度池化给各个 agent
使用， 是否合规取决于各厂商的服务条款，请自行核对。

## 架构：daiRH 是一个真正的 harness

不只是聊天壳——每次工具调用都会经过统一的 harness 层：

    面板 UI ──► Agent 会话（dairh_new_agent）
                 ├─ ① 工具注册表：内置 13 工具 + dairh_register_tool() 注册的自定义工具
                 ├─ ② 工具包装器：pre/post 钩子 → 硬步数预算 → 执行 → trace 留痕
                 └─ ③ tools_profile 脚本：面板启动时自动 source（跨进程注册通道）

### 自定义工具

把项目特有的能力教给 Agent：

\
[`dairh_register_tool`](https://gisersqdai.top/daiRH/reference/dairh_register_tool.md)`(`\
`  ``"load_my_data"``,`\
`  ``function``(``path``)`` `[`paste0`](https://rdrr.io/r/base/paste.html)`(``"OK: 已加载 "``, ``path``)``,`\
`  ``"读取本项目约定的数据文件并返回结构摘要。数据不存在时返回 FAIL 开头的说明。"``,`\
`  arguments ``=`` `[`list`](https://rdrr.io/r/base/list.html)`(``path ``=`` ``ellmer``::`[`type_string`](https://ellmer.tidyverse.org/reference/type_boolean.html)`(``"数据文件路径"``, required ``=`` ``TRUE``)``)`\
`)`

### 钩子（拦截、改写参数与改写结果）

- `pre_tool`：`function(name, args)`，返回字符串即拦截本次调用（如禁止碰
  `.Renviron`）； 返回 `dairh_rewrite_args(new_args)`
  则**改写参数**后放行（改写动作记入 trace）
- `post_tool`：`function(name, args, result)`，返回字符串即替换工具结果（如脱敏）

\
[`dairh_add_hook`](https://gisersqdai.top/daiRH/reference/dairh_add_hook.md)`(``"pre_tool"``, ``function``(``name``, ``args``)`` ``{`\
`  ``if`` ``(``name`` `[`%in%`](https://rdrr.io/r/base/match.html)` `[`c`](https://rdrr.io/r/base/c.html)`(``"read_file"``, ``"edit_file"``)`` ``&&`\
`      `[`grepl`](https://rdrr.io/r/base/grep.html)`(``"Renviron|\\.env$"``, ``args``$``path`` `[`%||%`](https://rdrr.io/r/base/Control.html)` ``""``)``)`` ``"敏感文件禁止读写"`\
`}``)`\
`# 参数改写：统一收紧 run_r_code 的超时`\
[`dairh_add_hook`](https://gisersqdai.top/daiRH/reference/dairh_add_hook.md)`(``"pre_tool"``, ``function``(``name``, ``args``)`` ``{`\
`  ``if`` ``(`[`identical`](https://rdrr.io/r/base/identical.html)`(``name``, ``"run_r_code"``)``)`` ``{`\
`    `[`dairh_rewrite_args`](https://gisersqdai.top/daiRH/reference/dairh_rewrite_args.md)`(`[`list`](https://rdrr.io/r/base/list.html)`(``code ``=`` ``args``$``code``, timeout_sec ``=`` ``120``)``)`\
`  ``}`\
`}``)`

### 子代理委派（delegate_task）

独立子任务不用占用主对话：主 Agent 调 `delegate_task(task)`，一个全新的
Chat 带着同样的 工具集去跑（上下文隔离，子代理看不到主对话；深度锁 1
层防递归；独立硬预算
`subagent_max_steps`）。适合”跑一遍测试汇总失败项”“独立调研某个包的用法”这类跑腿活。
0.11 起 `delegate_task` 还收 **`tasks`
数组**——一次声明多个独立子任务，面板模式下
**每个子任务一个独立子进程并行跑**：并发槽位
`delegate_concurrency`（默认 4）、 墙钟 `delegate_wall_s`（默认 600
秒）、聊天流下方进度卡实时显示每子的状态与步数，
干完以**结构化报告**（状态/步数/产物/结论）回主代理；控制台模式数组退化为串行。
0.13
起进度卡带**“停止”按钮**——点一下终止全部子进程，已完成的报告照常回收；
子代理因限流/超时/5xx
整体失败时自动重试一次（并发槽位临时减半）；子代理的 `run_r_code`
走**常驻 R 会话**（`run_r_session`，多段代码共用一个子进程）。
`delegate_model` 可让子代理走轻量模型（留空 = 主模型；usage 日志的 model
字段 自动跟随，省了多少对账即知）。0.10 起子代理还能走**另一家网关**：
`delegate_base_url` + `delegate_api_key_env`（+可选
`delegate_provider`）—— 主模型吃套餐、跑腿活甩便宜端点，各花各的账。

0.14 起还有**蜂群模式**：聊天里发 `/swarm <总目标>`（CLI
同名命令）或让模型调 `swarm` 工具——主代理调研后产出**任务板**（每任务
name / 目标 / 要写的文件 / depends_on /
验收标准），先弹**任务板确认卡**给你过目（可取消并附言，意见原文
送回重新规划），批准后按依赖顺序并行执行（上游没出报告不启动下游；要写的文件
重叠会在卡上标黄警示），执行完带**复盘指令**：有缺口可再补一轮，轮数封顶
`swarm_max_rounds`（默认 2）。

执行期间你还能**插话 / 排队 / 停止**：Agent
干活时在输入框回车，消息经中继
当场送进下一个工具边界（以”用户插话”拼进工具结果），没赶上的在本轮结束自动
作为新消息送入；聊天流下方”⏹
停止本轮”按钮刹住工具段（当前工具执行完即收尾，
长代码执行会连常驻会话一起重置），模型流式响应段按 **Esc** 即时打断。

### 变更前批准门（0.10）

写文件/建文件/删文件/运行代码这四类”有副作用”的工具，可以在执行前**等你点头**：
设置里把「变更前批准门」切到”开”，Agent
每次发起这类调用时，聊天流下方会弹出
批准卡——卡片上显示改哪个文件/规模多大（0.11
起可见区只报**文件名+增删行数**，
实际变更内容/完整代码收进”查看变更”折叠块），附言框里可以给 Agent
留言，然后「允许一次 / 本会话总是允许 /
驳回并附言」。驳回的意见会原文送达模型
（`FAIL: …用户附言：…`），它按你的话调整方案，而不是机械重试。“本会话总是允许”
按**工具**记：点一次后该类工具本会话内不再出卡（重开面板重置）。

- 超时自动拒绝（`confirm_timeout` 默认 120
  秒，向安全侧失败）；决定全部记入 trace
- 受门工具清单可配（`confirm_tools`，可含自定义工具）；批准门随委派继承
- 控制台 CLI 走终端 y/n 提示；默认关闭（`confirm` =
  off，行为与旧版一致）
- 治理光谱三档：**构建**（全信任）⇄ **批准**（逐次/会话级放行）⇄
  **计划**（物理裁剪）

### 变更账本（0.10）

“AI 到底改了什么”不用翻聊天记录：create/edit/delete
成功后自动记入会话账本， 标题栏「变更 N」徽章实时计数，点开逐条看**时间
/ 工具 / 路径 / 增删行数 / diff 片段**； CLI 用 `/changes`
看同一本账。账本是会话级文件，随面板关闭消失（变更内容本身
都在聊天历史与 trace 里可追溯）。0.11
起子代理的变更**按子分账**（每子独立
JSONL，徽章与弹窗合并计数并标注”子代理分账”）。

### 无视觉模型（image_results，0.11）

本地部署的纯文本模型（不带视觉）也能用全套绘图流：设置里关掉「图片进对话」后，
`show_plot`
只回**文本**（给出图片文件路径），图片不再注入对话/存档——带图请求
会被这类端点以 400
拒绝，而且带图回合会进会话存档、重开面板重放时反复触发。 绘图代码本身由
run_r_code 子进程执行：**Windows 下**子进程预配 **cairo 型 raster
设备**（嵌套 callr 链里 GDI 设备没有显示环境起不来；macOS/Linux 走
平台默认设备，不强制 cairo），并带目标目录预检与 res/units
单位陷阱的修正指引。**历史会话不做启动剥离**（多模态会话的图片属于
模型上下文，界面抽屉里的图照常显示）；需要清理时可用手动工具
`.dairh_history_strip_images()`，写前自动备份。

### 计划/构建模式（热切换）

标题栏的模式按钮（CLI 用 `/plan`
`/build`）**当场切换，对话与硬预算计数都不丢**：

- **构建（build，默认）**：全工具，主口径。
- **计划（plan）**：只读调研——`create_file` / `edit_file` /
  `delete_file` / `run_r_code` / `show_plot` / `show_html`
  在运行时**物理裁剪**（不是提示词劝告），系统提示词 换成”调研 +
  交付结构化计划（发现 / 方案 / 涉及文件 / 步骤 / 待确认）“口径；
  `delegate_task` 保留且子代理继承同一模式（天然只读），独立调研照常。

`mode` 配置项管新会话默认值（设置页可选）；面板内热切换不写配置文件。

### 技能库（skills）

把领域规程、代码模板、团队约定写进
`tools::R_user_dir("daiRH", "data")/skills/`： 每个 `<name>.md`（或
`<name>/SKILL.md` 目录形态）就是一个技能。Agent 用 `read_skill`
按需加载——空参列清单、给名读全文（≤
64KB），不占常驻上下文；技能库非空时系统
提示词会自动提示模型先查技能库。[`daiRH::dairh_read_skill()`](https://gisersqdai.top/daiRH/reference/dairh_read_skill.md)
控制台自检清单。

### 硬步数预算

`max_steps` 不再只是提示词里的”建议”：单轮任务连续工具调用超过 N 步后，
后续调用直接被拦截并返回
FAIL，模型会总结阶段成果收尾；**用户下一条消息自动重置预算**，
说”继续”即可接着干。设置里 3–60 可调。

### 调用轨迹（trace）

每次工具调用的参数、耗时、结果摘要、是否被拦截都写进
jsonl；硬预算回合重置
（turn_reset）和面板清空对话（session_reset）也会留痕：

\
`daiRH``::`[`dairh_trace_path`](https://gisersqdai.top/daiRH/reference/dairh_trace_path.md)`(``)``   ``# 当前/最近一次会话的 trace 文件`\
`daiRH``::`[`dairh_trace`](https://gisersqdai.top/daiRH/reference/dairh_trace.md)`(``10``)``      ``# 最近 10 条记录（data.frame）`

文件在
`tools::R_user_dir("daiRH", "cache")/traces/`，可在设置里关掉（trace =
否）。

### tools_profile：后台模式的自定义通道

后台模式的面板跑在独立子进程里，主会话的注册对它不可见。把注册代码写进一个
R 脚本（推荐用绝对路径），设置里 `tools_profile`
指向它——每次面板启动自动
source（同一进程同一文件只执行一次，改动后重开面板生效）：

\
`# ~/dairh-profile.R`\
[`dairh_register_tool`](https://gisersqdai.top/daiRH/reference/dairh_register_tool.md)`(``"load_my_data"``, ``...``, overwrite ``=`` ``TRUE``)`\
[`dairh_add_hook`](https://gisersqdai.top/daiRH/reference/dairh_add_hook.md)`(``"pre_tool"``, ``...``, name ``=`` ``"guard-env"``)`

### 会话历史抽屉（后台面板）

后台面板聊天区左上角的时钟按钮打开多会话抽屉：列表 / 搜索 / 切换 / 新建
/ 重命名 / 删除。对话轮次（含工具调用链）持久化在
`tools::R_user_dir("daiRH", "data")/conversations`，重开面板自动续接最近一次
会话；单轮硬预算按新会话重新计。设置里 `history`
可整体关掉，`history_title` 控制 LLM 自动命名。gadget / CLI
模式不持久化。

哪一卷历史打不开时（典型报错
`Could not open conversation: Unsupported version 1.`），在控制台跑一次体检（0.12）：

\
[`dairh_history_check`](https://gisersqdai.top/daiRH/reference/dairh_history_check.md)`(``)``               ``# 哪些会话的哪几行无法重放；不动任何文件`\
[`dairh_history_check`](https://gisersqdai.top/daiRH/reference/dairh_history_check.md)`(``repair ``=`` ``TRUE``)``  ``# 只修"版本号类型不对"这一类：先备份、再校验、才落盘`

面板启动时不会自动改写任何存档；`repair = TRUE`
也只修它能验证的那一类问题 （修前在会话目录留
`turns.jsonl.pre-repair.bak`），会话里另有问题的整卷原样保留、 只报告。

### 上下文压缩与 token 计量

长会话把上下文撑大后，点输入框右侧的**压缩上下文**（CLI 用
`/compact`）： 主模型（设置里填了 `compact_model`
就用那个轻量模型）把本会话（含工具调用链）
总结成一份结构化摘要（一次性无工具 Chat， 1
次请求），模型上下文替换为摘要，单轮硬预算重置；压缩在**同一个抽屉
条目内原地完成**（标题不变），压缩前自动把原对话完整备份为抽屉的
「（压缩前备份）」条目可随时找回；确认后弹窗转圈显示进度（摘要是一次
模型请求，可能需要十几秒到一分钟）。标题栏同时 显示**累计 token（输入/
输出）**与**上下文占用**（最近一次请求的完整 prompt——input 与缓存命中
cache_read 之和，缓存命中的部分照样占窗口；0.8 修：缓存计费网关的 input
只是未命中增量）；在设置里填上模型的 `context_window`
后，还会显示”上下文 45k / 1M (4.5%)“这样的容量百分比。

每次模型请求的 token 用量（含工具循环每次调用、会话起标题、子代理）都会
追加一行 jsonl 到 `tools::R_user_dir("daiRH", "data")/usage/usage.jsonl`
（`source/model/ok/input/output/cache_read[/reasoning_tokens/cost/duration_s/tok_per_s]`，
与按次计费网关的对账口径一致；0.7 起附带请求时长与输出速度，0.9 起附带
推理（思维链）token 明细——已含在 output 内的拆分列，端点未上报时省略）；
环境变量 `DAIRH_USAGE_LOG=0`
整体关闭。请求出错不记（错误请求网关也不计费）。

### 路线图

- 思考强度的会话内热切换（等 ellmer 提供 params
  热改口）；不重开面板就切换模型
- 并行委派后续：子代理报告回灌前压成要点（`delegate_digest`）、子代理写权限档位
  （`delegate_mode = build/verify/plan`）、用量日志带 `agent` /
  `delegation_id` 列

## 安全模型

- 文件操作默认**限制在当前项目目录**内（`restrict_paths`）
- `run_r_code` 在 **callr 子进程**执行：不污染 RStudio
  会话、可设超时（5–600s）、结果只回传文本； 0.13
  起子代理默认走常驻子进程（`run_r_session`）——隔离性不变，只是不再每段冷启动。
  注意：这是**进程隔离、不是沙箱**——子进程以你的完整用户权限运行，代码能做你账号能做的
  任何事（联网、写盘、装包都不受限）；真正的闸门是批准门（`confirm`）与参数审查（`review`）
- 所有工具失败都以 `FAIL: ...`
  文本回传给模型（不会炸面板），模型按提示自我修正
- 变更前批准门（`confirm`，默认关）：写/执行类工具执行前弹批准卡，等你点头
- 工具参数 LLM
  审查（`review`，0.12，**默认关**）：名单内工具执行前先让一个模型判
  一次，判危险就拦截、理由回给模型。它是辅助而不是防线——会误判，每次多等
  2–3 秒， 审查失败或超时一律放行；默认只审
  `create_file / edit_file / delete_file / run_r_code`

## 已知边界

- 模型能力（工具调用质量）取决于所接的模型本身
- gadget 打开期间 R 控制台显示忙碌属正常（Shiny gadget 模式）
- **编辑器上下文是快照式**（后台模式）：随 RStudio
  控制台活动自动刷新（改动文件后 Ctrl+S
  保存并在控制台按一次回车即可）；**未保存（Untitled）的活动文件抓不到内容**，
  讲解/解释前先保存，或直接给文件路径让 Agent `read_file`
- **切换/重放历史会话后状态栏计量从零开始**：shinychat 的会话存档不存
  token 用量，重放后累计与上下文占用等下一次真实请求带回；`usage.jsonl`
  的按请求 分账不受影响

## 开发

\
`devtools``::`[`load_all`](https://devtools.r-lib.org/reference/load_all.html)`(``"path/to/daiRH"``)`\
`testthat``::`[`test_dir`](https://testthat.r-lib.org/reference/test_dir.html)`(``"path/to/daiRH/tests/testthat"``, package ``=`` ``"daiRH"``)`

代码结构见 `R/`：`config.R`（配置/预设）、`client.R`（provider
与模型列表）、 `magpie.R`（magpie 网关地址发现与 Agent
插件生成）、`history.R`（历史会话体检），
`harness.R`（工具注册表/钩子/硬预算/trace，harness
核心）、`tools_agent.R`（13 个内置工具）、
`gate.R`（变更前批准门）、`agent.R`（系统提示/会话组装）、`mode.R`（计划/构建模式与热切换）、`context.R`（RStudio
上下文）、
`app_shiny.R`（面板与设置）、`background.R`（后台模式与面板进程管理）、
`cli.R`（控制台 CLI）、`addin.R`（Addin 入口，注册于
`inst/rstudio/addins.dcf`）。 维护约定与常用命令见
[`AGENTS.md`](https://gisersqdai.top/daiRH/AGENTS.md)。

## 作者

**Shaoqing
Dai**（[GISerDaiShaoqing](https://github.com/GISerDaiShaoqing)） · ORCID
[0000-0003-0858-4728](https://orcid.org/0000-0003-0858-4728) ·
[个人主页](https://gisersqdai.top/mycv/)
