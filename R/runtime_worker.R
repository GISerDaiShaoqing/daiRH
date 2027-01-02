# DaiRH \u72EC\u7ACB Agent Runtime\uFF080.15\uFF0CR/runtime_worker.R\uFF0C---------------------------------------
# RFC-httpuv-ws.md \u7B2C 1 / 3.2 / 6 \u8282\uFF1A\u8DD1\u5728 callr::r_bg(supervise = TRUE) \u5DE5\u4F5C\u8FDB\u7A0B\u91CC\uFF0C\u4E13\u5FC3\u8DD1 LLM +
# Harness + Swarm\uFF0C\u552F\u4E00 IPC \u662F <session_dir>/ \u76EE\u5F55\uFF08\u5168\u90E8\u7EDD\u5BF9\u8DEF\u5F84\uFF09\uFF1A
#     commands/            Gateway \u539F\u5B50\u5199\u5165 *.json\uFF0CRuntime \u6309\u6587\u4EF6\u540D\u6392\u5E8F\u3001\u5148 rename \u8BA4\u9886\u518D\u6D88\u8D39\u3001\u5904\u7406\u5B8C\u5220\u9664
#     events.jsonl         Runtime \u53EA\u8FFD\u52A0\u5199\u5165\uFF0C\u6BCF\u884C UTF-8 \u5355\u884C JSON\uFF0C\u5FC5\u542B\u5355\u8C03\u9012\u589E seq \u4E0E ISO8601 ts
#     runtime.lock         {"pid","started_at"}\uFF0C\u9632\u53CC Runtime \u5E76\u53D1\u6D88\u8D39\uFF1Bon.exit \u6E05\u7406\uFF0C\u6B8B\u7559\u9501\u6309 pid \u5224\u6B7B\u81EA\u6108
#     gate/                \u4E3B\u8F6E\u505C\u6B62\u6807\u8BB0\u4E0E\u5B50\u4EE3\u7406\u6279\u51C6\u8BF7\u6C42\u6587\u4EF6\uFF08\u7EAF\u6587\u4EF6\u534F\u8BAE\uFF0C\u96F6 HTTP \u4E2D\u7EE7\uFF09
#     handoff/             swarm \u5DE5\u5355/\u62A5\u544A
# \u6279\u51C6\u7B49\u5F85 / \u4EFB\u52A1\u677F\u786E\u8BA4 / Swarm \u8C03\u5EA6\u671F\u95F4\u53EA\u626B\u63CF commands/\u3002\u5361\u7247\uFF08\u6279\u51C6\u5361 / \u4EFB\u52A1\u677F\u5361 / swarm_progress\uFF09
# \u4E00\u5F8B\u53EA\u4EE5\u7EAF JSON \u7ECF card_show / card_update / card_clear \u53D1\u51FA\u2014\u2014R \u7AEF\u4E0D\u62FC\u4EFB\u4F55\u5361\u7247 HTML\u3002
# \u72B6\u6001\u673A\uFF08.dairh_rt_st_*\uFF09\u4E0E\u6307\u4EE4\u6821\u9A8C\uFF08.dairh_rt_cmd_validate\uFF09\u662F\u4E0D\u505A I/O \u7684\u7EAF\u51FD\u6570\uFF1Adairh_cli() \u65E5\u540E\u5171\u7528\u540C\u4E00\u5957\u3002
# \u5B58\u6863\uFF1A\u6BCF\u6761\u6D88\u606F\u843D conversations-v2\uFF08R/store_v2.R\uFF09\uFF0C\u56FE\u7247\u8FDB attachments/\uFF0C\u6D88\u606F\u884C\u4E0D\u5E26 base64\u3002
# \u88F8 callr \u95ED\u5305\u536B\u751F\uFF1A\u542F\u52A8\u95ED\u5305\u91CC\u4E0D\u7528 %||%\uFF0C\u5305\u5185\u51FD\u6570\u4E00\u5F8B utils::getFromNamespace()\u3002

.dairh_rt_cmd_types <- c(
  "chat_send", "chat_insert", "turn_cancel", "card_action", "mode_set", "effort_set",
  "compact", "session_new", "session_select", "session_delete", "changes_get",
  "settings_get", "settings_save", "models_list", "shutdown"
)
.dairh_rt_card_actions <- c("allow", "always", "deny", "cancel")
.dairh_rt_card_kinds <- c("approval", "board", "swarm_progress")
# \u5361\u7247 payload \u7684 HTML \u5B88\u536B\uFF1A\u4EFB\u4F55\u5B57\u7B26\u4E32\u91CC\u51FA\u73B0\u6807\u7B7E/\u4E8B\u4EF6\u5C5E\u6027/\u811A\u672C\u534F\u8BAE\u5373\u89C6\u4E3A\u8FDD\u89C4\uFF0C\u8BE5\u503C\u66FF\u6362\u4E3A\u7A7A\u4E32\u5E76\u8BB0\u65E5\u5FD7\u3002
.dairh_rt_html_pat <- "<[a-zA-Z!/]|onclick=|onload=|onerror=|javascript:|data-gate-id="

# ---- 1. \u7EAF\u72B6\u6001\u673A\uFF08\u65E0 I/O\uFF0CCLI \u53EF\u5171\u7528\uFF09-----------------------------------------------------

.dairh_rt_state_new <- function(mode = "build", effort = "") {
  st <- new.env(parent = emptyenv())
  st$status <- "idle"                 # idle | busy
  st$turn_id <- NA_character_
  st$mode <- .dairh_norm_mode(mode)
  st$effort <- .dairh_norm_effort(effort)
  st$queue <- character(0)            # busy \u671F\u95F4\u6392\u961F/\u63D2\u8BDD\u7684\u7528\u6237\u6D88\u606F
  st$cards <- list()                  # card_id -> list(kind, payload, shown_at, decision)
  st$cancel_main <- FALSE
  st$cancel_swarm <- character(0)     # delegation_id
  st$tokens_in <- 0
  st$tokens_out <- 0
  st
}

.dairh_rt_st_busy <- function(st) identical(st$status, "busy")

.dairh_rt_str <- function(x) {
  x <- as.character(x %||% "")
  if (length(x) != 1L || is.na(x)) "" else x
}

# \u6309 id \u53D6\u5361\uFF08list [[\u5BF9\u672A\u77E5\u540D\u5B57\u4F1A\u8D8A\u754C\u62A5\u9519\uFF0C\u8FD9\u91CC\u7EDF\u4E00\u56DE NULL\uFF09
.dairh_rt_card_get <- function(st, card_id) {
  card_id <- as.character(card_id %||% "")
  if (!length(card_id) || is.na(card_id) || !(card_id %in% names(st$cards))) return(NULL)
  st$cards[[card_id]]
}

# \u65B0\u7528\u6237\u6D88\u606F\uFF1A\u7A7A\u95F2 \u2192 \u7ACB\u5373\u5F00\u65B0\u8F6E\uFF1Bbusy \u2192 \u6392\u961F\uFF08\u4E0B\u4E00\u5DE5\u5177\u8FB9\u754C\u63D2\u8BDD\uFF0C\u5426\u5219\u8F6E\u672B\u81EA\u52A8\u9001\u5165\uFF09\u3002
.dairh_rt_st_on_message <- function(st, text, source = "input") {
  text <- paste(as.character(text %||% ""), collapse = "\n")
  if (!nzchar(trimws(text))) return(list(action = "rejected", n_queue = length(st$queue)))
  if (.dairh_rt_st_busy(st)) {
    st$queue <- c(st$queue, text)
    return(list(action = "queued", n_queue = length(st$queue)))
  }
  list(action = "start", text = text, source = source, n_queue = 0L)
}

.dairh_rt_st_take_queue_all <- function(st) {
  q <- st$queue
  st$queue <- character(0)
  q
}

.dairh_rt_st_take_queue_first <- function(st) {
  if (!length(st$queue)) return(NULL)
  first <- st$queue[[1L]]
  st$queue <- if (length(st$queue) > 1L) st$queue[-1L] else character(0)
  first
}

.dairh_rt_st_on_turn_start <- function(st, turn_id) {
  st$status <- "busy"
  st$turn_id <- as.character(turn_id)
  st$cancel_main <- FALSE
  invisible(st)
}

.dairh_rt_st_on_turn_end <- function(st) {
  st$status <- "idle"
  st$turn_id <- NA_character_
  st$cancel_main <- FALSE
  invisible(st)
}

.dairh_rt_st_on_mode_set <- function(st, mode) {
  st$mode <- .dairh_norm_mode(mode)
  st$mode
}

.dairh_rt_st_on_effort_set <- function(st, effort) {
  st$effort <- .dairh_norm_effort(effort)
  st$effort
}

.dairh_rt_st_on_cancel <- function(st, scope = "main", delegation_id = NULL) {
  if (identical(scope, "swarm")) {
    id <- as.character(delegation_id %||% "")
    if (nzchar(id)) st$cancel_swarm <- unique(c(st$cancel_swarm, id))
  } else {
    st$cancel_main <- TRUE
  }
  invisible(TRUE)
}

# \u539F\u5B50 card_action\uFF1A\u540C\u4E00\u5E27\u91CC card_id + action + note \u4E00\u6B21\u8D4B\u503C\u5199\u5165\u540C\u4E00\u4E2A\u5217\u8868\u2014\u2014\u7B49\u5F85\u65B9\u4E00\u6B21\u8BFB\u5230\u5B8C\u6574\u51B3\u5B9A\u3002
.dairh_rt_st_on_card_action <- function(st, card_id, action, note = "") {
  card_id <- as.character(card_id %||% "")
  action <- as.character(action %||% "")
  note <- paste(as.character(note %||% ""), collapse = "\n")
  if (!nzchar(card_id)) return(list(ok = FALSE, error = "card_id missing"))
  if (!(action %in% .dairh_rt_card_actions)) {
    return(list(ok = FALSE, error = paste0("unknown action: ", action)))
  }
  have <- .dairh_rt_card_get(st, card_id)
  known <- !is.null(have)
  base <- if (known) have else list(kind = "unknown", payload = list(), shown_at = .dairh_rt_ts())
  base$decision <- list(action = action, note = note, ts = .dairh_rt_ts())
  st$cards[[card_id]] <- base
  list(ok = TRUE, known = known, decision = base$decision)
}

.dairh_rt_st_on_card_show <- function(st, card_id, kind, payload) {
  st$cards[[card_id]] <- list(kind = as.character(kind), payload = payload,
    shown_at = .dairh_rt_ts(), decision = NULL)
  invisible(TRUE)
}

.dairh_rt_st_pending_cards <- function(st) {
  out <- list()
  for (id in names(st$cards)) {
    c0 <- st$cards[[id]]
    if (!is.null(c0$decision)) next
    out[[length(out) + 1L]] <- list(card_id = id, kind = c0$kind, payload = c0$payload)
  }
  out
}

.dairh_rt_st_reset <- function(st) {
  st$queue <- character(0)
  st$cards <- list()
  st$cancel_main <- FALSE
  st$cancel_swarm <- character(0)
  st$tokens_in <- 0
  st$tokens_out <- 0
  invisible(st)
}

# \u6307\u4EE4\u6821\u9A8C\uFF08RFC 3.2 \u5168\u90E8 15 \u7C7B\uFF09\uFF1A\u8FD4\u56DE list(ok, error, cmd)\uFF0Ccmd \u4E3A\u5F52\u4E00\u5316\u540E\u7684\u5B57\u6BB5\u3002
.dairh_rt_cmd_validate <- function(cmd) {
  bad <- function(msg) list(ok = FALSE, error = msg, cmd = NULL)
  if (!is.list(cmd) || is.null(cmd$type)) return(bad("command must be an object with a type"))
  type <- .dairh_rt_str(cmd$type)
  if (!(type %in% .dairh_rt_cmd_types)) return(bad(paste0("unknown command type: ", type)))
  out <- list(type = type)
  switch(type,
    chat_send = {
      out$text <- paste(as.character(cmd$text %||% ""), collapse = "\n")
      out$quick_task <- isTRUE(cmd$quick_task)
      if (!nzchar(trimws(out$text))) return(bad("chat_send.text must be a non-empty string"))
    },
    chat_insert = {
      out$text <- paste(as.character(cmd$text %||% ""), collapse = "\n")
      if (!nzchar(trimws(out$text))) return(bad("chat_insert.text must be a non-empty string"))
    },
    turn_cancel = {
      out$scope <- .dairh_rt_str(cmd$scope)
      if (!nzchar(out$scope)) out$scope <- "main"
      if (!(out$scope %in% c("main", "swarm"))) return(bad("turn_cancel.scope must be main or swarm"))
      out$delegation_id <- .dairh_rt_str(cmd$delegation_id)
    },
    card_action = {
      out$card_id <- .dairh_rt_str(cmd$card_id)
      out$action <- .dairh_rt_str(cmd$action)
      out$note <- paste(as.character(cmd$note %||% ""), collapse = "\n")
      if (!nzchar(out$card_id)) return(bad("card_action.card_id is required"))
      if (!(out$action %in% .dairh_rt_card_actions)) {
        return(bad(paste0("card_action.action must be one of ",
          paste(.dairh_rt_card_actions, collapse = "/"))))
      }
    },
    mode_set = {
      out$mode <- .dairh_rt_str(cmd$mode)
      if (!(out$mode %in% c("build", "plan"))) return(bad("mode_set.mode must be build or plan"))
    },
    effort_set = {
      out$effort <- tolower(.dairh_rt_str(cmd$effort))
      if (!(out$effort %in% c("", "minimal", "low", "medium", "high"))) {
        return(bad("effort_set.effort must be one of minimal/low/medium/high or empty"))
      }
    },
    session_select = {
      out$conv_id <- .dairh_rt_str(cmd$conv_id)
      if (!.dairh_store_name_ok(out$conv_id)) return(bad("session_select.conv_id is invalid"))
    },
    session_delete = {
      out$conv_id <- .dairh_rt_str(cmd$conv_id)
      if (!.dairh_store_name_ok(out$conv_id)) return(bad("session_delete.conv_id is invalid"))
    },
    settings_save = {
      p <- cmd$patch
      if (!is.list(p) || is.null(names(p)) || any(!nzchar(names(p)))) {
        return(bad("settings_save.patch must be a named object"))
      }
      out$patch <- p
    },
    models_list = {
      out$provider <- .dairh_rt_str(cmd$provider)
      out$base_url <- .dairh_rt_str(cmd$base_url)
      out$api_key <- .dairh_rt_str(cmd$api_key)
      out$api_key_env <- .dairh_rt_str(cmd$api_key_env)
      if (!nzchar(out$base_url)) return(bad("models_list.base_url is required"))
    },
    compact = {
      out$confirm <- isTRUE(cmd$confirm)
    }
  )
  list(ok = TRUE, error = "", cmd = out)
}

# ---- 2. \u6307\u4EE4\u961F\u5217\uFF08\u6587\u4EF6\uFF09-------------------------------------------------------------------

.dairh_rt_cmd_dir <- function(session_dir) file.path(session_dir, "commands")

# \u539F\u5B50\u5199\u4E00\u6761\u6307\u4EE4\uFF08Gateway \u4E0E\u5BBF\u4E3B\u4FA7\u7528\uFF09\uFF1A\u6587\u4EF6\u540D = 13 \u4F4D\u6BEB\u79D2\u65F6\u95F4\u6233 + \u968F\u673A\u540E\u7F00\uFF0C
# \u6309\u6587\u4EF6\u540D\u6392\u5E8F = \u6309\u65F6\u95F4\u987A\u5E8F\uFF1Btmp + rename \u53D1\u5E03\uFF0C\u8BFB\u7AEF\u6C38\u4E0D\u89C1\u534A\u622A\u6587\u4EF6\u3002
.dairh_rt_cmd_write <- function(session_dir, cmd, name = NULL) {
  cmd_dir <- .dairh_rt_cmd_dir(session_dir)
  dir.create(cmd_dir, recursive = TRUE, showWarnings = FALSE)
  if (is.null(name)) {
    # \u6BEB\u79D2\u65F6\u95F4\u6233\u8FDC\u8D85 32 \u4F4D\u6574\u6570\u8303\u56F4\uFF08~1.8e12\uFF09\uFF1A\u4E00\u5F8B\u7528\u53CC\u7CBE\u5EA6\u683C\u5F0F\u5316\uFF0C\u4E0D\u8D70 as.integer
    ms <- floor(as.numeric(Sys.time()) * 1000)
    Sys.sleep(0.002)
    name <- sprintf("%013.0f-%s.json", ms, paste0(sprintf("%04x", sample.int(65535, 2L)), collapse = ""))
  }
  if (!grepl("^[A-Za-z0-9_.-]+\\.json$", name)) stop("command file name is invalid", call. = FALSE)
  line <- paste0(jsonlite::toJSON(cmd, auto_unbox = TRUE, null = "null", pretty = FALSE,
    digits = NA), collapse = "")
  .dairh_store_atomic_write(file.path(cmd_dir, name), line)
}

# \u8BA4\u9886\u5168\u90E8\u5F85\u5904\u7406\u6307\u4EE4\uFF1A\u6309\u6587\u4EF6\u540D\u6392\u5E8F\u9010\u4E2A rename \u8FDB processing/\uFF08\u539F\u5B50\u8BA4\u9886\uFF0C\u5931\u8D25 = \u5DF2\u88AB
# \u5176\u5B83\u6D88\u8D39\u8005\u62A2\u8D70\u5219\u8DF3\u8FC7\uFF09\u3002\u8FD4\u56DE list(path, data)\uFF1Bdata \u4E3A NULL \u8868\u793A JSON \u635F\u574F\u3002
.dairh_rt_cmd_take <- function(cmd_dir) {
  if (!dir.exists(cmd_dir)) return(list())
  dir.create(file.path(cmd_dir, "processing"), showWarnings = FALSE)
  fs <- sort(list.files(cmd_dir, pattern = "\\.json$", full.names = FALSE, all.files = FALSE))
  out <- list()
  for (f in fs) {
    src <- file.path(cmd_dir, f)
    if (!file.exists(src)) next
    dst <- file.path(cmd_dir, "processing", f)
    if (!isTRUE(file.rename(src, dst))) next
    data <- tryCatch(jsonlite::fromJSON(dst, simplifyVector = FALSE, encoding = "UTF-8"),
      error = function(e) .dairh_log_error("cmd", e))
    out[[length(out) + 1L]] <- list(path = dst, data = data)
  }
  out
}

# \u53D6\u6D88\u6807\u8BB0\uFF08\u4FA7\u4FE1\u9053\uFF0CGateway \u6536\u5230 turn_cancel \u65F6\u53EF\u76F4\u63A5\u5199\uFF0CRuntime \u5904\u7406 turn_cancel \u65F6\u4E5F\u5199\uFF09\uFF1A
# \u4E3B\u8F6E\u505C\u6B62 = gate/main.cancel\uFF08\u5DE5\u5177\u5165\u53E3\u68C0\u67E5\u70B9\u4E0E\u5E38\u9A7B R \u4F1A\u8BDD\u90FD\u4F1A\u8F6E\u8BE2\u5B83\uFF09\uFF1B
# swarm \u505C\u6B62 = gate/<delegation_id>.cancel\uFF08.dairh_swarm_wait_cmd \u6D88\u8D39\uFF09\u3002
.dairh_rt_cancel_mark <- function(session_dir, scope = "main", delegation_id = NULL) {
  gd <- file.path(session_dir, "gate")
  dir.create(gd, recursive = TRUE, showWarnings = FALSE)
  id <- gsub("[^A-Za-z0-9-]", "", as.character(delegation_id %||% ""))
  target <- if (identical(scope, "swarm") && nzchar(id)) file.path(gd, paste0(id, ".cancel")) else
    if (identical(scope, "swarm")) NULL else file.path(gd, "main.cancel")
  if (is.null(target)) return(invisible(FALSE))
  con <- suppressWarnings(file(target, open = "wb"))
  writeBin(charToRaw("1"), con)
  close(con)
  invisible(TRUE)
}

# ---- 3. \u4E8B\u4EF6\u6D41 events.jsonl ------------------------------------------------------------------------

.dairh_rt_ts <- function() .dairh_store_ts()

.dairh_rt_events_read <- function(file) {
  if (!file.exists(file)) return(list())
  raw <- tryCatch(readBin(file, "raw", n = file.info(file)$size), error = function(e) raw(0))
  if (!length(raw)) return(list())
  s <- rawToChar(raw)
  Encoding(s) <- "UTF-8"
  lines <- strsplit(s, "\n", fixed = TRUE)[[1]]
  out <- list()
  for (l in lines) {
    if (!nzchar(trimws(l))) next
    e <- tryCatch(jsonlite::fromJSON(l, simplifyVector = FALSE), error = function(err) {
      .dairh_log_error("events", err)
      NULL
    })
    if (is.list(e)) out[[length(out) + 1L]] <- e
  }
  out
}

.dairh_rt_events_last_seq <- function(file) {
  ev <- .dairh_rt_events_read(file)
  n <- 0L
  for (e in ev) {
    s <- suppressWarnings(as.integer(e$seq[[1L]]))
    if (length(s) == 1L && !is.na(s) && s > n) n <- s
  }
  n
}

# \u53D1\u4E00\u4E2A\u4E8B\u4EF6\uFF1A\u5355\u8C03 seq + ISO8601 ts + type\uFF0CNULL \u5B57\u6BB5\u7701\u7565\uFF0C\u5355\u884C JSON \u8FFD\u52A0\u5199\u5165\uFF08\u53EA\u8FFD\u52A0\u4E0D\u6539\u5199\uFF09\u3002
.dairh_rt_emit <- function(rt, type, fields = list()) {
  cur <- suppressWarnings(as.integer(rt$seq %||% NA_integer_))
  rt$seq <- if (length(cur) != 1L || is.na(cur)) 1L else cur + 1L
  fields$type <- NULL # \u4E8B\u4EF6\u7C7B\u578B\u540D\u662F\u4FDD\u7559\u952E\uFF1A\u8F7D\u8377\u91CC\u7684\u540C\u540D\u952E\u4E0D\u5F97\u8986\u76D6\u5B83
  ev <- c(list(seq = rt$seq, ts = .dairh_rt_ts(), type = as.character(type)), fields)
  ev <- ev[!vapply(ev, is.null, logical(1))]
  line <- tryCatch(.dairh_store_json_line(ev), error = function(e) .dairh_log_error("emit", e))
  if (is.null(line)) return(invisible(NULL))
  write_one <- function() {
    con <- file(rt$events_file, open = "ab")
    on.exit(close(con), add = TRUE)
    writeBin(charToRaw(enc2utf8(paste0(line, "\n"))), con)
    TRUE
  }
  ok <- tryCatch(write_one(), error = function(e) .dairh_log_error("emit", e, fallback = FALSE))
  if (!isTRUE(ok)) {
    # events.jsonl \u4E0D\u53EF\u5199\uFF08\u76EE\u5F55\u88AB\u5220\uFF09\uFF1A\u91CD\u5EFA\u76EE\u5F55\u540E\u91CD\u8BD5\u4E00\u6B21\uFF0C\u518D\u5931\u8D25\u5C31\u53EA\u8BB0\u65E5\u5FD7
    dir.create(dirname(rt$events_file), recursive = TRUE, showWarnings = FALSE)
    tryCatch(write_one(), error = function(e) .dairh_log_error("emit", e))
  }
  invisible(rt$seq)
}

.dairh_rt_sync_seq <- function(rt) {
  rt$seq <- .dairh_rt_events_last_seq(rt$events_file)
  invisible(rt$seq)
}

# ---- 4. runtime.lock --------------------------------------------------------------------------------------

.dairh_rt_lock_path <- function(session_dir) file.path(session_dir, "runtime.lock")

.dairh_rt_pid_alive <- function(pid, created_at = NULL) {
  pid <- suppressWarnings(as.integer(pid))
  if (length(pid) != 1L || is.na(pid) || pid <= 0L) return(FALSE)
  isTRUE(tryCatch({
    h <- ps::ps_handle(pid)
    if (!ps::ps_is_running(h)) return(FALSE)
    ct <- as.character(created_at %||% "")
    if (nzchar(ct)) {
      abs(as.numeric(ps::ps_create_time(h)) - as.numeric(ct)) < 1
    } else {
      TRUE
    }
  }, error = function(e) FALSE))
}

.dairh_rt_lock_info <- function(session_dir) {
  p <- .dairh_rt_lock_path(session_dir)
  if (!file.exists(p)) return(NULL)
  j <- tryCatch(jsonlite::fromJSON(p, simplifyVector = FALSE), error = function(e) {
    .dairh_log_error("runtime", e)
    NULL
  })
  if (!is.list(j)) return(NULL)
  j
}

# \u62A2\u9501\uFF1A\u6CA1\u6709\u9501\u3001\u6216\u9501\u91CC\u7684 pid \u5DF2\u6B7B\uFF08\u9632 pid \u590D\u7528\uFF1A\u6BD4\u5BF9\u521B\u5EFA\u65F6\u95F4\uFF09\u624D\u80FD\u62A2\u5230\uFF1B
# \u672C\u8FDB\u7A0B\u81EA\u5DF1\u6301\u6709\u7684\u6D3B\u9501\u4E5F\u7B97\u88AB\u5360\uFF08\u9632\u91CD\u5165\uFF09\u3002\u5199\u5165\u8D70 tmp + rename\uFF0C\u5199\u540E\u56DE\u8BFB\u6838\u5BF9 pid\u3002
.dairh_rt_lock_acquire <- function(session_dir) {
  p <- .dairh_rt_lock_path(session_dir)
  dir.create(session_dir, recursive = TRUE, showWarnings = FALSE)
  j <- .dairh_rt_lock_info(session_dir)
  if (!is.null(j) && .dairh_rt_pid_alive(j$pid, j$created)) {
    .dairh_log("runtime", paste0("lock held by pid ", j$pid))
    return(FALSE)
  }
  ct <- tryCatch(format(as.numeric(ps::ps_create_time()), digits = 12), error = function(e) "")
  body <- .dairh_store_json_line(list(pid = Sys.getpid(), started_at = .dairh_rt_ts(), created = ct))
  .dairh_store_atomic_write(p, body)
  j2 <- .dairh_rt_lock_info(session_dir)
  ok <- !is.null(j2) && identical(suppressWarnings(as.integer(j2$pid)), Sys.getpid())
  if (!ok) .dairh_log("runtime", "lock lost right after acquire (another runtime won)") else
    .dairh_log("runtime", paste0("lock acquired pid=", Sys.getpid(), " session=", session_dir))
  ok
}

.dairh_rt_lock_release <- function(session_dir) {
  p <- .dairh_rt_lock_path(session_dir)
  if (!file.exists(p)) return(invisible(TRUE))
  j <- .dairh_rt_lock_info(session_dir)
  if (is.null(j) || identical(suppressWarnings(as.integer(j$pid)), Sys.getpid())) {
    for (i in seq_len(20L)) {
      unlink(p, force = TRUE)
      if (!file.exists(p)) break
      Sys.sleep(0.05)
    }
    .dairh_log("runtime", paste0("lock released pid=", Sys.getpid(),
      " ok=", !file.exists(p)))
  } else {
    .dairh_log("runtime", paste0("lock belongs to pid ", j$pid, "; left in place"))
  }
  invisible(!file.exists(p))
}

# ---- 5. \u5361\u7247\uFF08\u7EAF JSON\uFF09-----------------------------------------------------------------------------

.dairh_rt_new_id <- function(prefix = "c") {
  sprintf("%s%d-%s", prefix, as.integer(Sys.time()),
    paste0(sprintf("%04x", sample.int(65535, 3L)), collapse = ""))
}

# \u9012\u5F52\u6E05\u6D17\uFF1A\u4EFB\u4F55\u542B HTML \u6807\u7B7E/\u4E8B\u4EF6\u5C5E\u6027/\u811A\u672C\u534F\u8BAE\u7684\u5B57\u7B26\u4E32\u4E00\u5F8B\u66FF\u6362\u4E3A\u7A7A\u4E32\uFF08\u53EA\u770B\u5B57\u7B26\u4E32\u503C\uFF0C\u4E0D\u770B\u540D\uFF09\u3002
.dairh_rt_sanitize <- function(x) {
  if (is.character(x)) {
    bad <- grepl(.dairh_rt_html_pat, x)
    if (any(bad, na.rm = TRUE)) {
      .dairh_log("card", "HTML-like string dropped from card payload")
      x[bad & !is.na(x)] <- ""
    }
    return(x)
  }
  if (is.list(x)) {
    if (is.data.frame(x)) return(x)
    return(lapply(x, .dairh_rt_sanitize))
  }
  x
}

.dairh_rt_card_show <- function(rt, kind, payload, card_id = NULL) {
  kind <- match.arg(as.character(kind), .dairh_rt_card_kinds)
  id <- if (is.null(card_id)) .dairh_rt_new_id(switch(kind,
    approval = "ap", board = "bd", swarm_progress = "sw")) else as.character(card_id)
  payload <- .dairh_rt_sanitize(payload %||% list())
  .dairh_rt_st_on_card_show(rt$st, id, kind, payload)
  .dairh_rt_emit(rt, "card_show", list(card_id = id, kind = kind, payload = payload))
  list(id = id, kind = kind)
}

.dairh_rt_card_update <- function(rt, card_id, kind, payload) {
  card <- .dairh_rt_card_get(rt$st, card_id)
  if (is.null(card) || !is.null(card$decision)) return(invisible(FALSE))
  payload <- .dairh_rt_sanitize(payload %||% list())
  card$payload <- payload
  rt$st$cards[[as.character(card_id)]] <- card
  .dairh_rt_emit(rt, "card_update", list(card_id = as.character(card_id), kind = card$kind, payload = payload))
  invisible(TRUE)
}

.dairh_rt_card_clear <- function(rt, card_id, reason = "") {
  if (is.null(.dairh_rt_card_get(rt$st, card_id))) return(invisible(FALSE))
  rt$st$cards[[card_id]] <- NULL
  reason <- as.character(reason %||% "")
  .dairh_rt_emit(rt, "card_clear", list(card_id = card_id,
    reason = if (length(reason) == 1L && nzchar(reason)) reason else NULL))
  invisible(TRUE)
}

# ---- 6. \u63A7\u5236\u5668 ----------------------------------------------------------------------------------------

.dairh_rt_dirs <- function(session_dir) {
  for (d in c(session_dir, file.path(session_dir, "commands"),
              file.path(session_dir, "commands", "processing"),
              file.path(session_dir, "gate"), file.path(session_dir, "handoff"))) {
    dir.create(d, recursive = TRUE, showWarnings = FALSE)
  }
  invisible(TRUE)
}

# \u5FEB\u7167\u91CC\u7684\u914D\u7F6E\u6458\u8981\uFF1A\u6C38\u4E0D\u5E26 api_key \u5BC6\u94A5\u503C\uFF08\u53EA\u7ED9\u662F\u5426\u5DF2\u586B\uFF09\u3002
.dairh_rt_cfg_summary <- function(cfg) {
  pick <- c("provider", "base_url", "model", "mode", "reasoning_effort", "max_steps",
    "confirm", "confirm_timeout", "confirm_tools", "run_r_session", "delegate_concurrency",
    "delegate_wall_s", "swarm_max_rounds", "image_results", "show_thinking", "context_window",
    "restrict_paths", "allow_edit", "allow_run", "allow_subagent", "trace", "history")
  out <- cfg[intersect(pick, names(cfg))]
  out$api_key_set <- nzchar(as.character(cfg$api_key %||% ""))
  out
}

# \u7ED9\u8BBE\u7F6E\u5F39\u7A97\u7684\u5B89\u5168\u914D\u7F6E\u526F\u672C\uFF1A\u6C38\u4E0D\u5E26 api_key \u5BC6\u94A5\u503C\u3002
.dairh_rt_cfg_public <- function(cfg) {
  out <- cfg
  out$api_key <- NULL
  out$api_key_set <- nzchar(as.character(cfg$api_key %||% ""))
  out
}

.dairh_rt_factory <- function(client_factory) {
  if (is.function(client_factory)) client_factory else function(cfg) dairh_new_agent(cfg)
}

# \u5EFA\u63A7\u5236\u5668\uFF1A\u76EE\u5F55\u3001seq\u3001\u914D\u7F6E\u3001\u7EAF\u72B6\u6001\u673A\uFF08st\uFF09\u3001\u5BA2\u6237\u7AEF\u5DE5\u5382\u3002session_dir \u4E00\u5F8B\u5F52\u4E00\u6210\u7EDD\u5BF9\u8DEF\u5F84\u3002
.dairh_rt_new <- function(session_dir, conv_id = NULL, config_path = NULL, client_factory = NULL,
                          poll = 0.05, idle_timeout_s = 1800, store_root = NULL,
                          max_ticks = Inf, install_hooks = TRUE) {
  session_dir <- normalizePath(session_dir, winslash = "/", mustWork = FALSE)
  .dairh_rt_dirs(session_dir)
  if (is.character(config_path) && length(config_path) == 1L && nzchar(config_path)) {
    options(daiRH.config_path = config_path)
  }
  rt <- new.env(parent = emptyenv())
  rt$session_dir <- session_dir
  rt$cmd_dir <- .dairh_rt_cmd_dir(session_dir)
  rt$gate_dir <- file.path(session_dir, "gate")
  rt$events_file <- file.path(session_dir, "events.jsonl")
  rt$seq <- .dairh_rt_events_last_seq(rt$events_file)
  rt$cfg <- tryCatch(dairh_config_get(), error = function(e) {
    .dairh_log_error("runtime", e, fallback = dairh_config_default())
  })
  rt$st <- .dairh_rt_state_new(mode = rt$cfg$mode, effort = rt$cfg$reasoning_effort)
  rt$client_factory <- .dairh_rt_factory(client_factory)
  rt$client <- NULL
  rt$state <- NULL
  rt$allow <- character(0)
  rt$launch_fn <- NULL
  rt$on_tick <- NULL
  rt$chat_fn <- NULL
  rt$compact_fn <- function(client, cfg) .dairh_compact_turns(client, cfg)
  rt$store_root <- if (is.character(store_root) && length(store_root) == 1L && nzchar(store_root)) {
    store_root[[1L]]
  } else {
    .dairh_store_dir()
  }
  rt$poll <- poll
  rt$idle_timeout_s <- as.numeric(idle_timeout_s %||% 1800)
  rt$tick <- 0L
  rt$max_ticks <- max_ticks
  rt$exit <- NULL
  rt$idle_since <- Sys.time()
  rt$pending_start <- NULL
  rt$conv_id <- if (is.character(conv_id) && length(conv_id) == 1L && nzchar(conv_id) &&
    .dairh_store_name_ok(conv_id)) conv_id[[1L]] else NULL
  rt$entries <- list()
  rt$live <- list()
  rt$claimed <- character(0)
  rt$hooks_installed <- FALSE
  .dairh_harness_env$rt <- rt
  .dairh_log("runtime", paste0("controller ready: ", session_dir, " seq=", rt$seq))
  if (isTRUE(install_hooks)) .dairh_rt_install_hooks(rt)
  rt
}

# \u6309\u914D\u7F6E\u7EC4\u6279\u51C6\u95E8\uFF08confirm \u5173 = NULL \u5168\u4FE1\u4EFB\uFF1B\u5F00 = cmd \u540E\u7AEF\uFF1Aask_fn \u6309\u8FDB\u7A0B\u5206\u6D41\uFF0C
# \u95ED\u5305\u53EA\u6355\u83B7 owner_pid\uFF0C\u968F state \u5E8F\u5217\u5316\u8FDB swarm \u5B50\u8FDB\u7A0B\u65E0\u788D\uFF09\u3002
.dairh_rt_gate <- function(rt) {
  cfg <- rt$cfg
  if (!identical(.dairh_norm_confirm(cfg$confirm), "on")) return(NULL)
  list(
    mode = "cmd",
    dir = rt$gate_dir,
    timeout = .dairh_gate_timeout(cfg),
    tools = .dairh_gate_tools(cfg$confirm_tools),
    ask_fn = .dairh_cmd_gate_ask_fn(Sys.getpid())
  )
}

# \u628A\u5BA2\u6237\u7AEF\u63A5\u5230\u63A7\u5236\u5668\uFF08harness state \u7684 gate_dir / gate / panel_session / \u786E\u8BA4\u4E0E\u7B49\u5F85\u94A9\u5B50\uFF09\uFF0C
# \u5E76\u628A\u5B58\u6863\u6761\u76EE\u91CD\u6C34\u5408\u8FDB\u5BF9\u8BDD\uFF08image_results \u53EA\u5F71\u54CD\u8FD9\u4EFD\u8F7D\u8377\uFF09\u3002
.dairh_rt_bind_client <- function(rt, client, conv_entries = list()) {
  st <- attr(client, ".dairh_state")
  if (!is.environment(st)) {
    st <- .dairh_new_state(rt$cfg)
    attr(client, ".dairh_state") <- st
  }
  rt$client <- client
  rt$state <- st
  st$gate_dir <- rt$gate_dir
  st$gate <- .dairh_rt_gate(rt)
  st$panel_session <- TRUE
  st$handoff_dir <- file.path(rt$session_dir, "handoff")
  st$swarm_rounds <- NULL
  rt0 <- rt
  st$board_confirm_fn <- function(state, board, goal, overlap, timeout, round_label) {
    .dairh_board_confirm_cmd(rt0, state, board, goal, overlap, timeout = timeout,
      round_label = round_label)
  }
  st$swarm_wait_fn <- function(state, subs, slots, wall_s, handoff, delegation_id, cfg) {
    .dairh_swarm_wait_cmd(state, subs, slots, wall_s, handoff, delegation_id,
      cfg = cfg, rt = rt0)
  }
  if (length(conv_entries)) {
    tryCatch(.dairh_store_hydrate(client, conv_entries,
      image_results = isTRUE(rt$cfg$image_results %||% TRUE), root = rt$store_root,
      conv_id = rt$conv_id), error = function(e) .dairh_log_error("hydrate", e))
  }
  rt$entries <- conv_entries
  invisible(TRUE)
}

.dairh_rt_main_cancel_hit <- function(rt) {
  isTRUE(rt$st$cancel_main) || file.exists(file.path(rt$gate_dir, "main.cancel"))
}

.dairh_rt_tick <- function(rt, seconds = 0) {
  rt$tick <- rt$tick + 1L
  if (is.function(rt$on_tick)) {
    tryCatch(rt$on_tick(rt), error = function(e) .dairh_log_error("tick", e))
  }
  if (is.numeric(seconds) && length(seconds) == 1L && is.finite(seconds) && seconds > 0) {
    Sys.sleep(seconds)
  }
  invisible(rt$tick)
}

# \u901A\u7528\u7B49\u5F85\uFF1A\u6BCF\u8F6E\u5148\u6D88\u8D39 commands/\uFF0C\u518D\u770B\u8C13\u8BCD\uFF0C\u5230\u70B9\u8FD4\u56DE TRUE\uFF08timed_out\uFF09\u3002
.dairh_rt_wait <- function(rt, predicate, timeout, poll = 0.1) {
  t0 <- Sys.time()
  repeat {
    .dairh_rt_poll(rt)
    if (isTRUE(predicate())) return(FALSE)
    if (as.numeric(difftime(Sys.time(), t0, units = "secs")) >= timeout) return(TRUE)
    .dairh_rt_tick(rt, poll)
  }
}

# \u7B49\u4E00\u5F20\u5361\u7684\u539F\u5B50\u51B3\u5B9A\uFF1A\u8FD4\u56DE list(action, note, main_interrupted)\uFF1Baction \u2208 allow/always/deny/cancel/timeout\u3002
.dairh_rt_wait_card <- function(rt, card_id, timeout, poll = 0.1) {
  .dairh_rt_wait(rt, function() {
    !is.null(.dairh_rt_card_get(rt$st, card_id)$decision) || .dairh_rt_main_cancel_hit(rt)
  }, timeout, poll)
  if (.dairh_rt_main_cancel_hit(rt)) {
    unlink(file.path(rt$gate_dir, "main.cancel"), force = TRUE)
    return(list(action = "cancel", note = "", main_interrupted = TRUE))
  }
  dec <- .dairh_rt_card_get(rt$st, card_id)$decision
  if (is.null(dec)) return(list(action = "timeout", note = "", main_interrupted = FALSE))
  list(action = dec$action, note = as.character(dec$note %||% ""), main_interrupted = FALSE)
}

# \u6D88\u8D39\u4E00\u6279\u6307\u4EE4\uFF08\u975E\u963B\u585E\uFF09\uFF1A\u8BA4\u9886 \u2192 \u6821\u9A8C \u2192 \u5206\u53D1 \u2192 \u5220\u9664\u3002
.dairh_rt_poll <- function(rt) {
  cmds <- .dairh_rt_cmd_take(rt$cmd_dir)
  if (!length(cmds)) return(invisible(NULL))
  for (item in cmds) {
    if (is.null(item$data)) {
      .dairh_rt_emit(rt, "error", list(code = "bad_command", message = "command is not valid JSON"))
      unlink(item$path, force = TRUE)
      next
    }
    v <- .dairh_rt_cmd_validate(item$data)
    if (!isTRUE(v$ok)) {
      .dairh_log("cmd", paste0("invalid command: ", v$error))
      .dairh_rt_emit(rt, "error", list(code = "invalid_command", message = v$error,
        command = .dairh_rt_str(item$data$type)))
      unlink(item$path, force = TRUE)
      next
    }
    .dairh_log("cmd", paste0("consume ", v$cmd$type))
    tryCatch(.dairh_rt_handle(rt, v$cmd),
      error = function(e) {
        .dairh_log_error("cmd", e)
        .dairh_rt_emit(rt, "error", list(code = "handler_error", message = conditionMessage(e),
          command = v$cmd$type))
      })
    unlink(item$path, force = TRUE)
  }
  invisible(NULL)
}

.dairh_rt_queued_items <- function(rt) as.list(rt$st$queue)

# RFC 3.2 \u5168\u90E8 15 \u7C7B\u6307\u4EE4\u7684\u5206\u53D1\uFF08\u6BCF\u4E2A\u5206\u652F\u53EA\u6539\u72B6\u6001\u673A\u4E0E\u53D1\u4E8B\u4EF6\uFF09\u3002
.dairh_rt_handle <- function(rt, cmd) {
  st <- rt$st
  switch(cmd$type,
    chat_send = , chat_insert = {
      src <- if (identical(cmd$type, "chat_insert")) "interject" else
        if (isTRUE(cmd$quick_task)) "quick_task" else "input"
      r <- .dairh_rt_st_on_message(st, cmd$text, source = src)
      if (identical(r$action, "queued")) {
        .dairh_rt_emit(rt, "queued_update", list(items = .dairh_rt_queued_items(rt)))
      } else if (identical(r$action, "start")) {
        rt$pending_start <- list(text = r$text, source = r$source)
      } else {
        .dairh_rt_emit(rt, "notice", list(level = "warn", text = "\u6D88\u606F\u4E3A\u7A7A\uFF0C\u5DF2\u5FFD\u7565"))
      }
    },
    turn_cancel = {
      .dairh_rt_st_on_cancel(st, cmd$scope, cmd$delegation_id)
      .dairh_rt_cancel_mark(rt$session_dir, cmd$scope, cmd$delegation_id)
      .dairh_rt_emit(rt, "notice", list(level = "info", text = if (identical(cmd$scope, "swarm"))
        "\u5DF2\u8BF7\u6C42\u505C\u6B62\u5E76\u884C\u59D4\u6D3E" else "\u5DF2\u8BF7\u6C42\u505C\u6B62\u672C\u8F6E"))
    },
    card_action = {
      r <- .dairh_rt_st_on_card_action(st, cmd$card_id, cmd$action, cmd$note)
      if (!isTRUE(r$ok)) {
        .dairh_rt_emit(rt, "error", list(code = "bad_card_action", message = r$error))
      } else if (!isTRUE(r$known)) {
        .dairh_rt_emit(rt, "notice", list(level = "warn", text = "\u672A\u77E5\u7684\u5361\u7247\uFF0C\u52A8\u4F5C\u5DF2\u5FFD\u7565"))
      }
    },
    mode_set = {
      mode <- .dairh_rt_st_on_mode_set(st, cmd$mode)
      if (!is.null(rt$client)) {
        err <- NULL
        ok <- tryCatch({
          .dairh_set_mode(rt$client, mode, rt$cfg)
          TRUE
        }, error = function(e) {
          err <<- conditionMessage(e)
          .dairh_log_error("mode", e)
          FALSE
        })
        if (!isTRUE(ok)) {
          .dairh_rt_emit(rt, "error", list(code = "mode_set_failed", message = err))
        }
      }
      .dairh_rt_emit(rt, "snapshot", .dairh_rt_snapshot_fields(rt))
    },
    effort_set = {
      eff <- .dairh_rt_st_on_effort_set(st, cmd$effort)
      .dairh_rt_config_set(rt, list(reasoning_effort = eff))
      .dairh_rt_emit(rt, "settings_data", list(config = .dairh_rt_cfg_public(rt$cfg),
        presets = DAI_LLM_PRESETS,
        notice = list(level = "info", hot = character(0), restart = "reasoning_effort",
          text = "\u63A8\u7406\u529B\u5EA6\u5DF2\u4FDD\u5B58\uFF0C\u91CD\u5F00\u751F\u6548")))
      .dairh_rt_emit(rt, "snapshot", .dairh_rt_snapshot_fields(rt))
    },
    compact = {
      if (.dairh_rt_st_busy(st)) {
        .dairh_rt_emit(rt, "error", list(code = "busy", message = "\u672C\u8F6E\u8FD8\u5728\u8FDB\u884C\uFF0C\u4E0D\u80FD\u538B\u7F29"))
      } else {
        .dairh_rt_compact(rt)
      }
    },
    session_new = .dairh_rt_session_new(rt),
    session_select = .dairh_rt_session_select(rt, cmd$conv_id),
    session_delete = .dairh_rt_session_delete(rt, cmd$conv_id),
    changes_get = .dairh_rt_emit(rt, "changes_update", .dairh_rt_changes(rt, with_entries = TRUE)),
    settings_get = .dairh_rt_emit(rt, "settings_data", list(
      config = .dairh_rt_cfg_public(rt$cfg), presets = DAI_LLM_PRESETS)),
    settings_save = .dairh_rt_settings_save(rt, cmd$patch),
    models_list = .dairh_rt_models_list(rt, cmd),
    shutdown = {
      rt$exit <- "shutdown"
      .dairh_rt_emit(rt, "notice", list(level = "info", text = "Runtime \u6B63\u5728\u9000\u51FA"))
    }
  )
  rt$idle_since <- Sys.time()
  invisible(TRUE)
}

.dairh_rt_config_set <- function(rt, patch) {
  tryCatch(dairh_config_set(patch), error = function(e) .dairh_log_error("config", e))
  rt$cfg <- tryCatch(dairh_config_get(), error = function(e) rt$cfg)
  invisible(rt$cfg)
}

.dairh_rt_apply_keys <- c("image_results", "allow_edit", "allow_run", "restrict_paths",
  "allow_subagent", "subagent_max_steps", "max_steps", "trace", "system_prompt_extra",
  "project_brief", "run_r_session", "swarm_max_rounds", "mode", "review", "review_model",
  "review_tools", "delegate_concurrency", "delegate_wall_s")
.dairh_rt_hot_keys <- c(.dairh_rt_apply_keys, "confirm", "confirm_timeout", "confirm_tools")

.dairh_rt_settings_save <- function(rt, patch) {
  .dairh_rt_config_set(rt, patch)
  keys <- names(patch)
  hot <- intersect(keys, .dairh_rt_hot_keys)
  restart <- setdiff(keys, .dairh_rt_hot_keys)
  if (length(hot) && !is.null(rt$client)) {
    err <- NULL
    ok <- tryCatch({
      if (any(.dairh_rt_apply_keys %in% hot)) .dairh_apply_cfg(rt$client, rt$cfg)
      rt$state$gate <- .dairh_rt_gate(rt)
      rt$st$mode <- .dairh_rt_str(rt$state$mode)
      TRUE
    }, error = function(e) {
      err <<- conditionMessage(e)
      .dairh_log_error("settings", e)
      FALSE
    })
    if (!isTRUE(ok)) .dairh_rt_emit(rt, "error", list(code = "apply_failed", message = err))
    rt$cfg <- tryCatch(dairh_config_get(), error = function(e) rt$cfg)
  }
  .dairh_rt_emit(rt, "settings_data", list(config = .dairh_rt_cfg_public(rt$cfg),
    presets = DAI_LLM_PRESETS,
    notice = list(level = "info", hot = hot, restart = restart,
      text = if (length(restart)) "\u5DE5\u5177/\u63D0\u793A\u8BCD\u7C7B\u5DF2\u5373\u65F6\u751F\u6548\uFF1B\u6A21\u578B/\u7F51\u5173\u7C7B\u91CD\u5F00\u751F\u6548" else "\u5DF2\u4FDD\u5B58\u5E76\u5373\u65F6\u751F\u6548")))
  .dairh_rt_emit(rt, "snapshot", .dairh_rt_snapshot_fields(rt))
  invisible(TRUE)
}

.dairh_rt_models_list <- function(rt, cmd) {
  tmp <- list(provider = cmd$provider, base_url = cmd$base_url,
    api_key = cmd$api_key, api_key_env = cmd$api_key_env)
  warn_txt <- ""
  ms <- withCallingHandlers(
    tryCatch(dairh_list_models(tmp), error = function(e) character(0)),
    warning = function(w) {
      warn_txt <<- conditionMessage(w)
      .dairh_log("models", paste0("list failed: ", warn_txt))
      invokeRestart("muffleWarning")
    })
  .dairh_rt_emit(rt, "settings_data", list(models = as.character(ms),
    models_for = list(provider = cmd$provider, base_url = cmd$base_url),
    notice = if (nzchar(warn_txt)) list(level = "warn", text = warn_txt) else NULL))
  invisible(TRUE)
}

.dairh_rt_changes <- function(rt, with_entries = FALSE) {
  cf <- if (is.environment(rt$state)) rt$state$changes_file else NULL
  entries <- list()
  if (is.character(cf) && length(cf) == 1L && nzchar(cf) && file.exists(cf)) {
    lines <- tryCatch(readLines(cf, warn = FALSE), error = function(e) character(0))
    for (l in lines) {
      j <- tryCatch(jsonlite::fromJSON(l, simplifyVector = FALSE), error = function(err) NULL)
      if (!is.null(j)) entries[[length(entries) + 1L]] <- j
    }
  }
  out <- list(count = length(entries))
  if (with_entries) out$entries <- entries
  out
}

.dairh_rt_st_token <- function(rt, which) {
  v <- rt$st[[paste0("tokens_", which)]]
  if (is.null(v) || length(v) != 1L || is.na(v)) 0 else as.numeric(v)
}

.dairh_rt_snapshot_fields <- function(rt) {
  legacy_n <- tryCatch(nrow(.dairh_legacy_list(.dairh_history_dir(rt$cfg))),
    error = function(e) 0L)
  list(
    conv_id = if (is.null(rt$conv_id)) NA_character_ else rt$conv_id,
    mode = rt$st$mode,
    effort = rt$st$effort,
    cfg_summary = .dairh_rt_cfg_summary(rt$cfg),
    messages = rt$entries,
    pending_cards = .dairh_rt_st_pending_cards(rt$st),
    changes_count = .dairh_rt_changes(rt)$count,
    status = rt$st$status,
    tokens = list(input = .dairh_rt_st_token(rt, "in"), output = .dairh_rt_st_token(rt, "out")),
    context_window = as.numeric(rt$cfg$context_window %||% NA_real_),
    swarm_rounds = if (is.environment(rt$state)) as.integer(rt$state$swarm_rounds %||% 0L) else 0L,
    legacy_importable = as.integer(legacy_n)
  )
}

# \u4F1A\u8BDD\u5217\u8868\u6761\u76EE\uFF1Av2 \u5B58\u6863 + \u65E7\u7248\uFF08shinychat\uFF09\u672A\u5BFC\u5165\u7684\u4F1A\u8BDD\uFF08legacy = TRUE\uFF0C\u9009\u4E2D\u65F6\u6309\u9700\u53EA\u8BFB\u5BFC\u5165\uFF09\u3002
.dairh_rt_conversations_items <- function(rt) {
  v2 <- tryCatch(.dairh_store_list(rt$store_root), error = function(e) {
    .dairh_log_error("conv", e)
    NULL
  })
  lg <- tryCatch(.dairh_legacy_list(.dairh_history_dir(rt$cfg)), error = function(e) NULL)
  items <- list()
  have <- character(0)
  if (!is.null(v2) && nrow(v2)) {
    have <- v2$id
    for (i in seq_len(nrow(v2))) {
      items[[length(items) + 1L]] <- list(id = v2$id[[i]], title = v2$title[[i]],
        updated_at = v2$updated_at[[i]], preview = v2$preview[[i]], legacy = FALSE)
    }
  }
  if (!is.null(lg) && nrow(lg)) {
    for (i in seq_len(nrow(lg))) {
      if (lg$id[[i]] %in% have) next
      items[[length(items) + 1L]] <- list(id = lg$id[[i]], title = lg$title[[i]],
        updated_at = lg$updated_at[[i]], preview = "", legacy = TRUE)
    }
  }
  items
}

# \u5B58\u6863\u5199\u5165\u7684\u7EDF\u4E00\u53E3\u5F84\uFF08\u5F02\u5E38\u53EA\u8BB0\u65E5\u5FD7 + \u53D1 error \u4E8B\u4EF6\uFF0C\u4E0D\u8BA9\u5B58\u6863\u6545\u969C\u7ECA\u6389\u5BF9\u8BDD\uFF09\u3002
.dairh_rt_store <- function(rt, entry) {
  if (is.null(rt$conv_id)) rt$conv_id <- .dairh_store_new_id()
  ok <- tryCatch({
    e <- .dairh_store_append(rt$conv_id, entry, root = rt$store_root, create = TRUE,
      provider = as.character(rt$cfg$provider %||% ""), model = as.character(rt$cfg$model %||% ""))
    rt$entries <- c(rt$entries, list(e))
    TRUE
  }, error = function(err) {
    .dairh_log_error("store", err)
    .dairh_rt_emit(rt, "error", list(code = "store_write_failed", message = conditionMessage(err)))
    FALSE
  })
  invisible(isTRUE(ok))
}

# \u65B0\u5BA2\u6237\u7AEF\uFF08\u5DE5\u5382\u6784\u9020\uFF0C\u5E26 .dairh_state \u7684\u771F agent \u6216\u6D4B\u8BD5\u5047\u5BA2\u6237\u7AEF\uFF09\uFF0C\u53EF\u540C\u65F6\u91CD\u6C34\u5408\u5B58\u6863\u6761\u76EE\u3002
.dairh_rt_build_client <- function(rt, conv_entries = list()) {
  client <- tryCatch(rt$client_factory(rt$cfg), error = function(e) {
    .dairh_log_error("client", e)
    .dairh_rt_emit(rt, "error", list(code = "client_init_failed", message = conditionMessage(e)))
    NULL
  })
  if (is.null(client)) return(invisible(FALSE))
  .dairh_rt_bind_client(rt, client, conv_entries = conv_entries)
  invisible(TRUE)
}

.dairh_rt_session_new <- function(rt) {
  .dairh_rt_st_reset(rt$st)
  rt$conv_id <- NULL
  rt$entries <- list()
  rt$allow <- character(0)
  ok <- .dairh_rt_build_client(rt)
  .dairh_rt_emit(rt, "conversations_list", list(items = .dairh_rt_conversations_items(rt)))
  .dairh_rt_emit(rt, "snapshot", .dairh_rt_snapshot_fields(rt))
  invisible(ok)
}

.dairh_rt_session_select <- function(rt, conv_id) {
  conv_id <- as.character(conv_id)
  entries <- NULL
  if (.dairh_store_exists(conv_id, rt$store_root)) {
    entries <- .dairh_store_read(conv_id, rt$store_root)
  } else {
    # \u65E7\u7248\uFF08shinychat\uFF09\u5B58\u6863\uFF1A\u6309\u9700\u53EA\u8BFB\u5BFC\u5165\u4E0B\u6765\u518D\u9009\u4E2D
    lg <- .dairh_legacy_list(.dairh_history_dir(rt$cfg))
    if (nrow(lg) && conv_id %in% lg$id) {
      res <- tryCatch(.dairh_import_legacy_conversations(.dairh_history_dir(rt$cfg),
        root = rt$store_root, conv_id = conv_id), error = function(e) {
          .dairh_log_error("import", e)
          NULL
        })
      if (!is.null(res) && nrow(res) && identical(res$status[[1L]], "imported")) {
        entries <- .dairh_store_read(conv_id, rt$store_root)
      }
    }
  }
  if (is.null(entries)) {
    .dairh_rt_emit(rt, "error", list(code = "conv_not_found",
      message = paste0("conversation not found: ", conv_id)))
    return(invisible(FALSE))
  }
  rt$conv_id <- conv_id
  .dairh_rt_st_reset(rt$st)
  rt$allow <- character(0)
  .dairh_rt_build_client(rt, conv_entries = entries)
  .dairh_rt_emit(rt, "conversations_list", list(items = .dairh_rt_conversations_items(rt)))
  .dairh_rt_emit(rt, "snapshot", .dairh_rt_snapshot_fields(rt))
  invisible(TRUE)
}

.dairh_rt_session_delete <- function(rt, conv_id) {
  conv_id <- as.character(conv_id)
  if (!.dairh_store_exists(conv_id, rt$store_root)) {
    .dairh_rt_emit(rt, "error", list(code = "conv_not_found",
      message = paste0("conversation not found: ", conv_id)))
  } else {
    ok <- tryCatch(.dairh_store_delete(conv_id, rt$store_root), error = function(e) {
      .dairh_log_error("delete", e)
      FALSE
    })
    if (!isTRUE(ok)) {
      .dairh_rt_emit(rt, "error", list(code = "delete_failed",
        message = paste0("cannot delete: ", conv_id)))
    }
  }
  if (identical(rt$conv_id, conv_id)) {
    .dairh_rt_session_new(rt)
  } else {
    .dairh_rt_emit(rt, "conversations_list", list(items = .dairh_rt_conversations_items(rt)))
  }
  invisible(TRUE)
}

# ---- \u56DE\u5408\u6267\u884C ------------------------------------------------------------------------------------------------

# FAIL \u6587\u672C \u2192 \u5DE5\u5177\u5361\u7684\u72B6\u6001\u8BCD\u6C47\uFF1A\u505C\u6B62/\u6279\u51C6\u62D2\u7EDD/\u9884\u7B97/\u94A9\u5B50 = veto\uFF0C\u5176\u5B83 FAIL = fail\u3002
.dairh_rt_tool_status <- function(text) {
  text <- as.character(text %||% "")
  if (!startsWith(text, "FAIL")) return("ok")
  if (grepl("\u7528\u6237\u5DF2\u505C\u6B62\u672C\u8F6E|\u6279\u51C6\u95E8|\u786C\u9884\u7B97|\u94A9\u5B50\u62E6\u622A|\u7528\u6237\u62D2\u7EDD", text)) "veto" else "fail"
}

.dairh_rt_tool_event <- function(rt, name, status, call_id = NULL, summary = "",
                                 duration_s = NULL, detail = NULL, image_url = NULL,
                                 diff = NULL) {
  .dairh_rt_emit(rt, "tool_event", list(call_id = if (is.null(call_id)) NA_character_ else call_id,
    tool = as.character(name), status = as.character(status),
    summary = .dai_clip(as.character(summary %||% ""), 200),
    duration_s = if (is.null(duration_s)) NULL else round(as.numeric(duration_s), 3),
    detail = if (is.null(detail)) NULL else .dai_clip(detail, 4000),
    image_url = image_url, diff = diff))
}

# \u5C3D\u529B\u4ECE\u5BA2\u6237\u7AEF\u6700\u65B0\u7684 assistant \u8F6E\u91CC\u8BA4\u9886\u4E00\u4E2A\u5C1A\u672A\u7528\u8FC7\u7684 tool request id\uFF08\u62FF\u4E0D\u5230\u8FD4\u56DE NULL\uFF09\u3002
.dairh_rt_call_id <- function(rt) {
  turns <- tryCatch(rt$client$get_turns(), error = function(e) NULL)
  if (is.null(turns) || !length(turns)) return(NULL)
  t <- turns[[length(turns)]]
  if (!identical(as.character(t@role), "assistant")) return(NULL)
  for (c in (tryCatch(t@contents, error = function(e) list()) %||% list())) {
    if (!grepl("ContentToolRequest", .dairh_store_cls(c), fixed = TRUE)) next
    id <- tryCatch(as.character(c@id), error = function(e) "")
    if (nzchar(id) && !(id %in% rt$claimed)) {
      rt$claimed <- c(rt$claimed, id)
      return(id)
    }
  }
  NULL
}

# \u5DE5\u5177\u5165\u53E3 = \u6307\u4EE4\u68C0\u67E5\u70B9\uFF1A\u5148\u6D88\u8D39\uFF0C\u547D\u4E2D\u505C\u6B62\u5219\u7ED9\u672C\u6B21\u8C03\u7528\u8FD4\u56DE\u62E6\u622A\u6587\u672C\uFF08pre \u94A9\u5B50\u8FD4\u56DE\u5B57\u7B26\u4E32 = \u62E6\u622A\uFF09\uFF1B
# \u6392\u961F\u6D88\u606F\u5728\u8FD9\u91CC\u62FC\u8FDB\u5DE5\u5177\u7ED3\u679C\uFF08state$interject\uFF09\uFF0C\u5E76\u4EE5 user_message(source = interject) \u56DE\u663E\u3002
.dairh_rt_pre_tool <- function(rt, name, args) {
  .dairh_rt_poll(rt)
  if (.dairh_rt_main_cancel_hit(rt)) {
    if (is.environment(rt$state)) .dairh_main_interrupt_mark(rt$state, source = "cmd")
    .dairh_rt_tool_event(rt, name, "veto", call_id = .dairh_rt_call_id(rt),
      summary = "\u7528\u6237\u5DF2\u505C\u6B62\u672C\u8F6E")
    return(.dairh_interrupt_veto_text())
  }
  q <- .dairh_rt_st_take_queue_all(rt$st)
  if (length(q)) {
    if (is.environment(rt$state)) {
      rt$state$interject <- c(rt$state$interject %||% character(0), q)
    }
    for (txt in q) {
      .dairh_rt_emit(rt, "user_message", list(msg_id = .dairh_rt_new_id("m"), text = txt,
        ts = .dairh_rt_ts(), source = "interject"))
    }
    .dairh_rt_emit(rt, "queued_update", list(items = character(0)))
  }
  cid <- .dairh_rt_call_id(rt)
  rec <- list(call_id = cid %||% sprintf("%s-%d", name, length(rt$live) + 1L), tool = name,
    t0 = Sys.time(), reported = FALSE)
  rt$live <- c(rt$live, list(rec))
  .dairh_rt_tool_event(rt, name, "running", call_id = rec$call_id,
    summary = .dairh_gate_brief(args, name))
  NULL
}

.dairh_rt_post_tool <- function(rt, name, args, result) {
  idx <- which(!vapply(rt$live, function(l) isTRUE(l$reported), logical(1)))
  if (!length(idx)) return(invisible(NULL))
  rec <- rt$live[[idx[[length(idx)]]]]
  rec$reported <- TRUE
  rec$status <- .dairh_rt_tool_status(result)
  rec$duration <- as.numeric(difftime(Sys.time(), rec$t0, units = "secs"))
  rt$live[[idx[[length(idx)]]]] <- rec
  .dairh_rt_tool_event(rt, name, rec$status, call_id = rec$call_id, summary = result,
    duration_s = rec$duration, detail = result)
  invisible(NULL)
}

# \u628A\u672C\u8F6E\u65B0\u589E\u7684 ellmer \u8F6E\u6B21\u8F6C\u6210\u5B58\u6863\u6761\u76EE\uFF0C\u540C\u65F6\u53D1 delta / tool_event\uFF0C\u5E76\u843D\u76D8\u3002
# \u5DF2\u56DE\u663E\u7684 user \u8F6E\u8DF3\u8FC7\uFF1B\u5DE5\u5177\u7ED3\u679C\u91CC\u7684\u56FE\u7247\u7ECF attach_fn \u8FDB attachments/\u3002
.dairh_rt_ingest_turns <- function(rt, turns, turn_id) {
  if (!length(turns)) return(invisible(NULL))
  kept <- Filter(function(t) {
    role <- tryCatch(as.character(t@role), error = function(e) "")
    has_result <- any(vapply(tryCatch(t@contents, error = function(e) list()) %||% list(),
      function(c) grepl("ContentToolResult|ContentImageInline", .dairh_store_cls(c)), logical(1)))
    identical(role, "assistant") || has_result
  }, turns)
  if (!length(kept)) return(invisible(NULL))
  attach_fn <- function(raw, mime, cid) {
    .dairh_store_attach_raw(rt$conv_id, raw, mime,
      call_id = if (is.null(cid) || !nzchar(cid)) paste0(turn_id, "-img") else cid,
      root = rt$store_root)
  }
  entries <- tryCatch(.dairh_store_entries_from_turns(kept, attach_fn = attach_fn),
    error = function(e) .dairh_log_error("ingest", e))
  if (is.null(entries)) return(invisible(NULL))
  k <- 0L
  for (e in entries) {
    if (identical(e$role, "assistant")) {
      if (nzchar(e$thinking %||% "")) {
        .dairh_rt_emit(rt, "delta", list(turn_id = turn_id, kind = "thinking", chunk = e$thinking))
      }
      if (nzchar(e$text %||% "")) {
        .dairh_rt_emit(rt, "delta", list(turn_id = turn_id, kind = "text", chunk = e$text))
      }
    }
    if (identical(e$role, "tool")) {
      for (tr in (e$tool_results %||% list())) {
        k <- k + 1L
        live <- if (k <= length(rt$live)) rt$live[[k]] else NULL
        call_id <- if (!is.null(live)) live$call_id else tr$call_id
        img_url <- NULL
        if (length(tr$attachments %||% character(0))) {
          att <- Filter(function(a) identical(a$name, tr$attachments[[1L]]), e$attachments %||% list())
          if (length(att)) img_url <- att[[1L]]$url
        }
        if (!is.null(live) && isTRUE(live$reported) && is.null(img_url)) next
        .dairh_rt_tool_event(rt, tr$tool, .dairh_rt_tool_status(tr$text), call_id = call_id,
          summary = tr$text, duration_s = live$duration %||% NULL, detail = tr$text,
          image_url = img_url)
      }
    }
    .dairh_rt_store(rt, e)
  }
  invisible(entries)
}

# \u4E00\u7EC4\u8F6E\u6B21\u91CC\u6700\u540E\u4E00\u4E2A assistant \u8F6E\u7684 token \u7528\u91CF\uFF08input + cache_read, output\uFF09\u3002
.dairh_rt_turn_tokens <- function(turns) {
  tok <- c(0, 0)
  for (t in turns) {
    if (!identical(tryCatch(as.character(t@role), error = function(e) ""), "assistant")) next
    tk <- tryCatch(t@tokens, error = function(e) NULL)
    if (is.numeric(tk) && length(tk) >= 2L && !anyNA(tk[1:2])) {
      tok <- c(tk[[1L]] + if (length(tk) >= 3L && !is.na(tk[[3L]])) tk[[3L]] else 0, tk[[2L]])
    }
  }
  tok
}

# \u4E00\u7EC4\u8F6E\u6B21\u91CC\u5168\u90E8 assistant \u8F6E\u7684 token \u7528\u91CF\u4E4B\u548C\uFF08\u4F1A\u8BDD\u7EA7\u7D2F\u8BA1\u7528\uFF09\u3002
.dairh_rt_tokens_sum <- function(turns) {
  tot <- c(0, 0)
  for (t in turns) {
    if (!identical(tryCatch(as.character(t@role), error = function(e) ""), "assistant")) next
    tk <- tryCatch(t@tokens, error = function(e) NULL)
    if (is.numeric(tk) && length(tk) >= 2L && !anyNA(tk[1:2])) {
      tot <- tot + c(tk[[1L]] + if (length(tk) >= 3L && !is.na(tk[[3L]])) tk[[3L]] else 0, tk[[2L]])
    }
  }
  tot
}

.dairh_rt_call <- function(rt, text) {
  if (is.function(rt$chat_fn)) rt$chat_fn(rt, text) else rt$client$chat(text)
}

# \u8DD1\u4E00\u8F6E\uFF1Auser_message \u56DE\u663E + \u5B58\u6863 \u2192 turn_start \u2192 \u5BA2\u6237\u7AEF \u2192 \u843D\u76D8 + delta/tool_event \u2192 turn_end\u3002
.dairh_rt_turn_run <- function(rt, text, source = "input") {
  if (is.null(rt$client)) {
    .dairh_rt_emit(rt, "error", list(code = "no_client", message = "\u4F1A\u8BDD\u4E0D\u53EF\u7528\uFF08\u521D\u59CB\u5316\u5931\u8D25\uFF09"))
    return(invisible(FALSE))
  }
  st <- rt$st
  text <- paste(as.character(text %||% ""), collapse = "\n")
  turn_id <- .dairh_rt_new_id("t")
  .dairh_rt_st_on_turn_start(st, turn_id)
  ts <- .dairh_rt_ts()
  .dairh_rt_emit(rt, "user_message", list(msg_id = .dairh_rt_new_id("m"), text = text,
    ts = ts, source = source))
  .dairh_rt_store(rt, .dairh_store_entry_new("user", text, ts = ts))
  .dairh_rt_emit(rt, "turn_start", list(turn_id = turn_id, ts = ts))
  .dairh_log("turn", paste0("start ", turn_id))
  rt$live <- list()
  rt$claimed <- character(0)
  n0 <- length(tryCatch(rt$client$get_turns(), error = function(e) list()))
  t0 <- Sys.time()
  err <- NULL
  res <- tryCatch(.dairh_rt_call(rt, text), error = function(e) {
    err <<- e
    NULL
  })
  stopped <- .dairh_rt_main_cancel_hit(rt)
  if (stopped && is.environment(rt$state)) .dairh_main_interrupt_mark(rt$state, source = "cmd")
  turns <- tryCatch(rt$client$get_turns(), error = function(e) list())
  new <- if (length(turns) > n0) turns[(n0 + 1L):length(turns)] else list()
  if (length(new)) {
    .dairh_rt_ingest_turns(rt, new, turn_id)
    sum_tok <- .dairh_rt_tokens_sum(new)
    st$tokens_in <- st$tokens_in + sum_tok[[1L]]
    st$tokens_out <- st$tokens_out + sum_tok[[2L]]
    if (!is.null(rt$conv_id)) {
      tryCatch(.dairh_store_meta_update(rt$conv_id, root = rt$store_root,
        patch = list(tokens_in = st$tokens_in, tokens_out = st$tokens_out)),
        error = function(e) .dairh_log_error("store", e))
    }
  }
  if (!is.null(err)) {
    .dairh_log_error("turn", err)
    .dairh_rt_emit(rt, "error", list(code = "turn_error", message = conditionMessage(err)))
  }
  dur <- as.numeric(difftime(Sys.time(), t0, units = "secs"))
  ctx <- .dairh_rt_turn_tokens(new)
  .dairh_rt_emit(rt, "turn_end", list(turn_id = turn_id, duration_s = round(dur, 3),
    tokens = list(input = ctx[[1L]], output = ctx[[2L]]), ctx_used = ctx[[1L]],
    tok_per_s = if (dur > 0) round(ctx[[2L]] / dur, 2) else 0,
    stopped = isTRUE(stopped)))
  .dairh_rt_st_on_turn_end(st)
  .dairh_rt_emit(rt, "changes_update", list(count = .dairh_rt_changes(rt)$count))
  .dairh_log("turn", paste0("end ", turn_id, " stopped=", stopped))
  rt$idle_since <- Sys.time()
  invisible(TRUE)
}

# \u4E00\u952E\u538B\u7F29\uFF1A\u6458\u8981\u8BF7\u6C42\u7531 compact_fn \u5B8C\u6210\uFF08\u9ED8\u8BA4 .dairh_compact_turns\uFF09\uFF0C\u7ED3\u679C\u843D\u5230\u4E00\u4E2A\u65B0\u4F1A\u8BDD\uFF0C
# \u65E7\u4F1A\u8BDD\u539F\u6837\u4FDD\u7559\uFF08\u5F52\u6863 + \u65B0\u4F1A\u8BDD\u8DEF\u5F84\uFF0C\u4E0E 0.8 \u4EE5\u6765\u7684\u538B\u7F29\u8BED\u4E49\u4E00\u81F4\uFF09\u3002
.dairh_rt_compact <- function(rt) {
  if (is.null(rt$client)) {
    .dairh_rt_emit(rt, "error", list(code = "no_client", message = "\u4F1A\u8BDD\u4E0D\u53EF\u7528\uFF08\u521D\u59CB\u5316\u5931\u8D25\uFF09"))
    return(invisible(FALSE))
  }
  old_id <- rt$conv_id
  old_title <- if (is.null(old_id)) "" else as.character(.dairh_store_meta_read(old_id, rt$store_root)$title %||% "")
  res <- tryCatch(rt$compact_fn(rt$client, rt$cfg), error = function(e) {
    .dairh_log_error("compact", e)
    list(ok = FALSE, msg = conditionMessage(e))
  })
  if (!isTRUE(res$ok)) {
    .dairh_rt_emit(rt, "notice", list(level = "warn", text = paste0("\u538B\u7F29\u5931\u8D25\uFF1A", res$msg %||% "")))
    return(invisible(FALSE))
  }
  turns <- tryCatch(rt$client$get_turns(), error = function(e) list())
  new_id <- .dairh_store_new_id()
  .dairh_store_create(new_id, title = paste0(old_title, "\uFF08\u538B\u7F29\u540E\uFF09"),
    provider = as.character(rt$cfg$provider %||% ""), model = as.character(rt$cfg$model %||% ""),
    root = rt$store_root)
  rt$conv_id <- new_id
  rt$entries <- list()
  entries <- .dairh_store_entries_from_turns(turns, attach_fn = NULL)
  for (e in entries) .dairh_rt_store(rt, e)
  .dairh_rt_st_reset(rt$st)
  .dairh_rt_emit(rt, "conversations_list", list(items = .dairh_rt_conversations_items(rt)))
  .dairh_rt_emit(rt, "notice", list(level = "info", text = sprintf("\u5DF2\u538B\u7F29\uFF1A\u539F\u5BF9\u8BDD %s \u8F6E \u2192 \u6458\u8981\uFF08%d \u5B57\uFF09",
    res$n_old %||% "?", nchar(res$summary %||% ""))))
  .dairh_rt_emit(rt, "snapshot", .dairh_rt_snapshot_fields(rt))
  invisible(TRUE)
}

# ---- \u5DE5\u5177\u94A9\u5B50\uFF08pre = \u6307\u4EE4\u68C0\u67E5\u70B9 + running \u4E8B\u4EF6\uFF1Bpost = \u7EC8\u6001\u4E8B\u4EF6\uFF09-------------------------------------------

.dairh_rt_install_hooks <- function(rt) {
  .dairh_rt_remove_hooks()
  dairh_add_hook("pre_tool", function(name, args) {
    tryCatch(.dairh_rt_pre_tool(rt, name, args), error = function(e) {
      .dairh_log_error("pre_tool", e)
      NULL
    })
  }, name = "dairh_rt")
  dairh_add_hook("post_tool", function(name, args, result) {
    tryCatch(.dairh_rt_post_tool(rt, name, args, result), error = function(e) {
      .dairh_log_error("post_tool", e)
      NULL
    })
  }, name = "dairh_rt")
  rt$hooks_installed <- TRUE
  invisible(TRUE)
}

.dairh_rt_remove_hooks <- function() {
  hooks <- .dairh_harness_env$hooks
  for (stage in c("pre_tool", "post_tool")) {
    if (!is.null(hooks[[stage]]$dairh_rt)) {
      tryCatch(dairh_remove_hook(stage, "dairh_rt"), error = function(e) NULL)
    }
  }
  if (!is.null(.dairh_harness_env$rt)) .dairh_harness_env$rt$hooks_installed <- FALSE
  invisible(TRUE)
}

# ---- 7. worker \u4E3B\u5FAA\u73AF\u4E0E\u542F\u52A8\u5668 -------------------------------------------------------------------------------

.dairh_ws_env <- new.env(parent = emptyenv())

# \u6E05\u6389\u4E0A\u4E00\u8F6E\u6B8B\u7559\u7684\u8BA4\u9886\u6587\u4EF6\uFF08\u8FDB\u7A0B\u4E2D\u9014\u6B7B\u6389\u7559\u4E0B\u7684 processing/\uFF09\u3002
.dairh_rt_clear_stale <- function(session_dir) {
  p <- file.path(session_dir, "commands", "processing")
  if (dir.exists(p)) {
    left <- list.files(p, full.names = TRUE)
    if (length(left)) {
      .dairh_log("runtime", paste0("dropping ", length(left), " stale processing command(s)"))
      unlink(left, force = TRUE)
    }
  }
  invisible(TRUE)
}

# Runtime \u8FDB\u7A0B\u5165\u53E3\uFF1A\u62A2\u9501 \u2192 \u63A7\u5236\u5668 \u2192 \u5BA2\u6237\u7AEF \u2192 \u5FEB\u7167 \u2192 \u5FAA\u73AF\u6D88\u8D39\u6307\u4EE4/\u8D77\u8F6E \u2192 \u4F18\u96C5\u9000\u51FA\uFF08on.exit \u91CA\u653E\u9501\uFF09\u3002
# \u6D4B\u8BD5\u53EF\u4F20 client_factory\uFF08\u5047\u5BA2\u6237\u7AEF\uFF09\u3001max_ticks\u3001idle_timeout_s \u505A\u8FDB\u7A0B\u5185\u9A71\u52A8\u3002
.dairh_runtime_worker_main <- function(session_dir, conv_id = NULL, config_path = NULL,
                                       client_factory = NULL, poll = 0.05,
                                       idle_timeout_s = 1800, max_ticks = Inf,
                                       store_root = NULL) {
  session_dir <- normalizePath(session_dir, winslash = "/", mustWork = FALSE)
  .dairh_rt_dirs(session_dir)
  if (!isTRUE(.dairh_rt_lock_acquire(session_dir))) {
    .dairh_log("runtime", "another runtime holds runtime.lock; exiting")
    return(invisible("locked"))
  }
  on.exit(.dairh_rt_lock_release(session_dir), add = TRUE)
  on.exit(.dairh_rt_remove_hooks(), add = TRUE)
  .dairh_rt_clear_stale(session_dir)
  rt <- .dairh_rt_new(session_dir, conv_id = conv_id, config_path = config_path,
    client_factory = client_factory, poll = poll, idle_timeout_s = idle_timeout_s,
    store_root = store_root, max_ticks = max_ticks)
  if (!is.null(rt$conv_id)) {
    if (!.dairh_rt_session_select(rt, rt$conv_id)) rt$conv_id <- NULL
  }
  if (is.null(rt$client)) .dairh_rt_session_new(rt)
  .dairh_log("runtime", paste0("worker start pid=", Sys.getpid(), " conv=", rt$conv_id %||% "new"))
  # \u6536\u8D70\u53EF\u80FD\u6B8B\u7559\u7684 .insert \u6587\u4EF6\u4E0E\u4E0A\u4E00\u8F6E\u7684\u6253\u65AD\u4F4D
  for (f in c("main.cancel", "main.insert")) unlink(file.path(rt$gate_dir, f), force = TRUE)
  status <- "ok"
  repeat {
    if (is.finite(rt$max_ticks) && rt$tick >= rt$max_ticks) {
      rt$exit <- "max_ticks"
    }
    if (!is.null(rt$exit)) break
    .dairh_rt_poll(rt)
    if (!is.null(rt$exit)) break
    if (!.dairh_rt_st_busy(rt$st) && !is.null(rt$pending_start)) {
      nxt <- rt$pending_start
      rt$pending_start <- NULL
      .dairh_rt_turn_run(rt, nxt$text, source = nxt$source)
      .dairh_rt_poll(rt)
    } else if (!.dairh_rt_st_busy(rt$st) && length(rt$st$queue)) {
      nxt <- .dairh_rt_st_take_queue_first(rt$st)
      .dairh_rt_turn_run(rt, nxt, source = "queued")
      .dairh_rt_poll(rt)
    } else if (rt$idle_timeout_s > 0 &&
        as.numeric(difftime(Sys.time(), rt$idle_since, units = "secs")) >= rt$idle_timeout_s) {
      rt$exit <- "idle_timeout"
      break
    }
    .dairh_rt_tick(rt, rt$poll)
  }
  status <- rt$exit %||% status
  .dairh_log("runtime", paste0("worker exit: ", status))
  tryCatch(.dairh_swarm_live_kill_all(), error = function(e) NULL)
  tryCatch(.dairh_rsess_stop_all(), error = function(e) NULL)
  tryCatch(.dairh_rt_emit(rt, "notice", list(level = "info", text = "Runtime \u5DF2\u9000\u51FA")), error = function(e) NULL)
  invisible(status)
}

# \u5BBF\u4E3B\u4FA7\uFF1A\u542F\u52A8 Runtime \u5B50\u8FDB\u7A0B\uFF08callr::r_bg\uFF0Csupervise = TRUE\uFF09\u3002\u53E5\u67C4\u5B58 .dairh_ws_env \u4E25\u9632 GC\u3002
# env_vars = \u547D\u540D\u5B57\u7B26\u5411\u91CF\uFF0C\u5B50\u8FDB\u7A0B\u542F\u52A8\u540E Sys.setenv\uFF08\u5982 DAIRH_DEBUG\uFF09\uFF1Bconfig_path \u7ED9\u5B50\u8FDB\u7A0B options(daiRH.config_path)\u3002
.dairh_runtime_start <- function(session_dir, conv_id = NULL, config_path = NULL, env_vars = NULL,
                                 supervise = TRUE, poll = 0.05, idle_timeout_s = 1800,
                                 libpath = .libPaths()) {
  session_dir <- normalizePath(session_dir, winslash = "/", mustWork = FALSE)
  .dairh_rt_dirs(session_dir)
  ev <- if (is.character(env_vars) && length(env_vars)) as.list(env_vars) else list()
  proc <- callr::r_bg(
    func = function(sd, cid, cp, ev, po, it) {
      if (length(ev)) tryCatch(do.call(Sys.setenv, ev), error = function(e) NULL)
      ns_get <- utils::getFromNamespace
      have <- tryCatch(is.function(ns_get(".dairh_runtime_worker_main", "daiRH")), error = function(e) FALSE)
      if (!isTRUE(have)) {
        # \u5DF2\u5B89\u88C5\u7684\u5305\u662F\u65E7\u7248\u672C\uFF1A\u624B\u52A8\u8865\u4E00\u6761 error \u4E8B\u4EF6\uFF0C\u5BBF\u4E3B\u636E\u6B64\u7ED9\u51FA\u201C\u9700\u8981\u91CD\u88C5\u201D\u7684\u63D0\u793A
        line <- paste0("{\"seq\":1,\"ts\":\"", format(Sys.time(), "%Y-%m-%dT%H:%M:%OS3Z", tz = "UTC"),
          "\",\"type\":\"error\",\"code\":\"runtime_unavailable\",\"message\":\"installed daiRH lacks the runtime\"}\n")
        con <- file(file.path(sd, "events.jsonl"), open = "ab")
        writeBin(charToRaw(line), con)
        close(con)
        return("runtime_unavailable")
      }
      ns_get(".dairh_runtime_worker_main", "daiRH")(session_dir = sd, conv_id = cid,
        config_path = cp, poll = po, idle_timeout_s = it)
    },
    args = list(sd = session_dir, cid = conv_id, cp = config_path, ev = ev, po = poll, it = idle_timeout_s),
    libpath = libpath,
    supervise = isTRUE(supervise)
  )
  .dairh_ws_env$runtime <- list(process = proc, session_dir = session_dir, pid = proc$get_pid())
  invisible(.dairh_ws_env$runtime)
}

.dairh_runtime_alive <- function() {
  h <- .dairh_ws_env$runtime
  !is.null(h) && isTRUE(tryCatch(h$process$is_alive(), error = function(e) FALSE))
}

.dairh_runtime_send <- function(session_dir, cmd) {
  invisible(.dairh_rt_cmd_write(session_dir, cmd))
}

# \u4F18\u96C5\u505C\u6B62\uFF1A\u5199 shutdown \u6307\u4EE4 \u2192 \u7B49\u9000\u51FA\uFF08\u9ED8\u8BA4 15 \u79D2\uFF09\u2192 \u8D85\u65F6\u5F3A\u6740\u5E76\u6E05\u6389\u6B8B\u7559\u9501\u3002
.dairh_runtime_stop <- function(session_dir, timeout_s = 15) {
  h <- .dairh_ws_env$runtime
  if (!is.null(h) && identical(h$session_dir, normalizePath(session_dir, winslash = "/", mustWork = FALSE))) {
    tryCatch(.dairh_rt_cmd_write(session_dir, list(type = "shutdown")), error = function(e) NULL)
    t0 <- Sys.time()
    while (isTRUE(tryCatch(h$process$is_alive(), error = function(e) FALSE)) &&
           as.numeric(difftime(Sys.time(), t0, units = "secs")) < timeout_s) {
      Sys.sleep(0.1)
    }
    if (isTRUE(tryCatch(h$process$is_alive(), error = function(e) FALSE))) {
      tryCatch(h$process$kill(), error = function(e) NULL)
    }
    .dairh_ws_env$runtime <- NULL
  } else {
    # \u53E5\u67C4\u4E0D\u5728\u672C\u8FDB\u7A0B\uFF1A\u53EA\u5199\u6307\u4EE4\uFF0C\u9501\u7531\u5BF9\u65B9 on.exit \u91CA\u653E
    tryCatch(.dairh_rt_cmd_write(session_dir, list(type = "shutdown")), error = function(e) NULL)
  }
  j <- .dairh_rt_lock_info(session_dir)
  if (!is.null(j) && !.dairh_rt_pid_alive(j$pid, j$created)) .dairh_rt_lock_release_if_dead(session_dir)
  invisible(TRUE)
}

.dairh_rt_lock_release_if_dead <- function(session_dir) {
  p <- .dairh_rt_lock_path(session_dir)
  if (file.exists(p)) unlink(p, force = TRUE)
  invisible(TRUE)
}
