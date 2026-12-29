# DaiRH \u5B50\u4EE3\u7406\u59D4\u6D3E -------------------------------------------------------------
# \u4E3B Agent \u901A\u8FC7 delegate_task \u5DE5\u5177\u628A\u81EA\u5305\u542B\u7684\u5B50\u4EFB\u52A1\u4EA4\u7ED9\u4E00\u4E2A\u5168\u65B0\u7684 Chat\uFF1A
#   - \u4E0A\u4E0B\u6587\u9694\u79BB\uFF1A\u5B50\u4EE3\u7406\u53EA\u770B\u5230\u4EFB\u52A1\u63CF\u8FF0\uFF0C\u770B\u4E0D\u5230\u4E3B\u5BF9\u8BDD\uFF08\u4FDD\u62A4\u4E3B\u4E0A\u4E0B\u6587\u7A97\u53E3\uFF09
#   - \u5DE5\u5177\u96C6\u540C\u4E3B\u4F53\u4F46\u6392\u9664 delegate_task \u81EA\u8EAB\uFF08\u6DF1\u5EA6\u9501 1 \u5C42\uFF0C\u9632\u9012\u5F52\uFF09
#   - \u72EC\u7ACB\u786C\u9884\u7B97\uFF08cfg$subagent_max_steps\uFF09\uFF1B\u7236\u7EA7\u5929\u7136\u6D88\u8017 1 \u6B65\uFF08\u5305\u88C5\u5668\u81EA\u589E\uFF09
# 0.11 \u8D77\uFF1A\u5355\u4EFB\u52A1\u540C\u8FDB\u7A0B\u540C\u6B65\uFF08\u5FEB\u8DEF\u5F84\uFF0C\u884C\u4E3A\u4E0D\u53D8\uFF09\uFF1Btasks \u6570\u7EC4\u8D70\u5E76\u884C\u59D4\u6D3E
# \uFF08swarm\uFF0C\u4EC5\u9762\u677F\u6A21\u5F0F\uFF1A\u6BCF\u5B50\u4E00 callr \u8FDB\u7A0B + \u591A\u8DEF\u7B49\u5F85\u73AF\uFF0C\u89C1 gate.R\uFF09\uFF1B
# \u63A7\u5236\u53F0\u6A21\u5F0F\u6570\u7EC4\u9000\u5316\u4E3A\u4E32\u884C\u9010\u4E2A\u6267\u884C\u3002\u4EA4\u63A5\u7ED3\u6784\u5316\uFF08task book / report\uFF09
# \u89C1 handoff.R\uFF1A\u5DE5\u5355\u7531\u4E3B\u4EE3\u7406\u586B\u3001\u62A5\u544A\u7531 harness \u7EC4\u88C5\uFF08\u5B50\u4E0D\u9700\u8F93\u51FA JSON\uFF09\u3002
# 0.7 \u8D77\u5B50\u4EE3\u7406\u6A21\u578B\u53EF\u7528 cfg$delegate_model \u6307\u5B9A\uFF08\u7559\u7A7A\u6CBF\u7528\u4E3B\u914D\u7F6E\uFF09\u3002

# \u5B50\u4EE3\u7406\u7CFB\u7EDF\u63D0\u793A\u8BCD\uFF1A\u6BD4\u4E3B\u4F53\u77ED\u5F97\u591A\uFF0C\u5F3A\u8C03\u81EA\u4E3B\u5B8C\u6210 + \u76F4\u63A5\u8F93\u51FA\u7ED3\u679C
.dairh_subagent_prompt <- function(cfg = dairh_config_get()) {
  paste(c(
    "\u4F60\u662F DaiRH \u4E3B Agent \u59D4\u6D3E\u7684\u5B50\u4EE3\u7406\uFF08Sub-agent\uFF09\uFF0C\u53EA\u9762\u5BF9\u4E00\u6B21\u6027\u4EFB\u52A1\uFF1A",
    "- \u53EA\u505A\u4EFB\u52A1\u63CF\u8FF0\u91CC\u4EA4\u529E\u7684\u4E8B\uFF0C\u4E0D\u5C55\u5F00\u65E0\u5173\u5DE5\u4F5C\uFF1B\u5B8C\u6210\u540E\u76F4\u63A5\u8F93\u51FA\u7ED3\u679C\u672C\u8EAB\uFF08\u4E0D\u5BA2\u5957\u3001\u4E0D\u8BF7\u6C42\u786E\u8BA4\uFF09\u3002",
    if (.dairh_run_r_persistent(list(tag = "sub"), cfg)) {
      "- \u5DE5\u5177\u4F7F\u7528\u89C4\u5219\u3001\u5B89\u5168\u8FB9\u754C\u4E0E\u4E3B Agent \u4E00\u81F4\uFF1A\u6587\u4EF6\u64CD\u4F5C\u9650\u9879\u76EE\u76EE\u5F55\uFF0Crun_r_code \u5728\u9694\u79BB\u7684\u5E38\u9A7B R \u5B50\u8FDB\u7A0B\u91CC\u8DD1\uFF08\u5BF9\u8C61\u4E0E\u5DF2\u52A0\u8F7D\u7684\u5305\u5728\u672C\u4EFB\u52A1\u5185\u4FDD\u7559\uFF0C\u4E0D\u5FC5\u6BCF\u6BB5\u91CD\u590D library()\uFF1B\u9700\u8981\u5E72\u51C0\u73AF\u5883\u4F20 reset=TRUE\uFF09\u3002"
    } else {
      "- \u5DE5\u5177\u4F7F\u7528\u89C4\u5219\u3001\u5B89\u5168\u8FB9\u754C\u4E0E\u4E3B Agent \u4E00\u81F4\uFF1A\u6587\u4EF6\u64CD\u4F5C\u9650\u9879\u76EE\u76EE\u5F55\uFF0Crun_r_code \u5728\u9694\u79BB\u5B50\u8FDB\u7A0B\u8DD1\uFF08\u6BCF\u6BB5\u4EE3\u7801\u81EA\u5E26 library()\uFF09\u3002"
    },
    "- \u5168\u7A0B\u7B80\u4F53\u4E2D\u6587\uFF1B\u4EE3\u7801/\u62A5\u9519\u4FE1\u606F\u4FDD\u7559\u82F1\u6587\u539F\u6587\u3002\u8F93\u51FA\u7CBE\u7EC3\u7ED3\u6784\u5316\uFF0C\u91CD\u8981\u7ED3\u8BBA\u5148\u8BF4\u3002",
    "- \u5DE5\u5177\u8C03\u7528\u6709\u786C\u9884\u7B97\uFF0C\u6B65\u9AA4\u8981\u5408\u5E76\u7CBE\u7B80\uFF1B\u9884\u7B97\u5C06\u5C3D\u65F6\u76F4\u63A5\u7ED9\u51FA\u7ED3\u8BBA\u3002",
    if (isTRUE(cfg$restrict_paths)) {
      sprintf("- \u6587\u4EF6\u64CD\u4F5C\u88AB\u9650\u5236\u5728\uFF1A %s", dairh_base_dir())
    },
    sprintf("\u5DE5\u4F5C\u76EE\u5F55: %s\uFF0C%s\uFF0CR \u7248\u672C: %s",
      dairh_base_dir(), format(Sys.Date()), R.version.string)
  ), collapse = "\n")
}

# \u6574\u6570\u94B3\u4F4D\uFF08subagent_max_steps / delegate_concurrency / delegate_wall_s \u5171\u7528\u60EF\u6CD5\uFF09\u3002
.dairh_swarm_int <- function(v, default, min = 1L) {
  x <- suppressWarnings(as.integer(v %||% default))
  if (length(x) != 1L || is.na(x) || x < min) x <- as.integer(default)
  x
}

# tasks \u6570\u7EC4\u5F52\u4E00\u5316\uFF1A\u6BCF\u5143\u7D20\u53D6 objective\uFF08\u7A7A\u5219\u4E22\u5F03\uFF09+ \u4E09\u4E2A\u53EF\u9009\u5B57\u6BB5\u3002
.dairh_swarm_tasks_normalize <- function(tasks) {
  if (is.null(tasks) || length(tasks) == 0L) return(list())
  els <- if (is.data.frame(tasks)) {
    lapply(seq_len(nrow(tasks)), function(i) as.list(tasks[i, ]))
  } else if (is.list(tasks)) tasks
  else return(list())
  out <- list()
  for (el in els) {
    if (is.null(el)) next
    el <- as.list(el)
    obj <- trimws(paste(as.character(el$objective %||% ""), collapse = "\n"))
    if (!nzchar(obj)) next
    out <- c(out, list(list(
      objective = obj,
      context = trimws(paste(as.character(el$context %||% ""), collapse = "\n")),
      constraints = trimws(paste(as.character(el$constraints %||% ""), collapse = "\n")),
      deliverable = trimws(paste(as.character(el$deliverable %||% ""), collapse = "\n"))
    )))
  }
  out
}

# ---- \u5355\u4EFB\u52A1\u6838\u5FC3\uFF08\u88AB\u4E09\u6761\u8DEF\u5F84\u5171\u7528\uFF09----------------------------------------
# \u8D77\u5B50 Chat \u2192 \u6CE8\u518C\u6392\u9664\u81EA\u8EAB\u7684\u5DE5\u5177\u96C6 \u2192 \u8DD1\u5B8C \u2192 \u7EC4\u88C5 report\u3002
# trace \u884C\uFF08type=delegate\uFF09\u7531\u8C03\u7528\u65B9\u5199\uFF08\u7236\u65F6\u95F4\u7EBF\uFF09\uFF1B\u672C\u51FD\u6570\u4E0D\u5199\u3002
# changes_files/since\uFF1Aartifacts \u53EA\u53D6\u672C\u6B21\u6267\u884C\u7A97\u53E3\u7684\u65B0\u589E\u8D26\u672C\u6761\u76EE\u3002
.dairh_delegate_one <- function(tb, cfg = dairh_config_get(), state = NULL,
                                changes_files = character(0), since = 0L,
                                progress_file = NULL) {
  steps <- .dairh_swarm_int(cfg$subagent_max_steps, 8L)
  sub_state <- .dairh_new_state(cfg)
  sub_state$budget <- steps
  sub_state$tag <- "sub"
  # 0.13 \u5B50\u4EE3\u7406\u7684\u5E38\u9A7B R \u4F1A\u8BDD\u6309\u4EFB\u52A1 id \u53E6\u8D77\uFF1A\u4E0E\u540C\u8FDB\u7A0B\u4E3B\u4EE3\u7406/\u5176\u5B83\u5B50\u4EE3\u7406\u4E92\u4E0D\u4E32\u5BF9\u8C61
  sub_state$rsess <- .dairh_rsess_dir(tb$id)
  # 0.10 \u6279\u51C6\u95E8/\u8D26\u672C/trace \u968F\u59D4\u6D3E\u7EE7\u627F\uFF08\u4EC5\u540C\u8FDB\u7A0B\u8DEF\u5F84\uFF1Bswarm \u5B50\u8FDB\u7A0B\u91CC
  # gate \u7531 child_main \u76F4\u63A5\u6302\uFF0Ctrace_file \u7559\u7A7A\u8BA9\u5B50\u8FDB\u7A0B\u81EA\u5EFA\u3010pid \u540E\u7F00\u5929\u7136\u5206\u6587\u4EF6\u3011\uFF09
  if (!is.null(state) && !is.null(state$gate)) sub_state$gate <- state$gate
  if (length(changes_files)) sub_state$changes_file <- changes_files[[1]]
  if (!is.null(progress_file)) sub_state$progress_file <- progress_file
  if (!is.null(state) && !is.null(state$trace_file)) {
    sub_state$trace_file <- state$trace_file
  }
  tools <- dairh_agent_tools(cfg, state = sub_state,
    exclude = c("delegate_task", "swarm"))

  t0 <- Sys.time()
  res <- tryCatch({
    # 0.7 delegate_model + 0.10 \u8DE8\u7F51\u5173\uFF1A\u5B50\u4EE3\u7406\u8F7B\u91CF\u6A21\u578B/\u7B2C\u4E8C\u5957\u63A5\u5165\u9762\u3002
    sub_cfg <- cfg
    dm <- suppressWarnings(trimws(as.character(cfg$delegate_model %||% ""))[[1]])
    if (length(dm) == 1L && !is.na(dm) && nzchar(dm)) sub_cfg$model <- dm
    sub_cfg <- .dairh_aux_cfg(sub_cfg, "delegate")
    sub_client <- dairh_client(sub_cfg, system_prompt = .dairh_subagent_prompt(cfg))
    for (nm in names(tools)) sub_client$register_tool(tools[[nm]])
    sub_state$client <- sub_client
    res_text <- sub_client$chat(.dairh_taskbook_format(tb))
    paste(as.character(res_text), collapse = "\n")
  }, error = function(e) paste0("FAIL: \u5B50\u4EE3\u7406\u6267\u884C\u5931\u8D25\uFF1A", conditionMessage(e)))
  dur <- as.numeric(difftime(Sys.time(), t0, units = "secs"))
  .dairh_report_new(tb$id,
    status = if (is.character(res) && startsWith(res, "FAIL")) "failed"
      else if (sub_state$n_calls >= steps) "partial" else "done",
    findings = res,
    artifacts = .dairh_artifacts_from_changes(changes_files, since = since),
    budget_used = sub_state$n_calls, budget = steps, duration_s = dur
  )
}

# ---- delegate_task \u8584\u58F3\uFF08\u5355\u4EFB\u52A1\u5FEB\u8DEF\u5F84\uFF0C\u884C\u4E3A\u4E0E 0.7 \u8D77\u5B8C\u5168\u4E00\u81F4\uFF09--------------
# \u5DE5\u5355/\u62A5\u544A\u843D handoff \u76EE\u5F55\u4F9B\u5BA1\u8BA1\uFF1B\u8FD4\u56DE\u4E32\u4FDD\u6301\u65E7\u683C\u5F0F\uFF08\u73B0\u6709\u6D4B\u8BD5\u4E0D\u52A8\uFF09\u3002
.dairh_delegate_task <- function(task, cfg = dairh_config_get(), state = NULL) {
  task <- paste(as.character(task), collapse = "\n")
  if (!nzchar(trimws(task))) return("FAIL: task \u4E0D\u80FD\u4E3A\u7A7A\u3002")
  # \u53CC\u4FDD\u9669\uFF1A\u5DE5\u5177\u96C6\u5DF2\u6392\u9664\u81EA\u8EAB\uFF0C\u8FD9\u91CC\u518D\u62E6\u4EBA\u4E3A\u6784\u9020\u7684\u5B50\u4EE3\u7406\u5957\u5A03
  if (!is.null(state) && identical(state$tag, "sub")) {
    return("FAIL: \u5B50\u4EE3\u7406\u4E0D\u80FD\u518D\u59D4\u6D3E\u5B50\u4EE3\u7406\uFF08\u4EC5\u652F\u6301\u4E00\u5C42\uFF09\u3002")
  }
  tb <- .dairh_taskbook_new(
    sprintf("g%d-%04x", as.integer(Sys.time()), sample.int(65535L, 1L)), task)
  handoff <- state$handoff_dir %||% .dairh_handoff_dir_default()
  if (!is.null(state)) state$handoff_dir <- handoff
  cf <- state$changes_file %||% character(0)
  n0 <- if (length(cf)) .dairh_changes_count(cf) else 0L
  steps <- .dairh_swarm_int(cfg$subagent_max_steps, 8L)

  t0 <- Sys.time()
  .dairh_trace_write(state, list(
    ts = format(t0, "%Y-%m-%d %H:%M:%OS3"),
    pid = Sys.getpid(),
    agent = "main",
    type = "delegate",
    event = "start",
    delegation_id = tb$id,
    task = .dai_clip(task, 400),
    sub_max_steps = steps
  ))
  rep <- .dairh_delegate_one(tb, cfg, state,
    changes_files = if (length(cf)) cf else character(0), since = n0)
  dur <- as.numeric(difftime(Sys.time(), t0, units = "secs"))
  .dairh_trace_write(state, list(
    ts = format(Sys.time(), "%Y-%m-%d %H:%M:%OS3"),
    pid = Sys.getpid(),
    agent = "main",
    type = "delegate",
    event = "done",
    delegation_id = tb$id,
    duration_s = round(dur, 3),
    result = .dai_clip(rep$findings, 400)
  ))
  .dairh_handoff_write(handoff, "taskbook", tb$id, tb)
  .dairh_handoff_write(handoff, "report", tb$id, rep)
  if (identical(rep$status, "failed")) {
    rep$findings
  } else {
    paste0("OK: \u5B50\u4EE3\u7406\u5DF2\u5B8C\u6210\uFF08\u7528\u65F6 ", round(dur, 1),
      " \u79D2\uFF09\u3002\u7ED3\u679C\uFF1A\n", .dai_clip(rep$findings, 4000))
  }
}

# ---- \u8C03\u5EA6\u5668\uFF08\u5DE5\u5177\u4F53\u5165\u53E3\uFF09----------------------------------------------
# tasks \u6570\u7EC4\uFF1A\u9762\u677F\u4E14 >1 \u4EF6 \u2192 swarm\uFF1B\u5176\u5B83 \u2192 \u540C\u8FDB\u7A0B\u4E32\u884C\uFF08\u63A7\u5236\u53F0/\u5355\u5143\u7D20\uFF09\u3002
# task \u5B57\u7B26\u4E32\uFF1A\u539F\u5FEB\u8DEF\u5F84\u3002
.dairh_delegate_dispatch <- function(task, tasks, cfg = dairh_config_get(),
                                     state = NULL) {
  if (!is.null(state) && identical(state$tag, "sub")) {
    return("FAIL: \u5B50\u4EE3\u7406\u4E0D\u80FD\u518D\u59D4\u6D3E\u5B50\u4EE3\u7406\uFF08\u4EC5\u652F\u6301\u4E00\u5C42\uFF09\u3002")
  }
  tks <- .dairh_swarm_tasks_normalize(tasks)
  if (length(tks) > 1L) {
    if (isTRUE(state$panel_session)) {
      return(.dairh_delegate_swarm(tks, cfg, state))
    }
    out <- character(0)
    for (i in seq_along(tks)) {
      rep <- .dairh_delegate_one(tks[[i]], cfg, state)
      out <- c(out, .dairh_report_format(rep))
    }
    return(paste(out, collapse = "\n\n"))
  }
  if (length(tks) == 1L) {
    tb <- .dairh_taskbook_new(
      sprintf("g%d-%04x", as.integer(Sys.time()), sample.int(65535L, 1L)),
      tks[[1]]$objective, tks[[1]]$context, tks[[1]]$constraints,
      tks[[1]]$deliverable)
    rep <- .dairh_delegate_one(tb, cfg, state,
      changes_files = if (length(state$changes_file %||% character(0)))
        state$changes_file else character(0), since = 0L)
    .dairh_handoff_write(state$handoff_dir %||% .dairh_handoff_dir_default(),
      "report", tb$id, rep)
    if (identical(rep$status, "failed")) {
      return(paste0("FAIL: \u5B50\u4EE3\u7406\u62A5\u544A\u5931\u8D25\u3002\n", .dairh_report_format(rep)))
    }
    return(paste0("OK: \u5B50\u4EE3\u7406\u5DF2\u5B8C\u6210\u3002\n", .dairh_report_format(rep)))
  }
  .dairh_delegate_task(task, cfg, state)
}

# ---- \u5E76\u884C\u59D4\u6D3E\uFF08swarm\uFF0C\u4EC5\u9762\u677F\uFF09----------------------------------------------
# \u6BCF\u5B50\u4E00 callr \u8FDB\u7A0B\uFF08\u5B50\u5165\u53E3 dairh_delegate_child_main\uFF0C\u7ED3\u679C\u8D70\u6587\u4EF6\uFF09\uFF1B
# \u5E76\u53D1\u69FD\u4F4D delegate_concurrency\uFF08\u9ED8\u8BA4 4\uFF0C0.13 \u8D77\uFF1B\u672C\u5730\u6A21\u578B\u541E\u5410\u4F1A\u88AB\u5E76\u53D1\u644A\u8584\uFF09\uFF1B
# \u7B49\u5F85\u73AF .dairh_swarm_wait \u5728 gate.R\uFF08\u590D\u7528\u76F4\u8FDE\u67B6\u6784\uFF1A\u6587\u4EF6\u534F\u8BAE + \u6D88\u606F\u6CE8\u5165\uFF09\u3002
.dairh_delegate_swarm <- function(tks, cfg, state, deps = NULL, goal = "") {
  handoff <- state$handoff_dir %||% .dairh_handoff_dir_default()
  state$handoff_dir <- handoff
  con <- .dairh_swarm_int(cfg$delegate_concurrency, 4L)
  # \u5899\u949F\u4E0B\u9650\u9ED8\u8BA4 30 \u79D2\uFF1B\u6D4B\u8BD5\u7ECF option daiRH.swarm_wall_min \u8C03\u4F4E\u3002
  wall_min <- suppressWarnings(as.integer(getOption("daiRH.swarm_wall_min", 30L)[[1]]))
  if (length(wall_min) != 1L || is.na(wall_min) || wall_min < 1L) wall_min <- 30L
  wall <- .dairh_swarm_int(cfg$delegate_wall_s, 600L, wall_min)
  delegation_id <- sprintf("d%d-%04x",
    as.integer(Sys.time()), sample.int(65535L, 1L))
  base_changes <- state$changes_file %||% file.path(tempdir(),
    sprintf("dairh-changes-%s-%d.jsonl", format(Sys.time(), "%Y%m%d%H%M%S"),
      Sys.getpid()))
  subs <- lapply(seq_along(tks), function(i) {
    id <- paste0(delegation_id, "-", i)
    # 0.14 \u4EFB\u52A1\u677F\u7684\u6587\u4EF6\u5F52\u5C5E/\u9A8C\u6536\u6807\u51C6\u5E76\u8FDB deliverable\uFF08\u5B50\u4EE3\u7406\u770B\u5F97\u5230\u81EA\u5DF1\u8BE5
    # \u5199\u54EA\u4E9B\u6587\u4EF6\u3001\u6309\u4EC0\u4E48\u6807\u51C6\u9A8C\u6536\uFF09\uFF1Bdelegate_task \u8001\u8DEF\u5F84\u65E0\u8FD9\u4E9B\u5B57\u6BB5\uFF0C\u4E0D\u53D8\u3002
    extra <- c(
      if (length(tks[[i]]$files)) sprintf(
        "\u9700\u8981\u5199\u5165\u7684\u6587\u4EF6\uFF08\u76F8\u5BF9\u9879\u76EE\u6839\uFF09\uFF1A%s",
        paste(as.character(tks[[i]]$files), collapse = ", ")),
      if (length(tks[[i]]$acceptance) && nzchar(tks[[i]]$acceptance)) sprintf(
        "\u9A8C\u6536\u6807\u51C6\uFF1A%s", tks[[i]]$acceptance))
    tb <- .dairh_taskbook_new(id, tks[[i]]$objective, tks[[i]]$context,
      tks[[i]]$constraints,
      trimws(paste(c(tks[[i]]$deliverable %||% "", extra), collapse = "\n")))
    cf <- sub("\\.jsonl$", paste0("-", id, ".jsonl"), base_changes)
    .dairh_handoff_write(handoff, "taskbook", id, tb)
    list(id = id, tb = tb, changes_file = cf,
      progress_file = file.path(handoff, paste0(id, ".progress.json")),
      deps = if (!is.null(deps) && length(deps) >= i)
        as.integer(deps[[i]]) else integer(0),
      proc = NULL, report = NULL)
  })
  t0 <- Sys.time()
  .dairh_trace_write(state, list(
    ts = format(t0, "%Y-%m-%d %H:%M:%OS3"),
    pid = Sys.getpid(),
    agent = "main",
    type = "delegate",
    event = "start",
    delegation_id = delegation_id,
    tasks = length(subs),
    concurrency = con,
    goal = .dai_clip(goal, 200),
    task = .dai_clip(paste(vapply(tks, function(t) t$objective, ""), collapse = " | "), 400)
  ))
  # \u63A5\u4F4F\u7B49\u5F85\u73AF\u7684\u8FD4\u56DE\u503C\uFF08\u5217\u8868\u62F7\u8D1D\u8BED\u4E49\uFF1A\u73AF\u5185\u586B\u597D\u7684 proc/report
  # \u53EA\u5728\u8FD4\u56DE\u503C\u91CC\uFF0C\u89C1 gate.R swarm_wait \u5C3E\u6CE8\uFF09\u3002
  subs <- .dairh_swarm_wait(state, subs, con, wall, handoff, delegation_id,
    cfg = cfg)
  cancelled <- isTRUE(attr(subs, "dairh_cancelled"))
  wall_hit <- isTRUE(attr(subs, "dairh_wall_hit"))
  main_cancelled <- isTRUE(attr(subs, "dairh_main_cancelled"))
  attr(subs, "dairh_cancelled") <- NULL
  attr(subs, "dairh_main_cancelled") <- NULL
  attr(subs, "dairh_wall_hit") <- NULL
  dur <- as.numeric(difftime(Sys.time(), t0, units = "secs"))
  ok_n <- sum(vapply(subs, function(s) {
    !is.null(s$report) && !identical(s$report$status, "failed")
  }, TRUE))
  .dairh_trace_write(state, list(
    ts = format(Sys.time(), "%Y-%m-%d %H:%M:%OS3"),
    pid = Sys.getpid(),
    agent = "main",
    type = "delegate",
    event = "done",
    delegation_id = delegation_id,
    duration_s = round(dur, 3),
    ok_tasks = ok_n,
    stopped = if (main_cancelled) "main" else if (cancelled) "cancel" else if (wall_hit) "wall" else "",
    result = .dai_clip(sprintf("%d/%d", ok_n, length(subs)), 400)
  ))
  lost <- if (cancelled) {
    "\u7528\u6237\u7EC8\u6B62\uFF1A\u5B50\u8FDB\u7A0B\u5DF2\u505C\u6B62\uFF0C\u672A\u4EA7\u51FA\u62A5\u544A"
  } else if (wall_hit) {
    sprintf("\u8D85\u8FC7\u5899\u949F %d \u79D2\u88AB\u7EC8\u6B62\uFF0C\u672A\u4EA7\u51FA\u62A5\u544A", wall)
  } else {
    "\u5B50\u8FDB\u7A0B\u672A\u4EA7\u51FA\u62A5\u544A\uFF08\u88AB\u7EC8\u6B62/\u5D29\u6E83\uFF09"
  }
  blocks <- vapply(subs, function(s) {
    if (is.null(s$report)) {
      .dairh_report_format(.dairh_report_new(s$id, "failed",
        findings = lost, budget = 0L, duration_s = 0))
    } else {
      .dairh_report_format(s$report)
    }
  }, "")
  n_all <- length(subs)
  # 0.14 \u4E3B\u8F6E\u7EA7\u8054\u53D6\u6D88\u4E0E\u59D4\u6D3E\u7EA7\u53D6\u6D88\u5206\u5F00\u63AA\u8F9E\uFF1A\u70B9\u7684\u662F\u4E3B\u8F6E"\u505C\u6B62"\u8FD8\u662F\u5361\u7247\u4E0A\u7684
  # "\u505C\u6B62"\uFF0C\u6536\u5C3E\u6587\u672C\u90FD\u8BF4\u6E05\u695A\u3002
  cword <- if (main_cancelled) "\u4E3B\u8F6E" else "\u5E76\u884C\u59D4\u6D3E"
  prefix <- if (cancelled && ok_n == 0L) {
    sprintf("FAIL: %s\u88AB\u7528\u6237\u7EC8\u6B62\uFF0C\u6CA1\u6709\u5B50\u4EFB\u52A1\u5B8C\u6210\u3002\n\n", cword)
  } else if (cancelled) {
    sprintf("OK: %s\u88AB\u7528\u6237\u7EC8\u6B62\uFF0C\u5DF2\u5B8C\u6210 %d/%d\uFF08\u7528\u65F6 %.1f \u79D2\uFF09\uFF0C\u5176\u4F59\u5DF2\u505C\u6B62\u3002\n\n",
      cword, ok_n, n_all, dur)
  } else if (wall_hit && ok_n == 0L) {
    sprintf("FAIL: \u5E76\u884C\u59D4\u6D3E\u8D85\u8FC7\u5899\u949F %d \u79D2\u88AB\u7EC8\u6B62\uFF0C\u6CA1\u6709\u5B50\u4EFB\u52A1\u5B8C\u6210\u3002\u8BF7\u628A\u4EFB\u52A1\u62C6\u5C0F\uFF0C\u6216\u63D0\u9AD8 delegate_wall_s\u3002\n\n",
      wall)
  } else if (wall_hit) {
    sprintf("OK: \u5E76\u884C\u59D4\u6D3E\u5B8C\u6210 %d/%d\uFF08\u7528\u65F6 %.1f \u79D2\uFF09\uFF0C\u5176\u4F59\u8D85\u8FC7\u5899\u949F %d \u79D2\u88AB\u7EC8\u6B62\u3002\n\n",
      ok_n, n_all, dur, wall)
  } else if (ok_n == 0L) {
    "FAIL: \u5E76\u884C\u59D4\u6D3E\u5168\u90E8\u5931\u8D25\u3002\n\n"
  } else {
    sprintf("OK: \u5E76\u884C\u59D4\u6D3E\u5B8C\u6210\uFF08%d/%d \u6210\u529F\uFF0C\u7528\u65F6 %.1f \u79D2\uFF09\u3002\n\n", ok_n, n_all, dur)
  }
  paste0(prefix, paste(blocks, collapse = "\n\n"))
}

# 0.13 \u77AC\u65F6\u9519\u8BEF\u5224\u636E\uFF1A\u5B50\u4EE3\u7406\u62A5\u544A\u4E3A failed \u4E14\u7ED3\u8BBA\u6587\u672C\u547D\u4E2D\u9650\u6D41/\u8D85\u65F6/5xx \u7C7B\u5B57\u6837\u3002
# \u547D\u4E2D\u5219\u7B49\u5F85\u73AF\u628A\u8BE5\u4EFB\u52A1\u91CD\u65B0\u6392\u961F\u4E00\u6B21\uFF08\u6BCF\u4EFB\u52A1\u6700\u591A\u4E00\u6B21\uFF09\uFF0C\u4E0D\u52A8\u5176\u5B83\u5931\u8D25\u3002
.dairh_swarm_transient <- function(x) {
  txt <- paste(as.character(x %||% ""), collapse = "\n")
  grepl(paste0("429|rate.?limit|too many requests|overloaded|timed? ?out|timeout|",
    "\\b5[0-9]{2}\\b|connection (reset|refused)|temporarily unavailable|",
    "service unavailable|ECONNRESET|ECONNREFUSED"),
    txt, ignore.case = TRUE, perl = TRUE)
}

# ---- /swarm \u4EFB\u52A1\u677F\uFF080.14\uFF09--------------------------------------------------
# 0.14 \u4F9D\u8D56/\u6587\u4EF6\u6570\u7EC4\u7684\u4E09\u5C42\u89C4\u8303\u5316\uFF1A\u5D4C\u5957 list \u644A\u5E73 \u2192 deparse \u58F3\u5265\u9664
# \uFF08c("a", "b") / character(0)\u2014\u2014\u53C2\u6570\u88AB\u584C\u6210 data.frame \u540E\u6DF7\u5408\u957F\u5EA6\u5217\u4F1A\u6574\u4F53
# \u5B57\u7B26\u4E32\u5316\uFF0C\u5B9E\u6D4B\u4E09\u8F6E\uFF1B\u76F4\u63A5 %in% \u4F1A\u628A\u6574\u4E32\u5F53\u6210\u4E00\u4E2A\u540D\u5B57\uFF09\u2192 \u9017\u53F7\u5B57\u7B26\u4E32
# \u517C\u5BB9\u62C6\u5206\u3002
.dairh_swarm_flat_names <- function(x) {
  if (is.list(x)) x <- unlist(x)
  x <- as.character(x %||% character(0))
  x <- x[!x %in% c("character(0)", "NULL", "c()", "list()",
    "NA", "NA_character_")]
  flat <- character(0)
  for (el in x) {
    el <- trimws(el)
    if (startsWith(el, "c(") && endsWith(el, ")")) {
      el <- substr(el, 3L, nchar(el) - 1L)
    }
    parts <- if (grepl(",", el, fixed = TRUE))
      trimws(unlist(strsplit(el, ",", fixed = TRUE))) else el
    for (p in parts) {
      p <- trimws(p)
      p <- sub("^[\"']+", "", p)
      p <- sub("[\"']+$", "", p)
      flat <- c(flat, p)
    }
  }
  flat[nzchar(flat)]
}
# swarm \u5DE5\u5177\u7684\u4EFB\u52A1\u9879\u5B57\u6BB5\uFF1Aname/objective/files/depends_on/acceptance\u3002
# name \u7F3A\u7701 t<i>\uFF1Bdepends_on \u5F15\u7528\u4EFB\u52A1\u540D\uFF08\u4E0A\u6E38\u51FA\u62A5\u544A\u5373\u53EF\u542F\u52A8\uFF0Cfailed \u4E5F\u7B97
# \u7EC8\u6001\u2014\u2014\u4E0B\u6E38\u81EA\u884C\u9762\u5BF9\uFF09\uFF1Bfiles \u662F\u672C\u4EFB\u52A1\u8981\u5199\u7684\u6587\u4EF6\uFF08\u76F8\u5BF9\u9879\u76EE\u6839\uFF0C\u7528\u4E8E\u91CD\u53E0
# \u8B66\u793A\uFF09\uFF1Bacceptance \u662F\u9A8C\u6536\u6807\u51C6\uFF1Bname/depends_on \u4E5F\u63A5\u53D7\u9017\u53F7\u5206\u9694\u5B57\u7B26\u4E32\u3002
.dairh_swarm_board_normalize <- function(tasks) {
  if (is.null(tasks) || length(tasks) == 0L) return(list())
  els <- if (is.data.frame(tasks)) {
    lapply(seq_len(nrow(tasks)), function(i) as.list(tasks[i, ]))
  } else if (is.list(tasks)) tasks
  else return(list())
  out <- list()
  for (el in els) {
    if (is.null(el)) next
    el <- as.list(el)
    obj <- trimws(paste(as.character(el$objective %||% ""), collapse = "\n"))
    if (!nzchar(obj)) next
    nm <- trimws(paste(as.character(el$name %||% ""), collapse = " "))
    # files \u8D70\u4E0E depends_on \u540C\u6B3E\u4E09\u5C42\u89C4\u8303\u5316\uFF08\u5D4C\u5957 list \u644A\u5E73 + deparse \u6B8B\u6E23
    # \u8FC7\u6EE4 + \u9017\u53F7\u517C\u5BB9\u62C6\u5206\uFF09\uFF0C\u5B9E\u6D4B data.frame \u584C\u7F29\u4F1A\u628A\u6DF7\u5408\u957F\u5EA6\u5217\u6574\u4F53\u5B57\u7B26\u4E32\u5316
    fls <- .dairh_swarm_flat_names(el$files)
    fls <- fls[nzchar(fls)]
    dps <- .dairh_swarm_flat_names(el$depends_on)
    out <- c(out, list(list(
      name = if (nzchar(nm)) nm else sprintf("t%d", length(out) + 1L),
      objective = obj,
      files = fls,
      depends_on = dps,
      acceptance = trimws(paste(as.character(el$acceptance %||% ""), collapse = "\n"))
    )))
  }
  out
}

# \u6821\u9A8C\uFF1A\u65E0\u91CD\u540D\u3001depends_on \u5F15\u7528\u5B58\u5728\u3001\u65E0\u73AF\u3002\u8FD4\u56DE list(error, deps)\u2014\u2014deps
# \u662F\u6309\u5E8F\u53F7\u7D22\u5F15\u7684\u4F9D\u8D56\u5217\u8868\uFF1B\u73AF\u68C0\u6D4B O(n^2)\uFF08\u4EFB\u52A1\u6570\u6709\u4E0A\u9650\uFF0C\u8DB3\u591F\uFF09\u3002
.dairh_swarm_board_check <- function(board) {
  nms <- vapply(board, function(t) t$name, "")
  if (anyDuplicated(nms)) {
    return(list(error = sprintf("\u4EFB\u52A1\u540D\u6709\u91CD\u590D\uFF1A%s",
      paste(unique(nms[duplicated(nms)]), collapse = ", "))))
  }
  deps <- vector("list", length(board))
  for (i in seq_along(board)) {
    # \u6821\u9A8C\u4FA7\u540C\u6837\u7684\u9632\u5FA1\uFF1A\u89C4\u8303\u5316\u4F9D\u8D56\uFF08\u7A7A\u4F9D\u8D56\u653E\u884C\u3001\u591A\u5143\u7D20\u9010\u4E2A\u6821\u9A8C\uFF09
    d <- .dairh_swarm_flat_names(board[[i]]$depends_on)
    if (length(d) && !all(d %in% nms)) {
      return(list(error = sprintf("\u4EFB\u52A1 %s \u7684 depends_on \u5F15\u7528\u4E86\u4E0D\u5B58\u5728\u7684\u4EFB\u52A1\u540D\uFF1A%s",
        nms[[i]], paste(setdiff(d, nms), collapse = ", "))))
    }
    deps[[i]] <- match(d, nms)
  }
  n <- length(board)
  done <- logical(n)
  for (iter in seq_len(n)) {
    if (all(done)) break
    prog <- FALSE
    for (i in seq_len(n)) {
      if (done[[i]]) next
      if (all(done[deps[[i]]])) {
        done[[i]] <- TRUE
        prog <- TRUE
      }
    }
    if (!prog) {
      return(list(error = "depends_on \u5B58\u5728\u73AF\uFF08\u6392\u4E0D\u51FA\u542F\u52A8\u987A\u5E8F\uFF09\uFF0C\u8BF7\u8C03\u6574\u4F9D\u8D56\u540E\u91CD\u65B0\u8C03\u7528 swarm\u3002"))
    }
  }
  list(error = NULL, deps = deps)
}

# \u6587\u4EF6\u5F52\u5C5E\u91CD\u53E0\u6E05\u5355\uFF1A\u540C\u4E00\u6587\u4EF6\u88AB\u591A\u4E2A\u4EFB\u52A1\u58F0\u660E\u8981\u5199 \u2192 \u5E76\u53D1\u5199\u53EF\u80FD\u4E92\u76F8\u8986\u76D6
.dairh_swarm_files_overlap <- function(board) {
  f2t <- list()
  for (t in board) for (f in t$files) f2t[[f]] <- c(f2t[[f]], t$name)
  unname(vapply(names(f2t)[lengths(f2t) > 1L], function(f)
    sprintf("%s\uFF08%s\uFF09", f, paste(f2t[[f]], collapse = "\u3001")), ""))
}

# ---- /swarm \u5DE5\u5177\u6267\u884C\u4F53\uFF080.14\uFF09----------------------------------------------
# \u4E3B\u4EE3\u7406\u8C03\u7814\u540E\u4EA7\u51FA\u4EFB\u52A1\u677F\u8C03\u7528\u672C\u5DE5\u5177\uFF1A\u6821\u9A8C \u2192 \u9762\u677F\u4EFB\u52A1\u677F\u786E\u8BA4\u5361\uFF08\u65E0\u6761\u4EF6\u786E\u8BA4\uFF0C
# \u4E0D\u968F\u6279\u51C6\u95E8\u5F00\u5173\uFF1B"\u53D6\u6D88\u5E76\u9644\u8A00"= \u4FEE\u6539\u610F\u89C1\uFF0C\u4E3B\u4EE3\u7406\u6309\u610F\u89C1\u91CD\u65B0\u89C4\u5212\uFF09\u2192 \u4F9D\u8D56
# \u8C03\u5EA6\u6267\u884C\uFF08\u590D\u7528 .dairh_delegate_swarm / .dairh_swarm_wait\uFF09\u2192 \u6C47\u603B\u5E26\u590D\u76D8
# \u6307\u4EE4\uFF08\u5269\u4F59\u8F6E\u6570\u7531 cfg$swarm_max_rounds \u4E0E state$swarm_rounds \u8BA1\uFF09\u3002
.dairh_swarm_run <- function(goal, tasks, cfg = dairh_config_get(), state = NULL) {
  if (!is.null(state) && identical(state$tag, "sub")) {
    return("FAIL: \u5B50\u4EE3\u7406\u4E0D\u80FD\u53D1\u8D77\u8702\u7FA4\uFF08\u4EC5\u652F\u6301\u4E00\u5C42\u59D4\u6D3E\uFF09\u3002")
  }
  goal <- trimws(paste(as.character(goal), collapse = "\n"))
  board <- .dairh_swarm_board_normalize(tasks)
  if (!length(board)) {
    return("FAIL: tasks \u4E0D\u80FD\u4E3A\u7A7A\uFF0C\u6BCF\u9879\u81F3\u5C11\u8981\u7ED9 objective\uFF08\u505A\u4EC0\u4E48\uFF09\u3002")
  }
  if (!nzchar(goal)) return("FAIL: goal\uFF08\u8702\u7FA4\u603B\u76EE\u6807\uFF09\u4E0D\u80FD\u4E3A\u7A7A\u3002")
  chk <- .dairh_swarm_board_check(board)
  if (!is.null(chk$error)) {
    return(paste0("FAIL: \u4EFB\u52A1\u677F\u6821\u9A8C\u672A\u901A\u8FC7\uFF1A", chk$error))
  }
  overlap <- .dairh_swarm_files_overlap(board)
  max_rounds <- .dairh_swarm_int(cfg$swarm_max_rounds, 2L)
  # \u8F6E\u6570\u53EA\u5728\u771F\u6B63\u6267\u884C\u65F6\u6D88\u8017\uFF1A\u786E\u8BA4\u5361\u6807\u9898\u5148\u7528 next_round \u9884\u89C8\uFF0C\u8D85\u65F6/\u53D6\u6D88/
  # \u9644\u8A00\u91CD\u65B0\u89C4\u5212\u90FD\u4E0D\u70E7\u8F6E\uFF08\u5B9E\u6D4B\uFF1A\u9996\u8F6E\u8D85\u65F6\u672A\u6267\u884C\uFF0C\u6B21\u8F6E\u786E\u8BA4\u5361\u5DF2\u663E\u793A 2/2
  # \u5BFC\u81F4\u65E0\u6CD5\u590D\u76D8\uFF09\u3002
  next_round <- as.integer(state$swarm_rounds %||% 0L) + 1L
  left_now <- max(0L, max_rounds - next_round)
  if (isTRUE(state$panel_session)) {
    dec <- .dairh_board_confirm(state, board, goal, overlap,
      round_label = sprintf("\u8702\u7FA4\u7B2C %d/%d \u8F6E", next_round, max_rounds))
    if (isTRUE(attr(dec, "main_interrupted"))) {
      .dairh_main_interrupt_mark(state, source = "relay")
      return("FAIL: \uFF08\u7528\u6237\u5DF2\u505C\u6B62\u672C\u8F6E\uFF09\u4EFB\u52A1\u677F\u786E\u8BA4\u88AB\u505C\u6B62\uFF0C\u8BF7\u603B\u7ED3\u5F53\u524D\u8FDB\u5C55\u5E76\u6536\u5C3E\u3002")
    }
    if (!identical(dec, "allow")) {
      note <- as.character(attr(dec, "note") %||% "")
      why <- if (identical(dec, "timeout")) "\u4EFB\u52A1\u677F\u7B49\u5F85\u786E\u8BA4\u8D85\u65F6" else "\u7528\u6237\u53D6\u6D88\u4E86\u4EFB\u52A1\u677F"
      return(paste0("FAIL: ", why,
        if (nzchar(note)) sprintf("\uFF08\u7528\u6237\u610F\u89C1\uFF1A%s\uFF09", note) else "",
        "\u3002\u8BF7\u6309\u4E0A\u8FF0\u610F\u89C1\u8C03\u6574\u4EFB\u52A1\u62C6\u5206\u540E\u91CD\u65B0\u8C03\u7528 swarm\uFF1B\u82E5\u610F\u89C1\u662F\u6536\u5C3E\u4FE1\u53F7\uFF0C\u8BF7\u76F4\u63A5\u603B\u7ED3\u4EA4\u4ED8\u3002"))
    }
  }
  # \u8FD9\u91CC\u624D\u6D88\u8017\u8F6E\u6570\uFF1A\u786E\u8BA4\u901A\u8FC7\u3001\u5373\u5C06\u6267\u884C
  used <- next_round
  left <- left_now
  if (!is.null(state)) state$swarm_rounds <- used
  res <- .dairh_delegate_swarm(board, cfg, state, deps = chk$deps, goal = goal)
  paste0(res, "\n\n---- \u590D\u76D8\uFF08\u8702\u7FA4\u7B2C ", used, "/", max_rounds, " \u8F6E\uFF09----\n",
    if (left > 0L) sprintf(
      "\u8BF7\u5BF9\u7167\u603B\u76EE\u6807\u9605\u8BFB\u5168\u90E8\u62A5\u544A\uFF1A\u5168\u90E8\u8FBE\u6807 \u2192 \u76F4\u63A5\u603B\u7ED3\u4EA4\u4ED8\uFF0C\u4E0D\u8981\u518D\u59D4\u6D3E\uFF1B\u6709\u7F3A\u53E3 \u2192 \u53EF\u518D\u8C03\u7528\u4E00\u6B21 swarm\uFF0C\u53EA\u8865\u7F3A\u7684\u90E8\u5206\uFF08\u5269\u4F59\u590D\u76D8\u8F6E\u6570 %d\uFF09\u3002", left)
    else sprintf(
      "\u5DF2\u8FBE\u590D\u76D8\u8F6E\u6570\u4E0A\u9650\uFF08\u5171 %d \u8F6E\uFF09\uFF1A\u8BF7\u5BF9\u7167\u603B\u76EE\u6807\u603B\u7ED3\u4EA4\u4ED8\uFF0C\u8BF4\u660E\u672A\u5B8C\u6210\u7684\u90E8\u5206\u4E0E\u5EFA\u8BAE\u7684\u540E\u7EED\u6B65\u9AA4\u3002", max_rounds))
}

# 0.13 \u5B58\u6D3B\u5B50\u8FDB\u7A0B\u767B\u8BB0\u8868\uFF08\u73AF\u5883\uFF0C\u5F15\u7528\u8BED\u4E49\uFF09\uFF1A\u7B49\u5F85\u73AF\u6BCF\u6B21\u542F\u52A8\u5373\u767B\u8BB0\uFF0C\u6536\u5C3E\u6CE8\u9500\uFF1B
# \u9762\u677F onStop \u4E0E\u5F02\u5E38\u9000\u51FA\u8DEF\u5F84\u636E\u6B64\u628A\u5B50\u8FDB\u7A0B\u4E00\u5E76\u6536\u8D70\uFF0C\u4E0D\u8BA9\u5B83\u4EEC\u6210\u4E3A\u5B64\u513F\u3002
.dairh_swarm_live_env <- function() {
  env <- .dairh_harness_env
  if (is.null(env$swarm_live) || !is.environment(env$swarm_live)) {
    env$swarm_live <- new.env(parent = emptyenv())
  }
  env$swarm_live
}

.dairh_swarm_live_add <- function(id, proc) {
  if (is.null(proc)) return(invisible(NULL))
  assign(as.character(id), proc, envir = .dairh_swarm_live_env())
  invisible(NULL)
}

.dairh_swarm_live_forget <- function(ids) {
  live <- .dairh_harness_env$swarm_live
  if (is.null(live) || !is.environment(live)) return(invisible(NULL))
  for (id in as.character(ids)) {
    if (exists(id, envir = live, inherits = FALSE)) rm(list = id, envir = live)
  }
  invisible(NULL)
}

.dairh_swarm_live_kill_all <- function() {
  live <- .dairh_harness_env$swarm_live
  if (is.null(live) || !is.environment(live)) return(invisible(FALSE))
  any_killed <- FALSE
  for (id in ls(live, all.names = TRUE)) {
    p <- live[[id]]
    ok <- tryCatch(isTRUE(p$kill()), error = function(e) FALSE)
    any_killed <- any_killed || ok
    rm(list = id, envir = live)
  }
  invisible(any_killed)
}

# \u542F\u52A8\u4E00\u4E2A\u5B50\u8FDB\u7A0B\uFF08\u8C03\u5EA6\u5668\u7528\uFF09\uFF1B\u5B50\u5165\u53E3\u4E09\u884C shim \u2192 \u5DF2\u5B89\u88C5\u5305\u547D\u540D\u7A7A\u95F4\u3002
# \u73AF\u5883\u53D8\u91CF\u968F\u5B50\u8FDB\u7A0B\u7EE7\u627F\uFF08key \u53EA\u7ECF *_api_key_env \u540D\u89E3\u6790\uFF0C\u4E0D\u843D\u76D8\u4E0D\u6253\u5370\uFF09\u3002
.dairh_swarm_launch <- function(sub, cfg, state, handoff) {
  opts <- list(
    handoff_dir = handoff,
    changes_file = sub$changes_file,
    progress_file = sub$progress_file,
    gate = state$gate %||% NULL
  )
  # 0.13 supervise=TRUE\uFF1A\u9762\u677F\u8FDB\u7A0B\u6B7B\u4EA1\u65F6\u5B50\u8FDB\u7A0B\u968F Job \u4E00\u540C\u6536\u8D70\uFF08\u53E5\u67C4\u5728\u7B49\u5F85\u73AF\u4E0E
  # \u767B\u8BB0\u8868\u91CC\u5168\u7A0B\u6301\u6709\u2014\u2014\u88AB GC \u56DE\u6536\u7684\u53E5\u67C4\u4F1A\u5173\u6389 Job\uFF0C\u90A3\u624D\u662F\u8BEF\u6740\u7684\u6765\u6E90\uFF09\u3002
  callr::r_bg(
    func = function(tb, c, o) {
      utils::getFromNamespace("dairh_delegate_child_main", "daiRH")(tb, c, o)
    },
    args = list(tb = sub$tb, c = cfg, o = opts),
    supervise = TRUE
  )
}

# \u69FD\u4F4D\u8C03\u5EA6\u7EAF\u51FD\u6570\uFF08\u672C\u8F6E\u5E94\u65B0\u542F\u52A8\u51E0\u4E2A\uFF1B\u786E\u5B9A\u6027\u5355\u6D4B\u7528\uFF09\u3002
.dairh_swarm_schedule <- function(running_n, queued_left, slots) {
  max(0L, min(as.integer(slots %||% 1L) - as.integer(running_n %||% 0L),
    as.integer(queued_left %||% 0L)))
}

# ---- callr \u5B50\u8FDB\u7A0B\u5165\u53E3\uFF08swarm \u5B50\uFF09----------------------------------------------
# \u91CD\u5EFA cfg/state\uFF08tag=sub\uFF0Cgate \u6302\u7236\u4F1A\u8BDD\u7684\u7EDD\u5BF9\u8DEF\u5F84\uFF09\uFF0C\u8DD1\u5355\u4EFB\u6838\u5FC3\uFF0C
# \u7ED3\u679C\u5199 <id>.report.json \u4E0E\u8FDB\u5EA6\u6587\u4EF6\uFF1B\u4E0D\u8FD4\u56DE\u503C\u3002
dairh_delegate_child_main <- function(tb, cfg, opts = list()) {
  tb <- as.list(tb)
  cfg <- as.list(cfg)
  steps <- .dairh_swarm_int(opts$budget %||% cfg$subagent_max_steps, 8L)
  changes <- opts$changes_file %||% file.path(tempdir(),
    sprintf("dairh-changes-%s-%d.jsonl", format(Sys.time(), "%Y%m%d%H%M%S"),
      Sys.getpid()))
  prog <- opts$progress_file
  st <- .dairh_new_state(cfg)
  st$budget <- steps
  st$tag <- "sub"
  st$rsess <- .dairh_rsess_dir(tb$id)
  # \u5B50\u8FDB\u7A0B\u9000\u51FA\u65F6\u64A4\u6389\u81EA\u5DF1\u7684\u5E38\u9A7B R \u4F1A\u8BDD\u76EE\u5F55\uFF1Aworker \u89C1\u76EE\u5F55\u6D88\u5931\u5373\u9000\u51FA
  on.exit(tryCatch(unlink(st$rsess, recursive = TRUE, force = TRUE),
    error = function(e) NULL), add = TRUE)
  if (!is.null(opts$gate)) st$gate <- opts$gate
  st$changes_file <- changes
  st$progress_file <- prog
  if (!is.null(prog)) {
    .dairh_progress_write(prog, "running", 0L, steps, "")
  }
  rep <- tryCatch(
    .dairh_delegate_one(tb, cfg, st, changes_files = changes, since = 0L,
      progress_file = prog),
    error = function(e) {
      .dairh_report_new(tb$id, "failed",
        findings = paste0("child: ", conditionMessage(e)),
        budget_used = 0L, budget = steps, duration_s = 0)
    }
  )
  if (!is.null(opts$handoff_dir)) {
    .dairh_handoff_write(opts$handoff_dir, "report", tb$id, rep)
  }
  if (!is.null(prog)) {
    .dairh_progress_write(prog, rep$status, rep$budget_used, rep$budget, "")
  }
  invisible(rep)
}
