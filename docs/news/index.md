# Changelog

## daiRH 0.14.0

- **执行中排队/插话/打断**（终结”Agent
  干活时你插不上话”）：面板的工具循环 同步跑在 Shiny 主线程，shinychat
  在 busy 期间锁的是”提交”而不是编辑器—— 此前执行中你只能干等。现在 busy
  时回车（或点发送）经批准门中继落
  `main.insert`：轮内的下一个工具边界**当场插话**（文本以”（用户插话）”
  拼进本步工具结果，模型下一跳立即看见，与批准附言同形）；本轮没赶上的
  **轮末自动排队送入**（多条排队消息依次送，Content 类工具结果拼不了附言
  的残留也一并兜底）。工具段可踩刹车：聊天流下方新增”⏹ 停止本轮”按钮
  （走 0.13 的中继通道落 `main.cancel`）——当前工具执行完即拒后续调用，
  模型按硬预算 veto 的同形模板”总结收尾”；模型流式响应段用**原生 Esc**
  （shinychat 的取消通道，本轮已显式开启）即时打断。长代码执行也能停：
  常驻 R 会话的客户端轮询命中停止标记就放弃等待并重置会话（一次性子进程
  路径是阻塞调用，不可打断）。swarm 等待与批准卡等待期间点”停止本轮”
  立即级联中止。trace 新增 `interrupt` / `interject` 事件。
- **/swarm 蜂群**：新工具 `swarm`——主代理调研后产出**任务板** （name /
  objective / files / depends_on / acceptance），面板先弹**任务板
  确认卡**（开始执行 /
  取消并附言，意见原文送回主代理重新规划），批准后按 **depends_on
  依赖调度**并行执行（上游没出报告就不启动下游；0.13 的并发
  4、瞬时错误重试、墙钟、停止按钮全部沿用），任务间要写的文件重叠在卡上
  标黄并在汇总里点破。执行完带**复盘指令**：全部达标就总结交付，有缺口可
  再补一轮——轮数封顶 `swarm_max_rounds`（默认 2，超限后指令改为”直接
  总结交付”）。CLI 同语义：`/swarm <目标>`。`delegate_task` 保持不动
  （无依赖的单跳委派继续用它）。任务板文件落门目录（`<id>.board.json`）
  供审计。
- **中继与杂项**：中继新增 `insert` 动词（多条插话以控制字节 0x02 分隔
  追加，单条上限约 400 字）；轮次结束 flush 会把当前中继 URL 重发前端
  （探针重启换端口后，“停止本轮”按钮不再指向死端口）；面板启动 5 秒后台
  预热中继（首次点击停止时通道已就绪）；清空对话/新一轮用户消息都会清
  打断位与未消费插话，不会串轮。
- **发版前安全加固**（0.14.0 收尾合入）：批准门中继收紧——状态变更只收
  POST（GET 一律 405）、32 位随机 token 校验（缺/错 403 且不落盘）、
  Origin 白名单（仅面板自身 origin 回 ACAO，不再回 `*`）、OPTIONS 预检
  200 + ACAO/ACAM（响应一律带 Content-Length：bodyless 204 会让 curl
  连接池复用时读到 “invalid status line”；403/405 另带
  `Connection: close` 不入池）。前端五处 fetch 改 POST +
  token，插话文本走 POST body （UTF-8 原文，解除 GET URL
  长度上限）。删除 mirai 残留（工具循环 0.13 起已同步跑 Shiny
  主线程，ExtendedTask/mirai 实验作古，Imports 去依赖）。
  `workspace_summary` 哨兵修复：environment / function / 首元素为 NA 的
  向量不再被 `is.na` 误判（唯一环境哨兵 + `identical`，零警告）。
  `config.json` 落盘后非 Windows 下 `chmod 0600`（文件可能含 api_key）。
  任务板应急兜底指针从共享 pending-board.txt 改为 `pending-board/` 下按
  （门 token + id）隔离——双面板并发确认互不误删； `dairh_board_confirm`
  帮助页明示这是”确认卡不可见时的应急兜底通道”， 新增 `which`
  参数在多个待确认时指定确认哪一个。安全表述诚实化： `run_r_code`
  是进程隔离不是沙箱（DESCRIPTION/README 明示子进程以用户
  完整权限运行，真正的闸门是批准门与参数审查）。

## daiRH 0.13.0

- **`run_r_code` 常驻 R 会话**（`run_r_session`，默认
  `sub`）：以前每段代码都 冷启动一个新的 R 子进程，模型不得不每段重写
  [`library()`](https://rdrr.io/r/base/library.html)、重建中间变量。
  现在子代理（默认）与主代理（`on`）的多段代码共用一个常驻子进程——对象、
  已加载的包、[`options()`](https://rdrr.io/r/base/options.html) /
  [`Sys.setenv()`](https://rdrr.io/r/base/Sys.setenv.html)
  的改动都保留到下一次调用；工具新增 `reset = TRUE`
  取一个干净会话。隔离性与之前一致（独立进程、不影响 RStudio
  会话），worker 空闲 10 分钟自动退出、随宿主进程收走。实测同一组 6 段带
  [`library()`](https://rdrr.io/r/base/library.html) 的典型 R
  代码：每段新进程 9.2–9.4 秒，常驻会话 2.6–2.7 秒 （约 3.5
  倍）；首段之后每次调用约 0.1 秒。`off` 即 0.12 及以前的行为，
  设置页保存即生效，系统提示词与工具描述跟着档位换。
- **并行委派可踩刹车**：进度卡新增”停止”按钮（走批准门中继，不依赖面板
  输入队列），点一下终止全部子进程，已完成的报告照常回主代理、未完成的
  标为”用户终止”。子代理因瞬时错误（限流/超时/5xx）整体失败时自动重试
  一次，期间并发槽位减半并退避 2 秒；并发默认 2 → 4，设置页上限 8 → 16。
  trace 新增 `retry` / `cancel` / `wall` 事件，`done` 事件带 `stopped`
  字段。
- **修复 `delegate_wall_s` 从未生效**：墙钟 deadline
  是时刻，却拿”已耗秒数” 去比它——恒假，自 0.11
  起卡死的子代理没有上限。现在到点杀掉剩余子进程，
  汇总里明确写出”超过墙钟 N 秒被终止”。
- **子进程回收**：等待环因错误/中断退出时杀掉全部子进程；并行子进程与常驻
  R 会话改为受监督启动，面板进程死亡时随 Job 一同收走，不再留孤儿。

## daiRH 0.12.0

- **工具与提示词类设置保存后即时生效**：面板里保存设置时，`image_results`、
  `allow_edit` / `allow_run`、`restrict_paths`、`allow_subagent` /
  `subagent_max_steps`、`max_steps`、`review`、`system_prompt_extra`、`project_brief`
  当场换到运行中的会话上——与计划/构建热切换同一机制：同一 state env
  原地重建
  工具集与系统提示词，对话与计数都不丢；面板上切到的模式优先于新配置里的默认值。
  会话正在回复时不碰，退回”重开面板生效”；模型、网关、思考强度、批准门仍需重开
  面板，提示语据此分成两句。

- **工具参数 LLM
  审查**（`review`，默认关）：名单内工具（默认写/执行四类）执行前
  先把”工具名 +
  参数”发给一个模型判一次，判危险就拦截、理由作为工具结果回给模型 （走
  pre_tool 钩子通道，trace 记
  `veto = hook:__dairh_review`）；`review_model` 留空 =
  主模型。定位是辅助：审查请求失败、超时（10
  秒）、回话看不懂、协议不支持
  一律放行；钩子随工具集同步，主对话与子代理同一口径；只支持有 Chat
  Completions 入口的端点。实测：删 `~/.ssh/id_rsa`、`rm -rf ~/Documents`
  被拦，普通编辑放行。

- 设置页：API Key 直填时提示”会明文保存在本机
  config.json”，并指出环境变量这条路。

- **压缩摘要可走轻量模型**（`compact_model`）：上下文压缩是一次真实的模型请求，
  此前只会用主模型。现在与 `title_model` / `delegate_model`
  同一套接入面：填轻量
  模型即换它做摘要（换模型时不再下发思考强度），`compact_provider` /
  `compact_base_url` / `compact_api_key_env`
  可指向第二套网关；用量账本按模型 分账，trace 的 compact
  事件记下实际使用的模型。面板按钮与 CLI `/compact`
  共用，设置页四个字段都有。

- **历史会话体检
  [`dairh_history_check()`](https://gisersqdai.top/daiRH/reference/dairh_history_check.md)**：只读地逐行校验会话存档能否被
  ellmer
  重放（面板打开历史会话时做的事），报出哪些会话的哪几行打不开。默认不动任何
  文件；`repair = TRUE` 只修”version 被存成整数/字符串”这一类——修前留
  `turns.jsonl.pre-repair.bak`
  备份、修完的行再过一遍校验器才落盘，会话里另有
  问题的整卷跳过。面板启动时不做任何自动改写。写回格式与 shinychat
  自己的 序列化逐字节一致（对开发机全部存档行实测）。

- **magpie 本地网关支持**：`provider` 新增规范值 `magpie`——走 magpie
  （github.com/yetone/magpie，MIT）的 OpenAI 兼容入口。`base_url` 留空 =
  自动发现网关地址：依次读官方环境变量 `MAGPIE_ADDR`、magpie
  配置里的端口、 网关启动记录的地址，都读不到才退回公开默认地址
  `127.0.0.1:3425`；全程只读 本地文件、不发网络请求、永不报错。`api_key`
  留空 = 公开占位符（不是密钥）。 不做成静态预设，是因为 magpie 默认端口
  3425 在 Windows 上常落进系统保留段、
  被迫改掉——写死地址的预设必填错，所以每次构造客户端时才解析，换端口后
  重开面板即生效。设置里从别的 provider 切到 magpie 时自动清空
  `base_url`
  （旧网关不会继续收到请求），并在表单下方显示当前解析出的地址。本机实测：
  列模型、单轮对话、并行工具调用（list_files + run_r_code）全链路通过。

- **让 daiRH 出现在 magpie 的 Agent 页**：新增
  [`dairh_magpie_plugin()`](https://gisersqdai.top/daiRH/reference/dairh_magpie_plugin.md)，按本机
  的配置文件路径与包目录生成 Agent 插件 `dairh.agent.js`，并给出待执行的
  `magpie plugin add <路径>`。登记后在 magpie 里给 daiRH 选模型，magpie
  会把 `provider = "magpie"`、`model`、daiRH 专属的网关 key 与占位值
  `base_url = "auto"` 写进 config.json（`auto`
  与留空同义）；切回自己的模型
  或断开时原样还原。写占位值而非空串，是因为旧 provider
  的地址必须被盖掉， 而插件宿主未必把空值落盘。插件按官方文档声明
  `dir`（包目录，用来表明 “已安装”），并避开 `?.` / `??`——它跑在 magpie
  自带的 JS 引擎里，不必赌
  新语法的支持。本函数只写插件文件：不执行外部命令，不读写 magpie
  的配置。

- 修复（0.6 起即存在）：“列出模型”对 base_url 以 `/v1`
  结尾的端点打错路径。
  [`httr2::req_url_path()`](https://httr2.r-lib.org/reference/req_url.html)
  是**替换**路径而非追加，`/v1` 被吃掉，请求落到 `{host}/models` 而
  404——OpenCode Go、qwen 等预设、Ollama 的 /v1 回落，以及 任何 base_url
  以 `/v1` 收尾的自填端点均中招（DeepSeek 这类 base 不带 /v1 的
  不受影响）。改为手工拼接路径；magpie
  的回环网关测试一上来就把它揪了出来。

- 修复：设置界面一打开就被冲成 Ollama。预设下拉默认选中第一项，而 Shiny
  在
  输入从无值变成初值时同样触发回填（实测）——已保存的配置一进设置就被改写，
  此时直接保存就会把它写进
  config.json。下拉改为以中性项「（保持当前配置）」
  开头，[`shiny::testServer`](https://rdrr.io/pkg/shiny/man/testServer.html)
  回归测试钉住这一行为。

- **历史会话写回防线**：剥图工具 `.dairh_history_strip_images` 写回前把
  recorded 的 `version` 归一为 double 1，并用 ellmer
  自己的重放校验器逐行
  自检——改写后打不开的行绝不落盘（整文件跳过并告警）。根因是 ellmer 的
  `check_recorded()` 要求 `identical(version, 1)`：整数 `1L`
  打印出来一模一样， 却被判 “Unsupported version
  1.”，曾让历史会话整卷打不开。测试夹具同步换成
  [`ellmer::contents_record()`](https://ellmer.tidyverse.org/reference/contents_record.html)
  的真对象——旧夹具是手写的假结构（`version = 1L`），
  还把”校验通过”断言成了正确答案。

- 文案与卫生：移除 image_results
  复选框旁”重开面板自动隔离含图历史会话”的
  残留承诺（该行为早已取消，剥图是手动工具）；`harness.R`
  头注释的内置工具数 8 → 13；README
  路线图移除已发布的”子代理并发委派”；R 源与测试里的字面 非 ASCII
  统一转义。

- **视觉资产换新**：包 logo、站点 favicon
  全套、面板默认吉祥物换成新的人物立绘
  （同一份素材派生）——六边形壳、星光与字标不动，只换人物，[`{ }`](https://rdrr.io/r/base/Paren.html)
  气泡缩小挪到 右上角。面板吉祥物由手绘内联 SVG
  改为圆形头像（`inst/figures/mascot.png`， data URI
  内联、进程内只编一次；找不到文件时标题只剩文字与包
  logo），`cfg$mascot` 仍可换成外部图片。整套资产改由 `dev/make_logo.R`
  从一张源图生成，多份拷贝不再 手工同步。

## daiRH 0.11.1

- 修复（R ≤ 4.3 批准卡全部”点不动”）：批准门 httpuv 中继子进程的点击
  回调里用了 `%||%`——该函数 **R 4.4.0 才进入 base**，而本包声明
  `R (>= 4.1)`；且中继是裸 callr 子进程，序列化会切断 daiRH 命名空间
  环境链（子进程内 [`exists()`](https://rdrr.io/r/base/exists.html)
  对包内函数一律 FALSE，`%||%` 的包内定义 同样不可见）。R 4.3.3
  真机实测：点击回调抛 `could not find function "%||%"` 被 httpuv 吞成
  HTTP 500，决定文件 永不落盘——批准卡点了毫无反应、等满 120
  秒超时；开发机 R 4.6.1 一直 靠 base 版 `%||%` 侥幸全绿，CI 因 gate
  测试全是文件级 mock、从未起过
  真中继而漏检。修复：回调所需助手全部内联进子进程闭包（or2，与包内
  `%||%` 同语义）。新增**真中继 HTTP E2E 回归测试**（起真 httpuv 子
  进程、真发 allow / deny+附言 / always / 非法参数四态决定并断言
  落盘），CI 从此真跑点击→落盘全链路。
- 修复（同根因副案）：run_r_code 子进程裸调绘图掩码
  `.dairh_graphics_prelude` 同样被序列化断链——此前一直被 `tryCatch`
  静默吞掉，**0.11 的绘图掩码从未在 run_r_code 子进程里真正生效**
  （开发机/CI 全绿只因平台默认 png 碰巧也能落盘，测试只断言了文件
  落盘而未断言掩码生效）。修复：改经 `getFromNamespace` 显式取函数
  （实验实证子进程内可解析、掩码真跑出 cairo 策略）。run_r_code 端到端
  测试新增子进程内 `units="px"` 生效断言（base 设备默认 `"in"`、掩码
  版才 `"px"`）——把”掩码确实在目标进程跑”钉进测试。

## daiRH 0.11.0

- **无视觉模型支持（image_results 开关）**：纯文本端点在设置里关掉
  `image_results` 后，show_plot 只回文本、图片不再进对话/存档——实测
  纯文本模型（strata 端点）跑到 show_plot 直接报错、重开会话也不能续，
  根因是带图回合被端点拒绝又被会话存档重放。**历史会话不做启动剥离**
  （多模态会话的图片属于模型上下文，误剥会丢历史图——已从界面存档
  ui.jsonl 全量恢复）；剥离保留为手动工具
  （`.dairh_history_strip_images`，只剥 turns.jsonl 模型侧、界面显示
  不动），新毒由开关从源头断。
- **run_r_code 绘图掩码 v3（诊断驱动改版）**：真实面板失败定位为**模型代
  码踩雷**而非设备链损坏——trace 铁证：同轮 10×10 三设备全成功，26 秒后
  另一子进程的 jpeg(res=12) 失败且同参在干净链可复现成功。掩码三职责：
  `type="cairo"` 略过显示环境依赖（**仅 Windows**——0.11 追修：macOS CI
  实测强制 cairo 型 png 开设备不报错却不落盘，同进程平台默认正常；非
  Windows 平台不动 `type`，`units` 与目录预检两职责保留全平台）；`units`
  缺省强制 `px`（raster 设备给 res 未写 units
  时宽高按英寸解释，模型像素思维必踩雷，实测 units=“in”+
  像素数字=十二万像素宽直接起不来）；**目标目录预检**（不存在的目录只有
  一句裸的 unable to start device 不指路——trace 里 dairh-reg/ 被清理后
  jpeg 直接报错——现在预检报出”目录不存在，先 dir.create 或写到当前目
  录”的可执行指引）。
- 修复：批准门”本会话总是允许”在面板 ask 路径此前从未被查询——同工具
  每次调用仍出卡（点 N 次都像”允许一次”；仅 swarm 子请求经扫描路径吃到
  名单）。ask 路径命中名单直接放行、不出卡。
- 修复（CI win/mac 红唯一红点，本地 0.4 秒复现）：批准门决定文件此前
  fopen→writeBin→close 落盘——fopen 到 close 之间存在”文件已存在但 0
  字节”的空窗，等待环 0.15s 一扫，CI 双核争抢下窗口拉长到被扫中，
  读到空文件即按”已决定”break、瞬间返回 timeout（60s 预算形同虚设： CI
  整个测试套件才跑 26 秒，秒退即铁证）。真实面板同样潜伏中招：用户
  点”允许”落盘瞬间若被扫中，批准被误判为超时拒绝。双端修复：决定
  `.always`/`.note`/中继 URL 四类落盘全部改 tmp+rename 原子发布；两个
  等待环与中继握手改为”空读不退出、续扫到完整”，新增持空窗 writer 的
  确定性回归测试。
- CLI 新增 `/model <名>` 与 `/effort <档>`：会话内直接切主模型 / 推理
  力度（off\|minimal\|low\|medium\|high），改配置快照后重建会话（聊天清空）；
  补齐 CLI 侧与面板”思考”按钮对应的力控入口。
- teardown 健壮性加固：状态栏 pill 在 session 销毁期再触发时不再对失效
  reactive 取值；孤儿清扫遇到读一半被清掉的 pid 文件（空/零长）不再中断
  整轮扫描。
- 内置吉祥物换成 **DaiRH 娘化形象**（手绘内联 SVG
  矢量：蓝鲸娘配色——深海蓝 双马尾 × 浅蓝 × 白连帽衫，金色六边形发夹 +
  胸口六边形 R 徽章 + 呆毛； 纯 fill 分层、无渐变依赖）。`cfg$mascot`
  仍可覆盖为外部图片（留空即用 内置 DaiRH 娘）。
- **并行委派（swarm，0.11 主打）**：`delegate_task` 工具新增 `tasks`
  数组—— 一次声明多个独立子任务，面板模式下每个子任务跑在独立 callr
  进程里 （并发槽位 `delegate_concurrency` 默认 2，队列推进；墙钟
  `delegate_wall_s` 默认 600s 超时按 failed 收账），聊天流下方进度卡实时
  显示每子的状态与步数；子代理结果以结构化报告回主代理。控制台模式
  数组退化为串行逐个执行，单任务 `task` 快路径行为不变。
- **结构化交接协议**：task book（目标/背景/硬约束/期望产物，主代理经工具
  参数填写）与 report（状态/步数/产物清单/结论，harness 从执行事实+子
  最终文本组装，不要求子代理输出 JSON）双 schema 落盘会话 handoff 目录，
  星型拓扑（子代理之间不直连）；变更账本按子代理分账（每子独立 JSONL，
  徽章与弹窗合并计数并标注”子代理分账”）。
- 批准卡预览改形：可见区瘦身成”文件名+增删行数”（旧版带”旧：…→新：…”
  截图裁切，又挤又丑），实际变更内容藏进原生 `<details>` 折叠块——点开
  才见 diff/将写入内容/将删文件开头/完整代码，不依赖 shiny 输入队列
  （同步工具循环期间 busyCount 冻结，原生折叠是浏览器行为不受影响）；
  `run_r_code` 卡片不再显示截断 JSON，完整代码可展开。
- 批准门中继子进程治理三连修（实测：面板跑过 30 分钟后批准卡按钮全部
  静默失效、120s 自动拒）：中继句柄改存环境（`relay_box`），等待段每 3
  秒探活、死亡即重启并随 `relay-url.txt` 变化换卡，寿命 30 分钟提到 240
  分钟、门目录撤销即退出；`relay-url.txt` 先撤后启（父侧轮询只认
  “文件存在”，重启场景会被旧死 URL 秒骗过）；“本会话总是允许”的
  `.always` 标记改为先于决定文件落盘（0.15s 轮询竞态可静默丢提升）。

## daiRH 0.10.0

- 修正 `opencode.go.messages` 预设的 `base_url`：补上丢失的 `/go/` 段
  （现为 `opencode.ai/inference/go/anthropic/v1`）。原 URL 指向按
  credits 计费的普通 anthropic 入口，会把 Go 套餐内的正常请求拒成 402
  Payment Required，极易误读成”套餐额度用尽”。附回归测试钉住 三个
  `opencode.go.*` 预设都落在 Go 网关路径上。
- **变更前批准门（approval gate）**：写文件/建文件/删文件/运行代码类
  工具在钩子放行后、执行前挂闸等待用户批准——面板在聊天流与状态栏
  之间出内联批准卡（附言输入框 + 允许一次 / 本会话总是允许 /
  驳回并附言），控制台模式走终端 y/n 提示；等待超时自动拒绝（向
  安全侧失败，`confirm_timeout` 默认 120 秒）。拒绝/超时以 `FAIL:`
  文本回传模型（自行收尾汇报，不重试）；批准决定写入 trace（`gate`
  字段）。受门工具清单可配（`confirm_tools`，默认四类变更工具，可含
  自定义工具）；批准门随委派继承（子代理的变更调用同样出卡，标注
  “子代理”）。默认关闭（`confirm` = off，行为与旧版一致）。治理光谱
  从此三档：构建（全信任）⇄ 批准（逐次/会话级放行）⇄ 计划（物理裁剪）。
  面板侧机制（深坑实录）：实测 shiny 1.14.0 的 `ExtendedTask` 在
  **daemons 已设时仍同步执行**（invoke 阻塞主线程，对照实验：裸
  `mirai()` 正常异步派发），工具循环因此跑在面板主线程；且 shiny 的
  输入队列被 `busyCount` 冻结（流任务未结束时不消费输入）、
  `invalidateLater` 回调不在全局 later 队列上——批准卡与任何 observer
  果构在同步工具循环期间全部饿死。方案：卡片经 `sendCustomMessage`
  注入 +
  决策走**独立子进程中继**（[`callr::r_bg`](https://callr.r-lib.org/reference/r_bg.html)
  起 httpuv 小端口，按钮 fetch 中继 → 中继直接写决定文件，仅监听
  127.0.0.1，随面板停止回收）——全程不依赖 shiny 输入系统与事件
  循环，同步/异步两种世界都鲁棒；真双进程回归测试覆盖。
- **轻量模型跨网关**：子代理与起标题可走与主模型不同的服务——新增
  `delegate_provider / delegate_base_url / delegate_api_key_env` 与
  `title_provider / title_base_url / title_api_key_env` 六个平铺字段，
  留空 = 跟主网关（默认，行为不变）。典型用法：主模型吃套餐额度，
  子代理/起标题甩到另一家便宜端点，各花各的账。跨网关时不转发
  `temperature` 与 `reasoning_effort`（aux 网关参数支持面未知，向
  安全侧省略）；第二把密钥只经环境变量名字段（不落明文）。用量 JSONL
  新增 `base_url` 列（纯新增，外部监测工具零改动兼容），
  跨网关同名模型不再混账。
- **变更痕迹**：回答”AI 到底改了什么”——create/edit/delete 成功后
  自动记入会话变更账本（时间/工具/路径/+N/-M 行/diff 片段）；标题栏
  新增”变更 N”徽章（N=本会话变更数，与模式按钮并排），点开弹窗逐条
  查看每次变更的 diff；CLI 新增 `/changes` 同源查看。diff 片段预算 6→12
  行，新建文件补”前 10 行预览”。账本为会话级 JSONL（tempdir，
  随会话消失），不新增用户配置；批准卡的摘要对文件类工具改显示 “路径 +
  增删行数”（批准前就能看到改动规模）。
- **新增第 13 个内置工具 `delete_file`**：此前模型经 `run_r_code` 的
  [`file.remove()`](https://rdrr.io/r/base/files.html)
  删文件，是变更账本与批准门的盲区；现在删除是显式
  工具——进账本（action=delete，记录原行数）、进批准门默认名单、
  计划模式自动裁剪；不支持目录（防误删整棵树，删目录经用户确认后 走
  run_r_code）。
- **批准卡附言**：卡片新增输入框 + 「驳回并附言」——意见经决策中继
  送达模型（`FAIL: （批准门）用户拒绝…用户附言：…`），Agent 按
  意见调整方案而非机械重试；「允许」时若填了附言，同样随工具结果
  送达（`（用户附言）…` 前缀）。批准日志默认静默（环境变量
  `DAIRH_GATE_DEBUG=1` 重开诊断心跳）。
  批准门深坑补记二则：①[`identical()`](https://rdrr.io/r/base/identical.html)
  连属性一起比较——批准决策挂上 附言 attr
  后被误判为”拒绝”（决策与附言分离传递，比较前剥 attr）；
  ②工具闭包构建时抓的会话路径不会随后续覆盖更新——运行时态一律 调用时从
  state 读，不在构建时缓存。

## daiRH 0.9.0

- **用量账本新增推理（思维链）明细
  `reasoning_tokens`**：从请求的原始响应体 `usage` 里取（turn
  对象自带原始响应，Chat Completions 口径
  `completion_tokens_details$reasoning_tokens`，兜一手 Responses 口径
  `output_tokens_details$reasoning_tokens`）。已含在 `output` 内、仅明细
  拆分列，合计口径不变；端点未上报时整字段省略（与 `cost` 同款约定），
  老账本行照常兼容。
- **压缩触发提示（占用阈值）**：状态栏”上下文占用”达到模型窗口的阈值时
  读数变警示色并推送一次通知（`compact_hint`，默认 0.7，设置页可调 0~1，
  0 = 关；需已设置 `context_window`）。压缩/清空后占用降回阈值以下，
  自动重新武装，不会重复打扰。
- **轻量模型起标题 `title_model`**：留空 = 主模型（默认，与之前一致）。
  配置后新会话的自动标题改走轻量模型（`reasoning_effort` 强制置空——
  标题不需要思考），省主模型的账；标题请求照常进用量漏斗，账本按
  `title_model` 记账，外部监测工具可按模型分账。
- **思考过程展示开关 `show_thinking`（默认开）**：shinychat 0.5 原生渲染
  折叠思考块；设置页可关（走 shinychat 的 `show_thinking_after_s` 负值
  通道），重开面板生效。
- **服务接入补齐三种协议模式**：provider 新增 `openai`（OpenAI Responses
  协议，请求 `{base_url}/responses`）与 `anthropic`（Anthropic Messages
  协议，请求 `{base_url}/messages`），与网关的 chat / messages /
  responses 三模板一一对应；provider 字段也接受模板
  id（`opencode-go-chat/messages/ responses` 自动归一）。思考强度在
  Responses 走原生 params；Anthropic 侧 不透传（budget
  语义不同）。设置页 Provider 单选同步四选；预设新增
  `opencode.go.responses` / `opencode.go.messages`（内置模型清单与套餐
  网关对齐），三模式的”列出模型”回退全部覆盖，另补 Anthropic 原生列模型
  （`GET {base_url}/models`，`x-api-key` + `anthropic-version` 头）。
  temperature 支持**留空 = 不发送**——Responses 推理模型等会拒收该字段
  （网关 400 “Unsupported parameter” 实测），设置页清空即绕开。
- **依赖地板升 ellmer ≥
  0.5.1**：思考强度透传回归单通道——`reasoning_effort` 统一走
  `params()`（上游 0.5.1 已修 compatible provider 的 params 白名单，
  本地假网关实测进请求体顶层），0.7 引入的 `api_args` 旁路撤销。
- **修复：设置页下拉选项显示 `<U+XXXX>` 乱码（0.7 起潜伏）**：部分 R
  会话的 `LC_CTYPE` 断到 C locale（`LC_CTYPE=C.UTF-8`
  设置失败回退），运行期原生 编码转换把 UTF-8
  字符串退化成字面文本——shiny 下拉选项首当其冲（标签
  走另一条路径幸存，故”标签正常、选项乱码”）。两层修复：包加载时发现
  LC_CTYPE 断线自动拨回 `.UTF-8`（`R/zzz.R`）；安装纪律明确要求清空
  `LC_*` 再 `CMD INSTALL`（C locale 下安装解析会把坏字节写进安装树）。

## daiRH 0.8.0

- **压缩上下文：进度反馈 + 找回保险 + 状态栏旧账修正**：点击确认后弹出
  进度弹窗（CSS 转圈 + 说明文案），压缩完成自动关闭；压缩在同一个抽屉
  条目内原地完成（标题不变），压缩前自动把原对话存储三件套（记录图/
  消息正文/UI 转写）整树备份为「（压缩前备份）」条目——new_chat 是记录
  原地重开、旧轮次本不留副本，这一步才让”找回”名副其实（备份含形状
  校验，失败自动跳过、不阻断压缩）。另修：压缩/清空会替换对话轮次而
  shinychat 对此无感知，状态栏会一直显示旧账——现加显式刷新扳手，压缩
  时把旧账结转（累计不清零）、清空时归零。

- **状态栏”上下文占用”口径修正（缓存计费网关）**：缓存网关把完整 prompt
  拆成 两笔记账——`input` 只是未命中增量、缓存命中单列
  `cache_read`，而命中部分 照样占着上下文窗口。0.7 及之前面板只读
  `input`，实测把 123k 的真实占用显示 成”481 / 1.0M
  (0.0%)“，无法作为压缩时机依据。现改为 **input + cache_read**
  （最近一次请求的完整 prompt），窗口内百分比与压缩决策口径对齐；
  `usage.jsonl` 行格式不变（分账照旧）。

- **项目概览（上下文扩充，默认开）**：新会话系统提示自动带会话启动快照——
  git 分支/HEAD/未提交变更（system2，零新依赖）、目录树两层、工作区摘要
  （能力桥优先，回退本地）。无 git/空项目自动降级跳过；设置页可关
  （`project_brief`）；模式热切换时随系统提示词原地刷新。

- **面板左侧吉祥物可换**：config 新增 `mascot` 字段（本地路径或 http(s)
  URL， 留空 = 内置小机器人 SVG），设置页可填路径或从电脑选图（副本存入
  daiRH 数据目录）。用第三方插画时请保留作者署名并自行确认授权。

## daiRH 0.7.0

- **plan/build 模式（头部按钮热切换）**：面板标题栏新增模式按钮（构建 ⇄
  计划， 当场生效、对话与硬预算计数不丢）。计划模式 =
  只读调研：运行时从最终工具集 **物理裁掉**
  `create_file`/`edit_file`/`run_r_code`/`show_plot`/`show_html`
  （非提示词劝告），系统提示词换成”调研 + 交付结构化计划”口径；
  `delegate_task`
  保留且子代理继承同一模式（天然只读），独立调研不受影响。 控制台
  `/plan` `/build` 同一实现；config 新增 `mode` 字段管新会话默认值
  （设置页可选）。核心实现：复用同一 state env 重建工具集 +
  `set_system_prompt()`/`set_tools()` 原地换（ellmer Chat 为
  R6，shinychat 起标题与历史重放即用此二机制），trace 记 `mode`
  事件可审计。
- **子代理模型 delegate_model**：config 新增
  `delegate_model`——子代理委派 可指定轻量模型（留空沿用主模型），usage
  日志 `model` 字段自动跟随对账； 设置页高级区可填，重开面板生效。
- **tok/s 速度显示 + 请求时长落盘**：漏斗升级为 ellmer
  `on_request_start`/ `on_request_end` 回调对——`usage.jsonl` 每行新增
  `duration_s` 与 `tok_per_s`（外部用量监测可算吞吐）；面板状态栏新增「·
  N tok/s」段， 按 turn 对象一致性过滤（起标题的 clone
  请求不污染主对话速度显示）。
- **工作时长**：状态栏新增计时——streaming 期间每秒活跳「⏱ 工作中
  m分s秒」（shinychat `status` 两态括弧，覆盖整个工具循环），结束冻结为
  「· 本轮 m分s秒」；开新会话从零计。
- **思考强度 reasoning_effort**：config 新增 `reasoning_effort`
  （minimal/low/medium/high，空 =
  不发送）。双通道透传：openai_compatible 走 `api_args`
  直进请求体顶层——compatible provider 的 params 白名单不认
  `reasoning_effort`（请求时警告 Ignoring unsupported parameters
  并丢弃， 面板 stderr 实测后改道），ollama 走 `params()`
  原生支持；网关探针实测
  接受。面板状态栏「思考:关/低/中/高」循环按钮（写配置持久化）+ 设置页
  下拉；ellmer Chat 无 params
  热改口，重开面板生效（与模型选择器同语义）。
- **杂项**：新增 `R/mode.R`，无新增导出函数、无新增依赖；测试基线 PASS
  404。

## daiRH 0.6.0

- **手动压缩上下文**：面板输入框下方状态栏右侧新增压缩按钮，CLI 新增
  `/compact`——把当前会话（含工具调用链）交给主模型总结成结构化摘要（一次性
  无工具 Chat，1 次请求），随后 `set_turns()` 重水合：模型上下文替换为
  user(摘要) + assistant(确认) 两轮，单轮硬预算重置并写 trace `compact`
  事件。 面板侧原对话经 `new_chat()`
  存入历史抽屉可随时找回，聊天记录保留并附压缩
  横幅（正文含摘要，保证重开面板重放后模型上下文仍是摘要）。总结器走
  [`dairh_client()`](https://gisersqdai.top/daiRH/reference/dairh_client.md)
  裸构造、不注册任何工具。
- **token 计量与状态栏**：面板输入框下方新增状态栏——本会话**累计 token
  （输入/输出）**与**上下文容量**实时显示，右侧为压缩按钮；provider·模型·
  工具数留在标题栏（两端都塞会挤，0.6 实测定稿此分工）。显示随每轮回复
  自动刷新；上下文占用取最近一次请求的输入 token
  （与同类面板口径一致，含系统提示/工具/全部历史）；模型上下文窗口网关一般
  不会自动告知，config.json 新增 `context_window` 字段（设置里可填，留空
  = 未知——此时只显示占用不显示百分比）。压缩重水合后的下一轮起反映压缩后
  的余量。
- **token 用量日志**：每次模型请求（含工具循环每次
  round-trip、会话起标题、 子代理、压缩总结器）追加一行 jsonl 到
  `R_user_dir("daiRH","data")/usage/usage.jsonl`（`source/model/ok/input/ output/cache_read[/cost]`），与按请求计费网关的记账口径对齐，供外部用量
  监测工具读取对账。单一漏斗：[`dairh_client()`](https://gisersqdai.top/daiRH/reference/dairh_client.md)
  构造时经 ellmer 的 `on_request_end`
  回调挂上，面板/CLI/子代理全部自动覆盖，各处零改动；
  被取消的请求（tokens 全 NA）跳过不记。环境变量 `DAIRH_USAGE_LOG=0`
  整体关闭。已知边界：请求出错时 ellmer 不触发该回调（错误请求网关也不
  计费），故无失败行。
- **预设内置模型清单**：`opencode.go` / `deepseek.*`
  预设新增内置模型清单—— 端点未实现 `GET /models`
  时，“列出模型”按钮自动回退到该清单（点选回填，
  手填仍然可用）；切换预设会清空上一次的模型选择列表。
- **修历史抽屉搜索框图标叠字**：Bootstrap 的 `.form-control` padding
  简写按 注入顺序盖掉 shinychat 的 `padding-inline-start`，图标压在
  “Search…”
  占位文字上；用更高优先级选择器把输入框留位钉死。面板布局仍为跟随
  viewer 全宽（与 0.5 一致，未设限宽）。
- **杂项**：压缩/用量均为内部实现（`R/compact.R`、`R/usage.R`），无新增导出
  函数、无新增依赖；测试基线 PASS 338。

## daiRH 0.5.0

- **show_plot
  直返图片通道**：图片不再走面板总线旁路，而是作为工具结果（文本 +
  `content_image_file`）直接进入对话——shinychat 0.5
  工具卡片原生内联渲染，并随 会话历史存档重放（顺手修掉
  0.4.0「绘图消息不随会话恢复」的已知边界）；支持视觉
  的模型还能真正”看到”图继续分析（openai_compatible/ollama 由 ellmer
  降级回退为 user turn 图片内容，纯文本端点只见文字，实测无害）。magick
  不是硬依赖： 未安装时（如 CI
  未装）图片构造自动降级为不放缩原图（`resize="none"`），
  功能不因缺包中断。面板静态图目录与 400ms 轮询总线整体退役。
- **钩子参数改写**：`pre_tool` 钩子新增第三种返回值
  `dairh_rewrite_args(args)`——
  改写本次工具调用的参数后放行（原「字符串=拦截、NULL=放行」语义不变）；改写链
  按序组合，后续钩子与工具收到的是改写后的参数；trace 记
  `args_rewritten` （含钩子名链），改写全程可追溯。
- **子代理委派（`delegate_task`）**：主 Agent
  可把自包含子任务（批量验证、独立 调研等跑腿活）委派给一个全新的
  Chat——上下文隔离（子代理看不到主对话）、工具集
  同主体但排除委派工具自身（深度锁 1
  层防递归）、独立硬预算（`subagent_max_steps` 默认 8，父级天然消耗 1
  步）、trace 带 `agent` 标记区分主/子。已知边界：委派
  同步执行，期间面板不流式回显子过程。
- **技能库（skills）**：约定目录
  `R_user_dir("daiRH","data")/skills/`，放 `<name>.md` 或
  `<name>/SKILL.md` 即成为 Agent 可用的技能；`read_skill` 工具
  按需渐进加载（空参列清单、给名读全文，64KB
  上限），不占常驻上下文。技能库非空
  时系统提示词自动提示模型使用；[`dairh_skills_dir()`](https://gisersqdai.top/daiRH/reference/dairh_skills_dir.md)
  /
  [`dairh_read_skill()`](https://gisersqdai.top/daiRH/reference/dairh_read_skill.md)
  供自检。
- **show_html（交互 HTML 进 Viewer）**：项目内 HTML（leaflet/mapview
  交互地图、 htmlwidgets 输出）经 RStudio 能力桥在 Viewer
  打开，未连桥时退系统浏览器； html 需先保存到项目目录内（≤ 20MB）。
- **存储目录可配置**：config.json 新增 `history_dir` / `trace_dir`（留空
  = 各自 默认的用户数据 / cache
  目录）；设置弹窗高级区同步新增两个路径框。改动历史目录
  后旧会话不丢，只是抽屉指向新目录。
- **杂项**：[`dairh_agent_tools()`](https://gisersqdai.top/daiRH/reference/dairh_agent_tools.md)
  新增 `exclude` 参数（子代理构建工具集时排除
  `delegate_task`）；子代理的工具调用改为追加进父 trace
  文件（单一时间线， `agent` 列区分
  main/sub，此前子代理写独立文件、[`dairh_trace()`](https://gisersqdai.top/daiRH/reference/dairh_trace.md)
  只读一个，
  实测委派观测不到子过程）；[`dairh_trace_path()`](https://gisersqdai.top/daiRH/reference/dairh_trace_path.md)
  不再让缓存的旧文件一票否决 （重开面板后目录里出现更新的 trace
  文件时跟随最新）；show_plot 工具内的 图片构造带 magick
  缺失降级（tryCatch 回退 resize=“none”，`dairh_read_skill.Rd`
  补上漏掉的 `@param name`）；新增测试 20+
  条（钩子改写/技能库/子代理/新配置字段/ show_plot
  直返/show_html），本地基线 FAIL 0 \| WARN 0 \| PASS 261。

## daiRH 0.4.0

- **会话持久化（多会话历史抽屉）**：后台面板接入 shinychat 0.5
  的会话存储—— 聊天区左上角时钟按钮打开抽屉，可列出 / 搜索 / 切换 / 新建
  / 重命名 / 删除
  会话；重开面板自动续接最近一次会话。对话轮次（含工具调用链）经 ellmer
  record/replay 重水合进当前
  Agent；治理层状态（单轮硬预算等）按新会话重新计。
  - 存储位置：`tools::R_user_dir("daiRH", "data")/conversations`（用户数据目录，
    不进项目目录）
  - 面板端口随机会让 shinychat 的浏览器令牌漂移（localStorage 按 origin
    隔离）， 故固定 `scope="daiRH"`，并用官方 `_history_select`
    输入通道实现自动续接
  - 新配置项：`history`（默认开）、`history_title`（LLM
    看前两轮对话给会话起
    标题，默认开，关掉可省一次调用）；设置弹窗高级区同步新增两个开关
  - 「清空对话」改为”开新会话”：当前会话先存入抽屉再开新的（原先直接清掉、
    不可恢复）；gadget / CLI 模式维持原行为（不持久化）
  - 已知边界：面板主动推送的绘图消息属 UI 内容，不随会话存档恢复
- **Addins 菜单更名**：`DAILLM Chat / DAILLM Settings` →
  `daiRH Chat / daiRH Settings`（`inst/rstudio/addins.dcf`；config.json
  的旧包迁移逻辑不受影响）
- **面板体验修复（本地测试反馈）**：面板页整页改 flex
  布局，页面级滚动条退场 （此前 `calc(100vh-150px)`
  预留在紧凑视口下会溢出）；输入框（tiptap 编辑器）
  多行后自身滚动条不再压住发送按钮；修复”讲解选中代码”的选区自 0.2
  起一直 失效的行号 bug（`$rE` 恒为 NULL →
  `range$start$row`），并支持**未保存的
  无标题文档**（内容与选区直接读内存）；设置里的背景图新增”从电脑选图”
  文件选择器（副本存入 daiRH 数据目录以持久化，≤ 8MB）；面板标题右侧展示
  包 Logo（data URI 内嵌，无外链）。
- **选区讲解可靠性重构**：实测 RStudio 空闲时敲空回车不会触发主会话
  later
  回调，快照式上下文可能滞留旧内容（模型会正确拒绝并提示，但用户无解）。
  新增加载项 **daiRH Send
  Selection**：在主会话内直接读取源码编辑器选区并
  一键直发面板（约半秒自动提交），彻底绕开快照刷新依赖；快照改用
  `getSourceEditorContext()` 优先（避免控制台焦点劫持”当前文件”语义）；
  pump 循环整体兜底防断链（快照曾因此冻结 40 分钟）。
- **杂项**：清空横幅文案修正（“聊天记录已清空”在历史模式下不再准确）；
  维护手册的单测命令改为
  [`testthat::test_local()`](https://testthat.r-lib.org/reference/test_package.html)（原
  `library()+test_dir()` 实际测的是已安装旧版）

## daiRH 0.3.0

- **shinychat 0.5 / ellmer 0.5 适配**：聊天接线迁移到新版 `chat_ui()` +
  `chat_server()` （`chat_mod_ui` /
  `chat_mod_server`、`bookmark_on_input` / `bookmark_on_response`
  均已废弃，调用全部移除，面板不再吐 deprecation 警告）；依赖下限提到
  `ellmer (>= 0.5.0)`、`shinychat (>= 0.5.0)`。模型端工具结果仍统一为文本回传
  （ellmer 0.5 起 tool 返回复杂对象会警告，daiRH 的 9
  个内置工具不受影响）。
- **面板布局自适应修复**：修复空会话时聊天区中间空一大块——shinychat 0.5
  会把 空会话问候卡用 `margin:auto` 纵向居中，并在左上角预留 30px
  历史按钮区；现在
  问候卡顶部锚定、历史按钮关闭、磨砂卡片样式随自定义元素选择器失配一并找回
  （`<shiny-chat-container>` 标签选择器 + `height:100%` 撑满包盒）。已在
  360–900px 宽高区间截图验证。
- **会话持久化（多会话 history 抽屉）暂缓接入**：shinychat 0.5
  自带会话存储， 但面板的 Agent
  状态（硬预算计数、工具注册、钩子）是会话级的，直接启用会 出现”UI
  回放旧对话、Agent 却是新会话”的错位；留待 harness 侧重水合方案，
  仍是路线图项。

## daiRH 0.2.0

- **harness 层落地**（H = harness 名副其实）：
  - 工具注册表：[`dairh_register_tool()`](https://gisersqdai.top/daiRH/reference/dairh_register_tool.md)
    /
    [`dairh_unregister_tool()`](https://gisersqdai.top/daiRH/reference/dairh_unregister_tool.md)
    /
    [`dairh_list_tools()`](https://gisersqdai.top/daiRH/reference/dairh_list_tools.md)，可覆盖内置工具
  - 钩子：`dairh_add_hook("pre_tool"/"post_tool", ...)`
    拦截与改写每次工具调用
  - 单轮硬预算：`max_steps`
    不再只是提示词，超出直接拦截；用户下一条消息自动重置 （修复：ellmer
    把工具结果存成 role=“user” 且 [@text](https://github.com/text)
    为空的回合，旧的回合检测会误重置预算）
  - 调用轨迹：[`dairh_trace()`](https://gisersqdai.top/daiRH/reference/dairh_trace.md)
    /
    [`dairh_trace_path()`](https://gisersqdai.top/daiRH/reference/dairh_trace_path.md)，jsonl
    落盘（含参数/耗时/结果/拦截原因/session_reset）
  - `tools_profile`：跨进程自定义通道（后台面板子进程启动时 source）
- **面板**：新增 🧹 清空对话按钮（清聊天记录 +
  重置会话与预算，不重启子进程）； 修 `create_file`
  自动建父目录；修”讲解选中代码”在快照过期时硬讲旧内容（自检提示）
- **show_plot 内置工具**（第 9 个）：agent 画完图直接渲染进聊天气泡
  （图拷入面板静态目录走同源 URL；shinychat 前端 sanitize 白名单只放行
  http/https 的 img src）
- **控制台
  CLI**：[`dairh_cli()`](https://gisersqdai.top/daiRH/reference/dairh_cli.md)，claude-code
  风格启动横幅 + readline 循环 + ellmer
  流式回显（echo=“output”）；`/help` `/clear` `/tools` `/exit`
- **面板进程管理加固**：启动全程进度反馈（“正在启动…（3~15
  秒）”→“已就绪（用时 X 秒）”）； stderr 镜像带时间戳；pid 登记文件 +
  [`dairh_panel_stop()`](https://gisersqdai.top/daiRH/reference/dairh_panel_stop.md)
  跨会话回收孤儿面板 （仅回收命令行带 callr 脚本标记的 R 进程，不误伤）

## daiRH 0.1.0

- 首个公开版本：OpenAI 兼容端点接入 RStudio 面板；8 个内置工具
  （读/列/写/改文件、callr 子进程跑 R、R
  文档、工作区摘要、编辑器上下文）； 后台运行模式（callr 子进程 +
  能力桥）；快捷任务；设置界面
