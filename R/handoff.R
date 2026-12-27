# DaiRH \u7ED3\u6784\u5316\u4EA4\u63A5\u534F\u8BAE\uFF08handoff\uFF0C0.11 L2\uFF09------------------------------------------
# task book\uFF08\u4E3B \u2192 \u5B50\uFF0C\u4E3B\u4EE3\u7406\u62C6\u4EFB\u52A1\u540E\u586B\uFF09\u4E0E report\uFF08\u5B50 \u2192 \u4E3B\uFF0C\u5E72\u5B8C\u843D\u76D8\uFF09\u53CC schema\uFF1B
# \u661F\u578B\u62D3\u6251\uFF1A\u5B50\u4EE3\u7406\u4E4B\u95F4\u4E0D\u76F4\u8FDE\uFF08\u4E3B\u4EE3\u7406\u4E2D\u8F6C\uFF09\u3002report \u7531 harness \u4ECE\u6267\u884C\u4E8B\u5B9E +
# \u5B50\u6700\u7EC8\u6587\u672C\u7EC4\u88C5\u2014\u2014\u4E0D\u8981\u6C42\u5B50\u4EE3\u7406\u8F93\u51FA JSON\uFF08\u514D\u63D0\u793A\u8BCD\u8106\u5F31\u6027\uFF09\uFF1Bnext_steps \u5B57\u6BB5
# v1 \u5C31\u4F4D\u3001\u6052\u7A7A\uFF08v2 \u518D\u586B\uFF09\u3002\u843D\u76D8\uFF1A\u4F1A\u8BDD\u7EA7 handoff \u76EE\u5F55\uFF0CJSON \u5355\u6587\u4EF6\uFF1B
# \u5B50\u4EE3\u7406\u5206\u8D26\u89C1 changes \u5B50\u6587\u4EF6\uFF08\u5FBD\u7AE0/\u5F39\u7A97\u6309 token \u524D\u7F00 glob \u5408\u5E76\u8BA1\u6570\uFF09\u3002

# ---- task book ---------------------------------------------------------------
# \u6784\u9020\uFF1Aid \u4EC5 [A-Za-z0-9-]\uFF08\u6587\u4EF6\u540D\u5B89\u5168\uFF09\uFF1Bobjective \u5FC5\u586B\u975E\u7A7A\u3002
.dairh_taskbook_new <- function(id, objective, context = "", constraints = "",
                                deliverable = "") {
  id <- as.character(id %||% "")
  if (!grepl("^[A-Za-z0-9-]+$", id)) {
    stop("taskbook id \u4E0D\u5408\u6CD5\uFF08\u4EC5 [A-Za-z0-9-]\uFF09", call. = FALSE)
  }
  obj <- trimws(paste(as.character(objective %||% ""), collapse = "\n"))
  if (!nzchar(obj)) stop("taskbook objective \u4E0D\u80FD\u4E3A\u7A7A", call. = FALSE)
  list(
    id = id,
    objective = obj,
    context = trimws(paste(as.character(context %||% ""), collapse = "\n")),
    constraints = trimws(paste(as.character(constraints %||% ""), collapse = "\n")),
    deliverable = trimws(paste(as.character(deliverable %||% ""), collapse = "\n")),
    ts = format(Sys.time(), "%Y-%m-%d %H:%M:%OS3")
  )
}

# \u5B50\u4EE3\u7406\u8BFB\u7684\u5DE5\u5355\u6587\u672C\uFF08\u7ED3\u6784\u5316 task book \u8FDB prompt\uFF09\u3002
.dairh_taskbook_format <- function(tb) {
  paste(c(
    sprintf("[\u4EFB\u52A1\u5DE5\u5355 %s]", tb$id),
    sprintf("\u76EE\u6807\uFF1A%s", tb$objective),
    if (nzchar(tb$context)) paste0("\u80CC\u666F\uFF1A\n", tb$context),
    if (nzchar(tb$constraints)) paste0("\u786C\u7EA6\u675F\uFF1A\n", tb$constraints),
    if (nzchar(tb$deliverable)) paste0("\u671F\u671B\u4EA7\u7269\uFF1A\n", tb$deliverable),
    "\u5B8C\u6210\u540E\u76F4\u63A5\u8F93\u51FA\u7ED3\u679C\u672C\u8EAB\uFF0C\u4E0D\u5BA2\u5957\u3002"
  ), collapse = "\n")
}

# ---- report ------------------------------------------------------------------
# \u7EC4\u88C5\u4E3B\uFF1Aharness \u4ECE\u6267\u884C\u4E8B\u5B9E\uFF08status/\u6B65\u6570/\u65F6\u957F/artifacts\uFF09+ \u5B50\u6700\u7EC8\u6587\u672C
# \uFF08findings\uFF09\u7EC4\u88C5\uFF1Bpartial = \u6536\u5C3E\u65F6 n_calls \u5DF2\u5230\u9884\u7B97\u3002
.dairh_report_new <- function(id, status = "done", findings = "", artifacts = NULL,
                              budget_used = 0L, budget = 0L, duration_s = 0) {
  id <- as.character(id %||% "")
  if (!grepl("^[A-Za-z0-9-]+$", id)) stop("report id \u4E0D\u5408\u6CD5", call. = FALSE)
  if (!status %in% c("done", "partial", "failed")) status <- "failed"
  list(
    id = id,
    status = status,
    findings = .dai_clip(trimws(paste(as.character(findings %||% ""),
      collapse = "\n")), 4000),
    artifacts = as.character(artifacts %||% character(0)),
    budget_used = as.integer(budget_used %||% 0L),
    budget = as.integer(budget %||% 0L),
    duration_s = round(as.numeric(duration_s %||% 0), 3),
    next_steps = "",
    ts = format(Sys.time(), "%Y-%m-%d %H:%M:%OS3")
  )
}

# \u7ED9\u4E3B\u6A21\u578B\u7684\u7ED3\u6784\u5316\u62A5\u544A\u5757\uFF08\u5DE5\u5177\u7ED3\u679C\u6587\u672C\uFF09\u3002
.dairh_report_format <- function(rep) {
  st <- switch(rep$status, done = "\u5B8C\u6210", partial = "\u90E8\u5206\u5B8C\u6210", "\u5931\u8D25")
  steps <- if (rep$budget > 0L) sprintf("%d/%d", rep$budget_used, rep$budget) else
    as.character(rep$budget_used)
  art <- if (length(rep$artifacts)) {
    paste0("  - ", utils::head(rep$artifacts, 12L), collapse = "\n")
  } else {
    "  - \uFF08\u65E0\u6587\u4EF6\u53D8\u66F4\uFF09"
  }
  paste0(
    sprintf("[\u5B50\u4EE3\u7406\u62A5\u544A %s] \u72B6\u6001=%s | \u7528\u65F6 %s \u79D2 | \u6B65\u6570 %s",
      rep$id, st, rep$duration_s, steps), "\n",
    "\u4EA7\u7269\uFF1A\n", art, "\n",
    "\u7ED3\u8BBA\uFF1A\n", rep$findings
  )
}

# artifacts\uFF1A\u4ECE\u5B50\u4F1A\u8BDD\u7A97\u53E3\u7684 changes \u6587\u4EF6\u63D0\u6761\u76EE\u6458\u8981\uFF08\u5DE5\u5177 \u8DEF\u5F84\uFF08\u52A8\u4F5C +N/-M \u884C\uFF09\uFF09\u3002
# since\uFF1A\u6BCF\u6587\u4EF6\u5934\u90E8\u8DF3\u8FC7\u7684\u65E7\u6761\u6570\uFF08\u6807\u91CF\u6216\u4E0E files \u7B49\u957F\u5411\u91CF\uFF09\u2014\u2014\u5355\u4EFB\u52A1
# \u8DEF\u5F84\u53EA\u53D6\u672C\u6B21\u6267\u884C\u7A97\u53E3\u7684\u65B0\u589E\u6761\u76EE\uFF0Cswarm \u5B50\u6587\u4EF6\u672C\u5C31\u5168\u65B0\uFF08since=0\uFF09\u3002
.dairh_artifacts_from_changes <- function(files, limit = 20L, since = 0L) {
  files <- as.character(files %||% character(0))
  if (length(since) != length(files)) since <- rep(as.integer(since %||% 0L), length(files))
  out <- character(0)
  for (i in seq_along(files)) {
    lines <- tryCatch(suppressWarnings(readLines(files[[i]], warn = FALSE)),
      error = function(e) character(0))
    # \u6CE8\uFF1Atail(x, -0) \u5728 R \u91CC\u8FD4\u56DE\u7A7A\uFF08\u4E0D\u662F\u5168\u90E8\uFF09\u2014\u2014since=0 \u5FC5\u987B\u5355\u72EC\u8D70\u5168\u91CF
    lines <- if (since[[i]] > 0L) {
      if (length(lines) > since[[i]]) {
        utils::tail(lines, -as.integer(since[[i]]))
      } else {
        character(0)
      }
    } else {
      lines
    }
    for (l in lines) {
      j <- tryCatch(jsonlite::fromJSON(l, simplifyVector = TRUE),
        error = function(e) NULL)
      if (is.null(j) || is.null(j$tool)) next
      out <- c(out, sprintf("%s %s\uFF08%s +%0.f/-%0.f \u884C\uFF09",
        j$tool, j$path, j$action %||% "", j$adds %||% 0, j$dels %||% 0))
    }
  }
  out <- unique(out)
  if (length(out) > limit) out <- c(out[seq_len(limit)], "...")
  out
}

# ---- \u843D\u76D8 ----------------------------------------------------------------
.dairh_handoff_dir_default <- function() {
  file.path(tempdir(), sprintf("dairh-handoff-%s-%d",
    format(Sys.time(), "%Y%m%d%H%M%S"), Sys.getpid()))
}

.dairh_handoff_write <- function(dir, kind, id, obj) {
  if (!dir.exists(dir)) {
    dir.create(dir, recursive = TRUE, showWarnings = FALSE)
  }
  line <- jsonlite::toJSON(obj, auto_unbox = TRUE, null = "null")
  con <- tryCatch(
    file(file.path(dir, paste0(id, ".", kind, ".json")), open = "wb"),
    error = function(e) NULL
  )
  if (is.null(con)) return(invisible(FALSE))
  writeBin(charToRaw(enc2utf8(paste0(line, "\n"))), con)
  close(con)
  invisible(TRUE)
}

.dairh_handoff_read <- function(dir, kind, id) {
  tryCatch(
    jsonlite::fromJSON(file.path(dir, paste0(id, ".", kind, ".json")),
      simplifyVector = TRUE),
    error = function(e) NULL
  )
}

# 0.13 \u64A4\u4E00\u4EFD\u4EA4\u63A5\u6587\u4EF6\uFF08\u77AC\u65F6\u9519\u8BEF\u91CD\u8BD5\u524D\u5220\u65E7\u62A5\u544A\u7528\uFF09\uFF1A\u6587\u4EF6\u540D\u7684\u62FC\u6CD5\u53EA\u5728\u8FD9\u91CC\u6709\u3002
.dairh_handoff_unlink <- function(dir, kind, id) {
  f <- file.path(dir, paste0(id, ".", kind, ".json"))
  if (!file.exists(f)) return(invisible(FALSE))
  invisible(isTRUE(unlink(f, force = TRUE) == 0))
}

# \u6BCF\u5B50\u4EE3\u7406\u8FDB\u5EA6\u6587\u4EF6\uFF1A\u6574\u6587\u4EF6\u8986\u5199\uFF08\u5355\u884C JSON\uFF09\uFF0C\u5DE5\u5177\u6BCF\u6B65\u8C03\u7528\u65F6\u5237\u65B0\u3002
# \u76EE\u5F55\u4E0D\u5B58\u5728\u65F6\u5C31\u5730\u5EFA\uFF08\u5B50\u8FDB\u7A0B\u9996\u5199\u65E9\u4E8E\u9996\u4EFD\u62A5\u544A\uFF0C\u4E0D\u80FD\u9760\u62A5\u544A\u5199\u5165\u5EFA\u76EE\u5F55\uFF09\u3002
.dairh_progress_write <- function(file, status = "running", n_calls = 0L,
                                  budget = 0L, tool = "") {
  d <- dirname(file)
  if (!dir.exists(d)) dir.create(d, recursive = TRUE, showWarnings = FALSE)
  line <- jsonlite::toJSON(list(
    status = status,
    n_calls = as.integer(n_calls %||% 0L),
    budget = as.integer(budget %||% 0L),
    tool = .dai_clip(tool, 60),
    ts = format(Sys.time(), "%H:%M:%OS2")
  ), auto_unbox = TRUE, null = "null")
  con <- tryCatch(file(file, open = "wb"), error = function(e) NULL)
  if (is.null(con)) return(invisible(FALSE))
  writeBin(charToRaw(enc2utf8(line)), con)
  close(con)
  invisible(TRUE)
}

.dairh_progress_read <- function(file) {
  tryCatch(jsonlite::fromJSON(file, simplifyVector = TRUE), error = function(e) NULL)
}

# \u4F1A\u8BDD\u5185\u5168\u90E8 changes \u6587\u4EF6\uFF08\u4E3B\u8D26\u672C + \u5404\u5B50\u5206\u8D26\uFF09\uFF1Btoken \u4E3A\u5341\u516D\u8FDB\u4E32\uFF0C
# \u62FC\u6B63\u5219\u524D\u7F00\u5B89\u5168\u3002\u5FBD\u7AE0/\u5F39\u7A97/CLI /changes \u5408\u5E76\u8BA1\u6570\u7528\u3002
.dairh_changes_files_for_token <- function(token) {
  if (!nzchar(as.character(token %||% ""))) return(character(0))
  list.files(tempdir(),
    pattern = paste0("^dairh-changes-", token, ".*\\.jsonl$"), full.names = TRUE)
}

.dairh_changes_count <- function(files) {
  n <- 0L
  for (f in as.character(files %||% character(0))) {
    n <- n + length(tryCatch(suppressWarnings(readLines(f, warn = FALSE)),
      error = function(e) character(0)))
  }
  n
}
