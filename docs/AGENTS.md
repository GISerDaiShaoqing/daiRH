# daiRH 维护手册（AGENTS.md）

给未来维护本包的人类与 AI 助手。改动任何代码前先读一遍”硬规矩”，
再按”常用流程”走；版本发布走”发布清单”。

## 这是什么

`daiRH` 是 RStudio 里的对话式编程 Agent + harness：面板跑在 callr 子进程
（控制台不被占用），每次工具调用经过统一治理层（注册表 / pre-post 钩子 /
单回合硬步数预算 / jsonl trace）。三个前端共享同一套 Agent：Viewer
面板、 经典 gadget、控制台
CLI（[`dairh_cli()`](https://gisersqdai.top/daiRH/reference/dairh_cli.md)）。

- 发布渠道：GitHub `GISerDaiShaoqing/daiRH`，文档站
  `https://gisersqdai.top/daiRH/` （GitHub Pages
  自定义域名；**`docs/CNAME` 必须保持在库**，pkgdown
  重建后要确认它没被清掉）
- CI：GitHub Actions 四平台（windows/ubuntu/macos × R
  release/oldrel-1）， `error-on: "warning"`——任何 WARNING
  都会导致红，别只在本地跑通就算完

## 硬规矩（.public 面,违反任一都算事故）

1.  **代码、文档、测试、示例、issue
    文案里不得出现**：内网/校园服务器地址、 任何 API
    key、密钥样式的字面量。默认端点一律 `http://localhost:11434`。
    唯一例外是公开占位信息：magpie 网关的公开默认地址
    `http://127.0.0.1:3425/v1` 与其公开占位 key
    `magpie`（不是密钥；同类先例是 `R/client.R` 里 Ollama 的
    `not-needed`）。magpie 的密钥文件（providers.json / logins.json
    等）一律 不读、不打印。
2.  **密钥只放用户自己的 config.json 或环境变量**（`api_key_env` /
    `env:变量名`），仓库与包产物里永远没有密钥副本。
3.  **git 由维护者本人执行**（commit / push /
    tag）。助手只改文件、跑测试， 最多做只读的 `git status/log/diff`。
4.  `R CMD check` 维持四平台零 ERROR 零 WARNING；新增依赖必须给下限版本
    并说明理由。
5.  测试新增用例全 ASCII（中文一律走 `\uXXXX` 转义，见编码管线）。
    testthat 的四条实测坑（0.12，R 4.6.1）：
    - 测试文件顶层的助手函数只有**带点前缀**的（`.hc_line`
      这种）才进得了 `test_that` 的环境——不带点的报 “object not found”。
    - `pkg:::x$y <- v` 这种带 `:::` 的复合赋值会报 “object ‘pkg’ not
      found”—— 先 `h <- pkg:::x` 再
      `h$y <- v`；[`withr::defer()`](https://withr.r-lib.org/reference/defer.html)
      里的表达式同样适用。
    - 不要拿 `.dairh_tool_invoke(name, tools$name, …)`
      去调一个已包装的工具： 包装层内部还会再 invoke 一次，pre_tool
      钩子跑两遍（审查请求翻倍、超时翻倍）。 直接
      `tools$name(args)`，或传未包装的原函数。
    - 正则别在方括号里写 `\s`：TRE 不认，C locale
      下带中文的字符类也不可靠—— 逐字符比较（见 `.dairh_strip_lead`）。
6.  **所有手工测试都进专用测试工程**：与包目录同级的
    `daiRH_test`（RStudio 工程，本地目录、不入仓库）是 daiRH 做真面板 /
    手工 E2E 的唯一工作目录—— 试跑、委派、`run_r_code`
    读写的文件都发生在它里面，不进任何真实项目。
    每一轮手工测试的脚本与夹具都放进该工程：脚本按版本存 `manual-tests/`
    （提示词原文 + 预期结果 + 记录栏），夹具按脚本里的相对路径放；助手给
    维护者派测试任务时指向工程里的脚本，不在对话里另起一份。包自带的
    testthat 套件留在仓库的 `tests/`（它是包的一部分）；助手自己跑的
    自动化 E2E 继续用临时目录。

## 编码管线（本项目最关键的约定）

- **R 源（R/*.R、tests/testthat/*.R）**：非 ASCII 一律
  `\uXXXX`（大写十六进制） 转义形式，含注释。写完样带字面中文后必须跑：

  ``` sh
  Rscript scripts/ascii_escape.R <包目录>
  ```

  （幂等；文件必须可 [`parse()`](https://rdrr.io/r/base/parse.html)
  才算过。）然后跑配套的**转义审计**——码点敲偏 （「见」U+89C1 写成
  U+89CF「觏」这类）时
  [`parse()`](https://rdrr.io/r/base/parse.html)、字节扫描、R CMD check
  全绿，只有把新出现的字逐个目检才抓得住：

  ``` sh
  Rscript scripts/ascii_audit.R <包目录>                    # 硬错误 + 列出基线外的新字
  Rscript scripts/ascii_audit.R <包目录> --update-baseline  # 目检无误后，与改动一起提交
  ```

  硬错误（字符串里 `#` 后紧跟转义的 CSS 色值、R/tests 的非 ASCII
  字节、parse 失败）和基线外的新字符都以退出码 1 结束。基线
  `scripts/ascii_audit_baseline.txt` 记录”上次目检通过的全部非 ASCII
  字符”，所以只报增量。

- \*\*Rd（man/\*.Rd）\*\*：永远字面 UTF-8，Rd 不支持 `\u`
  转义。roxygenise 后跑：

  ``` sh
  Rscript scripts/fix_rd.R
  ```

  它按字节流把 .Rd 里的转义重新解码。

- **roxygen 注释的反引号代码段里不要放中文**（0.12 实测）：R 源是
  `\uXXXX` 形态，roxygen 在 `\verb{}` 里会把反斜杠翻倍成
  `\\u8DEF`，fix_rd 解码后剩 `\路`——未知宏，字节扫描与
  [`parse()`](https://rdrr.io/r/base/parse.html) 都查不出。代码段只写
  ASCII，中文放到
  代码段外。事后扫描：`perl -CSD -ne 'print if /\\[^\x00-\x7F]/' man/*.Rd`
  应无输出。

- 新生成的 Rd 若被 fix_rd 弄出「`\name{}` 后多一空行、`\encoding` 与
  `\alias` 挤在同一行」，是 roxygen 对新文件写 LF、而 fix_rd
  的插入位置按 CRLF 设计： 先把该文件转成 CRLF 再跑 fix_rd。

- 两轨不可混：R 源转义、Rd 字面。CI 已经用翻车现场验证过这个分工。

- ASCII 红线用**字节扫描**验证：Git Bash 的 `grep` 实为 ugrep，对 UTF-8
  的 `[^[:print:][:space:]]` 检查假阴性（0.9 差点带上车，as-cran 的
  non-ASCII 项抓到）。定案命令：
  `perl -ne '$c += () = /[\x80-\xFF]/g; END { print $c+0 }' <file>`；
  修复用
  `perl -CSD -i -pe 's/([^\x00-\x7F])/ sprintf("\\u%04X", ord($1)) /ge' <file>`。

- **perl 转义产物的 `\u` 前缀必须抽查**（`grep -F '\u4E0A' <file>`）：经
  工具/API 层执行时 `\\u` 会被传输层吃掉一层，perl 里 `"\u%04X"` 的 `\u`
  是”下一字符大写”而非反斜杠——产物变成**裸 hex、无 `\u` 前缀**，纯
  ASCII， 字节扫描/parse/R CMD check 全查不出，直到运行期中文乱码（0.9
  通知串 实测）。且裸 hex 会误伤**代码里的数字与 CSS
  色值**（3600、#6366f1 这类 恰好全 hex 且落在 CJK
  码位的合法字面量）——修复这类文件用 Edit 精确
  锚点，禁用正则批量转义。事故定案扫描：“无引号且非注释的行含 `\uXXXX` =
  必是损坏”（合法转义只存在于字符串与注释里；ascii_audit 用
  [`parse()`](https://rdrr.io/r/base/parse.html) 的
  记号流做了这条判定）。

- **手敲码点同样会敲偏，且比上一条更隐蔽**：形态完全合法——纯
  ASCII、[`parse()`](https://rdrr.io/r/base/parse.html)
  过、字节扫描过——直到界面上出现错字。批准卡附言框曾把「意见」显示成「意觏」
  （U+89C1 →
  U+89CF），同批注释里还有「句枰」「拒绛」「兑底」这类差一两位的码点。
  定案做法：新写中文一律”字面中文 →
  ascii_escape”，不凭记忆写转义；确需手写时 码点用 R
  核实（`utf8ToInt("见")`）；写完跑 ascii_audit，新出现的字逐个对一遍。

- **HTML 数字实体是同类雷区**：`&#9889;`（⚡）/`&#9201;`（⏱）里的 hex
  同样 会被批量转义器吃成 `&#\u9889;`（渲染成 `&⚡;` 怪字，0.9
  状态栏实测）。 批量修复前先 `grep -n "&#"` 清点实体，修复器必须排除
  `&#` 前缀的段； 事后扫描同款排除。

## 代码结构速查

| 文件 | 职责 |
|----|----|
| `R/config.R` | 配置读写/预设表（`DAI_LLM_PRESETS`）/coerce 模板（0.9 加 `compact_hint`/`title_model`；0.10 加 `confirm`/`confirm_timeout`/`confirm_tools` 与 delegate\_*/title\_* 跨网关六字段；0.12 加 compact\_\* 四字段；0.13 加 `run_r_session`（`sub` 默认，`.dairh_norm_run_r_session` 三档归一），`delegate_concurrency` 默认 2→4；0.14 加 `swarm_max_rounds`（复盘轮上限）） |
| `R/client.R` | provider→ellmer 客户端、模型列表、opencode 会话头（0.9 地板 ellmer ≥ 0.5.1：思考强度单通道 params，api_args 旁路已撤）；0.10 起 `.dairh_aux_cfg` 解析跨网关轻量接入面（delegate/title），usage 挂点带 `base_url`；0.12 加 magpie 分支，`dairh_list_models` 的路径改为手工拼接（[`httr2::req_url_path()`](https://httr2.r-lib.org/reference/req_url.html) 是**替换**不是追加，会吃掉 base_url 末尾的 `/v1`） |
| `R/magpie.R` | magpie 本地网关（0.12）：地址解析器 `.dairh_magpie_root()`（`MAGPIE_ADDR` \> settings.json 的 port \> gateway.json 的 addr \> 公开默认地址；只读本地文件、不发网络请求、永不报错）、公开占位 key `magpie`、`base_url = "auto"` 占位值（与留空同义）、[`dairh_magpie_plugin()`](https://gisersqdai.top/daiRH/reference/dairh_magpie_plugin.md) 生成 Agent 插件（模板 `inst/magpie/dairh.agent.js`，字段契约见 usemagpie.ai/docs/plugins；只写文件，不执行外部命令——装插件 `magpie plugin add` 由维护者本人执行） |
| `R/gate.R` | 批准门（0.10）：confirm on 时变更类工具在钩子后、执行前等用户批准——面板走文件协议跨进程（子进程 ⇄ Shiny 主线程——**工具循环实测跑在主线程**，见踩坑表；0.10 的 `mirai::daemons(2)` 前提已在 0.14 移除——依赖也没了，工具循环就同步跑主线程），CLI 走终端 y/n，`gate$ask_fn` 可注入自定义后端；超时自动拒绝（向安全侧失败）。卡片可见区只显文件名+行数，变更内容/完整代码进原生 `<details>` 折叠块（0.11，`_brief`/`_detail`）；决策中继子进程由等待段 3s 探针保活（死亡即重启换卡，句柄存 `relay_box` 环境）；0.13：中继多一个 `what=cancel` 动词（落 `<id>.cancel`），swarm 等待环修墙钟（deadline 是时刻，此前拿已耗秒数比它、恒假）、消费 `.cancel`、瞬时错误重试一次 + 槽位减半退避、`on.exit` 杀子、句柄登记 `swarm_live`；0.14：中继多一个 `what=insert` 动词（busy 期用户消息落 `<id>.insert`，多条以 0x02 字节分隔追加——该字节不会出现在合法 UTF-8 载荷里）、`.dairh_board_card_html`/`.dairh_board_confirm` 任务板确认卡（先落 `<id>.board.json` 供嗅探与审计；主轮停止级联；note 挂 attr 带回修改意见）、swarm 等待环 A 段按 `depends_on` 调度（deps 是序号索引，上游没出报告就不启动下游）、批准等待环与 swarm 环都响应 `main.cancel`（trace 带 scope=“main”） |
| `R/harness.R` | 注册表、钩子（拦截/参数改写）、硬预算、trace 写入（harness 核心）；0.10 起工具统一通道在钩子后、执行前挂批准门（trace 记 `gate` 字段）；0.14 主轮检查点 `.dairh_main_interrupt_check`（每个工具入口扫一次：读 `main.cancel` → 置 `state$interrupted`，本步与后续工具全走 veto 短路”总结收尾”——与硬预算同形模板；读 `main.insert` → 文本存 `state$interject`，结果组装处以”（用户插话）“拼附言）、`.dairh_flush_insert_file`（轮末 flush：第一条送入、剩余写回文件；state\$interject 的 Content 残留一并兜底）、\`turn_reset\` 检测到新用户轮时清打断位与残留插话（不串轮） \| \| \`R/tools_agent.R\` \| 内置工具（含 \`.dai_path_guard\` 路径限制闸；名单与 harness.R 的 \`.dairh_builtin_tools()\` 保持同步）；run_r_code 子进程带图形预配（\`.dairh_graphics_prelude\`：\*\*Windows 下\*\*掩码默认 \`type="cairo"\` 的 png/jpeg/bmp/tiff——嵌套 callr 链里 GDI 设备无显示环境起不来，实测主会话正常而子进程 unable to start png() device；0.11 追修：mac CI 强制 cairo 开设备不报错也不落盘、同进程平台默认正常，\*\*非 Windows 不动 type\*\*，units=px 与目录预检保留全平台；capabilities 在 base 不在 grDevices，写 \`grDevices::capabilities\` 会静默废掉整个掩码）；show_plot 尊重 image_results 无视觉开关；0.13 run_r_code 的执行体移到 rworker.R，工具闭包只做分发（多一个 \`reset\` 参数，描述与提示词按 \`run_r_session\` 档位分两套）；0.14 新工具 \`swarm\`（任务板：goal + tasks 数组 name/objective/files/depends_on/acceptance，执行体在 subagent.R 的 \`.dairh_swarm_run\`；子代理构建工具集时排除 delegate_task 与 swarm） \| \| \`R/agent.R\` \| 系统提示词、\`dairh_new_agent()\` 组装 \| \| \`R/mode.R\` \| 计划/构建模式：\`.dairh_set_mode()\` 热切换核心（复用同一 state env 重建工具集 + \`set_system_prompt\`/\`set_tools\` 原地换，trace 记 \`mode\` 事件）；\`.dairh_plan_dropped_tools\` 是计划模式物理裁剪清单；0.12 \`.dairh_apply_cfg()\` 同一机制用于"保存设置后把工具/提示词类字段原地应用到运行中的会话"（运行时模式优先于配置里的 mode；trace 记 \`apply_cfg\`） \| \| \`R/review.R\` \| 工具参数 LLM 审查（0.12，\`review\` 默认关）：pre_tool 钩子 \`\_\_dairh_review\`，\`.dairh_review_sync()\` 随 \`dairh_agent_tools()\` 同步（主对话/子代理/热切换/保存即时应用同一口径）；判定走裸 HTTP 的 Chat Completions（为了硬超时 10 秒，option \`daiRH.review_timeout_s\` 供测试），\*\*一律 fail-open\*\*：失败/超时/看不懂/协议不支持全放行；回话只认开头是 DENY/拒绝/拦截/禁止 \| \| \`R/rworker.R\` \| 常驻 R 会话（0.13）：\`.dairh_r_eval\` 求值体（一次性与常驻共用；\`setTimeLimit\` 到点的 condition 是 simpleError，\*\*没有\*\* \`"timeout"\` 类，按消息文本认）、\`.dairh_rsess_boot\` 裸闭包 worker（目录文件协议：\`pid\`/\`\<n\>.job\`/\`\<n\>.out\`/\`.claim\`/\`.running\`/\`boot\`，tmp+rename 发布，取编号最小的未处理作业、不假设编号连续）、客户端 \`.dairh_rsess_run\`（判活 = pid + 创建时间防复用、\`boot\` 目录创建即选举、看门狗按 pid 强杀）、\`.dai_run_r_code\` 分发入口与 \`.dairh_r_format\`；0.14 客户端轮询加 \`cancel_file\`（主轮停止标记命中即放弃等待 + 杀会话重置，返回 status=interrupt——一次性 callr 路径是阻塞调用，不可打断） \| \| \`R/handoff.R\` \| 结构化交接协议（0.11）：task book（主→子）与 report（子→主）双 schema、progress 进度文件（每子一个，工具每步覆写）、handoff 目录读写、changes 分账 glob/计数（徽章/弹窗合并用）；0.13 \`.dairh_handoff_unlink\`（重试前删旧报告——文件名拼法只在这里有） \| \| \`R/subagent.R\` \| 子代理委派：单任务薄壳（行为同 0.7）+ \`delegate_one\` 核心 + tasks 数组调度器（面板\>1 件走 swarm——每子一 callr 进程、并发 \`delegate_concurrency\`、墙钟 \`delegate_wall_s\`；控制台串行）+ \`dairh_delegate_child_main\` 子进程入口（结果走文件）；深度锁 1 层、独立预算、0.10 起批准门随委派继承 + delegate\_\* 跨网关接入面；0.13 \`.dairh_swarm_launch\` 受监督启动（面板死则子进程随 Job 收走）+ \`swarm_live\` 登记表、\`.dairh_swarm_transient\` 瞬时错误判据、子代理 \`st\$rsess`（按任务 id 另起常驻 R 会话，退出时撤目录）、墙钟下限 option`daiRH.swarm_wall_min`供测试；0.14`.dairh_swarm_run`蜂群工具执行体（board 归一 → 校验[重名/引用/环] → 文件归属重叠 → 任务板确认 → 依赖执行 → 复盘指令带剩余轮数；`state\$swarm_rounds\` 会话级计数、\`swarm_max_rounds\` 封顶），taskbook 把 files/acceptance 并进 deliverable（子代理看得见该写什么文件、按什么验收） \| \| \`R/skills.R\` \| 技能库（约定目录 + read_skill 工具的渐进加载） \| \| \`R/compact.R\` \| 上下文压缩核心（transcript 渲染 / 一次性摘要 / set_turns 重水合 / 预算重置；面板按钮与 CLI /compact 共用）；0.12 \`compact_model\` 轻量模型接入面（\`.dairh_compact_cfg\`：换模型即清空思考强度，compact\_\* 三字段走 \`.dairh_aux_cfg\`；trace 的 compact 事件记 \`model\`） \| \| \`R/history.R\` \| 历史会话体检（0.12）：\`dairh_history_check()\` 只读地逐行过 ellmer 重放校验器；\`repair = TRUE\` 只修 recorded \`version\` 类型不对这一类——先备份 \`.pre-repair.bak\`、修完再校验才落盘，会话里另有问题的整卷跳过。\*\*面板启动时不做任何自动改写\*\*（维护者明确要求不动历史会话）；写回复用 shinychat 的序列化形态 \`serializeJSON(digits = 17)\`（实测与现存存档逐字节一致） \| \| \`R/usage.R\` \| token 用量日志（\`dairh_client()\` 构造时经 \`on_request_start\`/\`on_request_end\` 回调对单漏斗挂点；0.7 起行内含 \`duration_s\`/\`tok_per_s\`，并把 rate env 挂 \`attr(client,".dairh_rate")\` 供面板显示 tok/s；0.9 起行内可选 \`reasoning_tokens\`——从 \`turn@json\` 原始响应取明细，未上报时整字段省略——另有 \`.dairh_ctx_hot\` 压缩提示阈值门；\`DAIRH_USAGE_LOG=0\` 旁路；测试用 \`options(daiRH.usage_dir=)\` 换目录） \| \| \`R/context.R\` \| RStudio 编辑器上下文/主会话桥；0.8 项目概览（\`.dairh_project_brief\`：git 快照 system2 / 目录树两层 / 工作区摘要桥接优先，逐项静默降级，进系统提示 \`## 项目概览\`） \| \| \`R/background.R\` \| 后台模式：callr 面板子进程、能力桥、孤儿回收 \| \| \`R/app_shiny.R\` \| 面板 UI/CSS/设置 modal；shinychat 接线（chat_ui/chat_server）；0.11 起 gate JS 三 handler（append/clear/replace 原地更新）、\`panel_gate_ui\` 无条件注册 + 中继惰性启动、变更徽章/弹窗按 token 前缀 glob 合并主账本与子分账、设置页 delegate_concurrency/delegate_wall_s；0.13 \`st_gate\$gate_dir`（confirm 关时 swarm 停止按钮仍需门目录）、主代理`rsess`目录（绝对路径）、onStop 收走 swarm 子进程与常驻 worker、设置页`run_r_session`下拉、并发上限 16；0.14 status→idle 的 flush observer（送入排队消息 + 把当前中继 URL 重发前端）、启动 5 秒后台预热中继、聊天流下方"停止本轮"按钮 + busy 期回车排队/插话的 JS 补丁（busy 判定用`shiny:busy`/`shiny:idle`事件——覆盖整个同步工具循环，比猜 shinychat 按钮类名稳）、设置页`swarm_max_rounds`| |`R/cli.R`| 控制台 CLI（readline 循环 + ellmer 流式回显）；0.14`/swarm \<目标\>`（目标整行经系统提示词走任务板流程，与面板同语义） | |`scripts/`| 维护工具（ascii_escape 转义 / ascii_audit 转义审计 + 其基线 / fix_rd），已 .Rbuildignore | |`dev/`| 维护脚本与视觉源素材（make_logo.R 资产生成 / build_site.R 站点重建 / daiRH-character.png 人物立绘），已 .Rbuildignore；logo 与吉祥物全家桶都从这一张源图派生 | |`\_pkgdown.yml`+`docs/\` |

## 常用流程

``` sh
# 1) 单测（必须走 test_local 加载源码包；library(daiRH)+test_dir 跑的是
#    已安装旧版——0.4 曾因此假红；不要加 --vanilla，C locale 下中文断言两侧
#    编码表征不一致会出假红）。注意 test_local 管不到 callr 子进程——跨进程
#    E2E 测的是已安装包，见踩坑表"子进程里跑的是已安装的包"）。
#    本地基线（0.14）：246 个 test_that / 1316 条断言，FAIL 0 | WARN 0
Rscript -e "testthat::test_local('<包目录>')"

# 2) 装 CI 同参数的本地 R CMD check 门（0.5.1 之前缺这道门发生过：
#    Rd 漏 @param 四平台齐红）。判据 Status: OK。两个坑（实测）：
#    a. 必须在 PowerShell/cmd 里跑且清空 LANG/LC_CTYPE/LC_ALL/LANGUAGE——
#       Git Bash 的 C.UTF-8 会让 R 启动喷 "Setting LC_CTYPE failed"，
#       check 收集子进程 stderr 直接伪造 WARNING+ERROR；
#    b. 必须 --no-manual（CI 的 r-lib action 默认就带）：本地 pdflatex 对
#       中文 Rd 过不了 inputenc，纯噪声。
powershell -Command "foreach ($v in 'LANG','LC_CTYPE','LC_ALL','LANGUAGE'){Remove-Item Env:$v};
  $env:_R_CHECK_CRAN_INCOMING_='false'; $env:_R_CHECK_URLS_CRAN_='false';
  & '<R目录>/bin/R.exe' CMD build '<包目录>';
  & '<R目录>/bin/R.exe' CMD check --no-manual --as-cran '<包目录>_x.y.z.tar.gz'"
#    （powershell 要先 cd 到自己工作的临时目录里，build 产物落在那里）

# 3) 装进系统库（Windows 例）。**必须先清 LC_* 变量**：INSTALL 也要解析源码，
#    C locale 下 `\uXXXX` 转义照样退化成 `<U+XXXX>` 字面文本并随 lazy-load DB
#    落进安装树（0.9 实测：设置页下拉选项全变 <U+xxxx>，运行时修不回来——
#    只能重装）。bash 例：
#    env -u LANG -u LC_CTYPE -u LC_ALL -u LANGUAGE \
#      R.exe --vanilla CMD INSTALL --no-multiarch -l <R 库目录> <包目录>
#    装完自检（应输出 UTF-8/e6.. 或 GBK 字节，绝不能出现 3c 55 2b = "<U+"）：
#    Rscript -e "v <- daiRH:::dairh_quick_prompt('explain');
#      cat(Encoding(v), head(charToRaw(v), 3), '\n')"
#    运行时防线：R/zzz.R 的 .onLoad 会把断到 C/POSIX 的 LC_CTYPE 拨回 .UTF-8。
#    装完必须重启 R 会话（或至少 daiRH::dairh_panel_restart()）再开面板：
#    已在运行的面板子进程会把启动时加载的代码与内联的 logo/吉祥物用到进程
#    结束（0.12.0 实测：装完直接看，标题 logo 还是旧版的，误以为资产没换）。

# 4) 手改了 roxygen 注释之后
Rscript -e "roxygen2::roxygenise('<包目录>' )"   # 再跟 scripts/fix_rd.R
#    注意：新函数/新形参必须配全 @param——--as-cran 把漏文档升成 ERROR

# 5) pkgdown 站点重建（改了 README/NEWS/_pkgdown.yml/函数签名后）
#    只走唯一入口 dev/build_site.R（包根目录运行）——它在 build_site 后把
#    docs/LICENSE{,-text}.{html,md} 许可页重写为 LICENSE 全文。
#    原因（2026-11 实测）：GitHub licensee 要求 license 候选恰好剩一种许可
#    证，pkgdown 生成的许可页匹配不成 MIT，会把整仓徽章判成 Other。
#    已知代价：根 LICENSE 是全文 MIT 而非 DCF 桩（YEAR:/COPYRIGHT HOLDER:），
#    R CMD check --as-cran 出 1 条 NOTE（License stub is invalid DCF）——
#    renv 上 CRAN 即此布局，0 error/0 warning 门禁不受影响。
#    另：不要再跑 usethis::use_mit_license()，它会把 LICENSE 重置回两行桩。
#    `_pkgdown.yml` 末尾的 `news.cran_dates: false` 不要删：daiRH 不在 CRAN，
#    开着会去 crandb.r-pkg.org 查发布时间线，网络抖动时整站重建卡死在
#    news 页（0.12 实测连续三次 10 秒超时）。

# 6) 改 logo / 吉祥物 / 社交预览卡（包根目录运行）
#    只改源图 dev/daiRH-character.png 与 dev/make_logo.R 里的构图参数；
#    先 --preview（产物落仓库外的预览目录，仓库不动）看过，再不带参数正式跑，
#    最后走第 5 步重建站点。logo.svg / 各尺寸 png / favicon.ico / 面板吉祥物
#    mascot.png / 社交卡全部由这一张源图派生——不要手改派生文件。
#    源图不放 pkgdown/favicon/：那里的每个文件都会被原样发布到站点根目录。
```

## 依赖升级适配清单（每次 ellmer/shinychat/shiny 大版本升级照这个走）

1.  [`args()`](https://rdrr.io/r/base/args.html)
    全量核对用到的新旧签名（对照上一版签名表），特别是 lifecycle 标记
    `deprecated()` 的参数——传了必吐警告。
2.  在 R 源里 `grep` 调用点，确认废弃 API 零残留（历史注释除外）。
3.  **无头复现面板**：`shiny::runApp(list(ui=app$ui, server=app$server), port=<port>, launch.browser=FALSE)`
    起本地口，用浏览器自动化截图 + 量 DOM
    几何（`getBoundingClientRect`）定位布局问题；360–900px 与大屏
    1440/1920/2560px 宽度全走一遍再算适配完（面板列跟随 viewer 全宽是
    维护者的口味决定，0.6 试过 1100px 限宽后被否掉——别再擅自加回来；
    抽屉搜索框的 CSS 钉位规则在 `.dai_panel_css()`）。0.7 起底部状态栏含
    工作时长 + token 计量 + tok/s + 思考/压缩两按钮，窄面板下 flex-wrap
    换行属预期，不算适配问题。
4.  新增驻留特性（如会话存储）先设计 harness 侧整合方案再接，避免 “UI
    一套状态、Agent 另一套”的错位。

**shinychat 避坑（实测）**：其客户端 markdown 管道允许 `<img>`
标签通过但会 剥掉 `data:` 协议的
src（imgCount=1、naturalWidth=0）——greeting/markdown
文本里内嵌图不可行。聊天插图走原生 contents 图片通道（show_plot 即此）；
静态 Logo 放面板自家标记（`.dai_title_logo()`，data URI 复用
`.dai_image_data_uri()` 并缓存）。

**magick 避坑（0.5.0 CI 四平台红实测）**：CI 不会安装项目没声明的重型包
（`setup-r-dependencies` 只按 DESCRIPTION 相依解析），而
`ellmer::content_image_file(..., resize != "none")` 内部
`check_installed("magick")` 非交互直接抛错。本地装了 magick
所以测试全绿、CI 才红假性”环境无关”。 规矩：测试里凡是构造图片显式传
`resize="none"`，或 `skip_if_not_installed("magick")`； 运行时代码涉及
magick 一律 tryCatch 降级（show_plot 就是 low→none 回退）。 不要把
magick 加进 DESCRIPTION（依赖太重）。

**缓存网关的占用口径（0.8 实测）**：缓存计费网关把完整 prompt 拆成两笔——
`turn@tokens` 的 `input` 只是**未命中增量**（几百
token），缓存命中单列第 3 分量
`cache_read`（十几万）。命中部分**照样占窗口**：面板”上下文占用”必须 取
`input + cache_read`（`.dairh_ctx_used`），只读 input 会把 123k 占用显示
成 481/0.0%。`usage.jsonl` 分账两列保持不动（对账口径）。

**shinychat 会话存储三件套（0.8 事故实测）**：抽屉会话 =
`record.json`（图 拓扑）+
`turns.jsonl`（**消息正文，按行**，node.turn_ids 引用行号）+ `ui.jsonl`
三件，缺一即会话不可读（抽屉整列被 parse error 绊倒）。实测
[`shinychat::chat_clear()`](https://posit-dev.github.io/shinychat/r/reference/chat_clear.html)
在 FileConversationStore 下会把三件**全部截成 0 字节**——“就地压缩/就地清
UI”方案因此作废（压缩保持归档+new_chat 路径， 等上游修）。两条纪律：①
任何”备份后恢复”必须把三件全部恢复并验证抽屉
可读，恢复完成前**备份目录禁止清理**（0.8.0 曾因此丢一段对话原文，trace
只能重建工具调用脉络、模型叙述不可恢复）；② 同步长任务（压缩摘要等）前
必须先让出事件循环画进度弹窗（[`later::later`](https://later.r-lib.org/reference/later.html)
两段式），否则 Shiny 单线程 下用户全程无反馈。

**[`ellmer::contents_replay()`](https://ellmer.tidyverse.org/reference/contents_record.html)
的版本校验认类型（0.12 实测）**：`check_recorded()` 要求
`identical(recorded$version, 1)`——整数 `1L`、字符串 `"1"` 都报
`Unsupported version 1.`，而打印出来一模一样（曾让两卷历史会话整卷打不开）。
规矩：凡往 `turns.jsonl` 写回 recorded，一律用
[`ellmer::contents_record()`](https://ellmer.tidyverse.org/reference/contents_record.html)
的 产物原样序列化，落盘前过一遍
`contents_replay()`（`.dairh_history_strip_images`
是范本）；测试夹具不许手写假结构——旧夹具就是
`version = 1L`，还把”校验通过” 断言成了正确答案。

**[`httr2::req_url_path()`](https://httr2.r-lib.org/reference/req_url.html)
是替换不是追加（0.12 实测）**：
`request("https://x/v1") |> req_url_path("/models")` 得到
`https://x/models`， `/v1` 被吃掉。0.6 起”列出模型”因此对一切以 `/v1`
收尾的 base_url 都 404。 追加用 `req_url_path_append()`，或直接
`request(paste0(base, "/models"))`。

**ellmer 避坑（0.7 实测）**：`chat_openai_compatible` 的 params
白名单不认 `reasoning_effort`——请求时警告
`Ignoring unsupported parameters` 并静默丢弃
（`chat_openai`/`chat_ollama` 才原生支持，见 ellmer NEWS
\#940/#720）。要下发它 走
`api_args`（直进请求体顶层）。规矩：凡是”params 里塞了字段却像没生效”，
先看面板子进程 stderr 再怀疑网关。 （0.5.1 起上游已修。**0.9
已落地简化**：地板升 ellmer ≥ 0.5.1，`reasoning_effort` 回归 params
单通道、api_args 旁路撤销，本地假网关复测请求体顶层可见——
“是否受支持”永远以”当前 provider
拼出的请求体”为准，这条探针法保留备用。）

**<turn@json> 是现成的原始响应通道（0.9 探明）**：`AssistantTurn` 构造时
`value_turn()` 把整个响应体挂在 `turn@json`（`class_list`
槽位），`on_request_end` 回调手里的 turn
直接可读——流式请求拿到的是合并后的最终 chunk。归一化的 `turn@tokens` 是
numeric(3)，`completion_tokens_details$reasoning_tokens` 这类
明细在归一化处被丢；generic `value_reasoning_tokens` 只有 Responses API
的 provider 实现了它、且仅 otel 遥测路径消费——要明细走 `turn@json`
自取， 不要碰 provider 层；只挑需要的字段，整个响应体不落盘。

**安装树坑（实测）**：R 装包时不会把 `man/`
拷进安装树——`system.file("man","figures","logo.png")`
在已安装的包里返回空，函数静默退化成无 Logo（无头验证走 load_all
源码目录，测不出这层）。运行时资源双备份：`man/figures/`（源码位置，load_all
可见）+
`inst/figures/`（硬拷贝，安装树一定在），查找函数两条路径都试。面板默认吉祥物
`mascot.png` 只有安装位一份（`.dai_mascot_uri()` 走
`system.file("figures", …)`，load_all 下 pkgload 会把 `inst/`
映射成安装后的布局，实测可见）。

**视觉资产管线（0.12 实测）**：`logo.svg` 里的人物是裁边、缩放到 448 px
并量化到 256 色的位图内嵌（文件自包含，约 70 KB）；各尺寸 PNG 与
`favicon.ico` 的每一档 都从 SVG 原生渲染，不缩 512 的图；渲染走无头
Chrome/Edge，字体与站点一致。 三个坑：① 开发机的 magick
`image_composite()` 不认 `CopyAlpha` 这类合成算子—— 圆形裁切别靠它，用
SVG clipPath 交给浏览器裁；② 无头截图里 CSS `border-radius` +
`background-image` 不出图，`<img>` 才稳；③ 可重复构建靠脚本里 的
`png_raw()` / `b64()` 与社交卡的匹配式：magick 写出的 PNG 带 `tIME`
块（写入 时刻），不去掉则每次生成字节都不同、git 里全是假 diff；jsonlite
的 `base64_enc` 每 72 字符折一行，内嵌进属性前要拼成单行；社交卡的 logo
块要连同行首缩进一起 匹配，否则缩进每跑一次叠深 6 格。判据：连跑两遍，14
个产物 md5 全等。

**批准门中继暗坑（0.10.0 实测，2026-12
追修）**：面板批准卡按钮走独立中继子进程 （callr::r_bg + httpuv
随机端口），三处静默失效叠加起来就是”对话几轮后点允许没 反应、120s
自动拒”：① 中继硬寿命 30 分钟且**无人重启**——过期后所有卡片的 fetch
指向死端口，门整体静默 timeout（真实会话 trace 两轮实锤）；② 等待段的
healing 只在 URL 为空时重读 `relay-url.txt`——URL
一旦发布就永不刷新，改地址/ 重启后卡片不会跟着换；③ `.always` 标记晚于
`.decision` 落盘，0.15s 轮询恰好 读到决定却没看到标记 →
“本会话总是允许”静默丢提升、下一轮同工具再弹卡。
修复口径：中继句柄必须存**环境**（`relay_box`，list
拷贝语义会把就地替换丢在 本地帧、下次 ask 又拿到旧死句柄）；等待段每 3s
探针（`ensure`：`is_alive` 检查 → callr 重启 → 子进程重写 relay-url.txt
→ URL 变了才换卡，重启阻塞 ~20s 从超 时预算里扣）；`.always`
先于决定落盘；门目录被撤（onStop）中继自查退出 + 寿命 兜底 240
分钟。规矩：**跨进程握手的每一端都要有”对面死了怎么办”的答案**， trace
里 gate=timeout 连续出现就是中继侧失联的第一症状。

**列表按值拷贝第三咬（0.11 面板实测 2/2 复现）**：swarm 等待环在函数内给
subs 填 proc/report，R 列表按值传参——调用方手里的还是空壳，收账全部落进
“0 步被终止”兜底，而子进程其实干完了活（文件已写、子分账已落）。单任务
路径无此坑、子进程级 E2E
又绕过了编排器，所以测试没拦住，直到真面板实测。
规矩：①函数内变异的集合要么放环境（`relay_box`/`allow_env` 模式）要么
**显式 return 并由调用方接住**（swarm_wait 走的这条）；②每个编排环必须
有**编排层** E2E（mock 子进程 + 真编排器），只测子进程不算数。

**文件落盘空窗竞态（0.11 CI win/mac 红唯一红点，本地 0.4
秒复现）**：决定文件 此前 fopen(“wb”)→writeBin→close 三步落盘——fopen
即创建出 0 字节文件，到 close 落盘之间存在空窗；等待环 0.15s
一扫，本地与 CI-linux 的窗口是微秒级 踩不中，CI win/mac 双核争抢 +
写入子进程刚睡醒冷页错误把窗口拉长到几十上百
毫秒，被扫中”文件存在但读空”→按已决定 break→秒退 timeout。三个诊断铁证
缺一不可：60s 预算、CI 整套件才跑 26s（秒退而非等满即铁证）、797/798
断言 计数与本地全对齐（唯一 FAIL）。这不是测试
flake：真实面板点”允许”的落盘
瞬间同样可能被扫中，批准会被误判为超时拒绝——生产级 bug。规矩：①跨进程
握手文件一律 tmp+rename 原子发布（R 侧 decide 与中继子内联同款
atomic_write，relay-url/.decision/.always/.note 四类全覆盖）；②读端永远
不信任”存在即完整”——空读不退出、续扫到非空才算数（防御任何外来裸写者）；
③复现竞态别靠碰运气，把空窗人为拉长（持文件 1.5s 不写）即可确定性钉死；
④诊断”超时”类失败先看墙钟——预算 60s 实际 0.4s 返回，说明走的根本不是
超时路径，别去调预算。

**Windows 的药方别开成全局处方（0.11 mac CI 追修）**：绘图掩码的 cairo
强制源于 Windows 嵌套 callr 的 GDI 之坑，第一版却全平台生效——mac CI 实测
强制 cairo 型 png 开设备不报错却不落盘，而同一进程里平台默认（quartz）
正常、子进程里 cairo 又正常，主进程 cairo 链路诡异但结论一致：**最小干预
——只修坏的平台，别让没坏的平台陪着吃药**。规矩：①平台特定的 workaround
落地时就写平台守卫（`.Platform$OS.type == "windows"`）；②跨平台断言
（units=px、目录预检）与平台强制（type=cairo）拆成两个闭包签名， formals
可直接断言策略；③测试断言带环境自证（失败时 fail() 附
bitmapType/cairo/aqua/devs），下一份 CI 日志不必再猜。

**裸 callr 子进程闭包必须自带助手（0.11.1 台式机 R 4.3
批准卡点不动实测）**： 中继是裸 callr 子进程——序列化会切断 daiRH
命名空间环境链（子进程内
[`exists()`](https://rdrr.io/r/base/exists.html) 对包内函数一律
FALSE，不会自动加载包），而其点击回调里用了 `%||%`——该函数 **R 4.4.0
才进 base**，包却声明 `R (>= 4.1)`。开发机 4.6.1 靠 base 版 `%||%`
侥幸全绿；台式机 4.3.3 上回调抛 `could not find function "%||%"` 被
httpuv 吞成 HTTP 500，决定文件永不 落盘——批准卡点了毫无反应、等满 120s
超时。同根因副案：run_r_code 子进程裸调 `.dairh_graphics_prelude` 一直被
tryCatch 静默吞，**0.11 绘图掩码从未在目标子进程里生效**——开发机/CI
全绿只因平台默认 png
碰巧也能落盘、测试只断言了文件落盘。规矩：①裸子进程闭包用到的每个
助手要么内联定义（or2/atomic_write 模式）要么显式 `getFromNamespace`
（需要真包函数时）——绝不裸调命名空间函数、不依赖宿主 R 版本的新 base
函数（`%||%` 是 R 4.4 新货）；②静默吞错的 tryCatch 叠加”平台默认
碰巧能用”是掩码失效的完美配方——子进程内机制的生效断言必须在子进程
里取证（run_r_code 里打 `formals(png)$units` 应为 “px” 而非 “in”）；
③文件级 mock 永远测不到”序列化跨进程”这一层，子进程服务（中继 HTTP、
run_r_code 掩码）必须配真子进程 E2E（起真 httpuv、真发决定四态），让 CI
的老 R runner 替用户先踩雷。

**`mirai::daemons(2)` 不等于工具循环在 worker（0.13
规划期误判）**：面板启动 设了 `daemons(2)`，`R/gate.R`
文件头也按”工具循环跑在 mirai worker”的原始
设计写着——但实测（`R/app_shiny.R` 的 0.10 批注、`R/gate.R` 直连架构注、
NEWS 0.10.0 三处一致）`ExtendedTask$invoke` 在 daemons
已设时仍同步执行， 工具循环跑在 Shiny 主线程。误判的代价：据此推出”swarm
等待不冻面板、中继 可以去掉、等待环应异步化”——三条全错，`daemons(2)`
只是保险。判据： `sw_send` 依赖 `panel_gate_ui$session`（不进
state、不序列化进 worker）， 工具循环若真在 worker
里，进度卡根本到不了浏览器。规矩：①判断”代码跑在
哪个进程”以带实测记录的注释 + 可观察旁证为准，不以”设了什么”推断；
②等待环不泵任何事件——[`later::run_now`](https://later.r-lib.org/reference/run_now.html)
在真面板里会级联进 shiny 的 serviceApp
卡死；③”异步化”要动的不是等待环而是工具闭包（promise 链 + `promises`
依赖 + 五个进行中操作的守卫），另立项、先实测再做。

**时刻与秒数不能混比（0.13 修复，0.11
起潜伏）**：`deadline <- t0 + wall` （POSIXct）却拿
`as.numeric(difftime(now, t0, "secs")) >= deadline` 去比—— 已耗秒数对
epoch 秒，永假，`delegate_wall_s` 从未生效。parse、check、全部
测试都过，只因没有一条测试让墙钟真的到点。规矩：①时间比较两边同类型同
单位（时刻比时刻、时长比时长）；②每条”超时/上限”类逻辑必须有一条**真到点**
的测试——下限做成 option 钩子（`daiRH.swarm_wall_min`），3 秒跑完。

**常驻 worker 的两端都要有”对面死了怎么办”（0.13）**：`R/rworker.R` 的
worker 是裸 callr 子进程，靠目录里的文件协议通信。客户端死：worker 空闲
10 分钟退出、目录被撤即退；worker 死：客户端按 pid + 创建时间判活（防
pid 复用）后重新选举启动；C 层阻塞由客户端看门狗按 pid
强杀。三个实测细节： ①`setTimeLimit` 到点抛的 condition 类是
`simpleError`（**没有** `"timeout"` 类），只能按消息文本认——写成
`inherits(e, "timeout")` 会把超时报成普通
报错；②受监督句柄必须持有（`.dairh_harness_env$rsess_procs`），被 GC
回收 会关掉 Job、连带杀掉
worker；③杀进程后要等它真的退出再撤目录——删除挂起
中的文件打不开，Windows 上留半截目录（`Permission denied` 警告）。

**子进程里跑的是已安装的包，不是源码（0.13 实测）**：swarm
子进程、批准门 中继、常驻 worker 都是 callr 子进程，经
`getFromNamespace(..., "daiRH")`
加载**库里的已安装包**；[`pkgload::load_all()`](https://pkgload.r-lib.org/reference/load_all.html)（[`devtools::test()`](https://devtools.r-lib.org/reference/test.html)
的默认
路径）管不到子进程——实测父进程看得见新函数、子进程加载的是旧安装。后果：
改了要在子进程里跑的代码后本地测试全绿，测的却全是旧安装。规矩：本地
验证走 `R CMD check`，或先装到临时库再把临时库放到
[`.libPaths()`](https://rdrr.io/r/base/libPaths.html) 最前 （CI 的 check
从源码安装，不受影响）。

**R 的 [`{}`](https://rdrr.io/r/base/Paren.html)
块内语句分隔靠换行，逗号是语法错误（0.14 实测）**：给
`if (...) { "..." , "..." }` 这类提示词列表追加元素时顺手写了逗号，parse
报 `unexpected ','`，报错定位还落在长字符串行尾。`{` 块内表达式之间只
换行；逗号只属于 `c(...)` 与函数参数。

**拓扑排序的收尾轮会误报环（0.14 实测）**：Kahn 式”每轮完成当前无依赖者”
的实现，若退出条件只看本轮 `prog`，全图完成后的**最后一轮** `prog=FALSE`
会被当成环——`if (all(done)) break` 必须放在 `prog`
判定之前。单测与端到端 两处都钉住了这个行为。

**shinychat 0.5 busy 期锁的是”提交”不是编辑器（0.14 探明）**：JS
提交回调 以 `inputDisabled` 硬闸（Enter/发送按钮/程序化
`update_chat_user_input` 三 条路全丢），无公共开关，CSS
无能为力；`chat_server` 会无条件下发 `update_cancel`
打开取消通道——Esc/Cancel 对模型流式响应段即时有效，工具
执行段不可达。busy 判定别去猜它的按钮类名，用 `shiny:busy`/`shiny:idle`
事件（覆盖整个同步工具循环）；工具段的用户消息必须走文件 + 中继（见
`R/gate.R` 头注）。

**testthat 的 helper 按文件名字母序可见（0.14 实测）**：所有 test-\*.R
被 source 进同一环境，但**按字母序**——`test-swarm-board.R` 排在
`test-swarm.R` 之前，里面用 `.swarm_mock` 会 object not found。跨文件
helper 放 `helper.R`（最先 source），或直接追加进定义它的已有文件。

**Shiny 1.14 的 `addCustomMessageHandler` 拒绝零参 handler（0.14
实测）**： `Shiny.addCustomMessageHandler('x', function() {...})`
在注册时就被抛 “handler must be a function that takes one
argument.”——同一个 `<script>`
块里**排在它后面的语句全部不再执行**，而错误只进浏览器 console（面板
stderr 看不到）。0.14 的前端补丁因此整块失效（停止按钮永隐、回车不拦、
无气泡），排在它**前面**的单参 handler 却照常注册、消息照常到达——
“半执行状态”的假象非常迷惑（服务端自定义消息有值、其余全无）。规矩：
所有 custom message handler 一律写 `function(msg)`；排查面板前端问题先看
浏览器 console，或用 browser-use 直连面板 evaluate 分段重放定位。
**同族坑——DOM 时序**：脚本块在 UI
渲染流里同步执行，`const el = getElementById(...)`
在目标元素渲染**之前**会把 null 缓存住，之后所有 `if (el)` 分支全跳过
（实测：按钮移到脚本块之后渲染，显隐整体失效）。规矩：抓元素放在
函数调用时现取，不缓存顶层 const；点击类用 document 事件委托。

**busy 信号别用 `shiny:busy/idle`（0.14
实测）**：它按”每个计算任务”翻转——
模型流式响应期间主线程在泵事件，面板定时器（变更徽章 2s、待发提示
400ms） 每个 tick 都会瞬间
busy→idle，挂在它上面的显隐逻辑一闪一闪。轮次的可靠 信号是 shinychat 的
`chat_mod$status()`（整轮 streaming 不间断），由服务端
推自定义消息给前端。显隐若必须改变布局，用 `visibility` 而非 `display`
（占位不变，不会把输入框顶得上下跳）。

**ellmer 的 tool 参数数组会被塌成 data.frame、依赖列整体字符串化（0.14
实测）**： 模型传 `depends_on: []` 与 `["a","b"]`
混排后，参数对象里拿到的是 deparse
残渣字符串（`"character(0)"`、`'c("a", "b")'`）——校验器用 `%in%`
逐元素比对时整串必然不在名单里，“无依赖”和”合法依赖”全被判非法。
三层规范化（嵌套 list 摊平 → deparse 壳剥除 + 引号清理 → 逗号兼容拆分）
在归一化与校验两侧都做（`.dairh_swarm_flat_names`），测试钉住残渣形态。

**固定条多卡堆叠会被面板裁掉（0.14
实测）**：批准卡/任务板卡/进度卡都注在 聊天流下方的
`#gate_bar`，无高度上限时超出视口的卡直接不可达（用户”下拉 不了”）。给它
`max-height + overflow-y:auto`（内部滚动），并让 append handler 把新卡
`scrollIntoView`——新卡一出现就滚到眼前。

**卡片通道（panel_gate_ui）的 onStop 竞态（0.14 实测）**：通道引用是
“最后连接者生效”的全局，浏览器重连时**新连接先注册、旧会话的 onStop 后
触发**——旧 onStop 直接 `panel_gate_ui <- NULL` 会把新会话的通道整个
清空，之后批准卡/任务板卡/进度卡全部静默丢失（用户看不到确认卡、模型报
“等待确认超时”）。修：注册按 session token
分账（`panel_gate_ui_by_token`， 读取走
`.dairh_gate_ui_for(dir)`），onStop 只清自己 token 的条目、旧全局
字段仅在仍指向自己时清。

**`paste0` 遇向量参数会逐元素回收（0.14 实测，连环双 Bug 之一）**：
`.dairh_board_card_html()` 的模板里 `..., ov, rows, ...` 直接把长度 =
任务数 的 `rows` 放进 `paste0`——R 的 paste0
对向量参数返回**逐元素**的字符向量， 3 个任务就产出 3 张**同
data-gate-id** 的完整卡片，jsonlite 序列化成 `{"html": [...]}`
数组、前端 append 再叠 N 份（实测”三份同 id 卡”的真因， 并非服务端 clear
失效）。规矩：HTML 模板函数返回值必须是长度 1—— 多行拼接一律
`paste(rows, collapse = "")`（同文件 `.dairh_swarm_card_html()`
是范本）；防御性的 `length(html) == 1L` 断言进测试。

**[`shiny::HTML()`](https://rstudio.github.io/htmltools/reference/HTML.html)
对字符向量用空格拼接、没有换行（0.14 实测，连环双 Bug 之
二）**：实测渲染出的 script `newlines = 0`——JS 里一行 `//` 注释会把后面
整段代码吃成 SyntaxError，花括号未闭合，同块内所有 handler
一个都注册不上 （三个卡片 handler
全灭、停止按钮永隐、回车不拦——错误只进浏览器 console）。
规矩：`shiny::tags$script(shiny::HTML(paste(c(...), collapse = "\n")))`；
说明性注释写在 R 侧 `#`，绝不写进 JS 字符串；append handler 对
`msg.html`
做标量归一化（`Array.isArray ? join('') : String(...)`）防数组入参；
测试渲染真实 UI、断言每个 script 含换行且无 `//` 注释（有 V8 就再
`new Function` 校验零 SyntaxError）。

**bodyless 204 预检会让 curl 连接池复用读出 “invalid status line”（0.14
安全加固实测）**：OPTIONS 预检回 204（无 body、不写
Content-Length）后，同一 curl 连接池里后续请求偶发报 “Weird server
reply: Invalid status line”——满载下第一个走完整路径的 POST
就中招（单跑复现不了、全量挂过一次）。规矩：中继**所有**响应都带显式
Content-Length（预检改 200 + 空 body，CORS 接受任意 2xx）；403/405
早退响应再带 `Connection: close`
不入池；策略测试按真实顺序在单进程内连发同一序列（复用连接池）而不是每请求独立直连。

**共享指针文件 = “最后写者赢、先确认者误删”（0.14
实测）**：任务板应急兜底最初用单个共享
`pending-board.txt`——双面板并发时互相顶写，先确认一方 `unlink`
会删掉对方正在等的指针（对方永远确认不了）。规矩：跨进程/跨会话的待处理状态按（token,
id）**一指针一文件**放目录（`pending-board/<tok>-<id>.txt`），确认只删自己那份；消费方按
mtime 排序 + `which`
参数挑选，多个待确认就列出来让人挑。普适教训：任何”全局单文件做状态”的设计先问一句”两个会话同时来怎么办”。

## 发布清单

1.  改名包：`DESCRIPTION` Version → NEWS.md 顶部加段 → 测试全绿 →
    roxygenise + fix_rd.R → **本地 R CMD
    check（`--no-manual --as-cran`， 见常用流程第 2 步，Status: OK）** →
    pkgdown 重建。 （0.5.0 曾因只跑单测不跑 as-cran
    检查，`dairh_read_skill.Rd` 漏 `@param name` 直接四平台齐红——warn
    级才会伤盯 CI 的人，别省这道门）
2.  **产出文档同步**（细节见”产出文档”一节）：维护者本地派生文档按新版口径
    过一遍才算发完。
3.  `git status` 自查无额外杂物后由维护者 commit + push（等 CI
    四平台绿）。
4.  `git tag vX.Y.Z` 并推送；GitHub Release 页描述贴 NEWS 对应段落；
    `docs/CNAME` 仍在。
5.  发版前后跑一遍密钥足迹自检（仓库/tarball/历史三面）。

## 产出文档（规定）

- 存在一批**维护者本地维护的对外派生文档**（技术文章、论文材料、软著登记
  材料等），它们**不进包仓库**，与包目录平行的本地工作区集中存放。
- **同步义务**：每次发版（发布清单第 2 步）按新版口径同步这批文档；具体
  清单、路径与动作列表维护在产出工作区自己的 README 里，**不写入本文件**
  ——本文件是公开页（pkgdown 会把根目录 .md 收进站点），凡”仅存在于本地
  的事实”（文件路径、提交状态、日期）不得在此出现。
- 红线对其同样适用：不出现内网/校园地址、API key、上游工具品牌名；
  软著日期与证件信息永远只由维护者本人确定，助手只代笔技术内容。

## 文档站双语化（规定）

- **目标**：`https://gisersqdai.top/daiRH/` 中英双语——中文主站 +
  英文入口， 顶部互链语言切换。
- **现状（方案 B 已落地）**：中文主站内容不动；`_pkgdown.yml` 导航右侧挂
  `EN → en/index.html`（pkgdown 会按页面深度自动改写成
  `../en/index.html`， 0.5.0 后实测）；英文入口是**静态页**
  `docs/en/index.html`（复用主站 `deps/` 资产与
  logo，随发版手工同步内容）。已实测两个耐性：pkgdown 重建 **不清除**
  `docs/en/`（自动生成 `en/index.md` 文本镜像，照抄 llm-docs
  机制），CNAME 不丢。函数参考仍以中文保留 + 英文页深链（功能页 usage
  代码 通用）；英文 NEWS 摘要后补。
- **升级路径（方案 A，暂缓）**：双 pkgdown 配置两份站点做多语言全镜像；
  参考页 Rd 说明全中文，全镜像前需要批量英化 roxygen 文案（成本高，等英
  文读者真实增长再上）。
- **同步义务**：英文页内容随发版同步（并入发布清单第 2 步）；若未来某次
  pkgdown 升级改变清理行为导致 `docs/en/`
  被清，重建后按本节重新补回静态页。
