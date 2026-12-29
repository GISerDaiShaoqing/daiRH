# DaiRH \u5E38\u9A7B R \u4F1A\u8BDD\uFF08run_r_code \u7684\u5E38\u9A7B worker\uFF0C0.13\uFF09---------------------------------
# \u4E00\u6B21\u6027 callr::r() \u6BCF\u6BB5\u4EE3\u7801\u51B7\u542F\u52A8\u4E00\u4E2A R \u8FDB\u7A0B\uFF08\u5B9E\u6D4B 1-1.5 \u79D2\uFF0C\u5916\u52A0\u6A21\u578B\u6BCF\u6BB5\u81EA\u5DF1
# library() \u7684\u65F6\u95F4\uFF09\u3002\u5E38\u9A7B\u4F1A\u8BDD\u8BA9\u540C\u4E00\u4EE3\u7406\u7684\u591A\u6BB5\u4EE3\u7801\u5171\u7528\u4E00\u4E2A\u5B50\u8FDB\u7A0B\uFF1A\u5BF9\u8C61\u4E0E\u5DF2\u52A0\u8F7D
# \u7684\u5305\u90FD\u4FDD\u7559\u3002\u9694\u79BB\u6027\u4E0E\u4E00\u6B21\u6027\u8DEF\u5F84\u4E00\u81F4\uFF08\u72EC\u7ACB\u8FDB\u7A0B\u3001\u540C\u4E00 libpath\uFF09\u3002
#
# \u4F20\u8F93 = \u4F1A\u8BDD\u76EE\u5F55\u91CC\u7684\u6587\u4EF6\uFF08\u8DE8\u8FDB\u7A0B\uFF1B\u9762\u677F\u4E3B\u7EBF\u7A0B / \u5B50\u4EE3\u7406 / \u63A7\u5236\u53F0\u4E09\u79CD\u5BBF\u4E3B\u540C\u4E00\u5957\u4EE3\u7801\uFF09\uFF1A
#   <dir>/pid            "<pid> <ps_create_time>"  \u539F\u5B50\u5199\uFF1B\u5BA2\u6237\u7AEF\u636E\u6B64\u5224\u6D3B\uFF08\u9632 pid \u590D\u7528\uFF09
#   <dir>/<n>.claim/     \u76EE\u5F55\u521B\u5EFA\u5373\u53D6\u53F7\uFF08\u591A\u5BA2\u6237\u7AEF\u5E76\u53D1\u63D0\u4EA4\u4E0D\u649E\u53F7\uFF09
#   <dir>/<n>.job        RDS list(code, timeout)   tmp+rename \u53D1\u5E03
#   <dir>/<n>.running/   \u76EE\u5F55\u521B\u5EFA\u5373\u8BA4\u9886\uFF1A\u540C\u4E00\u4F5C\u4E1A\u53EA\u8DD1\u4E00\u904D
#   <dir>/<n>.out        RDS \u7ED3\u679C                   tmp+rename \u53D1\u5E03
#   <dir>/boot/pid       \u9009\u4E3E\u51ED\u636E\uFF1A\u8C01\u5EFA\u6210 boot \u76EE\u5F55\u8C01\u542F\u52A8 worker
# worker \u8F6E\u8BE2\u7F16\u53F7\u6700\u5C0F\u7684\u672A\u5904\u7406\u4F5C\u4E1A\u2014\u2014\u4E0D\u5047\u8BBE\u7F16\u53F7\u8FDE\u7EED\uFF08\u5BA2\u6237\u7AEF\u4E2D\u9014\u6B7B\u6389\u7559\u4E0B\u7684\u7A7A\u6D1E\u4E0D\u80FD
# \u5361\u4F4F\u961F\u5217\uFF09\uFF1B\u76EE\u5F55\u88AB\u64A4\u6216\u7A7A\u95F2\u6EE1 idle \u79D2\u5373\u9000\u51FA\u3002
# \u4E24\u7AEF\u90FD\u56DE\u7B54\u4E86\u201C\u5BF9\u9762\u6B7B\u4E86\u600E\u4E48\u529E\u201D\uFF1A
#   - \u5BA2\u6237\u7AEF\u6B7B\uFF1Aworker \u7A7A\u95F2\u8D85\u65F6\u9000\u51FA\uFF1B
#   - worker \u6B7B\uFF1A\u5BA2\u6237\u7AEF\u6309 pid + \u521B\u5EFA\u65F6\u95F4\u5224\u6D3B\u540E\u91CD\u65B0\u9009\u4E3E\u542F\u52A8\uFF1B\u8D85\u65F6\u7531\u5BA2\u6237\u7AEF\u770B\u95E8\u72D7
#     \u6309 pid \u5F3A\u6740\uFF08setTimeLimit \u6253\u4E0D\u65AD\u7684 C \u5C42\u963B\u585E\u7531\u5B83\u515C\u5E95\uFF09\u3002
# \u88F8\u95ED\u5305\u89C4\u77E9\uFF1Aworker \u5B50\u8FDB\u7A0B\u91CC\u52A9\u624B\u5185\u8054\uFF0C\u5305\u5185\u51FD\u6570\u4E00\u5F8B getFromNamespace\uFF1B\u4E0D\u7528 %||%\u3002

.dairh_rsess_dir <- function(key) {
  key <- gsub("[^A-Za-z0-9_-]", "", as.character(key %||% "")[[1]])
  if (!nzchar(key)) key <- sprintf("k%d", Sys.getpid())
  file.path(tempdir(), paste0("dairh-rsess-", key))
}

# run_r_session \u4E09\u6863\u5F52\u4E00\uFF1Aoff\uFF08\u6BCF\u6BB5\u4E00\u8FDB\u7A0B\uFF0C0.12 \u53CA\u4EE5\u524D\u7684\u884C\u4E3A\uFF09/ sub\uFF08\u4EC5\u5B50\u4EE3\u7406
# \u5E38\u9A7B\uFF0C\u9ED8\u8BA4\uFF09/ on\uFF08\u4E3B\u4EE3\u7406\u4E5F\u5E38\u9A7B\uFF09\u3002\u5386\u53F2\u914D\u7F6E\u91CC\u6CA1\u6709\u8FD9\u4E2A\u952E \u2192 \u9ED8\u8BA4 sub\u3002
.dairh_norm_run_r_session <- function(x) {
  if (is.null(x) || length(x) != 1L || is.na(x)) return("sub")
  x <- tolower(trimws(as.character(x)))
  if (x %in% c("off", "no", "false", "0", "none")) return("off")
  if (x %in% c("on", "yes", "true", "all", "both", "main", "1")) return("on")
  "sub"
}

# \u8FD9\u6B21\u8C03\u7528\u8D70\u5E38\u9A7B\u4F1A\u8BDD\u5417\uFF1A\u770B\u914D\u7F6E\u6863\u4F4D\u4E0E\u4EE3\u7406\u5C42\u7EA7\u3002
.dairh_run_r_persistent <- function(state = NULL, cfg = NULL) {
  cfg <- if (is.null(cfg)) dairh_config_get() else cfg
  mode <- .dairh_norm_run_r_session(cfg$run_r_session)
  if (identical(mode, "off")) return(FALSE)
  if (identical(mode, "on")) return(TRUE)
  !is.null(state) && identical(state$tag, "sub")
}

# ---- \u6C42\u503C\u4F53\uFF08\u4E00\u6B21\u6027\u8DEF\u5F84\u4E0E\u5E38\u9A7B\u8DEF\u5F84\u5171\u7528\uFF09------------------------------------------
# parse \u2192 capture.output \u2192 \u8FD4\u56DE\u503C str()\u3002\u8FD4\u56DE list(status, message, output, value,
# messages)\uFF1Bstatus \u2208 parse_error / error / timeout / ok\u3002
# eval_env \u7684\u751F\u547D\u5468\u671F\u4E0E\u56FE\u5F62\u8BBE\u5907\u63A9\u7801\u7531\u8C03\u7528\u65B9\u8D1F\u8D23\u3002
# \u6CE8\u610F\uFF1AsetTimeLimit \u5230\u70B9\u629B\u7684 condition \u5B9E\u6D4B\u662F simpleError\uFF08class \u91CC\u6CA1\u6709
# "timeout"\uFF09\uFF0C\u53EA\u80FD\u6309\u6D88\u606F\u6587\u672C\u8BA4\u2014\u2014\u4E0D\u8981\u5199\u6210 inherits(e, "timeout")\u3002
.dairh_r_eval <- function(code_text, eval_env, timeout = 60) {
  code_text <- paste(as.character(code_text %||% ""), collapse = "\n")
  exprs <- tryCatch(parse(text = code_text), error = function(e) e)
  if (inherits(exprs, "error")) {
    return(list(status = "parse_error", message = conditionMessage(exprs),
      output = character(0), messages = character(0)))
  }
  to <- suppressWarnings(as.numeric(timeout %||% 60)[[1]])
  if (length(to) != 1L || is.na(to) || to <= 0) to <- 60
  is_limit <- function(e) {
    inherits(e, "error") &&
      grepl("time limit", conditionMessage(e), ignore.case = TRUE)
  }
  # transient = TRUE\uFF1A\u53EA\u7EA6\u675F\u8FD9\u6B21\u6C42\u503C\uFF0CR \u5C42\u6B7B\u5FAA\u73AF\u5230\u70B9\u62A5\u9519\u800C\u6240\u5728\u8FDB\u7A0B\u4E0D\u6B7B\u3002
  setTimeLimit(elapsed = to, transient = TRUE)
  on.exit(setTimeLimit(), add = TRUE)
  msg_parts <- character(0)
  val <- NULL
  timed_out <- FALSE
  out <- tryCatch(
    utils::capture.output(
      val <- tryCatch(
        withCallingHandlers(
          suppressWarnings(eval(exprs, envir = eval_env)),
          message = function(m) {
            msg_parts <<- c(msg_parts, conditionMessage(m))
            invokeRestart("muffleMessage")
          }
        ),
        error = function(e) e
      )
    ),
    error = function(e) {
      timed_out <<- is_limit(e)
      paste0("---- output capture interrupted: ", conditionMessage(e))
    }
  )
  if (timed_out) {
    val <- simpleError("reached elapsed time limit")
  }
  if (inherits(val, "error")) {
    lim <- is_limit(val)
    return(list(
      status = if (lim) "timeout" else "error",
      # \u5230\u70B9\u7684\u82F1\u6587\u539F\u8BDD\u5BF9\u6A21\u578B\u4E0D\u53CB\u597D\uFF0C\u6362\u6210\u5E26\u79D2\u6570\u7684\u8BF4\u660E
      message = if (lim) sprintf("\u4EE3\u7801\u6267\u884C\u8D85\u8FC7 %s \u79D2\u88AB\u7EC8\u6B62", to) else
        conditionMessage(val),
      output = out, messages = utils::head(msg_parts, 20)
    ))
  }
  value_info <- "\uFF08\u65E0\u663E\u5F0F\u8FD4\u56DE\u503C\uFF09"
  if (!is.null(val)) {
    value_info <- tryCatch(
      utils::capture.output(str(val, max.level = 2, vec.len = 6, digits.d = 4)),
      error = function(e) "\uFF08\u8FD4\u56DE\u503C\u65E0\u6CD5\u6458\u8981\uFF09"
    )
  }
  list(status = "ok", output = out, value = value_info,
    messages = utils::head(msg_parts, 20))
}

# \u5B50\u8FDB\u7A0B\u7ED3\u679C \u2192 \u7ED9\u6A21\u578B\u7684\u6587\u672C\u3002persistent = TRUE \u65F6\u7ED3\u679C\u5934\u5E26\u4E00\u884C\u4F1A\u8BDD\u72B6\u6001\u3002
.dairh_r_format <- function(res, persistent = FALSE, reset = FALSE) {
  if (identical(res$status, "parse_error")) {
    return(paste0(
      "FAIL: \u4EE3\u7801\u89E3\u6790\u5931\u8D25\uFF08\u8BED\u6CD5\u9519\u8BEF\uFF09\uFF1A", .dai_clip(res$message, 2000),
      "\n\uFF08\u8BF7\u4FEE\u6B63\u8BED\u6CD5\u540E\u91CD\u8BD5\uFF09"
    ))
  }
  if (identical(res$status, "error")) {
    return(paste0(
      "FAIL: \u4EE3\u7801\u8FD0\u884C\u62A5\u9519\uFF1A", .dai_clip(res$message, 4000),
      "\nstdout/stderr\uFF1A\n", .dai_clip(res$output, 4000),
      "\n\uFF08\u8BF7\u6839\u636E\u9519\u8BEF\u4FEE\u6B63\u4EE3\u7801\u540E\u91CD\u8BD5\uFF09"
    ))
  }
  if (identical(res$status, "timeout")) {
    return(paste0("FAIL: ", res$message,
      "\u3002\u8BF7\u628A\u5927\u4EFB\u52A1\u62C6\u5C0F\u3001\u63D0\u9AD8 timeout_sec\uFF0C\u6216\u51CF\u5C11\u8BA1\u7B97\u91CF\u540E\u91CD\u8BD5\u3002"))
  }
  if (identical(res$status, "crash")) {
    return(paste0("FAIL: \u5B50\u8FDB\u7A0B\u5F02\u5E38\uFF1A", .dai_clip(res$message, 4000)))
  }
  if (identical(res$status, "interrupt")) {
    return(paste0("FAIL: ", res$message,
      "\n\uFF08\u4E3B\u8F6E\u5DF2\u88AB\u7528\u6237\u505C\u6B62\uFF1A\u8BF7\u7ACB\u5373\u603B\u7ED3\u5F53\u524D\u8FDB\u5C55\u5E76\u6536\u5C3E\uFF0C\u4E0D\u8981\u518D\u8C03\u7528\u5DE5\u5177\u3002\uFF09"))
  }
  parts <- "OK: \u4EE3\u7801\u6267\u884C\u5B8C\u6210\u3002"
  if (persistent) {
    parts <- c(parts, sprintf(
      "\uFF08\u5E38\u9A7B\u4F1A\u8BDD\uFF1A%d \u4E2A\u5BF9\u8C61\uFF0C\u672C\u4F1A\u8BDD\u7B2C %d \u6B21\u8C03\u7528%s\uFF1B\u5BF9\u8C61\u4E0E\u5DF2\u52A0\u8F7D\u7684\u5305\u4F1A\u4FDD\u7559\uFF0C\u9700\u8981\u5E72\u51C0\u73AF\u5883\u4F20 reset=TRUE\uFF09",
      as.integer(res$n_objects %||% 0L), as.integer(res$n_calls %||% 0L),
      if (reset) "\uFF0C\u5DF2\u91CD\u7F6E" else ""))
  }
  if (length(res$output) && any(nzchar(res$output))) {
    parts <- c(parts, "---- stdout/stderr ----", .dai_clip(res$output, 5000))
  }
  if (length(res$messages)) {
    parts <- c(parts, "---- messages ----", .dai_clip(res$messages, 1000))
  }
  parts <- c(parts, "---- \u8FD4\u56DE\u503C ----", .dai_clip(res$value, 3000))
  paste(parts, collapse = "\n")
}

# ---- \u4E00\u6B21\u6027\u8DEF\u5F84\uFF080.12 \u53CA\u4EE5\u524D\u7684\u884C\u4E3A\uFF1Brun_r_session = off\uFF09--------------------------

.dairh_run_r_once <- function(code, to) {
  tryCatch(
    callr::r(
      function(code_text, lim) {
        eval_env <- new.env(parent = .GlobalEnv)
        # serialization severs the namespace link inside this bare callr child
        prelude <- tryCatch(
          utils::getFromNamespace(".dairh_graphics_prelude", "daiRH"),
          error = function(e) NULL
        )
        if (is.function(prelude)) {
          tryCatch(prelude(eval_env), error = function(e) NULL)
        }
        utils::getFromNamespace(".dairh_r_eval", "daiRH")(code_text, eval_env, lim)
      },
      args = list(code_text = code, lim = to),
      libpath = .libPaths(),
      show = FALSE,
      # \u5B50\u8FDB\u7A0B\u81EA\u5DF1\u7684 setTimeLimit \u5148\u5230\u70B9\uFF08\u80FD\u5E26\u56DE\u5DF2\u6253\u5370\u7684\u8F93\u51FA\uFF09\uFF1B\u7236\u4FA7\u518D\u5BBD\u9650\u51E0\u79D2\u515C\u5E95
      timeout = to + 5
    ),
    error = function(e) {
      msg <- conditionMessage(e)
      if (grepl("timed out|timeout", msg, ignore.case = TRUE)) {
        list(status = "timeout",
          message = sprintf("\u4EE3\u7801\u6267\u884C\u8D85\u8FC7 %s \u79D2\u88AB\u7EC8\u6B62", to))
      } else {
        list(status = "crash", message = .dai_clip(msg, 4000))
      }
    }
  )
}

# ---- \u5E38\u9A7B worker\uFF08\u88F8\u95ED\u5305\uFF0C\u8DD1\u5728 callr::r_bg \u5B50\u8FDB\u7A0B\u91CC\uFF09------------------------------

.dairh_rsess_boot <- function(dir, idle_s = 600) {
  proc <- callr::r_bg(
    func = function(d, idle) {
      or2 <- function(x, y) if (is.null(x) || length(x) == 0L) y else x
      ns <- function(n) utils::getFromNamespace(n, "daiRH")
      put <- function(path, obj, rds = FALSE) {
        tmp <- paste0(path, ".tmp-", Sys.getpid())
        ok <- tryCatch({
          con <- file(tmp, open = "wb")
          if (rds) saveRDS(obj, con) else writeBin(charToRaw(obj), con)
          close(con)
          TRUE
        }, error = function(e) FALSE)
        if (!ok) {
          unlink(tmp, force = TRUE)
          return(FALSE)
        }
        if (!isTRUE(file.rename(tmp, path))) unlink(tmp, force = TRUE)
        TRUE
      }
      close_devices <- function() {
        # \u8FDB\u7A0B\u5E38\u9A7B\uFF1A\u7528\u6237\u5FD8\u4E86 dev.off() \u7684\u8BBE\u5907\u4E0D\u5173\u4F1A\u4E00\u76F4\u5360\u7740\u6587\u4EF6
        for (i in seq_len(20L)) {
          cur <- tryCatch(grDevices::dev.cur(), error = function(e) 1L)
          if (!is.numeric(cur) || length(cur) != 1L || is.na(cur) || cur <= 1L) break
          if (!isTRUE(tryCatch(grDevices::dev.off(), error = function(e) FALSE))) break
        }
      }
      # \u80FD\u8D70\u5230\u8FD9\u91CC\u8BF4\u660E\u6CA1\u6709\u6D3B\u7740\u7684 worker\uFF1A\u6B8B\u7559\u7684 .running \u8BA4\u9886\u76EE\u5F55\u5168\u662F\u6B7B\u8FDB\u7A0B\u7559\u7684
      unlink(list.files(d, pattern = "[.]running$", full.names = TRUE),
        recursive = TRUE)
      eval_env <- new.env(parent = .GlobalEnv)
      prelude <- tryCatch(ns(".dairh_graphics_prelude"), error = function(e) NULL)
      if (is.function(prelude)) {
        tryCatch(prelude(eval_env), error = function(e) NULL)
      }
      ct <- tryCatch(
        format(as.numeric(ps::ps_create_time()), digits = 12),
        error = function(e) "")
      put(file.path(d, "pid"), paste(Sys.getpid(), ct))
      processed <- character(0)
      n_calls <- 0L
      idle_since <- Sys.time()
      repeat {
        if (!dir.exists(d)) break
        jobs <- list.files(d, pattern = "^[0-9]+[.]job$")
        todo <- setdiff(jobs, processed)
        if (length(todo)) {
          nums <- suppressWarnings(as.integer(sub("[.]job$", "", todo)))
          todo <- todo[order(nums)]
          for (jf in todo) {
            if (!dir.exists(d)) break
            stem <- sub("[.]job$", "", jf)
            run_dir <- file.path(d, paste0(stem, ".running"))
            # \u8BA4\u9886\uFF1A\u76EE\u5F55\u521B\u5EFA\u662F\u539F\u5B50\u7684\uFF1B\u5EFA\u4E0D\u6210\u8BF4\u660E\u522B\u7684 worker \u6B63\u5728\u505A\u8FD9\u4E00\u5355
            if (!dir.create(run_dir, showWarnings = FALSE)) next
            job <- tryCatch(readRDS(file.path(d, jf)), error = function(e) NULL)
            n_calls <- n_calls + 1L
            res <- if (is.null(job)) {
              list(status = "crash", message = "job unreadable")
            } else {
              tryCatch(
                ns(".dairh_r_eval")(job$code, eval_env, or2(job$timeout, 60)),
                error = function(e) list(status = "crash", message = conditionMessage(e))
              )
            }
            # \u5BF9\u8C61\u6570\u53EA\u7B97\u7528\u6237\u5B9A\u4E49\u7684\uFF1A\u56FE\u5F62\u8BBE\u5907\u63A9\u7801\uFF08png/jpeg/bmp/tiff\uFF09\u4F4F\u540C\u4E00\u4E2A env
            nms <- ls(eval_env, all.names = TRUE)
            res$n_objects <- sum(!nms %in% c("png", "jpeg", "bmp", "tiff"))
            res$n_calls <- n_calls
            ok <- put(file.path(d, paste0(stem, ".out")), res, rds = TRUE)
            unlink(run_dir, recursive = TRUE, force = TRUE)
            if (!ok) next
            close_devices()
            processed <- c(processed, jf)
            idle_since <- Sys.time()
          }
        }
        if (as.numeric(difftime(Sys.time(), idle_since, units = "secs")) >= idle) break
        Sys.sleep(0.05)
      }
      invisible(NULL)
    },
    args = list(d = dir, idle = as.numeric(idle_s)),
    supervise = TRUE
  )
  # \u53E5\u67C4\u5FC5\u987B\u88AB\u6301\u6709\uFF1A\u88AB GC \u56DE\u6536\u7684\u53D7\u76D1\u7763\u53E5\u67C4\u4F1A\u5173\u6389 Job\u3001\u8FDE\u5E26\u6740\u6389 worker\u3002
  procs <- .dairh_harness_env$rsess_procs
  if (is.null(procs) || !is.environment(procs)) {
    procs <- new.env(parent = emptyenv())
    .dairh_harness_env$rsess_procs <- procs
  }
  assign(dir, proc, envir = procs)
  proc
}

# worker \u7684 pid \u4E0E\u521B\u5EFA\u65F6\u95F4\uFF08\u9632 pid \u88AB\u522B\u7684\u8FDB\u7A0B\u590D\u7528\uFF09\u3002\u53EA\u8BA4\u201C\u6D3B\u7740\u4E14\u662F\u540C\u4E00\u4E2A\u8FDB\u7A0B\u201D\u3002
.dairh_rsess_alive <- function(dir) {
  pid_file <- file.path(dir, "pid")
  if (!file.exists(pid_file)) return(FALSE)
  # suppressWarnings\uFF1A\u649E\u4E0A\u6B63\u5728\u5220\u9664\u7684 pid \u6587\u4EF6\u65F6\uFF0CreadLines \u5148\u629B\u4E00\u53E5
  # "Permission denied" \u8B66\u544A\u518D\u62A5\u9519\u2014\u2014\u8FD9\u53EA\u662F\u201C\u6CA1\u6709 worker\u201D\uFF0C\u4E0D\u662F\u65B0\u95FB
  line <- tryCatch(suppressWarnings(readLines(pid_file, warn = FALSE)[[1]]),
    error = function(e) "")
  parts <- strsplit(trimws(as.character(line %||% "")), " +")[[1]]
  if (!length(parts)) return(FALSE)
  pid <- suppressWarnings(as.integer(parts[[1]]))
  if (length(pid) != 1L || is.na(pid) || pid <= 0) return(FALSE)
  ok <- tryCatch({
    h <- ps::ps_handle(pid)
    if (!ps::ps_is_running(h)) return(FALSE)
    if (length(parts) >= 2L && nzchar(parts[[2]])) {
      abs(as.numeric(ps::ps_create_time(h)) - as.numeric(parts[[2]])) < 1
    } else {
      TRUE
    }
  }, error = function(e) FALSE)
  isTRUE(ok)
}

# \u4FDD\u8BC1\u76EE\u5F55\u91CC\u6709\u4E00\u4E2A\u6D3B\u7740\u7684 worker\uFF08\u542F\u52A8\u6216\u590D\u7528\uFF09\u3002\u7EAF\u8FDB\u7A0B\u64CD\u4F5C\uFF0C\u4E0D\u4F9D\u8D56 shiny/\u4E8B\u4EF6\u5FAA\u73AF\u3002
.dairh_rsess_ensure <- function(dir, boot_timeout = 30) {
  if (.dairh_rsess_alive(dir)) return(TRUE)
  dir.create(dir, recursive = TRUE, showWarnings = FALSE)
  pid_file <- file.path(dir, "pid")
  boot <- file.path(dir, "boot")
  if (file.exists(pid_file)) {
    # \u6709 pid \u6587\u4EF6\u4F46\u8FDB\u7A0B\u4E0D\u5728 = worker \u6B7B\u4E86\uFF1A\u65E7\u9009\u4E3E\u51ED\u636E\u968F\u4E4B\u4F5C\u5E9F
    unlink(pid_file, force = TRUE)
    unlink(boot, recursive = TRUE, force = TRUE)
  } else if (dir.exists(boot)) {
    # \u6CA1\u6709 pid \u6587\u4EF6\u5374\u5DF2\u6709\u9009\u4E3E\u51ED\u636E\uFF1A\u53EF\u80FD\u6709\u4EBA\u6B63\u5728\u542F\u52A8\uFF0C\u7B49\u5B83\uFF1B\u542F\u52A8\u8005\u5DF2\u6B7B\u5219\u63A5\u7BA1
    sp <- suppressWarnings(as.integer(tryCatch(suppressWarnings(
      readLines(file.path(boot, "pid"), warn = FALSE)[[1]]), error = function(e) "")))
    starting <- length(sp) == 1L && !is.na(sp) &&
      isTRUE(tryCatch(ps::ps_is_running(ps::ps_handle(sp)), error = function(e) FALSE))
    if (!starting) unlink(boot, recursive = TRUE, force = TRUE)
  }
  proc <- NULL
  if (!dir.exists(boot) && dir.create(boot, showWarnings = FALSE)) {
    writeLines(as.character(Sys.getpid()), file.path(boot, "pid"))
    proc <- tryCatch(.dairh_rsess_boot(dir), error = function(e) NULL)
    if (is.null(proc)) unlink(boot, recursive = TRUE, force = TRUE)
  }
  t0 <- Sys.time()
  repeat {
    if (.dairh_rsess_alive(dir)) return(TRUE)
    if (!is.null(proc) && !proc$is_alive()) {
      unlink(boot, recursive = TRUE, force = TRUE)
      return(FALSE)
    }
    if (as.numeric(difftime(Sys.time(), t0, units = "secs")) >= boot_timeout) {
      return(FALSE)
    }
    Sys.sleep(0.05)
  }
}

# \u53D6\u4F5C\u4E1A\u53F7\uFF1A<n>.claim \u76EE\u5F55\u521B\u5EFA\u6210\u529F\u5373\u5360\u6709\u8BE5\u53F7\uFF08\u591A\u5BA2\u6237\u7AEF\u5E76\u53D1\u4E5F\u4E0D\u4F1A\u649E\u53F7\uFF09\u3002
.dairh_rsess_claim <- function(dir) {
  repeat {
    used <- list.files(dir, pattern = "^[0-9]+[.](claim|job|out|running)$")
    nums <- suppressWarnings(as.integer(sub("[.].*$", "", used)))
    n <- if (length(nums)) max(nums[!is.na(nums)] %||% 0L) + 1L else 1L
    if (dir.create(file.path(dir, paste0(n, ".claim")))) return(n)
    Sys.sleep(0.01)
  }
}

# \u6740\u6389 worker \u5E76\u64A4\u76EE\u5F55\uFF08reset / \u770B\u95E8\u72D7\u8D85\u65F6 / \u4F1A\u8BDD\u6536\u5C3E\u5171\u7528\uFF09\u3002
.dairh_rsess_kill <- function(dir) {
  pid_file <- file.path(dir, "pid")
  pid <- NA_integer_
  if (file.exists(pid_file)) {
    line <- tryCatch(suppressWarnings(readLines(pid_file, warn = FALSE)[[1]]),
      error = function(e) "")
    pid <- suppressWarnings(as.integer(strsplit(trimws(line), " +")[[1]][[1]]))
    if (length(pid) == 1L && !is.na(pid) && pid > 0) {
      tryCatch(tools::pskill(pid), error = function(e) NULL)
    }
  }
  procs <- .dairh_harness_env$rsess_procs
  if (!is.null(procs) && is.environment(procs) &&
      exists(dir, envir = procs, inherits = FALSE)) {
    tryCatch(procs[[dir]]$kill(), error = function(e) NULL)
    rm(list = dir, envir = procs)
  }
  # \u7B49\u8FDB\u7A0B\u771F\u7684\u9000\u51FA\u518D\u64A4\u76EE\u5F55\uFF1A\u5220\u9664\u6302\u8D77\u4E2D\u7684\u6587\u4EF6\u6253\u4E0D\u5F00\uFF0C\u4F1A\u5728 Windows \u4E0A\u7559\u4E0B\u534A\u622A\u76EE\u5F55
  if (length(pid) == 1L && !is.na(pid)) {
    for (i in seq_len(60L)) {
      running <- tryCatch(ps::ps_is_running(ps::ps_handle(pid)),
        error = function(e) FALSE)
      if (!isTRUE(running)) break
      Sys.sleep(0.05)
    }
  }
  # \u8FDB\u7A0B\u9000\u51FA\u6709\u5EF6\u8FDF\uFF0CWindows \u4E0A\u88AB\u5360\u7528\u7684\u6587\u4EF6\u5220\u4E0D\u6389\uFF1A\u591A\u8BD5\u51E0\u8F6E
  for (i in seq_len(20L)) {
    unlink(dir, recursive = TRUE, force = TRUE)
    if (!dir.exists(dir)) break
    Sys.sleep(0.05)
  }
  invisible(!dir.exists(dir))
}

# \u672C\u8FDB\u7A0B\u542F\u52A8\u8FC7\u7684\u5168\u90E8\u5E38\u9A7B worker \u6536\u5C3E\uFF08\u5B50\u4EE3\u7406\u9000\u51FA / \u6D4B\u8BD5\u6E05\u7406\uFF09\u3002
.dairh_rsess_stop_all <- function() {
  procs <- .dairh_harness_env$rsess_procs
  if (is.null(procs) || !is.environment(procs)) return(invisible(NULL))
  for (d in ls(procs, all.names = TRUE)) .dairh_rsess_kill(d)
  invisible(NULL)
}

# \u63D0\u4EA4\u4E00\u6BB5\u4EE3\u7801\u5E76\u7B49\u7ED3\u679C\u3002\u8FD4\u56DE .dairh_r_eval \u7684\u7ED3\u6784\uFF08n_objects/n_calls \u7531 worker \u8865\uFF09\u3002
.dairh_rsess_run <- function(dir, code, timeout, reset = FALSE,
                             cancel_file = NULL) {
  if (reset) .dairh_rsess_kill(dir)
  if (!isTRUE(.dairh_rsess_ensure(dir))) {
    return(list(status = "crash",
      message = "\u5E38\u9A7B R \u4F1A\u8BDD\u542F\u52A8\u5931\u8D25\uFF08\u5B50\u8FDB\u7A0B\u672A\u5C31\u7EEA\uFF09"))
  }
  n <- .dairh_rsess_claim(dir)
  job_file <- file.path(dir, paste0(n, ".job"))
  out_file <- file.path(dir, paste0(n, ".out"))
  tmp <- paste0(job_file, ".tmp-", Sys.getpid())
  saveRDS(list(code = paste(as.character(code), collapse = "\n"), timeout = timeout), tmp)
  if (!isTRUE(file.rename(tmp, job_file))) {
    unlink(tmp, force = TRUE)
    return(list(status = "crash", message = "\u4F5C\u4E1A\u63D0\u4EA4\u5931\u8D25\uFF08\u4F1A\u8BDD\u76EE\u5F55\u4E0D\u53EF\u5199\uFF09"))
  }
  t0 <- Sys.time()
  # \u770B\u95E8\u72D7 = \u4EE3\u7801\u8D85\u65F6 + 5 \u79D2\u542F\u52A8\u4F59\u91CF\uFF1BR \u5C42\u8D85\u65F6\u7531 worker \u7684 setTimeLimit \u5148\u62A5
  deadline <- t0 + as.numeric(timeout) + 5
  res <- NULL
  repeat {
    if (file.exists(out_file)) {
      res <- tryCatch(readRDS(out_file), error = function(e) NULL)
      if (!is.null(res)) break
    }
    if (Sys.time() >= deadline) {
      .dairh_rsess_kill(dir)
      return(list(status = "timeout", message = sprintf(
        "\u4EE3\u7801\u6267\u884C\u8D85\u8FC7 %s \u79D2\u88AB\u7EC8\u6B62\uFF0C\u5E38\u9A7B R \u4F1A\u8BDD\u5DF2\u91CD\u7F6E", timeout)))
    }
    # 0.14 \u4E3B\u8F6E\u505C\u6B62\u7A7F\u900F\u957F\u6267\u884C\uFF1A\u653E\u5F03\u7B49\u5F85\u5E76\u91CD\u7F6E\u4F1A\u8BDD\uFF1B\u53D6\u6D88\u6587\u4EF6\u4E0D\u5728\u6B64\u6D88\u8D39\uFF0C
    # \u7559\u7ED9\u7EDF\u4E00\u7684 mark\uFF08\u7F6E\u6253\u65AD\u4F4D + trace\uFF09\uFF0C\u672C\u6B65\u7ED3\u679C\u4EE5 interrupt \u6536\u8D26\u3002
    if (!is.null(cancel_file) && file.exists(cancel_file)) {
      .dairh_rsess_kill(dir)
      return(list(status = "interrupt",
        message = "\u7528\u6237\u5DF2\u505C\u6B62\u672C\u8F6E\uFF1A\u4EE3\u7801\u6267\u884C\u88AB\u7EC8\u6B62\uFF0C\u5E38\u9A7B R \u4F1A\u8BDD\u5DF2\u91CD\u7F6E"))
    }
    if (!.dairh_rsess_alive(dir)) {
      Sys.sleep(0.2)
      res <- tryCatch(readRDS(out_file), error = function(e) NULL)
      break
    }
    Sys.sleep(0.05)
  }
  unlink(out_file, force = TRUE)
  unlink(job_file, force = TRUE)
  if (is.null(res)) {
    return(list(status = "crash", message = paste(
      "\u5E38\u9A7B R \u4F1A\u8BDD\u5728\u6267\u884C\u4E2D\u9000\u51FA\uFF08\u4EE3\u7801\u53EF\u80FD\u8BA9 R \u8FDB\u7A0B\u5D29\u6E83\uFF09\uFF0C\u4E0B\u6B21\u8C03\u7528\u4F1A\u91CD\u5EFA")))
  }
  res
}

# ---- \u5DE5\u5177\u5165\u53E3\uFF08tools_agent.R \u7684 run_r_code \u95ED\u5305\u53EA\u8C03\u8FD9\u91CC\uFF09--------------------------

.dai_run_r_code <- function(code, timeout_sec = 60, reset = FALSE,
                            state = NULL, cfg = NULL) {
  code <- paste(as.character(code), collapse = "\n")
  if (!nzchar(code)) return("FAIL: code \u4E0D\u80FD\u4E3A\u7A7A\u3002")
  to <- suppressWarnings(as.numeric(timeout_sec %||% 60))
  if (is.na(to)) to <- 60
  to <- min(max(to, 5), 600)
  persistent <- .dairh_run_r_persistent(state, cfg)
  reset <- persistent && isTRUE(reset)
  dir <- if (persistent) {
    as.character(state$rsess %||% .dairh_rsess_dir(sprintf("main-%d", Sys.getpid())))
  } else {
    NULL
  }
  res <- if (persistent) {
    .dairh_rsess_run(dir, code, to, reset = reset,
      cancel_file = .dairh_main_cancel_file(state))
  } else {
    .dairh_run_r_once(code, to)
  }
  # 0.14 \u5E38\u9A7B\u4F1A\u8BDD\u88AB\u4E3B\u8F6E\u505C\u6B62\u6536\u624B\uFF1A\u5728\u8FD9\u91CC\u7EDF\u4E00\u7F6E\u6253\u65AD\u4F4D\uFF08\u4E00\u6B21\u6027\u8DEF\u5F84\u963B\u585E\u4E0D\u53EF
  # \u6253\u65AD\uFF0C\u5176\u53D6\u6D88\u6587\u4EF6\u4ECD\u7531\u4E0B\u4E00\u8DF3\u68C0\u67E5\u70B9\u515C\u5E95\uFF09
  if (identical(res$status, "interrupt")) {
    .dairh_main_interrupt_mark(state, source = "relay")
  }
  .dairh_r_format(res, persistent = persistent, reset = reset)
}
