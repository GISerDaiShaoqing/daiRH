# DaiRH \u8702\u7FA4\u8C03\u5EA6\u5171\u4EAB\u903B\u8F91\uFF080.15\uFF0C\uFF09-------------------------------------------
# \u4ECE R/subagent.R\uFF08\u4EFB\u52A1\u677F\u5F52\u4E00\u5316 / \u4F9D\u8D56\u6821\u9A8C / \u6587\u4EF6\u91CD\u53E0 / \u69FD\u4F4D\u8C03\u5EA6\uFF09\u4E0E R/gate.R\uFF08\u7B49\u5F85\u73AF\uFF09
# \u62BD\u51FA DAG \u8C03\u5EA6\u7684\u5171\u4EAB\u90E8\u5206\uFF0C\u8BA9\u65E7 Shiny \u9762\u677F\uFF08\u6587\u4EF6\u534F\u8BAE + HTTP \u4E2D\u7EE7\uFF09\u4E0E\u65B0 Runtime\uFF08\u7EAF\u6587\u4EF6
# \u6307\u4EE4\u961F\u5217\uFF09\u5171\u7528\u540C\u4E00\u5957\u7EAF\u51FD\u6570\uFF1A
#   - \u4F9D\u8D56\u6821\u9A8C\uFF08\u91CD\u540D / \u5F15\u7528\u5B58\u5728\u6027 / \u73AF\u68C0\u6D4B\uFF09\uFF1A.dairh_swarm_board_check\uFF08\u7B7E\u540D\u4E0E\u62A5\u9519\u6587\u6848\u4E0D\u53D8\uFF09
#   - \u62D3\u6251\u5206\u5C42\uFF1A.dairh_dag_layers\uFF08Kahn \u5206\u5C42\uFF0C\u6536\u5C3E\u8F6E\u5148\u5224 all(done) \u518D\u5224\u65E0\u8FDB\u5C55\u2014\u2014\u89C1 AGENTS.md
#     \u201C\u62D3\u6251\u6392\u5E8F\u7684\u6536\u5C3E\u8F6E\u4F1A\u8BEF\u62A5\u73AF\u201D\uFF09
#   - \u5199\u5165\u6587\u4EF6\u91CD\u53E0\u6E05\u5355\uFF1A.dairh_swarm_files_overlap
#   - \u69FD\u4F4D\u63A8\u8FDB\uFF1A.dairh_swarm_schedule / .dairh_swarm_ready\uFF08\u7EAF\u51FD\u6570\uFF0C\u4E24\u4E2A\u7B49\u5F85\u73AF\u5171\u7528\uFF09
# 0.15 \u65B0\u589E\u57FA\u4E8E\u6587\u4EF6\u6307\u4EE4\u961F\u5217\uFF08<session_dir>/commands/\uFF09\u7684\u7B49\u5F85\u540E\u7AEF\uFF1A
#   - .dairh_board_confirm_cmd\uFF08\u4EFB\u52A1\u677F\u786E\u8BA4\u5361\uFF0C\u7EAF JSON\uFF09
#   - .dairh_swarm_wait_cmd\uFF08\u8702\u7FA4\u7B49\u5F85\u73AF\uFF0C\u8FDB\u5EA6\u5361 card_update\uFF09
#   - .dairh_cmd_gate_ask_main / _child\uFF08\u6279\u51C6\u5361\uFF1A\u4E3B\u4EE3\u7406\u8D70\u6307\u4EE4\u961F\u5217\uFF0C\u5B50\u4EE3\u7406\u8D70\u95E8\u76EE\u5F55\u6587\u4EF6\u534F\u8BAE\uFF09
#   \u6279\u51C6\u4E0E\u53D6\u6D88\u4E0E\u9644\u8A00\u540C\u4E00\u5E27\uFF08card_action\uFF09\u539F\u5B50\u5230\u8FBE\uFF0C\u5F7B\u5E95\u6839\u9664 0.14 \u7684 .note vs .decision \u7ADE\u6001\u3002
# \u7EA2\u7EBF\uFF1A\u8FD9\u4E2A\u6587\u4EF6\u91CC\u4E0D\u62FC\u4EFB\u4F55\u5361\u7247 HTML\u2014\u2014\u5361\u7247\u4E00\u5F8B\u4EE5\u7EAF JSON payload \u53D1\u51FA\u3002

# ---- \u540D\u5B57/\u4EFB\u52A1\u677F\u5F52\u4E00\u5316\uFF08\u4ECE subagent.R \u539F\u6837\u642C\u6765\uFF0C\u7B7E\u540D\u4E0E\u884C\u4E3A\u4E0D\u53D8\uFF09------------------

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

# ---- DAG \u6838\u5FC3\uFF08\u7EAF\u51FD\u6570\uFF0C\u4E24\u4E2A\u7B49\u5F85\u73AF\u5171\u7528\uFF09--------------------------------------------

# \u4F9D\u8D56\u540D\u79F0 \u2192 \u5E8F\u53F7\u7D22\u5F15\u3002board \u6BCF\u9879\u7684 depends_on \u662F\u4EFB\u52A1\u540D\u5411\u91CF\uFF08\u5F52\u4E00\u5316\u4FA7\u4E0E\u6821\u9A8C\u4FA7\u90FD\u518D\u8FC7\u4E00\u904D
# \u4E09\u5C42\u89C4\u8303\u5316\uFF0C\u9632\u5FA1\uFF09\uFF1B\u8FD4\u56DE list(error = NULL \u6216\u6587\u6848, deps = list of integer)\u3002
# \u68C0\u67E5\u987A\u5E8F\uFF1A\u91CD\u540D \u2192 \u5F15\u7528\u4E0D\u5B58\u5728 \u2192 \u73AF\uFF08\u73AF\u68C0\u6D4B O(n^2)\uFF0C\u4EFB\u52A1\u6570\u6709\u4E0A\u9650\uFF0C\u8DB3\u591F\uFF09\u3002
.dairh_swarm_board_check <- function(board) {
  nms <- vapply(board, function(t) as.character(t$name %||% ""), "")
  if (anyDuplicated(nms)) {
    return(list(error = sprintf("\u4EFB\u52A1\u540D\u6709\u91CD\u590D\uFF1A%s",
      paste(unique(nms[duplicated(nms)]), collapse = ", "))))
  }
  deps <- vector("list", length(board))
  for (i in seq_along(board)) {
    d <- .dairh_swarm_flat_names(board[[i]]$depends_on)
    if (length(d) && !all(d %in% nms)) {
      return(list(error = sprintf("\u4EFB\u52A1 %s \u7684 depends_on \u5F15\u7528\u4E86\u4E0D\u5B58\u5728\u7684\u4EFB\u52A1\u540D\uFF1A%s",
        nms[[i]], paste(setdiff(d, nms), collapse = ", "))))
    }
    deps[[i]] <- as.integer(match(d, nms))
  }
  if (is.null(.dairh_dag_layers(deps))) {
    return(list(error = "depends_on \u5B58\u5728\u73AF\uFF08\u6392\u4E0D\u51FA\u542F\u52A8\u987A\u5E8F\uFF09\uFF0C\u8BF7\u8C03\u6574\u4F9D\u8D56\u540E\u91CD\u65B0\u8C03\u7528 swarm\u3002"))
  }
  list(error = NULL, deps = deps)
}

# Kahn \u5206\u5C42\u62D3\u6251\u6392\u5E8F\uFF1A\u6BCF\u4E00\u5C42 = \u6240\u6709\u4F9D\u8D56\u5747\u5DF2\u5B8C\u6210\u7684\u672A\u5B8C\u6210\u8282\u70B9\u3002
# \u8FD4\u56DE integer \u5411\u91CF\u7684 list\uFF08\u6309\u542F\u52A8\u5148\u540E\uFF09\uFF1B\u5B58\u5728\u73AF\u65F6 NULL\u3002
# \u9000\u51FA\u6761\u4EF6\u5148\u770B all(done) \u518D\u770B\u672C\u5C42\u662F\u5426\u4E3A\u7A7A\u2014\u2014\u5168\u56FE\u5B8C\u6210\u540E\u7684\u6536\u5C3E\u8F6E\u5FC5\u7136\u65E0\u8282\u70B9\uFF0C
# \u987A\u5E8F\u5199\u53CD\u4F1A\u628A\u5B83\u8BEF\u62A5\u6210\u73AF\uFF080.14 \u5B9E\u6D4B\uFF0C\u6D4B\u8BD5\u4E0E\u7AEF\u5230\u7AEF\u4E24\u5904\u9489\u4F4F\uFF09\u3002
.dairh_dag_layers <- function(deps) {
  n <- length(deps)
  done <- logical(n)
  layers <- list()
  repeat {
    if (all(done)) break
    ready <- .dairh_dag_ready(deps, done)
    if (!any(ready)) return(NULL)
    done[ready] <- TRUE
    layers[[length(layers) + 1L]] <- which(ready)
  }
  layers
}

# \u672C\u8F6E\u53EF\u542F\u52A8\u7684\u8282\u70B9\uFF1A\u672A\u5B8C\u6210\u4E14\u4F9D\u8D56\u5168\u90E8\u5DF2\u5B8C\u6210\uFF08\u7A7A\u4F9D\u8D56 = \u7ACB\u5373\u5C31\u7EEA\uFF09\u3002
.dairh_dag_ready <- function(deps, done) {
  n <- length(deps)
  if (n == 0L) return(logical(0))
  out <- !done
  for (i in seq_len(n)) {
    if (!out[[i]]) next
    d <- deps[[i]]
    if (length(d) && !all(done[d])) out[[i]] <- FALSE
  }
  out
}

# \u7B49\u5F85\u73AF\u7528\uFF1A\u961F\u5217\u91CC\u54EA\u4E9B\u5E8F\u53F7\u7684\u4E0A\u6E38\u5DF2\u51FA\u62A5\u544A\uFF08\u542B\u91CD\u8BD5\u4E2D\u88AB\u5220\u62A5\u544A\u65F6\u4E0D\u542F\u52A8\u4E0B\u6E38\uFF09\u3002
# deps \u4E3A\u6309\u5E8F\u53F7\u7D22\u5F15\u7684\u4F9D\u8D56\u5217\u8868\uFF08\u5143\u7D20\u53EF\u4E3A NULL = \u65E0\u4F9D\u8D56\uFF0C\u4E0E 0.13 \u987A\u5E8F\u961F\u5217\u4E00\u81F4\uFF09\u3002
.dairh_swarm_ready <- function(queue, deps, has_report) {
  if (!length(queue)) return(logical(0))
  vapply(queue, function(i) {
    d <- if (!is.null(deps[[i]])) deps[[i]] else integer(0)
    !length(d) || all(has_report[d])
  }, logical(1))
}

# \u69FD\u4F4D\u8C03\u5EA6\u7EAF\u51FD\u6570\uFF08\u672C\u8F6E\u5E94\u65B0\u542F\u52A8\u51E0\u4E2A\uFF1B\u786E\u5B9A\u6027\u5355\u6D4B\u7528\uFF09\u3002
.dairh_swarm_schedule <- function(running_n, queued_left, slots) {
  max(0L, min(as.integer(slots %||% 1L) - as.integer(running_n %||% 0L),
    as.integer(queued_left %||% 0L)))
}

# \u6587\u4EF6\u5F52\u5C5E\u91CD\u53E0\u6E05\u5355\uFF1A\u540C\u4E00\u6587\u4EF6\u88AB\u591A\u4E2A\u4EFB\u52A1\u58F0\u660E\u8981\u5199 \u2192 \u5E76\u53D1\u5199\u53EF\u80FD\u4E92\u76F8\u8986\u76D6
.dairh_swarm_files_overlap <- function(board) {
  f2t <- list()
  for (t in board) for (f in t$files) f2t[[f]] <- c(f2t[[f]], t$name)
  unname(vapply(names(f2t)[lengths(f2t) > 1L], function(f)
    sprintf("%s\uFF08%s\uFF09", f, paste(f2t[[f]], collapse = "\u3001")), ""))
}

# ---- \u7EAF JSON payload\uFF08\u5361\u7247\u53EA\u4EE5\u7ED3\u6784\u5316\u6570\u636E\u53D1\u51FA\uFF0C\u4E25\u7981 HTML\uFF09--------------------------

# \u4EFB\u52A1\u677F\u786E\u8BA4\u5361 payload\uFF1Agoal / \u8F6E\u6B21 / overlap / tasks[]\u3002
.dairh_board_payload <- function(board, goal, overlap = character(0), round_label = "",
                                round = NA_integer_, max_rounds = NA_integer_,
                                timeout_s = NA_real_) {
  list(
    goal = .dai_clip(goal, 400),
    round = as.integer(round),
    round_label = as.character(round_label %||% ""),
    max_rounds = as.integer(max_rounds),
    overlap = as.character(overlap %||% character(0)),
    timeout_s = as.numeric(timeout_s),
    tasks = lapply(board, function(t) list(
      name = as.character(t$name %||% ""),
      objective = .dai_clip(t$objective, 600),
      files = as.character(t$files %||% character(0)),
      depends_on = as.character(t$depends_on %||% character(0)),
      acceptance = .dai_clip(t$acceptance %||% "", 400)
    ))
  )
}

# \u8702\u7FA4\u8FDB\u5EA6\u5361 payload\uFF08card_show / card_update \u5171\u7528\uFF09\uFF1A\u6BCF\u5B50\u4E00\u9879\uFF0C\u72B6\u6001\u8BCD\u6C47\u7EAF\u6570\u636E\uFF1A
# queued / running / done / partial / failed\u3002
.dairh_swarm_progress_payload <- function(delegation_id, subs) {
  tasks <- lapply(subs, function(s) {
    r <- s$report
    if (!is.null(r)) {
      pr <- list(n_calls = as.integer(r$budget_used %||% 0L), budget = as.integer(r$budget %||% 0L), tool = "")
      status <- if (r$status %in% c("done", "partial", "failed")) r$status else "failed"
      dur <- as.numeric(r$duration_s %||% 0)
    } else {
      pr <- if (!is.null(s$progress_file) && file.exists(s$progress_file)) {
        .dairh_progress_read(s$progress_file)
      } else NULL
      if (is.null(pr)) pr <- list(n_calls = 0L, budget = 0L, tool = "")
      alive <- !is.null(s$proc) && isTRUE(tryCatch(s$proc$is_alive(), error = function(e) FALSE))
      status <- if (alive) "running" else "queued"
      dur <- NA_real_
    }
    list(
      id = s$id,
      index = sub("^.*-", "", s$id),
      status = status,
      n_calls = as.integer(pr$n_calls %||% 0L),
      budget = as.integer(pr$budget %||% 0L),
      tool = .dai_clip(as.character(pr$tool %||% ""), 60),
      duration_s = dur
    )
  })
  list(
    delegation_id = delegation_id,
    n_total = length(subs),
    n_done = sum(vapply(tasks, function(t) identical(t$status, "done"), logical(1))),
    n_partial = sum(vapply(tasks, function(t) identical(t$status, "partial"), logical(1))),
    n_failed = sum(vapply(tasks, function(t) identical(t$status, "failed"), logical(1))),
    tasks = tasks
  )
}

# ---- \u6279\u51C6\u5361\uFF08\u7EAF JSON\uFF09\u7684\u53EF\u89C1\u533A\u4E0E\u8BF7\u6C42\u6587\u4EF6------------------------------------------

# \u6298\u53E0\u5757\u7684\u7EAF\u6587\u672C\u7248\uFF08\u66FF\u4EE3 0.11 \u7684 <details> HTML\uFF09\uFF1A\u6BCF\u884C\u4E00\u4E2A\u5B57\u7B26\u4E32\uFF0C\u524D\u7AEF\u7528 textContent \u6E32\u67D3\u3002
.dairh_cmd_gate_detail_text <- function(args, tool = "", max_lines = 80L) {
  lines_of <- function(x) {
    s <- paste(as.character(x %||% ""), collapse = "\n")
    if (!nzchar(s)) return(character(0))
    strsplit(s, "\n", fixed = TRUE)[[1]]
  }
  clip <- function(l) if (length(l) > max_lines) c(l[seq_len(max_lines)],
    paste0("... (", length(l) - max_lines, " more lines)")) else l
  out <- switch(as.character(tool),
    edit_file = c("--- old ---", clip(lines_of(args$old_string)),
      "+++ new +++", clip(lines_of(args$new_string))),
    create_file = clip(lines_of(args$content)),
    run_r_code = clip(lines_of(args$code)),
    delete_file = {
      p <- tryCatch(as.character(args$path %||% ""), error = function(e) "")
      l <- if (nzchar(p)) tryCatch(suppressWarnings(readLines(p, warn = FALSE, n = 10L)),
        error = function(e) character(0)) else character(0)
      c(paste0("file: ", p), l)
    },
    character(0)
  )
  as.character(out)
}

.dairh_cmd_gate_payload <- function(tool, agent, args, brief = "", summary = "",
                                    detail_text = character(0), timeout_s = 120) {
  list(
    tool = as.character(tool),
    agent = as.character(agent %||% "main"),
    brief = .dai_clip(as.character(brief %||% ""), 200),
    summary = .dai_clip(as.character(summary %||% ""), 200),
    detail = as.character(detail_text %||% character(0)),
    args = args %||% list(),
    timeout_s = as.numeric(timeout_s),
    allow_always = TRUE
  )
}

# \u5B50\u4EE3\u7406\u4FA7\u843D\u4E00\u4E2A\u6279\u51C6\u8BF7\u6C42\u6587\u4EF6\uFF08tmp+rename \u539F\u5B50\u53D1\u5E03\uFF0Cdetail \u7559\u7A7A\u4E0D\u5E26 HTML\uFF0C
# \u9644\u7EAF\u6587\u672C detail_text \u4E0E args \u4F9B Runtime \u7EC4\u5361\uFF09\uFF0C\u8FD4\u56DE\u8BF7\u6C42 id\u3002
.dairh_cmd_gate_request <- function(dir, tool, agent = "sub", args = list(),
                                    timeout = 120) {
  dir.create(dir, recursive = TRUE, showWarnings = FALSE)
  id <- sprintf("g%d-%s", as.integer(Sys.time()),
    paste0(sprintf("%04x", sample.int(65535, 4L)), collapse = ""))
  body <- jsonlite::toJSON(c(
    list(id = id, tool = tool, agent = agent,
      summary = .dairh_gate_summary(args, tool),
      brief = .dairh_gate_brief(args, tool),
      detail = "",
      detail_text = .dairh_cmd_gate_detail_text(args, tool),
      args = args %||% list(),
      pid = Sys.getpid(), ts = format(Sys.time(), "%Y-%m-%d %H:%M:%OS3"))),
    auto_unbox = TRUE, null = "null", pretty = FALSE)
  .dairh_store_atomic_write(file.path(dir, paste0(id, ".request.json")),
    paste0(body, "\n"))
  id
}

# \u5B50\u4EE3\u7406\u4FA7\uFF1A\u8F6E\u8BE2 <id>.decision\uFF08\u7B49\u5F85\u73AF/\u4E3B\u4EE3\u7406 Runtime \u5199\uFF09\uFF1B\u4E3B\u8F6E main.cancel \u7EA7\u8054\u3002
# \u8FD4\u56DE "allow"/"deny"/"timeout"\uFF0Cnote \u4E0E main_interrupted \u6302 attr\uFF1B\u8BFB\u5B8C\u53CC\u6E05\u901A\u4FE1\u8F7D\u4F53\u3002
# \u8BFB\u7A7A\u4E0D\u9000\u51FA\uFF08\u5916\u6765\u88F8\u5199\u8005\u7684\u7A7A\u7A97\u9632\u5FA1\uFF0C0.11 \u5B9E\u6D4B\u6559\u8BAD\uFF09\uFF1Bnote \u5148\u4E8E decision \u843D\u76D8
# \u7531 Runtime \u4FDD\u8BC1\uFF08\u540C\u4E00\u5E27 card_action \u91CC\u4E24\u4E2A\u5B57\u6BB5\u4E00\u8D77\u5230\uFF09\u3002
.dairh_cmd_wait_decision <- function(dir, id, timeout = 120, poll = 0.15) {
  dec <- file.path(dir, paste0(id, ".decision"))
  note_f <- file.path(dir, paste0(id, ".note"))
  t0 <- Sys.time()
  out <- NA_character_
  repeat {
    if (file.exists(dec)) {
      o <- tryCatch(trimws(readLines(dec, warn = FALSE)[[1]]),
        error = function(e) NA_character_)
      if (!is.na(o) && nzchar(o)) { out <- o; break }
    }
    if (file.exists(file.path(dir, "main.cancel"))) {
      unlink(file.path(dir, "main.cancel"), force = TRUE)
      out <- "deny"
      attr(out, "main_interrupted") <- TRUE
      break
    }
    if (as.numeric(difftime(Sys.time(), t0, units = "secs")) >= timeout) break
    Sys.sleep(poll)
  }
  if (is.na(out) || !nzchar(out)) out <- "timeout"
  if (file.exists(note_f)) {
    nt <- tryCatch(trimws(paste(readLines(note_f, warn = FALSE, encoding = "UTF-8"),
      collapse = "\n")), error = function(e) "")
    if (nzchar(nt)) attr(out, "note") <- nt
  }
  for (f in c("request.json", "decision", "note", "always")) {
    unlink(file.path(dir, paste0(id, ".", f)), force = TRUE)
  }
  out
}

# ---- \u4EFB\u52A1\u677F\u786E\u8BA4\uFF08\u6307\u4EE4\u961F\u5217\u540E\u7AEF\uFF09------------------------------------------------------

# \u4E0E .dairh_board_confirm\uFF08gate.R\uFF09\u540C\u5951\u7EA6\uFF1A\u8FD4\u56DE "allow"/"deny"/"timeout"\uFF0Cnote \u4E0E main_interrupted
# \u6302 attr\u3002\u5361\u7247\u4EE5\u7EAF JSON card_show \u53D1\u51FA\uFF0C\u51B3\u5B9A\u4E0E\u9644\u8A00\u540C\u4E00\u5E27 card_action \u539F\u5B50\u5230\u8FBE\u3002
.dairh_board_confirm_cmd <- function(rt, state, board, goal, overlap = character(0),
                                    timeout = 120, round_label = "") {
  if (is.null(rt) || !is.environment(rt)) {
    stop("rt (runtime controller) \u5FC5\u987B\u662F\u73AF\u5883", call. = FALSE)
  }
  max_rounds <- .dairh_swarm_int(rt$cfg$swarm_max_rounds, 2L)
  next_round <- as.integer(state$swarm_rounds %||% 0L) + 1L
  payload <- .dairh_board_payload(board, goal, overlap, round_label,
    round = next_round, max_rounds = max_rounds, timeout_s = timeout)
  card <- .dairh_rt_card_show(rt, kind = "board", payload)
  .dairh_log("board", paste0("board card ", card$id, " round ", next_round, "/", max_rounds))
  res <- .dairh_rt_wait_card(rt, card$id, timeout = timeout)
  .dairh_rt_card_clear(rt, card$id, reason = res$action)
  out <- if (res$action %in% c("allow", "always")) "allow" else if (identical(res$action, "timeout")) "timeout" else "deny"
  if (nzchar(res$note)) attr(out, "note") <- res$note
  if (isTRUE(res$main_interrupted)) attr(out, "main_interrupted") <- TRUE
  .dairh_log("board", paste0("board decision: ", res$action))
  out
}

# ---- \u8702\u7FA4\u7B49\u5F85\u73AF\uFF08\u6307\u4EE4\u961F\u5217\u540E\u7AEF\uFF0C\u4EC5 Runtime \uFF09------------------------------------------

# .dairh_swarm_wait\uFF08gate.R\uFF09\u7684\u6307\u4EE4\u961F\u5217\u7248\uFF1A\u540C\u6837\u7684 A\u2013E \u4E94\u6BB5\uFF0C\u4F46\uFF1A
#   - \u53D6\u6D88/\u5361\u7247\u52A8\u4F5C/\u63D2\u8BDD\u5168\u90E8\u4ECE commands/ \u6D88\u8D39\uFF08\u96F6 HTTP \u4E2D\u7EE7\uFF0C\u96F6 Shiny session\uFF09
#   - \u8FDB\u5EA6\u5361\u4EE5\u7EAF JSON card_show / card_update \u53D1\u51FA\uFF1B\u5B50\u4EE3\u7406\u7684\u6279\u51C6\u8BF7\u6C42\u4E5F\u4EE5\u7EAF JSON \u51FA\u5361
#   - \u5B50\u4EE3\u7406\u6279\u51C6\u8BF7\u6C42\u8D70 <gate_dir>/<id>.request.json\uFF08\u5B50\u4EE3\u7406\u81EA\u5DF1\u8F6E\u8BE2\u51B3\u5B9A\u6587\u4EF6\uFF09
# \u8FD4\u56DE subs\uFF08\u5F15\u7528\u8BED\u4E49\u5751\u5757\uFF09\u5E76\u6302 dairh_cancelled / dairh_main_cancelled / dairh_wall_hit \u5C5E\u6027\u2014\u2014
# \u4E0E\u65E7\u7B49\u5F85\u73AF\u540C\u5951\u7EA6\uFF0C.dairh_delegate_swarm \u4E0D\u5206\u53C9\u3002
.dairh_swarm_wait_cmd <- function(state, subs, slots, wall_s, handoff, delegation_id,
                                  cfg = dairh_config_get(), rt = NULL) {
  if (is.null(rt) || !is.environment(rt)) {
    stop("rt (runtime controller) \u5FC5\u987B\u662F\u73AF\u5883", call. = FALSE)
  }
  gate_dir <- rt$gate_dir
  launch <- if (is.function(rt$launch_fn)) rt$launch_fn else .dairh_swarm_launch
  ids <- vapply(subs, function(s) s$id, "")
  kill_all <- function() {
    for (s in subs) {
      if (!is.null(s$proc)) {
        tryCatch(s$proc$kill(), error = function(e) .dairh_log_error("swarm", e))
      }
    }
  }
  finished <- FALSE
  on.exit({
    if (!finished) kill_all()
    .dairh_swarm_live_forget(ids)
  }, add = TRUE)
  cancel_file <- file.path(gate_dir, paste0(delegation_id, ".cancel"))
  unlink(cancel_file, force = TRUE)
  .dairh_log("swarm", paste0("wait start: ", delegation_id, " tasks=", length(subs),
    " slots=", slots, " wall=", wall_s))
  t0 <- Sys.time()
  deadline <- t0 + as.numeric(wall_s %||% 600)
  backoff_until <- t0
  last_card <- NULL
  last_card_json <- ""
  seen <- character(0)
  queue <- seq_along(subs)
  slots <- max(1L, as.integer(slots %||% 1L))
  slots_max <- slots
  retries <- integer(length(subs))
  cancelled <- FALSE
  main_cancelled <- FALSE
  wall_hit <- FALSE
  deps <- lapply(subs, function(s) if (!is.null(s$deps)) as.integer(s$deps) else integer(0))
  card_id <- paste0("swarm-", delegation_id)
  repeat {
    now <- Sys.time()
    .dairh_rt_poll(rt)
    # A) \u69FD\u4F4D\u63A8\u8FDB\uFF1A\u7A7A\u69FD\u542F\u52A8\u961F\u5217\u4E2D\u4F9D\u8D56\u5DF2\u7EC8\u6001\u7684\u4E0B\u4E00\u4E2A\uFF08\u77AC\u65F6\u9519\u8BEF\u9000\u907F\u671F\u5185\u4E0D\u542F\u65B0\u8FDB\u7A0B\uFF09
    if (now >= backoff_until) {
      running <- sum(vapply(subs, function(s) {
        !is.null(s$proc) && isTRUE(tryCatch(s$proc$is_alive(), error = function(e) FALSE))
      }, TRUE))
      has_report <- vapply(subs, function(s) !is.null(s$report), TRUE)
      ready <- .dairh_swarm_ready(queue, deps, has_report)
      cand <- queue[ready]
      n_launch <- min(.dairh_swarm_schedule(running, length(cand), slots), length(cand))
      for (k in seq_len(n_launch)) {
        i <- cand[[k]]
        queue <- queue[queue != i]
        subs[[i]]$proc <- tryCatch({
          p <- launch(subs[[i]], cfg, state, handoff)
          .dairh_swarm_live_add(subs[[i]]$id, p)
          .dairh_log("swarm", paste0("launched ", subs[[i]]$id))
          p
        }, error = function(e) .dairh_log_error("swarm", e))
      }
    }
    # B) \u62A5\u544A\u6536\u96C6\uFF08\u5B50\u8FDB\u7A0B\u5199\u5B8C report.json \u5373\u7B97\u4EA4\u8D26\uFF09 + \u77AC\u65F6\u9519\u8BEF\u91CD\u8BD5\u4E00\u6B21
    for (i in seq_along(subs)) {
      if (!is.null(subs[[i]]$report)) next
      rep <- tryCatch(.dairh_handoff_read(handoff, "report", subs[[i]]$id),
        error = function(e) .dairh_log_error("swarm", e))
      if (is.null(rep)) next
      if (identical(rep$status, "failed") && retries[[i]] < 1L &&
          .dairh_swarm_transient(rep$findings)) {
        retries[[i]] <- retries[[i]] + 1L
        .dairh_handoff_unlink(handoff, "report", subs[[i]]$id)
        unlink(subs[[i]]$progress_file, force = TRUE)
        subs[[i]]$proc <- NULL
        queue <- c(queue, i)
        slots <- max(1L, slots %/% 2L)
        backoff_until <- now + 2
        .dairh_trace_write(state, list(
          ts = format(now, "%Y-%m-%d %H:%M:%OS3"),
          pid = Sys.getpid(),
          agent = "main",
          type = "delegate",
          event = "retry",
          delegation_id = delegation_id,
          task = .dai_clip(subs[[i]]$id, 60),
          result = .dai_clip(rep$findings, 200)
        ))
        next
      }
      subs[[i]]$report <- rep
      if (!identical(rep$status, "failed")) slots <- min(slots_max, slots + 1L)
    }
    if (all(vapply(subs, function(s) !is.null(s$report), TRUE))) break
    # C0) \u7528\u6237\u53D6\u6D88\uFF1Ascope=swarm \u7684 turn_cancel\uFF08\u6216\u65E7\u534F\u8BAE\u7684 .cancel \u6807\u8BB0\uFF09\u2192 \u6740\u6389\u5168\u90E8\u5B50\u8FDB\u7A0B
    if (delegation_id %in% (rt$st$cancel_swarm %||% character(0)) || file.exists(cancel_file)) {
      cancelled <- TRUE
      kill_all()
      break
    }
    # \u4E3B\u8F6E\u505C\u6B62\u7EA7\u8054\uFF1A\u6807\u8BB0\u6587\u4EF6\u4E0D\u5728\u73AF\u5185\u6D88\u8D39\uFF0C\u7559\u7ED9\u4E0B\u4E00\u8DF3\u68C0\u67E5\u70B9
    if (isTRUE(rt$st$cancel_main) || file.exists(file.path(gate_dir, "main.cancel"))) {
      main_cancelled <- TRUE
      cancelled <- TRUE
      kill_all()
      break
    }
    # C) \u5899\u949F\uFF1A\u5230\u70B9 kill \u5269\u4F59
    if (now >= deadline) {
      wall_hit <- TRUE
      kill_all()
      break
    }
    # D) \u5B50\u4EE3\u7406\u6279\u51C6\u8BF7\u6C42\uFF1A\u65B0\u8BF7\u6C42\u51FA\u5361\uFF0C\u5DF2\u51B3\u7684\u5199 note \u518D\u5199 decision
    sc <- tryCatch(.dairh_gate_scan(gate_dir, rt$allow %||% character(0)),
      error = function(e) .dairh_log_error("swarm", e))
    if (!is.null(sc)) {
      new_ids <- setdiff(sc$ids, seen)
      for (id in new_ids) {
        it <- sc$items[[id]]
        req <- tryCatch(jsonlite::fromJSON(file.path(gate_dir, paste0(id, ".request.json")),
          simplifyVector = FALSE), error = function(e) NULL)
        payload <- .dairh_cmd_gate_payload(it$tool, it$agent, req$args %||% list(),
          brief = it$brief, summary = it$summary,
          detail_text = req$detail_text %||% character(0), timeout_s = .dairh_gate_timeout(rt$cfg))
        .dairh_rt_card_show(rt, kind = "approval", payload, card_id = id)
        .dairh_log("swarm", paste0("sub approval card ", id, " tool=", it$tool))
      }
      seen <- c(seen, new_ids)
      still <- character(0)
      for (id in seen) {
        dec <- .dairh_rt_card_get(rt$st, id)$decision
        req_file <- file.path(gate_dir, paste0(id, ".request.json"))
        if (is.null(dec)) {
          # \u8BF7\u6C42\u6587\u4EF6\u5DF2\u88AB\u5B50\u4EE3\u7406\u64A4\u8D70\uFF08\u8D85\u65F6/\u5D29\u6E83\uFF09\u2192 \u64A4\u5361\uFF1B\u5426\u5219\u7EE7\u7EED\u7B49
          if (file.exists(req_file)) still <- c(still, id) else
            .dairh_rt_card_clear(rt, id, reason = "gone")
          next
        }
        # \u201C\u603B\u662F\u5141\u8BB8\u201D\uFF1A\u5148\u8BFB\u8BF7\u6C42\u91CC\u7684\u5DE5\u5177\u540D\u518D\u5199\u51B3\u5B9A\uFF08\u5199\u5B8C\u51B3\u5B9A\u5B50\u4EE3\u7406\u5C31\u4F1A\u5220\u8BF7\u6C42\u6587\u4EF6\uFF09
        if (identical(dec$action, "always")) {
          tg <- tryCatch(as.character(jsonlite::fromJSON(req_file,
            simplifyVector = FALSE)$tool), error = function(e) "")
          if (nzchar(tg) && !(tg %in% (rt$allow %||% character(0)))) rt$allow <- c(rt$allow, tg)
        }
        .dairh_cmd_decide_child(gate_dir, id, dec)
        .dairh_rt_card_clear(rt, id, reason = dec$action)
      }
      seen <- still
    }
    # E) \u8FDB\u5EA6\u5361\uFF08\u5185\u5BB9\u53D8\u5316\u5373\u66F4\u65B0\uFF0C\u5426\u5219 1s \u5FC3\u8DF3\uFF09
    payload <- .dairh_swarm_progress_payload(delegation_id, subs)
    pj <- tryCatch(paste(jsonlite::toJSON(payload, auto_unbox = TRUE, null = "null",
      pretty = FALSE), collapse = ""), error = function(e) .dairh_log_error("swarm", e))
    if (!identical(pj, last_card_json) || is.null(last_card) ||
        as.numeric(difftime(now, last_card, units = "secs")) >= 1) {
      last_card_json <- pj
      last_card <- now
      if (is.null(.dairh_rt_card_get(rt$st, card_id))) {
        .dairh_rt_card_show(rt, kind = "swarm_progress", payload, card_id = card_id)
      } else {
        .dairh_rt_card_update(rt, card_id, kind = "swarm_progress", payload)
      }
    }
    .dairh_rt_tick(rt, 0.2)
  }
  .dairh_rt_card_clear(rt, card_id, reason = if (cancelled) "cancelled" else "done")
  unlink(cancel_file, force = TRUE)
  if (cancelled || wall_hit) {
    .dairh_trace_write(state, list(
      ts = format(Sys.time(), "%Y-%m-%d %H:%M:%OS3"),
      pid = Sys.getpid(),
      agent = "main",
      type = "delegate",
      event = if (cancelled) "cancel" else "wall",
      scope = if (main_cancelled) "main" else NULL,
      delegation_id = delegation_id,
      ok_tasks = sum(vapply(subs, function(s) !is.null(s$report), TRUE)),
      duration_s = round(as.numeric(difftime(Sys.time(), t0, units = "secs")), 3)
    ))
  }
  attr(subs, "dairh_cancelled") <- cancelled
  attr(subs, "dairh_main_cancelled") <- main_cancelled
  attr(subs, "dairh_wall_hit") <- wall_hit
  .dairh_log("swarm", paste0("wait end: ", delegation_id, " cancelled=", cancelled,
    " wall=", wall_hit))
  finished <- TRUE
  subs
}

# \u628A\u5B50\u4EE3\u7406\u6279\u51C6\u5361\u7684\u51B3\u5B9A\u5199\u56DE\u95E8\u76EE\u5F55\uFF08note \u5148\u4E8E decision \u843D\u76D8\uFF0C\u4E0E 0.14 \u7684
# \u201C.note \u540E\u843D\u6574\u8F6E\u4E22\u5931\u201D\u76F8\u53CD\u7684\u5B89\u5168\u987A\u5E8F\uFF09\u3002
.dairh_cmd_decide_child <- function(gate_dir, id, dec) {
  note <- as.character(dec$note %||% "")
  if (nzchar(note)) {
    tryCatch(.dairh_store_atomic_write(file.path(gate_dir, paste0(id, ".note")),
      enc2utf8(note)), error = function(e) .dairh_log_error("gate", e))
  }
  verdict <- if (dec$action %in% c("allow", "always")) "allow" else "deny"
  .dairh_gate_decide(gate_dir, id, verdict)
}

# ---- \u6279\u51C6\u5361\uFF08\u6307\u4EE4\u961F\u5217\u540E\u7AEF\uFF09------------------------------------------------------------

# \u4E3B\u4EE3\u7406\uFF08Runtime \u8FDB\u7A0B\u5185\uFF09\u7684\u6279\u51C6\u5F15\u64CE\uFF1A\u51FA\u7EAF JSON \u5361 \u2192 \u7B49 card_action \u2192 \u6620\u5C04\u4E3A harness \u7684
# allow/deny/timeout\uFF08note \u6302 attr\uFF09\uFF1B\u201C\u603B\u662F\u5141\u8BB8\u201D\u8FDB\u4F1A\u8BDD\u7EA7\u5141\u8BB8\u540D\u5355\u3002
# \u7B49\u6279\u51C6\u671F\u95F4\u70B9\u4E86\u4E3B\u8F6E\u201C\u505C\u6B62\u201D\u2192 \u7F6E\u6253\u65AD\u4F4D\u5E76\u8FD4\u56DE deny + main_interrupted\u3002
.dairh_cmd_gate_ask_main <- function(rt, tool, args, gate) {
  if (tool %in% (rt$allow %||% character(0))) return("allow")
  timeout <- .dairh_gate_timeout(list(confirm_timeout = gate$timeout))
  payload <- .dairh_cmd_gate_payload(tool, "main", args,
    brief = .dairh_gate_brief(args, tool), summary = .dairh_gate_summary(args, tool),
    detail_text = .dairh_cmd_gate_detail_text(args, tool), timeout_s = timeout)
  card <- .dairh_rt_card_show(rt, kind = "approval", payload)
  .dairh_log("gate", paste0("approval card ", card$id, " tool=", tool))
  res <- .dairh_rt_wait_card(rt, card$id, timeout = timeout)
  .dairh_rt_card_clear(rt, card$id, reason = res$action)
  .dairh_log("gate", paste0("approval decision: ", res$action))
  if (isTRUE(res$main_interrupted)) {
    if (is.environment(rt$state)) .dairh_main_interrupt_mark(rt$state, source = "cmd")
    out <- structure("deny", main_interrupted = TRUE)
    if (nzchar(res$note)) attr(out, "note") <- res$note
    return(out)
  }
  if (res$action %in% c("allow", "always")) {
    if (identical(res$action, "always")) rt$allow <- c(rt$allow %||% character(0), tool)
    out <- "allow"
  } else if (identical(res$action, "timeout")) {
    out <- "timeout"
  } else {
    out <- "deny"
  }
  if (nzchar(res$note)) attr(out, "note") <- res$note
  out
}

# \u5B50\u4EE3\u7406\uFF08swarm \u5B50\u8FDB\u7A0B\u5185\uFF09\u7684\u6279\u51C6\u5F15\u64CE\uFF1A\u843D\u8BF7\u6C42\u6587\u4EF6 + \u8F6E\u8BE2\u51B3\u5B9A\u6587\u4EF6\u3002
.dairh_cmd_gate_ask_child <- function(gate, tool, args) {
  dir <- gate$dir
  timeout <- .dairh_gate_timeout(list(confirm_timeout = gate$timeout))
  id <- .dairh_cmd_gate_request(dir, tool, agent = "sub", args = args, timeout = timeout)
  .dairh_log("gate", paste0("child request ", id, " tool=", tool))
  .dairh_cmd_wait_decision(dir, id, timeout = timeout)
}

# gate$ask_fn \u5DE5\u5382\uFF08\u95ED\u5305\u53EA\u6355\u83B7\u4E24\u4E2A\u5C0F\u6807\u91CF\uFF0C\u968F state \u5E8F\u5217\u5316\u8FDB swarm \u5B50\u8FDB\u7A0B\u65E0\u788D\uFF09\uFF1A
# \u6301\u6709\u8005\u8FDB\u7A0B\uFF08Runtime\uFF09\u8D70\u6307\u4EE4\u961F\u5217\uFF1B\u5176\u5B83\u8FDB\u7A0B\uFF08\u5B50\u4EE3\u7406\uFF09\u8D70\u95E8\u76EE\u5F55\u6587\u4EF6\u534F\u8BAE\u3002
# \u5B50\u8FDB\u7A0B\u91CC\u7684 Runtime \u63A7\u5236\u5668\u4ECE\u672C\u8FDB\u7A0B\u7684 harness env \u73B0\u53D6\uFF08\u4E0D\u88AB\u5E8F\u5217\u5316\uFF09\u3002
.dairh_cmd_gate_ask_fn <- function(owner_pid) {
  function(tool, args, gate) {
    if (identical(Sys.getpid(), as.integer(owner_pid))) {
      rt <- .dairh_harness_env$rt
      if (is.null(rt)) {
        return(structure("deny", note = "runtime controller unavailable"))
      }
      .dairh_cmd_gate_ask_main(rt, tool, args, gate)
    } else {
      .dairh_cmd_gate_ask_child(gate, tool, args)
    }
  }
}
