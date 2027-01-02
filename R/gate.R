# DaiRH \u6279\u51C6\u95E8\uFF08approval gate\uFF09----------------------------------------------
# \u6CBB\u7406\u5149\u8C31\u4E2D\u95F4\u6863\uFF1A\u6784\u5EFA\uFF08\u5168\u4FE1\u4EFB\uFF09\u21C4 \u6279\u51C6\uFF08\u9010\u6B21/\u4F1A\u8BDD\u7EA7\u653E\u884C\uFF09\u21C4 \u8BA1\u5212\uFF08\u7269\u7406\u88C1\u526A\uFF09\u3002
# \u53D8\u66F4\u7C7B\u5DE5\u5177\uFF08\u9ED8\u8BA4 create_file/edit_file/run_r_code\uFF0Cconfirm_tools \u53EF\u914D\uFF09\u5728\u9884\u94A9\u5B50\u653E\u884C\u540E\u3001
# \u6267\u884C\u524D\u6302\u95F8\uFF1A\u7B49\u7528\u6237\u51B3\u5B9A\uFF0C\u8D85\u65F6\u81EA\u52A8\u62D2\u7EDD\uFF08\u5411\u5B89\u5168\u4FA7\u5931\u8D25\uFF09\u3002
# \u4E24\u4E2A\u5185\u7F6E\u540E\u7AEF + \u4E00\u4E2A\u6CE8\u5165\u70B9\uFF1A
#   - \u9762\u677F\uFF08mode="panel"\uFF09\uFF1A\u5DE5\u5177\u5FAA\u73AF\u540C\u6B65\u8DD1\u5728 Shiny \u4E3B\u7EBF\u7A0B\uFF08busy \u671F\u95F4\u8F93\u5165\u51BB\u7ED3\uFF0C
#     0.14 \u8D77\u53EF\u7ECF\u4E2D\u7EE7\u63D2\u8BDD/\u6253\u65AD\uFF09\uFF0C\u6279\u51C6\u5361\u7531 sendCustomMessage \u6CE8\u5165\u3001\u51B3\u7B56\u8D70
#     \u6587\u4EF6\u534F\u8BAE + \u72EC\u7ACB\u4E2D\u7EE7\u5B50\u8FDB\u7A0B\uFF08<dir>/<id>.request.json \u2192 .decision\uFF09\uFF1B
#     \u4F1A\u8BDD\u7EA7\u653E\u884C\u540D\u5355\u5B58\u9762\u677F\u4E3B\u7EBF\u7A0B\uFF08\u547D\u4E2D\u5219\u4E0D\u51FA\u5361\u3001\u76F4\u63A5\u5199\u51B3\u5B9A\uFF09\u3002
#   - \u63A7\u5236\u53F0\uFF08mode="cli"\uFF09\uFF1A\u5DE5\u5177\u5FAA\u73AF\u5728\u4E3B\u4F1A\u8BDD\uFF0C\u7EC8\u7AEF y/n/a \u63D0\u793A\uFF1B\u540D\u5355\u5B58 harness env\u3002
#     \u975E\u4EA4\u4E92\u4F1A\u8BDD\u81EA\u52A8\u62D2\u7EDD\uFF08\u9632\u6302\u8D77\uFF09\u3002
#   - gate$ask_fn\uFF1A\u53EF\u6CE8\u5165\u7684\u81EA\u5B9A\u4E49\u540E\u7AEF\uFF08tools_profile \u53EF\u7528\uFF0C\u6D4B\u8BD5 stub \u4EA6\u8D70\u6B64\u8DEF\uFF09\uFF1B
#     \u7B7E\u540D function(tool, args, gate) \u2192 "allow"/"deny"/"timeout"\u3002

# confirm \u5F52\u4E00\u5316\uFF1A\u53EA\u8BA4 on/off\uFF1B\u7A7A/\u4E71\u503C\u56DE\u843D off\uFF08\u9ED8\u8BA4\u5168\u4FE1\u4EFB\uFF0C\u884C\u4E3A\u4E0D\u53D8\uFF09
.dairh_norm_confirm <- function(v) {
  x <- tolower(trimws(as.character(v %||% "off")[[1]]))
  if (!length(x) || is.na(x) || !nzchar(x)) x <- "off"
  if (identical(x, "on")) return("on")
  "off"
}

# confirm_tools \u89E3\u6790\uFF1A\u9017\u53F7\u5206\u9694\uFF0C\u53BB\u7A7A\u767D\u53BB\u91CD\uFF1B\u53EF\u542B\u81EA\u5B9A\u4E49\u5DE5\u5177\u540D
.dairh_gate_tools <- function(v) {
  s <- paste(as.character(v %||% ""), collapse = ",")
  parts <- trimws(strsplit(s, ",", fixed = TRUE)[[1]])
  unique(parts[nzchar(parts)])
}

# \u8D85\u65F6\u79D2\u6570\uFF08\u5B88\u95E8\u7B49\u5F85\u4E0A\u9650\uFF09\uFF1B0 = \u4E0D\u7B49\uFF08\u76F8\u5F53\u4E8E\u76F4\u63A5\u62D2\u7EDD\uFF09\uFF0C\u8D1F/\u975E\u6570\u56DE 120
.dairh_gate_timeout <- function(cfg = list()) {
  t <- suppressWarnings(as.numeric(cfg$confirm_timeout %||% 120))
  if (length(t) != 1L || is.na(t) || t < 0) t <- 120
  t
}

# agent \u6784\u9020\u65F6\u6309\u914D\u7F6E\u9884\u70D8 gate\uFF08\u9ED8\u8BA4 cli \u6A21\uFF1B\u9762\u677F\u542F\u52A8\u540E\u6574\u4F53\u8986\u76D6\u4E3A panel \u6A21\uFF09\uFF1B
# confirm \u5173\u65F6\u8FD4 NULL\uFF08\u5168\u4FE1\u4EFB\uFF0C\u884C\u4E3A\u4E0E\u5386\u53F2\u7248\u672C\u4E00\u81F4\uFF09
.dairh_gate_from_cfg <- function(cfg = dairh_config_get()) {
  if (!identical(.dairh_norm_confirm(cfg$confirm), "on")) return(NULL)
  list(
    mode = "cli",
    timeout = .dairh_gate_timeout(cfg),
    tools = .dairh_gate_tools(cfg$confirm_tools)
  )
}

# \u9762\u677F\u4E3B\u7EBF\u7A0B\u4FA7\u7684 gate \u914D\u7F6E\uFF08\u76D6\u5230 state$gate \u4E0A\uFF1B\u5DE5\u5177\u5FAA\u73AF\u4F1A\u968F state \u5E8F\u5217\u5316\u5E26\u5165 worker\uFF09
.dairh_gate_panel_cfg <- function(cfg, dir) {
  if (!identical(.dairh_norm_confirm(cfg$confirm), "on")) return(NULL)
  list(
    mode = "panel",
    dir = dir,
    timeout = .dairh_gate_timeout(cfg),
    tools = .dairh_gate_tools(cfg$confirm_tools)
  )
}

# \u8BF7\u6C42\u6458\u8981\uFF08\u5361\u9762\u4E0E CLI \u63D0\u793A\u7528\uFF09\uFF1A\u6587\u4EF6\u7C7B\u5DE5\u5177\u663E\u793A\u8DEF\u5F84+\u589E\u5220\u884C\u6570
# \uFF08\u6279\u51C6\u524D\u5C31\u80FD\u770B\u5230\u6539\u52A8\u6982\u8981\uFF0C0.10\uFF09\uFF0C\u5176\u5B83\u5DE5\u5177\u56DE\u843D args json \u622A\u65AD\u3002
.dairh_gate_summary <- function(args, tool = "") {
  path <- tryCatch(as.character(args$path %||% ""), error = function(e) "")
  if (identical(tool, "create_file") && nzchar(path)) {
    n <- tryCatch(
      length(strsplit(paste(as.character(args$content %||% ""), collapse = "\n"),
        "\n", fixed = TRUE)[[1]]),
      error = function(e) 0L
    )
    head_txt <- paste(as.character(args$content %||% ""), collapse = "\n")
    return(.dai_clip(enc2utf8(paste0(path, "\uFF08\u65B0\u5EFA/\u8986\u76D6\uFF0C+", n, " \u884C\uFF09", head_txt)), 200))
  }
  if (identical(tool, "edit_file") && nzchar(path)) {
    no <- tryCatch(
      length(strsplit(paste(as.character(args$old_string %||% ""), collapse = "\n"),
        "\n", fixed = TRUE)[[1]]),
      error = function(e) 0L
    )
    nn <- tryCatch(
      length(strsplit(paste(as.character(args$new_string %||% ""), collapse = "\n"),
        "\n", fixed = TRUE)[[1]]),
      error = function(e) 0L
    )
    return(.dai_clip(enc2utf8(paste0(path, "\uFF08\u7F16\u8F91\uFF0C-", no, "/+", nn, " \u884C\uFF09",
      "\u65E7\uFF1A", as.character(args$old_string %||% ""),
      " \u2192 \u65B0\uFF1A", as.character(args$new_string %||% ""))), 200))
  }
  s <- tryCatch(
    paste(jsonlite::toJSON(args, auto_unbox = TRUE, null = "null"), collapse = ""),
    error = function(e) ""
  )
  .dai_clip(enc2utf8(s), 160)
}

# \u9762\u677F\u5361\u7247\u53EF\u89C1\u533A\uFF080.11 \u7626\u8EAB\u7248\uFF09\uFF1A\u53EA\u62A5\u6587\u4EF6\u540D+\u884C\u6570\uFF0C\u53D8\u66F4\u5185\u5BB9\u85CF\u8FDB\u6298\u53E0\u5757\u2014\u2014
# \u65E7\u7248\u53EF\u89C1\u533A\u5E26\u201C\u65E7\uFF1A\u2026 \u2192 \u65B0\uFF1A\u2026\u201D\u622A\u56FE\u88C1\u5207\uFF0C\u5B9E\u6D4B\u53C8\u6324\u53C8\u4E11\uFF1B\u7EC8\u7AEF CLI \u4ECD\u7528 _summary \u5BCC\u7248
.dairh_gate_brief <- function(args, tool = "") {
  path <- tryCatch(as.character(args$path %||% ""), error = function(e) "")
  if (identical(tool, "create_file") && nzchar(path)) {
    n <- tryCatch(
      length(strsplit(paste(as.character(args$content %||% ""), collapse = "\n"),
        "\n", fixed = TRUE)[[1]]),
      error = function(e) 0L
    )
    return(paste0(path, "\uFF08\u65B0\u5EFA/\u8986\u76D6\uFF0C+", n, " \u884C\uFF09"))
  }
  if (identical(tool, "edit_file") && nzchar(path)) {
    no <- tryCatch(
      length(strsplit(paste(as.character(args$old_string %||% ""), collapse = "\n"),
        "\n", fixed = TRUE)[[1]]),
      error = function(e) 0L
    )
    nn <- tryCatch(
      length(strsplit(paste(as.character(args$new_string %||% ""), collapse = "\n"),
        "\n", fixed = TRUE)[[1]]),
      error = function(e) 0L
    )
    return(paste0(path, "\uFF08\u7F16\u8F91\uFF0C-", no, "/+", nn, " \u884C\uFF09"))
  }
  if (identical(tool, "delete_file") && nzchar(path)) {
    n <- tryCatch(length(suppressWarnings(readLines(path, warn = FALSE,
      n = 5000L))), error = function(e) -1L)
    return(paste0(path, "\uFF08\u5220\u9664",
      if (n >= 0L) paste0("\uFF0C", n, " \u884C") else "", "\uFF09"))
  }
  if (identical(tool, "run_r_code")) {
    n <- tryCatch(
      length(strsplit(paste(as.character(args$code %||% ""), collapse = "\n"),
        "\n", fixed = TRUE)[[1]]),
      error = function(e) 0L
    )
    return(paste0("\u8FD0\u884C R \u4EE3\u7801\uFF08", n, " \u884C\uFF09"))
  }
  s <- tryCatch(
    paste(jsonlite::toJSON(args, auto_unbox = TRUE, null = "null"), collapse = ""),
    error = function(e) ""
  )
  .dai_clip(enc2utf8(s), 160)
}

# \u5361\u7247\u6298\u53E0\u5757\uFF080.11\uFF09\uFF1A\u539F\u751F <details>\uFF0C\u70B9\u5F00\u624D\u89C1\u5185\u5BB9\u2014\u2014\u4E0D\u4F9D\u8D56 shiny \u8F93\u5165\u961F\u5217
# \uFF08\u540C\u6B65\u5DE5\u5177\u5FAA\u73AF\u671F\u95F4 busyCount \u51BB\u7ED3\uFF0CJS \u4E8B\u4EF6\u5168\u6B7B\uFF0Cdetails \u662F\u6D4F\u89C8\u5668\u539F\u751F\u884C\u4E3A\uFF09\u3002
# \u5185\u5BB9\u5168\u90E8\u7ECF htmlEscape\uFF1B\u65E0\u53EF\u5C55\u5185\u5BB9\u8FD4\u56DE \"\"\uFF08\u5361\u7247\u4E0D\u653E\u7A7A\u6298\u53E0\u5757\uFF09\u3002
.dairh_gate_detail <- function(args, tool = "") {
  esc <- function(x) htmltools::htmlEscape(enc2utf8(paste(x, collapse = "\n")))
  pre <- function(body, label) {
    if (!nzchar(body)) return("")
    paste0(
      "<details style='margin:5px 0 2px 0;'>",
      "<summary style='cursor:pointer;font-size:12px;color:#1a6faa;'>",
      label, "</summary>",
      "<pre style='margin:4px 0 0 0;padding:6px;background:#f6f8fa;",
      "border-radius:6px;font-size:12px;white-space:pre-wrap;",
      "word-break:break-all;max-height:260px;overflow:auto;'>",
      body, "</pre></details>"
    )
  }
  if (identical(tool, "edit_file")) {
    old_l <- tryCatch(
      strsplit(paste(as.character(args$old_string %||% ""), collapse = "\n"),
        "\n", fixed = TRUE)[[1]], error = function(e) character(0))
    new_l <- tryCatch(
      strsplit(paste(as.character(args$new_string %||% ""), collapse = "\n"),
        "\n", fixed = TRUE)[[1]], error = function(e) character(0))
    d <- tryCatch(.dai_diff_excerpt(old_l, new_l), error = function(e) character(0))
    return(pre(esc(d), "\u67E5\u770B\u53D8\u66F4"))
  }
  if (identical(tool, "create_file")) {
    lines <- tryCatch(
      strsplit(paste(as.character(args$content %||% ""), collapse = "\n"),
        "\n", fixed = TRUE)[[1]], error = function(e) character(0))
    if (length(lines) > 40L) {
      lines <- c(lines[seq_len(40L)],
        paste0("\u2026\uFF08\u5171 ", length(lines), " \u884C\uFF0C\u5DF2\u622A\u65AD\uFF09"))
    }
    return(pre(esc(lines), "\u67E5\u770B\u5C06\u5199\u5165\u7684\u5185\u5BB9"))
  }
  if (identical(tool, "delete_file")) {
    path <- tryCatch(as.character(args$path %||% ""), error = function(e) "")
    if (!nzchar(path)) return("")
    lines <- tryCatch(suppressWarnings(readLines(path, warn = FALSE,
      n = 10L)), error = function(e) character(0))
    if (!length(lines)) return("")
    if (length(lines) == 10L) {
      lines <- c(lines, "\u2026\uFF08\u4EC5\u5F00\u5934 10 \u884C\uFF09")
    }
    return(pre(esc(lines), "\u67E5\u770B\u5C06\u5220\u9664\u7684\u6587\u4EF6\u5F00\u5934"))
  }
  if (identical(tool, "run_r_code")) {
    lines <- tryCatch(
      strsplit(paste(as.character(args$code %||% ""), collapse = "\n"),
        "\n", fixed = TRUE)[[1]], error = function(e) character(0))
    if (length(lines) > 60L) {
      lines <- c(lines[seq_len(60L)],
        paste0("\u2026\uFF08\u5171 ", length(lines), " \u884C\uFF0C\u5DF2\u622A\u65AD\uFF09"))
    }
    return(pre(esc(lines), "\u67E5\u770B\u5B8C\u6574\u4EE3\u7801"))
  }
  ""
}

# ---- \u9762\u677F\u540E\u7AEF\uFF08\u6587\u4EF6\u534F\u8BAE\uFF09------------------------------------------------

# \u843D\u4E00\u4E2A\u6279\u51C6\u8BF7\u6C42\u6587\u4EF6\uFF0C\u8FD4\u56DE\u4F1A\u8BDD\u5185\u552F\u4E00 id\uFF08\u4EC5 [A-Za-z0-9-]\uFF0C\u9009\u62E9\u5668/\u6587\u4EF6\u540D\u4E24\u5B89\u5168\uFF09
.dairh_gate_panel_request <- function(dir, tool, agent, summary = "",
                                      brief = "", detail = "") {
  id <- sprintf(
    "g%d-%s",
    as.integer(Sys.time()),
    paste0(sprintf("%04x", sample.int(65535, 4L)), collapse = "")
  )
  body <- jsonlite::toJSON(list(
    id = id, tool = tool, agent = agent, summary = summary,
    # 0.11\uFF1Abrief=\u5361\u7247\u53EF\u89C1\u533A\uFF08\u6587\u4EF6\u540D+\u884C\u6570\uFF09\uFF0Cdetail=\u6298\u53E0\u5757 HTML
    # \uFF08\u6784\u5361\u65F6\u5DF2\u8F6C\u4E49\uFF0C\u843D\u76D8\u539F\u6837\u5B58\uFF09\uFF1B\u65E7 request.json \u65E0\u8FD9\u4E24\u5B57\u6BB5\u65F6
    # \u8BFB\u5230 NULL\uFF0C\u5361\u7247\u56DE\u843D summary
    brief = brief, detail = detail,
    pid = Sys.getpid(), # \u53D1\u8D77\u65B9 pid\uFF08\u5BF9\u8D26\u7528\uFF1A\u4E3B\u7EBF\u7A0B\u540C pid\uFF0Cworker \u4E3A\u5B50 pid\uFF09
    ts = format(Sys.time(), "%Y-%m-%d %H:%M:%OS3")
  ), auto_unbox = TRUE, null = "null")
  con <- file(file.path(dir, paste0(id, ".request.json")), open = "wb")
  on.exit(close(con), add = TRUE)
  writeBin(charToRaw(enc2utf8(paste0(body, "\n"))), con)
  id
}

# \u8F6E\u8BE2\u51B3\u5B9A\u6587\u4EF6\uFF1B\u5230\u671F\u4ECD\u65E0\u51B3\u5B9A \u2192 "timeout"\uFF08\u8C03\u7528\u65B9\u8D1F\u8D23\u81EA\u52A8\u62D2\u7EDD\u8BED\u4E49\uFF09\u3002
# \u5173\u952E\uFF1A\u7B49\u5F85\u4E0D\u80FD\u949F\u6B7B\u4E8B\u4EF6\u5FAA\u73AF\u2014\u2014\u5DE5\u5177\u5FAA\u73AF\u5B9E\u6D4B\u53EF\u80FD\u540C\u6B65\u8DD1\u5728 Shiny \u4E3B\u7EBF\u7A0B\uFF0C\u6545\u7528
# later::run_now \u624B\u52A8\u6CF5\u4E8B\u4EF6\uFF1A\u7B49\u5F85\u671F\u95F4\u626B\u63CF observer/\u6E32\u67D3/\u6309\u94AE\u70B9\u51FB\u7167\u5E38\u53D1\u751F\u3002
# \u5DE5\u5177\u771F\u5728 worker \u8FDB\u7A0B\u65F6\uFF0C\u6CF5\u4E8B\u4EF6\u53EA\u662F\u7A7A\u8F6C\uFF0C\u65E0\u526F\u4F5C\u7528\u3002
.dairh_gate_panel_wait <- function(dir, id, timeout, poll = 0.15) {
  dec <- file.path(dir, paste0(id, ".decision"))
  t0 <- Sys.time()
  out <- NA_character_
  repeat {
    if (file.exists(dec)) {
      out <- tryCatch(
        trimws(readLines(dec, warn = FALSE)[[1]]),
        error = function(e) NA_character_
      )
      # mid-write empty read: keep polling, never break on a partial file
      # (the writer's fopen->close window exposes a 0-byte decision)
      if (!is.na(out) && nzchar(out)) break
      out <- NA_character_
    }
    if (difftime(Sys.time(), t0, units = "secs") >= timeout) break
    tryCatch(later::run_now(poll), error = function(e) Sys.sleep(poll))
  }
  if (!length(out) || is.na(out) || !nzchar(out)) out <- "timeout"
  out
}

# ---- \u9762\u677F\u76F4\u8FDE\u6A21\u5F0F\uFF08\u5DE5\u5177\u5FAA\u73AF\u540C\u6B65\u8DD1\u5728 Shiny \u4E3B\u7EBF\u7A0B\u65F6\u7684\u552F\u4E00\u6D3B\u8DEF\uFF09--------
# \u5B9E\u6D4B\u57FA\u51C6\uFF08daiRH-outputs/tmp-e2e\uFF0Cshiny 1.14.0\uFF1B0.10 \u65F6\u4EE3 ExtendedTask \u7684
#   \u5B9E\u9A8C\u7ED3\u8BBA\u4ECD\u6210\u7ACB\uFF1A\u540C\u6B65\u5DE5\u5177\u5FAA\u73AF\u5360\u636E\u4E3B\u7EBF\u7A0B\uFF09\uFF1A
#   - shiny \u7684 invalidateLater \u56DE\u8C03\u4E0D\u5728\u5168\u5C40 later \u961F\u5217\u4E0A\uFF0Crun_now \u6CF5\u4E0D\u52A8\u5B83\u2014\u2014
#     \u56E0\u6B64 observer \u679C\u6784\uFF08\u626B\u63CF/\u6E32\u67D3/\u70B9\u51FB\uFF09\u5728\u540C\u6B65\u5DE5\u5177\u5FAA\u73AF\u91CC\u5168\u90E8\u9965\u6B7B\uFF0C
#     \u6279\u51C6\u5361\u6C38\u8FDC\u51FA\u4E0D\u6765\u3002
# \u76F4\u8FDE\u6A21\u5F0F\uFF1A\u7B49\u5F85\u5FAA\u73AF\u81EA\u5DF1\u626B\u63CF\u6587\u4EF6\u3001\u81EA\u5DF1\u6CE8\u5165\u5361\uFF08sendCustomMessage\uFF09\u3001
# \u81EA\u5DF1\u76F4\u8BFB session$input \u62FF\u70B9\u51FB\u3001\u81EA\u5DF1\u6CF5 httpuv/later I/O\u3002\u4E0D\u4F9D\u8D56\u4EFB\u4F55
# \u54CD\u5E94\u5F0F\u673A\u5236\uFF0C\u5BF9\u540C\u6B65/\u5F02\u6B65\u4E24\u79CD\u4E16\u754C\u90FD\u9C81\u68D2\u3002
# \u6CE8\u518C\u8868\uFF1Aharness env \u91CC\u6302\u9762\u677F\u4E3B\u7EBF\u7A0B\u7684 session/\u653E\u884C\u540D\u5355\uFF08\u4E0D\u8FDB state\uFF0C
# \u907F\u514D session \u88AB\u5E8F\u5217\u5316\u8FDB worker\uFF09\uFF1Bworker \u4FA7\u8BFB\u5230 NULL \u65F6\u56DE\u843D\u7EAF\u6587\u4EF6\u8F6E\u8BE2\u3002

# 0.14 \u5361\u7247\u901A\u9053\u6309\u4F1A\u8BDD\u5206\u8D26\uFF1Apanel_gate_ui \u662F\u201C\u6700\u540E\u8FDE\u63A5\u8005\u751F\u6548\u201D\u2014\u2014\u591A\u8FDE\u63A5
# \uFF08\u8BCA\u65AD\u63A5\u5165/\u7A97\u53E3\u91CD\u5F00\uFF09\u4F1A\u4E92\u76F8\u62A2\uFF1B\u53E6\u5916\u65E7\u4F1A\u8BDD\u7684 onStop \u82E5\u76F4\u63A5\u7F6E NULL\uFF0C
# \u65B0\u8FDE\u63A5\u521A\u6CE8\u518C\u7684\u901A\u9053\u4F1A\u88AB\u6574\u4E2A\u6E05\u7A7A\uFF08\u5B9E\u6D4B\uFF1A\u786E\u8BA4\u5361\u6536\u4E0D\u5230\u3001\u6A21\u578B\u62A5\u786E\u8BA4\u8D85\u65F6\uFF09\u3002
# \u8BFB\u53D6\u7EDF\u4E00\u8D70\u8FD9\u91CC\uFF1A\u4ECE\u95E8\u76EE\u5F55\u63D0\u51FA token\uFF0C\u53D6\u81EA\u5DF1\u4F1A\u8BDD\u7684\u5F15\u7528\uFF1B
# \u65E7\u5B57\u6BB5\u4F5C\u4E3A\u5355\u8FDE\u63A5\u4E0E worker \u4FA7\u7684\u517C\u5BB9\u515C\u5E95\u3002
.dairh_gate_ui_for <- function(dir) {
  tok <- tryCatch(sub("^.*dairh-gate-", "", as.character(dir)[[1]]),
    error = function(e) "")
  if (!is.null(tok) && nzchar(tok)) {
    ui <- .dairh_harness_env$panel_gate_ui_by_token[[tok]]
    if (!is.null(ui)) return(ui)
  }
  .dairh_harness_env$panel_gate_ui
}

# ---- \u51B3\u7B56\u4E2D\u7EE7\uFF08\u72EC\u7ACB\u5B50\u8FDB\u7A0B\uFF09----------------------------------------------
# \u5DE5\u5177\u5FAA\u73AF\u540C\u6B65\u5360\u636E\u9762\u677F\u4E3B\u7EBF\u7A0B\u65F6\uFF0Cshiny \u8F93\u5165\u961F\u5217\u88AB busyCount \u51BB\u7ED3
# \uFF08shiny 1.15 \u6E90\u7801\uFF1acycleStartAction \u4EC5\u5728 busyCount==0 \u65F6\u6D88\u8D39\uFF09\uFF0C\u6D4F\u89C8\u5668\u7684
# Shiny.onInputChange \u51B3\u5B9A\u6C38\u8FDC\u843D\u4E0D\u4E0B\uFF1B\u800C\u9762\u677F\u8FDB\u7A0B\u5185\u7684 httpuv \u56DE\u8C03\u4E5F\u6CF5\u4E0D\u52A8\u3002
# \u89E3\u6CD5\uFF1A\u4E2D\u7EE7\u8DD1\u5728\u72EC\u7ACB\u5B50\u8FDB\u7A0B\uFF08callr::r_bg\uFF0C\u81EA\u5E26 service \u5FAA\u73AF\u2014\u2014\u4E0E\u672C\u9879\u76EE
# \u8DE8\u8FDB\u7A0B\u56DE\u5F52\u6D4B\u8BD5\u540C\u673A\u5236\uFF09\uFF1A\u5361\u7247 onclick fetch \u5B83\uFF0C\u5B83\u76F4\u63A5\u5199\u51B3\u5B9A\u6587\u4EF6\uFF1B
# \u7B49\u5F85\u5FAA\u73AF\u7EAF\u6587\u4EF6\u8F6E\u8BE2\u5373\u53EF\u3002\u4E2D\u7EE7\u4EC5\u76D1 127.0.0.1\uFF0C\u968F\u9762\u677F\u505C\u6B62\u800C\u9000\u51FA\u3002
# \u5BFF\u547D\u9ED8\u8BA4 240 \u5206\uFF08\u539F 30\uFF1A\u957F\u4F1A\u8BDD\u540E\u534A\u6BB5\u5FC5\u7136\u8FC7\u671F\uFF0C\u5361\u7247\u6309\u94AE\u5168\u90E8\u6307\u5411\u6B7B\u7AEF\u53E3\u2014\u2014
# 2026-12 \u5B9E\u6D4B\u7B2C 6/7 \u8F6E timeout \u6839\u56E0\uFF09\uFF1B\u6B7B\u4EA1\u7531\u7B49\u5F85\u6BB5\u63A2\u9488\u81EA\u52A8\u91CD\u542F\uFF0C\u5BFF\u547D\u53EA\u662F\u515C\u5E95\u3002

.dairh_gate_relay_start <- function(dir, mins = 240, origin = "") {
  # 0.14 \u5B89\u5168\u52A0\u56FA\uFF1A\u6BCF\u6B21\u542F\u52A8\u751F\u6210 32 \u4F4D hex \u968F\u673A token\uFF0C\u539F\u5B50\u5199
  # relay-token.txt\uFF08\u975E Windows \u4E0B chmod 0600\uFF09\uFF1B\u72B6\u6001\u53D8\u66F4\u4EC5\u63A5\u53D7 POST\uFF0C
  # Origin \u767D\u540D\u5355\u9650\u5236\u4E3A\u9762\u677F\u81EA\u8EAB origin\uFF0C\u79FB\u9664 ACAO: *\u3002
  # \u5148\u64A4\u65E7 relay-url.txt\uFF1A\u7236\u4FA7\u8F6E\u8BE2\u53EA\u8BA4\u201C\u6587\u4EF6\u5B58\u5728\u201D\uFF0C\u91CD\u542F\u573A\u666F
  # \u4E0B\u5B83\u88AB\u524D\u4E00\u4EFB\u7559\u4E0B\uFF08\u6307\u5411\u6B7B\u7AEF\u53E3\uFF09\uFF0C\u4E0D\u64A4\u7684\u8BDD\u8F6E\u8BE2\u7ACB\u523B\u8FD4\u56DE\u9648\u65E7
  # URL\u3001\u65B0\u5B50\u8FDB\u7A0B\u8FD8\u5728\u542F\u52A8\u5C31\u88AB\u5F53\u6210\u5C31\u7EEA
  unlink(file.path(dir, "relay-url.txt"), force = TRUE)
  relay_token <- paste(sample(c(0:9, letters[1:6]), 32L, replace = TRUE),
    collapse = "")
  pend <- file.path(dir, "relay-token.txt")
  ok_t <- tryCatch({
    con <- file(pend, open = "wb")
    writeBin(charToRaw(relay_token), con)
    close(con)
    TRUE
  }, error = function(e) FALSE)
  if (ok_t && .Platform$OS.type != "windows") {
    tryCatch(Sys.chmod(pend, mode = "0600"), error = function(e) NULL)
  }
  px <- callr::r_bg(
    func = function(d, minutes, tok0, origin0) {
      # httpuv \u7ECF :: \u8C03\u7528\u81EA\u52A8\u52A0\u8F7D\u547D\u540D\u7A7A\u95F4\uFF08\u5305\u5185\u4EE3\u7801\u7981\u7528 library()\uFF0C
      # R CMD check \u9759\u6001\u626B\u63CF\u4F1A\u62A5 WARNING\uFF0C\u56db\u5E73\u53F0\u540C\u65F6\u547D\u4E2D\uFF09
      # bare-child closure hygiene: serialization severs the daiRH namespace
      # link (verified: exists() on namespace helpers returns FALSE inside a
      # callr child) and %||% only entered base in R 4.4.0, while DESCRIPTION
      # declares R >= 4.1. On R 4.3.3 the click callback died with
      # "could not find function \"%||%\"" and httpuv swallowed it into a 500,
      # so every card click silently failed until the timeout (desktop repro:
      # cards never respond, wait runs out). Ship every helper this closure
      # needs; never rely on host-R base novelties across the wire.
      or2 <- function(x, y) if (is.null(x) || length(x) == 0L || is.na(x)[1]) y else x
      # atomic drop: bare fopen("wb") exposes a 0-byte decision file to the
      # parent's 0.15s scan loop for the whole fopen->close window; on a
      # contended CI runner the window stretches until the wait loop reads
      # "exists but empty" and bails instantly (win/mac red, 2026-12).
      # tmp+rename never exposes a partial file. Base R only (child closure).
      atomic_write <- function(path, raw) {
        tmp <- paste0(path, ".tmp")
        ok <- tryCatch({
          con <- file(tmp, open = "wb")
          writeBin(raw, con)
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
      # 0.13: what=cancel targets a swarm delegation id (not a gate request
      # id) and lands <id>.cancel; the swarm wait loop polls that file.
      # 0.14: what=insert is a user message typed while the turn is busy
      # (shiny input is frozen then, so it rides this relay instead); the
      # text comes in the note= param and lands <id>.insert. Several may
      # pile up before a checkpoint drains them, so they are joined with a
      # \u0002 separator byte (never occurs inside a legal UTF-8 payload)
      # and consumed together; everything below stays in raw bytes to keep
      # encoding marks out of the picture.
      decide <- function(dir0, id, what, note = "") {
        if (!nzchar(id) || !grepl("^[A-Za-z0-9-]+$", id)) return(FALSE)
        if (identical(what, "cancel")) {
          return(atomic_write(file.path(dir0, paste0(id, ".cancel")),
            charToRaw("1")))
        }
        if (identical(what, "insert")) {
          if (!nzchar(note)) return(FALSE)
          p <- file.path(dir0, paste0(id, ".insert"))
          prev <- if (file.exists(p))
            tryCatch(readBin(p, "raw", n = 1e6), error = function(e) raw(0))
          else raw(0)
          body <- if (length(prev)) c(prev, charToRaw("\u0002")) else raw(0)
          return(atomic_write(p, c(body, charToRaw(enc2utf8(note)))))
        }
        if (!(what %in% c("allow", "deny"))) return(FALSE)
        atomic_write(file.path(dir0, paste0(id, ".decision")),
          charToRaw(what))
      }
      srv <- NULL
      port <- 0L
      # \u624B\u5DE5\u89E3\u6790\u67E5\u8BE2\u4E32\uFF08httpuv::parseQueryString \u5728 1.6.17 \u975E\u5BFC\u51FA\uFF0C
      # \u76F4\u63A5\u8C03\u4F1A\u5728\u56DE\u8C03\u91CC\u5D29\uFF0C\u51B3\u5B9A\u6587\u4EF6\u6C38\u8FDC\u5199\u4E0D\u51FA\uFF09
      getq <- function(qs, k) {
        m <- regmatches(qs, regexpr(paste0("(\\?|&)", k, "=[^&]*"), qs))
        if (!length(m)) return("")
        v <- sub(paste0("^([?&]", k, "=)"), "", m)
        utils::URLdecode(v)
      }
      # 0.14 \u5B89\u5168\u56DE\u8C03\uFF1A\u72B6\u6001\u53D8\u66F4\u4EC5\u63A5 POST\uFF1B\u5E26 Origin \u5934\u65F6\u6821\u9A8C\u767D\u540D\u5355\uFF08
      # \u9762\u677F\u81EA\u8EAB origin\uFF09\uFF1Btoken \u6821\u9A8C\uFF08query \u643A\u5E26\uFF0C\u4E0D\u5199\u65E5\u5FD7\u4E0D\u5165 trace\uFF09\uFF1B
      # \u63D2\u8BDD/\u9644\u8A00 note \u643A\u5E26\u5728 POST body \uFF08UTF-8 \u539F\u6587\uFF0C\u987A\u4FBF\u89E3\u9664 GET URL \u957F\u5EA6\u4E0A\u9650\uFF09\uFF1B
      # .note / .always \u4ECD\u5148\u4E8E .decision \u539F\u5B50\u843D\u76D8\uFF1B\u54CD\u5E94\u5934\u4EC5\u5728 Origin
      # \u547D\u4E2D\u767D\u540D\u5355\u65F6\u56DE\u5E94 ACAO\uFF08\u4E0D\u518D\u662F * \uFF09\u3002
      allow_origin <- function(oh) {
        if (is.null(origin0) || !nzchar(origin0)) return(FALSE)
        nzchar(oh) && (identical(oh, origin0) ||
          identical(oh, paste0(origin0, "/")))
      }
      for (pt in sample.int(20000, 50L) + 20000L) {
        srv <- tryCatch(httpuv::startServer("127.0.0.1", pt, list(
          call = function(req) {
            method <- or2(req$REQUEST_METHOD, "GET")
            oh <- or2(req$HTTP_ORIGIN, "")
            # CORS \u9884\u68C0\uFF1A\u4EC5\u56DE\u767D\u540D\u5355 origin \u4E0E\u5141\u8BB8\u7684\u65B9\u6CD5
            if (identical(method, "OPTIONS")) {
              if (!allow_origin(oh)) return(list(status = 403L,
                headers = list("Content-Type" = "text/plain",
                  "Connection" = "close"), body = "forbidden"))
              # 200 (not 204) keeps an explicit Content-Length on every relay
              # reply: a bodyless 204 left keep-alive framing ambiguous and a
              # reused pooled connection later read garbage ("invalid status
              # line", 2026-12). CORS accepts any 2xx preflight reply.
              return(list(status = 200L, headers = list(
                "Access-Control-Allow-Origin" = oh,
                "Access-Control-Allow-Methods" = "POST, OPTIONS",
                "Access-Control-Max-Age" = "600",
                "Content-Type" = "text/plain"), body = ""))
            }
            ok_hdrs <- if (allow_origin(oh)) list(
              "Access-Control-Allow-Origin" = oh) else list()
            # \u72B6\u6001\u53D8\u66F4\u4EC5\u63A5\u53D7 POST\uFF1BGET \u5176\u5B83\u65B9\u6CD5\u4E00\u5F8B 405
            if (!identical(method, "POST")) {
              # Connection: close on every early-return reply (405/403) so
              # curl never pools them; a dirtied pooled connection poisoned
              # later requests ("invalid status line", 2026-12).
              return(list(status = 405L, headers = c(ok_hdrs, list(
                "Content-Type" = "text/plain",
                "Allow" = "POST, OPTIONS",
                "Connection" = "close")),
                body = "method not allowed"))
            }
            # Origin \u6821\u9A8C\uFF1A\u5E26\u5934\u4E14\u4E0D\u5728\u767D\u540D\u5355 \u2192 403
            if (nzchar(oh) && !allow_origin(oh)) {
              return(list(status = 403L, headers = list(
                "Content-Type" = "text/plain",
                "Connection" = "close"), body = "forbidden"))
            }
            qs <- or2(req$QUERY_STRING, "")
            id <- getq(qs, "id")
            what <- getq(qs, "what")
            # token \u6821\u9A8C\uFF1A\u7F3A\u5931/\u4E0D\u5339\u914D \u2192 403 \u4E14\u4E0D\u843D\u76D8
            tok <- getq(qs, "token")
            if (!identical(tok, tok0)) {
              return(list(status = 403L, headers = list(
                "Content-Type" = "text/plain",
                "Connection" = "close"), body = "forbidden"))
            }
            # \u63D2\u8BDD/\u9644\u8A00 note \u643A\u5E26\u5728 POST body\uFF08UTF-8 \u539F\u6587\uFF09
            note <- ""
            tryCatch({
              rb <- req$rook.input$read_lines()
              if (length(rb)) note <- utils::URLdecode(paste(rb, collapse = ""))
            }, error = function(e) NULL)
            always <- identical(what, "always")
            # .always \u5148\u4E8E .decision \u843D\u76D8\uFF1A\u7B49\u5F85\u6BB5 0.15s \u8F6E\u8BE2\u53EF\u80FD\u6B63\u597D\u843D\u5728\u4E24\u5199
            # \u4E4B\u95F4\uFF0C\u8BFB\u5230\u51B3\u5B9A\u65F6 .always \u5C1A\u672A\u5199\u51FA \u2192 \u201C\u672C\u4F1A\u8BDD\u603B\u662F\u5141\u8BB8\u201D\u9759\u9ED8
            # \u4E22\u63D0\u5347\u3001\u4E0B\u8F6E\u540C\u5DE5\u5177\u518D\u5F39\u5361\uFF082026-12 \u5B9E\u6D4B\u7B2C 4 \u8F6E\u53EF\u7591\u73B0\u573A\uFF09\u3002
            if (always && nzchar(id) && grepl("^[A-Za-z0-9-]+$", id)) {
              atomic_write(file.path(d, paste0(id, ".always")), charToRaw("1"))
            }
            # \u9644\u8a00\uFF08\u53EF\u9009\uFF09\uFF1A\u7528\u6237\u5728\u5361\u7247\u8F93\u5165\u6846\u91CC\u7684\u610F\u89C1\uFF0C
            # \u843D <id>.note \u6587\u4EF6\uFF0C\u7B49\u5F85\u6BB5\u8BFB\u540E\u9644\u8FDB\u5DE5\u5177\u7ED3\u679C/\u62D2\u7EDD\u6587\u672C\u3002
            # insert \u628A\u6587\u672C\u843D\u5728 .insert\uFF08decide \u91CC\uFF09\uFF0C\u4E0D\u518D\u843D .note\uFF1B
            # 0.14 note \u5148\u4E8E .decision \u843D\u76D8\uFF08\u4E0E .always \u540C\u6E90\u7ADE\u6001\uFF1A\u7B49\u5F85\u73AF
            # \u8BFB\u5230 decision \u5373\u9000\u51FA\uFF0C\u540E\u5199\u7684 note \u6574\u8F6E\u4E22\u5931\uFF0C\u5B9E\u6D4B\uFF09\u3002
            if (nzchar(id) && grepl("^[A-Za-z0-9-]+$", id) &&
                !always && nzchar(note) && !identical(what, "insert")) {
              atomic_write(file.path(d, paste0(id, ".note")),
                charToRaw(enc2utf8(note)))
            }
            ok <- decide(d, id, if (always) "allow" else what, note)
            list(status = 200L, headers = c(ok_hdrs, list(
              "Content-Type" = "text/plain")),
              body = if (ok) "daiRH-gate-ok" else "daiRH-gate-reject")
          }
        )), error = function(e) NULL)
        if (!is.null(srv)) { port <- pt; break }
      }
      if (is.null(srv)) return("no-port")
      # \u53D1\u5E03\u4E2D\u7EE7 URL\uFF08\u7236\u8FDB\u7A0B\u8F6E\u8BE2\u8FD9\u4E2A\u6587\u4EF6\u62FF\u5730\u5740\uFF09
      atomic_write(file.path(d, "relay-url.txt"),
        charToRaw(sprintf("http://127.0.0.1:%d/decide", pt)))
      end <- Sys.time() + minutes * 60
      while (Sys.time() < end) {
        # \u95E8\u76EE\u5F55\u88AB\u64A4\uFF08\u9762\u677F onStop\uFF09\u5373\u9000\u51FA\u2014\u2014\u9762\u677F\u5D29\u6E83\u3001onStop \u672A\u8DD1\u7684
        # \u573A\u666F\u4E0B\u4E5F\u4E0D\u957F\u671F\u6E38\u79BB\uFF08\u5BFF\u547D\u4E0A\u9650\u4ECD\u515C\u5E95\uFF09
        if (!dir.exists(d)) break
        # httpuv \u540E\u53F0\u7EBF\u7A0B\u6A21\u5F0F\u4E0B\u56DE\u8C03\u6392\u5728\u5168\u5C40 later \u961F\u5217\uFF0C
        # \u5FC5\u987B\u7528 run_now \u6CF5\uFF08service() \u5728\u8BE5\u6A21\u5F0F\u4E0B\u4E0D\u8BFB\u5E27\uFF09
        tryCatch(later::run_now(0.1), error = function(e) NULL)
        Sys.sleep(0.02)
      }
      srv$stopServer()
      "done"
    },
    args = list(d = dir, minutes = mins, tok0 = relay_token, origin0 = origin)
  )
  # \u7B49\u5B50\u8FDB\u7A0B\u628A\u7AEF\u53E3\u5199\u51FA\uFF08\u5E26\u8D85\u65F6\u517C\u5BB9\uFF09\uFF1A\u5B50\u8FDB\u7A0B\u628A URL \u843D\u5728 gate \u76EE\u5F55\u3002
  # \u9884\u7B97 20s\uFF08\u5D4C\u5957 callr \u542F\u52A8\u6162\uFF1A\u771F\u9762\u677F\u91CC relay \u5B50\u8FDB\u7A0B\u8981\u51B7\u542F R+httpuv\uFF09
  url <- ""
  for (i in 1:200) {
    f <- file.path(dir, "relay-url.txt")
    if (file.exists(f)) {
      u <- tryCatch(
        trimws(readLines(f, warn = FALSE)[[1]]),
        error = function(e) ""
      )
      # tolerate an empty mid-write window (foreign writers): keep polling
      # instead of erroring out of the handshake
      if (nzchar(u)) { url <- u; break }
    }
    if (!px$is_alive()) break
    Sys.sleep(0.1)
  }
  if (identical(Sys.getenv("DAIRH_GATE_DEBUG"), "1")) {
    if (nzchar(url)) {
      cat("GATE-RELAY:", url, "\n", file = stderr())
    } else {
      cat("GATE-RELAY-FAIL (alive:", !isFALSE(px$is_alive()), ")\n", file = stderr())
    }
  }
  list(process = px, url = url, token = relay_token)
}

.dairh_gate_relay_stop <- function(relay) {
  if (is.null(relay)) return(invisible(FALSE))
  tryCatch(relay$process$kill(), error = function(e) NULL)
  invisible(TRUE)
}

# \u4E2D\u7EE7\u5065\u5EB7\u63A2\u9488\uFF1A\u5B58\u6D3B\u68C0\u67E5\uFF0C\u6B7B\u4EA1\u5373\u91CD\u542F\uFF08callr \u51B7\u542F\u9884\u7B97 ~20s\uFF1B
# \u7EAF\u8FDB\u7A0B\u64CD\u4F5C\uFF0C\u5728\u540C\u6B65\u5DE5\u5177\u5FAA\u73AF\u5360\u6B7B\u4E3B\u7EBF\u7A0B\u65F6\u4E5F\u80FD\u76F4\u63A5\u8C03\u7528\uFF09\u3002\u53E5\u67C4\u5199\u8FDB
# ui$relay_box\uFF08\u73AF\u5883\uFF0C\u5F15\u7528\u8BED\u4E49\uFF09\u2014\u2014list \u62F7\u8D1D\u4F1A\u628A\u5199\u56DE\u4E22\u5728\u672C\u5730\u5E27\uFF0C\u4E0B\u4E00\u6B21
# ask \u53C8\u4ECE harness env \u62FF\u5230\u65E7\u6B7B\u53E5\u67C4\uFF0C\u6BCF\u6B21\u90FD\u91CD\u542F\u4E00\u4E2A\u65B0\u4E2D\u7EE7\u3001\u65E7\u4E2D\u7EE7\u6210\u5B64\u513F\u3002
# \u63A2\u9488\u53EA\u5728\u7B49\u5F85\u671F\u8FD0\u884C\uFF1B\u95F4\u6B47\u671F\uFF08\u6A21\u578B\u56DE\u5408\uFF09\u7684\u4E2D\u7EE7\u6B7B\u4EA1\u7531\u4E0B\u4E00\u6B21\u7B49\u5F85\u7684\u9996\u63A2\u515C\u5E95\u3002
# 0.14 \u5B89\u5168\uFF1A\u4ECE\u9762\u677F session \u63A8\u5BFC\u81EA\u8EAB origin\uFF08http://127.0.0.1:<panel_port>\uFF09\uFF0C
# \u4F5C\u4E3A\u4E2D\u7EE7\u7684 Origin \u767D\u540D\u5355\uFF1B\u53D6\u4E0D\u5230\u65F6\u7559\u7A7A\uFF08\u4EC5\u63A5\u53D7\u65E0 Origin \u8BF7\u6C42\uFF0C
# token \u515C\u5E95\uFF09\u3002
.dairh_gate_panel_origin <- function(ui) {
  if (is.null(ui) || is.null(ui$session)) return("")
  cd <- tryCatch(
    shiny::isolate({
      p <- ui$session$clientData$url_protocol
      h <- ui$session$clientData$url_hostname
      pt <- ui$session$clientData$url_port
      list(p = p, h = h, pt = pt)
    }),
    error = function(e) NULL
  )
  if (is.null(cd) || is.null(cd$h) || !nzchar(cd$h)) return("")
  paste0(
    if (is.null(cd$p) || !nzchar(cd$p)) "http://" else cd$p, "//",
    cd$h,
    if (!is.null(cd$pt) && nzchar(cd$pt)) paste0(":", cd$pt) else "")
}

.dairh_gate_relay_ensure <- function(ui, dir, mins = 240) {
  if (is.null(ui)) return(invisible(FALSE))
  box <- ui$relay_box
  if (is.null(box)) return(invisible(FALSE))
  proc <- box$process
  if (!is.null(proc) && isTRUE(proc$is_alive())) return(invisible(FALSE))
  if (!is.null(proc)) tryCatch(proc$kill(), error = function(e) NULL)
  relay <- tryCatch(
    .dairh_gate_relay_start(dir, mins = mins,
      origin = .dairh_gate_panel_origin(ui)),
    error = function(e) NULL)
  if (is.null(relay)) return(invisible(FALSE))
  box$process <- relay$process
  box$url <- relay$url
  box$token <- relay$token
  box$origin <- .dairh_gate_panel_origin(ui)
  if (identical(Sys.getenv("DAIRH_GATE_DEBUG"), "1")) {
    cat("GATE-RELAY-RESTART:", if (nzchar(relay$url)) relay$url else "FAIL",
      "\n", file = stderr())
  }
  invisible(TRUE)
}

.dairh_gate_panel_card <- function(id, tool, agent, summary, relay_url = "",
                                   brief = "", detail = "", relay_token = "") {
  who <- if (identical(agent, "sub")) "\u5B50\u4EE3\u7406" else "Agent"
  btn <- function(what, label, cls, with_note = FALSE) {
    # \u51B3\u7B56\u8D70\u4E2D\u7EE7 POST\uFF08\u5199\u51B3\u5B9A\u6587\u4EF6\uFF0C\u4E0D\u7ECF shiny \u8F93\u5165\u961F\u5217\u2014\u2014\u540C\u6B65\u5DE5\u5177
    # \u5FAA\u73AF\u671F\u95F4\u8BE5\u961F\u5217\u88AB busyCount \u51BB\u7ED3\uFF09\uFF1B0.14 \u5B89\u5168\uFF1A\u4EC5\u63A5 POST + token\uFF1B
    # \u9644\u8A00\u8D70 POST body\uFF08encodeURIComponent\uFF0C\u4E0D\u518D\u53D7 GET URL \u957F\u5EA6\u9650\u5236\uFF09\uFF1B
    # \u65E0\u4E2D\u7EE7\u65F6\u56DE\u843D onInputChange\u3002
    if (nzchar(relay_url)) {
      note_js <- if (with_note) {
        paste0(
          "var n=document.getElementById('gate_note_", id, "').value;",
          "f=fetch(u,{method:'POST',body:encodeURIComponent(n)});"
        )
      } else {
        "f=fetch(u,{method:'POST'});"
      }
      sprintf(
        "<button class='btn %s btn-sm' style='margin-left:6px' onclick=\"(function(){var u='%s?id=%s&what=%s&token=%s';%s})()\">%s</button>",
        cls, relay_url, id, what, relay_token, note_js, label
      )
    } else {
      sprintf(
        "<button class='btn %s btn-sm' style='margin-left:6px' onclick=\"Shiny.onInputChange('gate_decide', {id:'%s', what:'%s', ts:%.0f})\">%s</button>",
        cls, id, what, as.numeric(Sys.time()) * 1000, label
      )
    }
  }
  paste0(
    "<div class='dai-gate-card' data-gate-id='", id, "' style='border:1px solid #e3a008;",
    "background:#fff8e6;border-radius:8px;padding:6px 10px;margin:4px 0;font-size:13px;line-height:1.5;'>",
    "<b>", who, "</b> \u8BF7\u6C42\u6267\u884C <code>", htmltools::htmlEscape(tool), "</code>",
    # \u53EF\u89C1\u533A\uFF1Abrief \u4F18\u5148\uFF08\u7626\u7248\uFF09\uFF0C\u65E7 request.json \u65E0 brief \u65F6\u56DE\u843D summary
    if (nzchar(brief) || nzchar(summary)) paste0(
      "<div style='color:#666;margin-top:2px;word-break:break-all;'>",
      htmltools::htmlEscape(.dai_clip(if (nzchar(brief)) brief else summary, 200)),
      "</div>"
    ) else "",
    if (nzchar(detail)) detail else "",
    if (nzchar(relay_url)) paste0(
      "<div style='margin:6px 0 2px 0;'>",
      "<input id='gate_note_", id, "' type='text' placeholder='\u9644\u8A00\uFF1A\u7ED9 Agent \u7684\u610F\u89C1 / \u8C03\u6574\u8981\u6C42\uFF08\u53EF\u7A7A\uFF09'",
      " style='width:70%;font-size:12px;padding:3px 6px;border:1px solid #ddd;border-radius:4px;'>",
      "</div>"
    ) else "",
    btn("allow", "\u5141\u8BB8\u4E00\u6B21", "btn-success"),
    btn("always", "\u672C\u4F1A\u8BDD\u603B\u662F\u5141\u8BB8", "btn-warning"),
    btn("deny", "\u62D2\u7EDD\u5E76\u9644\u8A00", "btn-danger", with_note = TRUE),
    "</div>"
  )
}

# \u7B49\u5F85\u81EA\u5DF1\u7684\u51B3\u5B9A\uFF1B\u76F4\u8FDE\u6A21\u5F0F\u4E0B\u540C\u65F6\u4EE3\u7BA1\u6CE8\u5165/\u64A4\u5361\u4E0E\u4EFB\u610F\u8BF7\u6C42\u7684\u51B3\u5B9A\u843D\u76D8\u3002
.dairh_gate_panel_wait_direct <- function(dir, id, timeout, poll = 0.15) {
  dec <- file.path(dir, paste0(id, ".decision"))
  t0 <- Sys.time()
  out <- NA_character_
  seen_ts <- -Inf
  card_sent <- FALSE
  ui <- .dairh_gate_ui_for(dir)
  relay_url_now <- as.character(ui$relay_box$url %||% "")
  relay_token_now <- as.character(ui$relay_box$token %||% "")
  card_url <- "" # \u5DF2\u53D1\u5361\u7247\u6240\u7528\u7684\u4E2D\u7EE7 URL\uFF08\u7A7A = \u56DE\u843D\u7248\uFF09\uFF1B\u4E2D\u7EE7\u665A\u5230\u65F6\u6362\u7247
  last_tick <- NULL
  last_probe <- NULL
  repeat {
    # \u56DE\u843D\u901A\u9053\uFF1ADirect-onInputChange \uFF08\u540C\u6B65\u5FAA\u73AF\u671F\u95F4\u8BE5\u961F\u5217\u88AB busyCount
    # \u51BB\u7ED3\uFF0C\u4E3B\u901A\u9053\u662F\u4E2D\u7EE7 fetch\uFF1B\u8FD9\u6BB5\u4FDD\u7559\u7ED9\u5F02\u6B65\u4E16\u754C\u7528\uFF09
    if (!is.null(ui) && !is.null(ui$session)) {
      tryCatch(ui$session$flushReact(), error = function(e) NULL)
      msg <- tryCatch(ui$session$input[["gate_decide"]], error = function(e) NULL)
      if (!is.null(msg) && is.list(msg) && !is.null(msg$ts) && is.numeric(msg$ts) &&
          msg$ts > seen_ts) {
        seen_ts <- as.numeric(msg$ts)
        what <- as.character(msg$what %||% "")
        if (what %in% c("allow", "always", "deny")) {
          target <- as.character(msg$id %||% "")
          if (nzchar(target)) {
            .dairh_gate_decide(dir, target, if (identical(what, "always")) "allow" else what)
            # \u64A4\u5361\uFF1A\u7531\u6D4F\u89C8\u5668\u7AEF\u79FB\u9664\u5BF9\u5E94\u5361\u7247
            tryCatch(
              ui$session$sendCustomMessage("dairh-gate-clear", list(id = target)),
              error = function(e) NULL
            )
            if (identical(what, "always")) {
              tg_tool <- tryCatch({
                info <- jsonlite::fromJSON(file.path(dir, paste0(target, ".request.json")),
                  simplifyVector = TRUE)
                as.character(info$tool)
              }, error = function(e) "")
              if (nzchar(tg_tool) && !(tg_tool %in% ui$allow_env$allow)) {
                ui$allow_env$allow <- c(ui$allow_env$allow, tg_tool)
              }
            }
          }
        }
      }
    }
    if (file.exists(dec)) {
      out <- tryCatch(
        trimws(readLines(dec, warn = FALSE)[[1]]),
        error = function(e) NA_character_
      )
      if (is.na(out) || !nzchar(out)) {
        # mid-write empty read: the writer's fopen->close window exposes a
        # 0-byte file; breaking here turned an in-flight allow into an
        # instant "timeout" (CI win/mac red, 2026-12). Keep polling until
        # the decision lands complete.
        out <- NA_character_
      } else {
        # \u4E2D\u7EE7\u7684\u201C\u672C\u4F1A\u8BDD\u603B\u662F\u5141\u8BB8\u201D\uFF1A\u51B3\u5B9A=allow \u4E14\u5B58\u5728 .always \u6807\u8BB0
        # \u2192 \u628A\u5DE5\u5177\u63D0\u8FDB\u4F1A\u8BDD\u7EA7\u653E\u884C\u540D\u5355\uFF08\u540E\u7EED\u8C03\u7528\u4E0D\u518D\u51FA\u5361\uFF09
        if (identical(out, "allow")) {
          .dairh_gate_promote_always(ui, dir, id)
        }
        # \u9644\u8A00\uFF08\u53EF\u9009\uFF09\uFF1A\u7528\u6237\u5728\u5361\u7247\u8F93\u5165\u6846\u7684\u610F\u89C1\uFF0C\u6302 attr \u5E26\u51FA
        note_f <- file.path(dir, paste0(id, ".note"))
        if (file.exists(note_f)) {
          note_txt <- tryCatch(
            trimws(paste(readLines(note_f, warn = FALSE, encoding = "UTF-8"),
              collapse = "\n")),
            error = function(e) ""
          )
          if (nzchar(note_txt)) {
            out <- paste0(out, "") # \u4FDD\u6301\u5B57\u7B26\u4E32\u578B
            attr(out, "note") <- note_txt
          }
        }
        break
      }
    }
    # 0.14 \u4E3B\u8F6E\u505C\u6B62\u7EA7\u8054\uFF1A\u7B49\u6279\u51C6\u671F\u95F4\u7528\u6237\u70B9\u4E86\u4E3B\u8F6E"\u505C\u6B62" \u2192 \u7ACB\u5373\u4E2D\u6B62\u7B49\u5F85\u5E76\u64A4
    # \u6807\u8BB0\u6587\u4EF6\uFF0C\u7531\u8C03\u7528\u65B9\uFF08tool_invoke \u7684\u95E8\u7ED3\u679C\u7279\u5224\uFF09\u7F6E\u6253\u65AD\u4F4D\u5E76\u8BB0 trace
    if (file.exists(file.path(dir, "main.cancel"))) {
      unlink(file.path(dir, "main.cancel"), force = TRUE)
      out <- "deny"
      attr(out, "main_interrupted") <- TRUE
      break
    }
    if (difftime(Sys.time(), t0, units = "secs") >= timeout) break
    # \u5065\u5EB7\u63A2\u9488\uFF1A\u9ED8\u8BA4\u9759\u9ED8\uFF1B\u8BBE DAIRH_GATE_DEBUG=1 \u624D\u843D stderr\uFF08\u6392\u969C\u7528\uFF09
    if (identical(Sys.getenv("DAIRH_GATE_DEBUG"), "1")) {
      tick <- as.integer(floor(as.numeric(difftime(Sys.time(), t0, units = "secs"))))
      if (!identical(tick, last_tick)) {
        last_tick <- tick
        if (tick %% 3 == 0) {
          cat(sprintf("GATE-WAIT t=%ds relay-alive=%s dir-files=%s\n",
            tick,
            if (!is.null(ui$relay_box) && !is.null(ui$relay_box$process))
              isTRUE(ui$relay_box$process$is_alive()) else NA,
            paste(list.files(dir), collapse = ",")), file = stderr())
        }
      }
    }
    # \u4E2D\u7EE7\u63A2\u9488\uFF08\u9996\u8F6E\u5373\u63A2\uFF0C\u540E\u6BCF 3s\uFF09\uFF1A\u6B7B\u4EA1\u5373\u91CD\u542F\uFF0C\u5E76\u65E0\u6761\u4EF6\u91CD\u8BFB
    # relay-url.txt\u3002\u65E7\u7248\u53EA\u5728\u4E3A\u7A7A\u65F6\u91CD\u8BFB\u2014\u2014URL \u4E00\u65E6\u53D1\u5E03\u5C31\u6C38\u4E0D\u5237\u65B0\uFF0C
    # \u4E2D\u7EE7\u8FC7\u671F\u540E\u5361\u7247\u6309\u94AE\u5168\u90E8\u6307\u5411\u6B7B\u7AEF\u53E3\uFF082026-12 \u5B9E\u6D4B\u7B2C 6/7 \u8F6E
    # timeout \u6839\u56E0\uFF09\u3002\u91CD\u542F\u963B\u585E\u6700\u591A ~20s\uFF0C\u4ECE\u8D85\u65F6\u9884\u7B97\u91CC\u6263\uFF08\u597D\u4E8E\u6574\u4F53
    # \u5931\u8054\uFF09\uFF1B\u91CD\u542F\u5B8C\u6210\u540E\u65B0 URL \u4E0B\u4E00\u8F6E\u6362\u5361\u3002\u65E0 ui\uFF08worker \u4FA7\uFF09\u4FDD\u7559
    # \u65E7\u884C\u4E3A\uFF1A\u4EC5\u5728\u4E3A\u7A7A\u65F6\u91CD\u8BFB\uFF0C\u964D\u7EA7\u4E3A\u7EAF\u6587\u4EF6\u8F6E\u8BE2\u3002
    if (!is.null(ui)) {
      now <- Sys.time()
      if (is.null(last_probe) ||
          as.numeric(difftime(now, last_probe, units = "secs")) >= 3) {
        last_probe <- now
        .dairh_gate_relay_ensure(ui, dir)
        relay_url_now <- tryCatch(
          trimws(readLines(file.path(dir, "relay-url.txt"), warn = FALSE)[[1]]),
          error = function(e) relay_url_now
        )
      }
    } else if (!nzchar(relay_url_now)) {
      relay_url_now <- tryCatch(
        trimws(readLines(file.path(dir, "relay-url.txt"), warn = FALSE)[[1]]),
        error = function(e) ""
      )
    }
    if (!card_sent || (nzchar(relay_url_now) && !identical(card_url, relay_url_now))) {
      info <- tryCatch(
        jsonlite::fromJSON(file.path(dir, paste0(id, ".request.json")),
          simplifyVector = TRUE),
        error = function(e) NULL
      )
      html <- .dairh_gate_panel_card(
        id, if (!is.null(info)) as.character(info$tool) else "",
        if (!is.null(info)) as.character(info$agent) else "main",
        if (!is.null(info)) as.character(info$summary) else "",
        relay_url_now,
        brief = if (!is.null(info)) as.character(info$brief %||% "") else "",
        detail = if (!is.null(info)) as.character(info$detail %||% "") else "",
        relay_token = relay_token_now
      )
      if (card_sent) {
        # \u6362\u7247\uFF1A\u5148\u64A4\u65E7\u5361\u518D\u6CE8\u65B0\u5361
        tryCatch(
          ui$session$sendCustomMessage("dairh-gate-clear", list(id = id)),
          error = function(e) NULL
        )
      }
      tryCatch(
        ui$session$sendCustomMessage("dairh-gate-append", list(html = html)),
        error = function(e) NULL
      )
      card_sent <- TRUE
      card_url <- relay_url_now
    }
    # \u7B49\u5F85\u5FAA\u73AF\u4E0D\u6CF5\u4EFB\u4F55\u4E8B\u4EF6\uFF08\u5B9E\u6D4B\u6559\u8BAD\uFF1Alater::run_now \u5728\u771F\u9762\u677F\u91CC
    # \u4F1A\u7EA7\u8054\u8FDB shiny \u7684 serviceApp \u5E76\u5361\u6B7B\uFF0C\u5728 callr \u5B50\u8FDB\u7A0B\u91CC\u4E5F\u4F1A\u54AC\u6B7B\uFF09\u3002
    # \u76F4\u8FDE\u67B6\u6784\u4E0B\u7B49\u5F85\u671F\u95F4\u4E0D\u9700\u8981\u4E3B\u7EBF\u7A0B\u505A\u4EFB\u4F55\u4E8B\uFF1A
    #   - \u5361\u7247\u6CE8\u5165 = sendCustomMessage\uFF08websocket \u5199\uFF0Chttpuv \u540E\u53F0\u7EBF\u7A0B\u81EA\u884C\u5237\uFF09\uFF1B
    #   - \u51B3\u7B56 = \u5361\u7247 fetch \u72EC\u7ACB\u4E2D\u7EE7\u8FDB\u7A0B \u2192 \u76F4\u63A5\u5199\u51B3\u5B9A\u6587\u4EF6\uFF1B
    #   - \u672C\u5FAA\u73AF\u53EA\u7BA1\u8F6E\u8BE2\u6587\u4EF6\u3002
    Sys.sleep(poll)
  }
  if (!length(out) || is.na(out) || !nzchar(out)) out <- "timeout"
  out
}

.dairh_gate_panel_ask <- function(tool, args, gate, agent = "main") {
  dir <- gate$dir
  ok <- tryCatch(
    {
      dir.create(dir, recursive = TRUE, showWarnings = FALSE)
      id <- .dairh_gate_panel_request(dir, tool, agent,
        .dairh_gate_summary(args, tool),
        brief = .dairh_gate_brief(args, tool),
        detail = .dairh_gate_detail(args, tool))
      TRUE
    },
    error = function(e) FALSE
  )
  if (!isTRUE(ok)) return("timeout") # \u9762\u677F\u5DF2\u6B7B/\u76D8\u4E0D\u53EF\u5199\uFF1A\u6309\u8D85\u65F6\u8BED\u4E49\u5411\u5B89\u5168\u4FA7\u5931\u8D25
  dec <- tryCatch(
    .dairh_gate_panel_wait_direct(dir, id, timeout = gate$timeout %||% 120),
    error = function(e) "timeout"
  )
  # \u8BFB\u5B8C\u53CC\u6E05\uFF08\u51B3\u5B9A\u6587\u4EF6\u662F\u901A\u4FE1\u8F7D\u4F53\u975E\u5B58\u6863\uFF09\uFF1B\u5361\u7247\u7531 wait \u5FAA\u73AF\u81EA\u5DF1\u64A4
  unlink(file.path(dir, paste0(id, ".request.json")))
  unlink(file.path(dir, paste0(id, ".decision")))
  unlink(file.path(dir, paste0(id, ".note")))
  unlink(file.path(dir, paste0(id, ".always")))
  # \u64A4\u81EA\u5DF1\u7684\u5361\uFF08\u8D85\u65F6/\u51B3\u5B9A\u540E\u90FD\u64A4\uFF1B\u70B9\u51FB\u5373\u8D70\u4E2D\u7EE7\uFF0C\u6D4F\u89C8\u5668\u7AEF\u4E0D\u77E5\u9053\u8D85\u65F6\uFF09
  ui <- .dairh_gate_ui_for(dir)
  if (!is.null(ui) && !is.null(ui$session)) {
    tryCatch(
      ui$session$sendCustomMessage("dairh-gate-clear", list(id = id)),
      error = function(e) NULL
    )
  }
  dec
}

# ---- \u5171\u4EAB\u52A9\u624B\uFF08\u7B49\u5F85\u73AF\u4E0E swarm \u73AF\u5171\u7528\uFF0C0.11\uFF09--------------------------

# \u201C\u672C\u4F1A\u8BDD\u603B\u662F\u5141\u8BB8\u201D\u63D0\u5347\uFF1A\u51B3\u5B9A=allow \u4E14 .always \u5B58\u5728 \u2192 \u628A\u5DE5\u5177\u63D0\u8FDB
# \u4F1A\u8BDD\u7EA7\u653E\u884C\u540D\u5355\uFF08ui$allow_env \u662F\u73AF\u5883\uFF0C\u5F15\u7528\u8BED\u4E49\u53EF\u5C31\u5730\u5199\uFF09\u3002
.dairh_gate_promote_always <- function(ui, dir, id) {
  if (is.null(ui) || is.null(ui$allow_env)) return(invisible(FALSE))
  if (!file.exists(file.path(dir, paste0(id, ".always")))) {
    return(invisible(FALSE))
  }
  tg_tool <- tryCatch({
    info0 <- jsonlite::fromJSON(file.path(dir, paste0(id, ".request.json")),
      simplifyVector = TRUE)
    as.character(info0$tool)
  }, error = function(e) "")
  if (!nzchar(tg_tool)) return(invisible(FALSE))
  if (!(tg_tool %in% ui$allow_env$allow)) {
    ui$allow_env$allow <- c(ui$allow_env$allow, tg_tool)
  }
  invisible(TRUE)
}

# swarm \u8FDB\u5EA6\u5361\uFF08dairh-gate-replace \u539F\u5730\u66F4\u65B0\uFF0C\u4E0D\u5806\u53E0\uFF09\uFF1A\u6BCF\u5B50\u4E00\u884C\u2014\u2014
# \u6392\u961F\u4E2D / \u8FD0\u884C\u4E2D(\u6B65\u6570\u00B7\u5F53\u524D\u5DE5\u5177) / \u5B8C\u6210 / \u90E8\u5206 / \u5931\u8D25\u3002
.dairh_swarm_card_html <- function(delegation_id, subs, relay_url = "",
                                   relay_token = "") {
  # 0.13 stop button: only rendered when the relay URL is known (the relay
  # process writes the .cancel marker; a Shiny input would be frozen while
  # the tool loop owns the main thread). this.disabled must be set through
  # the handler's own `this` -- inside a bare IIFE it is not the element.
  stop_btn <- if (nzchar(relay_url)) {
    sprintf(
      paste0("<button class='btn btn-danger btn-sm' style='margin-left:8px' ",
        "onclick=\"(function(b){b.disabled=true;fetch('%s?id=%s&what=cancel&token=%s',{method:'POST'})})(this)\">%s</button>"),
      relay_url, delegation_id, relay_token, "\u505C\u6B62"
    )
  } else {
    ""
  }
  rows <- vapply(subs, function(s) {
    idx <- sub("^.*-", "", s$id)
    pr <- NULL
    if (!is.null(s$report)) {
      r <- s$report
      st_txt <- switch(r$status,
        done = "\u2705 \u5B8C\u6210",
        partial = "\u25D0 \u90E8\u5206\u5B8C\u6210",
        "\u2715 \u5931\u8D25")
      col <- switch(r$status, done = "#2e7d32", partial = "#e3a008", "#c62828")
      pr <- list(n_calls = r$budget_used %||% 0, budget = r$budget %||% 0, tool = "")
    } else if (!is.null(s$progress_file) && file.exists(s$progress_file)) {
      pr <- .dairh_progress_read(s$progress_file)
      if (is.null(pr)) pr <- list(n_calls = 0, budget = 0, tool = "")
      st_txt <- "\u23F3 \u8FD0\u884C\u4E2D"
      col <- "#1a6faa"
    } else {
      pr <- list(n_calls = 0, budget = 0, tool = "")
      st_txt <- "\u2026 \u6392\u961F\u4E2D"
      col <- "#888888"
    }
    tool_txt <- if (nzchar(as.character(pr$tool %||% ""))) {
      paste0(" \u00B7 ", htmltools::htmlEscape(.dai_clip(as.character(pr$tool), 30)))
    } else {
      ""
    }
    steps_txt <- if (as.integer(pr$budget %||% 0L) > 0L) {
      sprintf("%d/%d", as.integer(pr$n_calls %||% 0L), as.integer(pr$budget))
    } else {
      ""
    }
    sprintf(
      "<div style='margin:1px 0;'>#%s <span style='color:%s;'>%s</span>%s<span class='text-muted'>%s</span></div>",
      htmltools::htmlEscape(idx), col, st_txt, tool_txt, steps_txt
    )
  }, "")
  paste0(
    "<div class='dai-gate-card' data-gate-id='swarm-", delegation_id,
    "' style='border:1px solid #7a9cc6;background:#eef4fb;border-radius:8px;",
    "padding:6px 10px;margin:4px 0;font-size:13px;line-height:1.5;'>",
    "<div style='display:flex;align-items:center;'>",
    "<span style='flex:1;'><b>\u5E76\u884C\u59D4\u6D3E</b>\uFF08", length(subs),
    " \u4E2A\u5B50\u4EFB\u52A1\uFF09</span>", stop_btn, "</div>",
    paste(rows, collapse = ""), "</div>"
  )
}

# ---- swarm \u7B49\u5F85\u73AF\uFF080.11\uFF0C\u4EC5\u9762\u677F\uFF09----------------------------------------------
# wait_direct \u7684\u591A\u8DEF\u7248\uFF1A\u4E3B\u7EBF\u7A0B\u963B\u585E\u73AF\uFF0C\u4E0D\u6CF5\u4EFB\u4F55\u4E8B\u4EF6\uFF08\u540C\u76F4\u8FDE\u67B6\u6784\u54F2\u5B66\uFF09\uFF1A
#   - \u6BCF\u5B50\u8FDB\u5EA6/\u62A5\u544A\u8D70\u6587\u4EF6\uFF08progress / <id>.report.json\uFF09\uFF1B
#   - \u5B50\u8FDB\u7A0B\u7684\u95E8\u8BF7\u6C42\u7531\u672C\u73AF\u626B\u63CF\u6CE8\u5361\uFF08\u5B50\u8FDB\u7A0B\u65E0 session \u6CE8\u4E0D\u4E86\uFF09\uFF0C
#     \u70B9\u51FB\u4ECD\u8D70\u4E2D\u7EE7 fetch \u5199\u51B3\u5B9A\u6587\u4EF6\uFF0C\u5B50\u8FDB\u7A0B\u81EA\u5DF1\u7684\u7B49\u5F85\u6BB5\u7EAF\u8F6E\u8BE2\u6D88\u8D39\uFF1B
#   - \u5361\u7247\u66F4\u65B0\u8D70 dairh-gate-replace\uFF08\u539F\u5730\u66FF\u6362\u4E0D\u5806\u53E0\uFF09\uFF1B
#   - \u69FD\u4F4D\u8C03\u5EA6\uFF1A\u7A7A\u69FD\u5373\u542F\u52A8\u961F\u5217\u4E2D\u7684\u4E0B\u4E00\u4E2A\u5B50\u8FDB\u7A0B\uFF1B\u5899\u949F\u5230\u70B9 kill
#     \u5269\u4F59\u5E76\u7531\u8C03\u5EA6\u5668\u5408\u6210 failed \u62A5\u544A\u3002
# ---- \u4EFB\u52A1\u677F\u786E\u8BA4\u5361\uFF080.14 /swarm\uFF09------------------------------------------
# \u4E3B\u4EE3\u7406\u89C4\u5212\u4EA7\u51FA\u7684\u4EFB\u52A1\u677F\u5148\u7ED9\u7528\u6237\u8FC7\u76EE\uFF1A\u5F00\u59CB\u6267\u884C / \u53D6\u6D88\u5E76\u9644\u8A00\uFF08\u610F\u89C1\u539F\u6587\u968F
# .note \u5E26\u56DE\uFF0C\u4E3B\u4EE3\u7406\u6309\u610F\u89C1\u91CD\u65B0\u89C4\u5212\uFF09\u3002\u51B3\u7B56\u4E0E\u6279\u51C6\u5361\u540C\u8DEF\uFF1A\u4E2D\u7EE7 fetch \u843D\u51B3\u5B9A
# \u6587\u4EF6\uFF0C\u7B49\u5F85\u73AF\u7EAF\u6587\u4EF6\u8F6E\u8BE2\uFF1B\u6587\u4EF6\u5F52\u5C5E\u91CD\u53E0\u5728\u5361\u4E0A\u6807\u9EC4\u3002
.dairh_board_card_html <- function(id, goal, board, overlap = character(0),
                                   relay_url = "", round_label = "",
                                   relay_token = "") {
  btn <- function(what, label, cls, with_note = FALSE) {
    if (nzchar(relay_url)) {
      note_js <- if (with_note) {
        paste0(
          "var n=document.getElementById('gate_note_", id, "').value;",
          "f=fetch(u,{method:'POST',body:encodeURIComponent(n)});"
        )
      } else {
        "f=fetch(u,{method:'POST'});"
      }
      sprintf(
        "<button class='btn %s btn-sm' style='margin-left:6px' onclick=\"(function(b){b.disabled=true;b.innerHTML='%s';var u='%s?id=%s&what=%s&token=%s';%s})(this)\">%s</button>",
        cls, if (identical(what, "allow"))
          "\u5DF2\u786E\u8BA4\uFF0C\u8702\u7FA4\u6267\u884C\u4E2D\u2026" else
          "\u5DF2\u53D6\u6D88\uFF0C\u610F\u89C1\u5DF2\u9001\u56DE\u2026",
        relay_url, id, what, relay_token, note_js, label
      )
    } else {
      sprintf(
        "<button class='btn %s btn-sm' style='margin-left:6px' onclick=\"Shiny.onInputChange('gate_decide', {id:'%s', what:'%s', ts:%.0f})\">%s</button>",
        cls, id, what, as.numeric(Sys.time()) * 1000, label
      )
    }
  }
  rows <- vapply(seq_along(board), function(i) {
    t <- board[[i]]
    dep <- if (length(t$depends_on)) paste0(
      "<span style='color:#8a6d3b'>\u4F9D\u8D56\uFF1A",
      htmltools::htmlEscape(paste(t$depends_on, collapse = ", ")),
      "</span> ") else ""
    files <- if (length(t$files)) paste0(
      "<div style='color:#666;font-size:12px'>\u5199\uFF1A",
      htmltools::htmlEscape(paste(t$files, collapse = ", ")), "</div>") else ""
    acc <- if (length(t$acceptance) && nzchar(t$acceptance)) paste0(
      "<div style='color:#666;font-size:12px'>\u9A8C\u6536\uFF1A",
      htmltools::htmlEscape(.dai_clip(t$acceptance, 120)), "</div>") else ""
    sprintf(
      "<div style='margin:5px 0 2px %s;'><b>%s</b> %s<span style='color:#555;word-break:break-all'>%s</span>%s%s</div>",
      if (length(t$depends_on)) "14px" else "0px",
      htmltools::htmlEscape(t$name), dep,
      htmltools::htmlEscape(.dai_clip(t$objective, 160)), files, acc
    )
  }, "")
  ov <- if (length(overlap)) paste0(
    "<div style='color:#a94442;background:#fcf2f2;border:1px solid #f0c9c9;",
    "border-radius:6px;padding:4px 8px;margin:6px 0;font-size:12px'>\u6587\u4EF6\u5F52\u5C5E\u91CD\u53E0\uFF1A",
    htmltools::htmlEscape(paste(overlap, collapse = "\uFF1B")),
    "\u3000\uFF08\u5E76\u53D1\u5199\u540C\u4E00\u6587\u4EF6\u53EF\u80FD\u4E92\u76F8\u8986\u76D6\uFF09</div>"
  ) else ""
  paste0(
    "<div class='dai-gate-card' data-gate-id='", id, "' style='border:1px solid #4a7fd4;",
    "background:#eef4ff;border-radius:8px;padding:8px 10px;margin:4px 0;font-size:13px;line-height:1.5;'>",
    "<b>\u4EFB\u52A1\u677F\u786E\u8BA4</b>",
    if (length(round_label) && nzchar(round_label)) paste0(
      "<span style='color:#4a7fd4'>\uFF08", htmltools::htmlEscape(round_label),
      "\uFF09</span>") else "",
    "\u3000\u76EE\u6807\uFF1A", htmltools::htmlEscape(.dai_clip(goal, 120)), ov,
    # rows \u662F\u957F\u5EA6 = \u4EFB\u52A1\u6570\u7684\u5411\u91CF\uFF1A\u5FC5\u987B collapse \u6210\u6807\u91CF\uFF0C\u5426\u5219 paste0 \u9010\u5143\u7D20
    # \u56DE\u6536\u51FA N \u5F20\u540C data-gate-id \u7684\u5361\uFF08JSON \u5E8F\u5217\u5316\u6210 {"html": [...]} \u6570\u7EC4\uFF0C
    # \u524D\u7AEF append \u518D\u53E0 N \u4EFD\u2014\u2014\u5B9E\u6D4B\u4E09\u4EFB\u52A1\u53E0\u4E09\u5F20\uFF0C\u672C\u51FD\u6570\u8FD4\u56DE\u503C\u5FC5\u987B\u662F 1 \u957F\u5EA6\uFF09
    paste(rows, collapse = ""),
    if (nzchar(relay_url)) paste0(
      "<div style='margin:6px 0 2px 0;'>",
      "<input id='gate_note_", id, "' type='text' placeholder='\u4FEE\u6539\u610F\u89C1\uFF08\u53D6\u6D88\u65F6\u5FC5\u586B\uFF0C\u5141\u8BB8\u65F6\u4E5F\u53EF\u63D0\uFF09'",
      " style='width:70%;font-size:12px;padding:3px 6px;border:1px solid #ddd;border-radius:4px;'>",
      "</div>"
    ) else "",
    btn("allow", "\u5F00\u59CB\u6267\u884C", "btn-success"),
    btn("deny", "\u53D6\u6D88\u5E76\u9644\u8A00", "btn-danger", with_note = TRUE),
    "</div>"
  )
}

# \u4EFB\u52A1\u677F\u786E\u8BA4\u7B49\u5F85\uFF1A0.15s \u8F6E\u8BE2 <id>.decision\uFF08\u4E2D\u7EE7\u843D\u76D8\uFF09+ 3s \u4E2D\u7EE7\u63A2\u9488 +
# \u4E3B\u8F6E\u505C\u6B62\u7EA7\u8054\u3002\u8FD4\u56DE "allow"/"deny"\uFF0Cnote \u4E0E main_interrupted \u6302 attr\uFF1B
# \u65E0\u95E8\u76EE\u5F55\uFF08CLI/worker\uFF09\u76F4\u63A5\u653E\u884C\uFF0C\u8D85\u65F6\u6309 deny \u8BED\u4E49\u7531\u8C03\u7528\u65B9\u7ED9\u6587\u672C\u3002
.dairh_board_confirm <- function(state, board, goal, overlap = character(0),
                                 timeout = 120, round_label = "") {
  # 0.15 \u517C\u5BB9\u8F6C\u53D1\uFF1A\u65B0 Runtime \u5728 state \u4E0A\u6302 board_confirm_fn\uFF08\u6307\u4EE4\u961F\u5217\u540E\u7AEF\uFF0C
  # .dairh_board_confirm_cmd\uFF09\u65F6\u8D70\u5B83\uFF1B\u65E7 Shiny \u9762\u677F\u4E0E\u65E2\u6709\u6D4B\u8BD5\u8DEF\u5F84\u4E0D\u53D8\uFF08\u7B7E\u540D\u4E0E\u8FD4\u56DE\u5951\u7EA6\u540C\uFF09\u3002
  if (is.environment(state) && is.function(state$board_confirm_fn)) {
    return(state$board_confirm_fn(state, board, goal, overlap,
      timeout = timeout, round_label = round_label))
  }
  dir <- state$gate_dir %||% (if (!is.null(state$gate)) state$gate$dir else NULL)
  if (is.null(dir) || !isTRUE(nzchar(dir))) return("allow")
  ui <- .dairh_gate_ui_for(dir)
  id <- sprintf("b%d-%04x", as.integer(Sys.time()), sample.int(65535L, 1L))
  # \u4EFB\u52A1\u677F\u6587\u4EF6\uFF08\u5BA1\u8BA1\u7559\u75D5 + \u7B49\u5F85\u65B9\u53EF\u55C5\u63A2 id\uFF09\uFF1Atmp+rename \u539F\u5B50\u843D\uFF0C\u6536\u5C3E\u64A4
  bf <- file.path(dir, paste0(id, ".board.json"))
  tryCatch({
    js <- jsonlite::toJSON(list(id = id, goal = goal, overlap = overlap,
      round = round_label,
      tasks = lapply(board, function(t) list(
        name = t$name, objective = t$objective, files = t$files,
        depends_on = t$depends_on, acceptance = t$acceptance))),
      auto_unbox = TRUE, null = "null")
    tf <- paste0(bf, ".tmp")
    con <- file(tf, open = "wb")
    writeBin(charToRaw(enc2utf8(as.character(js))), con)
    close(con)
    if (!isTRUE(file.rename(tf, bf))) unlink(tf, force = TRUE)
  }, error = function(e) NULL)
  on.exit(tryCatch(unlink(bf, force = TRUE), error = function(e) NULL),
    add = TRUE)
  # 0.14 \u5E94\u6025\u515C\u5E95\u901A\u9053\uFF1A\u786E\u8BA4\u5361\u4E0D\u53EF\u89C1\u65F6\uFF08\u6295\u9012\u901A\u9053\u5076\u53D1\u5931\u7075\uFF0C\u5B9E\u6D4B\u591A\u8F6E\uFF09\uFF0C\u4E3B\u4F1A\u8BDD
  # \u8DD1 dairh_board_confirm() \u8D70\u6587\u4EF6\u76F4\u5199\u786E\u8BA4\u2014\u2014\u843D\u4E00\u4E2A\u6307\u9488\u6587\u4EF6\u6307\u5411\u672C\u5361\u3002
  # 0.14 \u9694\u79BB\uFF1A\u6BCF\u4E2A\uFF08\u95E8\u76EE\u5F55 token, board id\uFF09\u4E00\u4E2A\u6307\u9488\u6587\u4EF6\uFF08pending-board/
  # \u4E0B <tok>-<id>.txt\uFF09\u2014\u2014\u5171\u4EAB pending-board.txt \u65F6\u4E24\u4E2A\u9762\u677F\u4E92\u76F8\u9876\u5199\uFF0C
  # \u5148\u786E\u8BA4\u7684\u4E00\u65B9\u4F1A\u8BEF\u5220\u522B\u4EBA\u6B63\u5728\u7B49\u7684\u6307\u9488\uFF08\u53CC\u9762\u677F\u5E76\u53D1\u5B9E\u6D4B\uFF09\u3002
  tok_p <- gsub("[^A-Za-z0-9-]", "",
    sub("^.*dairh-gate-", "", as.character(dir)[[1]]))
  if (!nzchar(tok_p)) tok_p <- "anon"
  pend_dir <- file.path(tools::R_user_dir("daiRH", "data"), "pending-board")
  tryCatch(dir.create(pend_dir, showWarnings = FALSE, recursive = TRUE),
    error = function(e) NULL)
  pend <- file.path(pend_dir, paste0(tok_p, "-", id, ".txt"))
  on.exit(tryCatch(unlink(pend, force = TRUE), error = function(e) NULL),
    add = TRUE)
  tryCatch(writeLines(c(dir, id), pend), error = function(e) NULL)
  dec <- file.path(dir, paste0(id, ".decision"))
  unlink(dec, force = TRUE)
  unlink(file.path(dir, paste0(id, ".note")), force = TRUE)
  t0 <- Sys.time()
  out <- NA_character_
  card_sent <- FALSE
  card_url <- ""
  last_probe <- NULL
  sw_send <- function(type, msg) {
    if (!is.null(ui) && !is.null(ui$session)) {
      tryCatch(ui$session$sendCustomMessage(type, msg), error = function(e) NULL)
    }
  }
  repeat {
    # \u4E3B\u8F6E\u505C\u6B62\u7EA7\u8054\uFF1A\u7B49\u786E\u8BA4\u671F\u95F4\u70B9\u4E86\u4E3B\u8F6E"\u505C\u6B62" \u2192 \u7ACB\u5373\u4E2D\u6B62\uFF08\u8C03\u7528\u65B9 mark\uFF09
    if (file.exists(file.path(dir, "main.cancel"))) {
      unlink(file.path(dir, "main.cancel"), force = TRUE)
      out <- "deny"
      attr(out, "main_interrupted") <- TRUE
      break
    }
    if (file.exists(dec)) {
      o <- tryCatch(trimws(readLines(dec, warn = FALSE)[[1]]),
        error = function(e) NA_character_)
      if (!is.na(o) && nzchar(o)) {
        out <- o
        nf <- file.path(dir, paste0(id, ".note"))
        if (file.exists(nf)) {
          nt <- tryCatch(trimws(paste(readLines(nf, warn = FALSE,
            encoding = "UTF-8"), collapse = "\n")), error = function(e) "")
          if (nzchar(nt)) attr(out, "note") <- nt
        }
        break
      }
    }
    if (difftime(Sys.time(), t0, units = "secs") >= timeout) break
    if (!is.null(ui)) {
      now <- Sys.time()
      if (is.null(last_probe) ||
          as.numeric(difftime(now, last_probe, units = "secs")) >= 3) {
        last_probe <- now
        .dairh_gate_relay_ensure(ui, dir)
      }
      ru <- as.character(ui$relay_box$url %||% "")
      tok_now <- as.character(ui$relay_box$token %||% "")
      if (!card_sent || (nzchar(ru) && !identical(card_url, ru))) {
        html <- .dairh_board_card_html(id, goal, board, overlap, ru,
          round_label = round_label, relay_token = tok_now)
        if (card_sent) sw_send("dairh-gate-clear", list(id = id))
        sw_send("dairh-gate-append", list(html = html))
        card_sent <- TRUE
        card_url <- ru
      }
    }
    Sys.sleep(0.15)
  }
  sw_send("dairh-gate-clear", list(id = id))
  unlink(dec, force = TRUE)
  unlink(file.path(dir, paste0(id, ".note")), force = TRUE)
  if (length(out) && !is.na(out) && nzchar(out)) out else "timeout"
}

.dairh_swarm_wait <- function(state, subs, slots, wall_s, handoff,
                              delegation_id, cfg = dairh_config_get()) {
  # 0.15 \u517C\u5BB9\u8F6C\u53D1\uFF1A\u65B0 Runtime \u5728 state \u4E0A\u6302 swarm_wait_fn\uFF08\u6307\u4EE4\u961F\u5217\u7248 .dairh_swarm_wait_cmd\uFF0C
  # \u96F6 HTTP \u4E2D\u7EE7\u4F9D\u8D56\uFF09\u65F6\u8D70\u5B83\uFF1B\u8FD4\u56DE\u5951\u7EA6\u76F8\u540C\uFF08subs + dairh_* \u5C5E\u6027\uFF09\u3002
  # \u65E7 Shiny \u9762\u677F\u7684\u7B49\u5F85\u73AF\u539F\u6837\u4FDD\u7559\uFF0802c \u9000\u573A\u524D\u7EE7\u7EED\u5168\u7EFF\uFF09\u3002
  if (is.environment(state) && is.function(state$swarm_wait_fn)) {
    return(state$swarm_wait_fn(state, subs, slots, wall_s, handoff,
      delegation_id, cfg))
  }
  # \u95E8\u76EE\u5F55\uFF1A\u9762\u677F\u65E0\u6761\u4EF6\u6302\u5728 state$gate_dir\uFF08confirm \u5173\u65F6 state$gate \u662F NULL\uFF09\uFF1B
  # \u5176\u5B83\u5BBF\u4E3B\u56DE\u843D\u5230 gate \u914D\u7F6E\u91CC\u7684 dir\u3002
  gate_dir <- state$gate_dir %||% state$gate$dir
  ui <- .dairh_gate_ui_for(gate_dir)
  has_gate <- !is.null(gate_dir) && nzchar(gate_dir)
  sw_send <- function(type, msg) {
    if (!is.null(ui) && !is.null(ui$session)) {
      tryCatch(ui$session$sendCustomMessage(type, msg), error = function(e) NULL)
    }
  }
  # \u7EDF\u4E00\u7684\u6740\u5B50\u53E3\uFF1A\u7528\u6237\u505C\u6B62 / \u5899\u949F\u5230\u70B9 / \u5F02\u5E38\u9000\u51FA\u90FD\u8D70\u8FD9\u91CC\u3002
  kill_all <- function() {
    for (s in subs) {
      if (!is.null(s$proc)) {
        tryCatch(s$proc$kill(), error = function(e) NULL)
      }
    }
  }
  # \u975E\u6B63\u5E38\u8FD4\u56DE\uFF08\u9519\u8BEF/\u4E2D\u65AD\uFF09\u4E0D\u7559\u5B64\u513F\u5B50\u8FDB\u7A0B\uFF1B\u6B63\u5E38\u6536\u5C3E\u628A finished \u7F6E\u771F\u3002
  finished <- FALSE
  on.exit({
    if (!finished) kill_all()
    .dairh_swarm_live_forget(vapply(subs, function(s) s$id, ""))
  }, add = TRUE)
  cancel_file <- file.path(gate_dir, paste0(delegation_id, ".cancel"))
  if (has_gate) unlink(cancel_file, force = TRUE)
  # \u505C\u6B62\u6309\u94AE\u4F9D\u8D56\u4E2D\u7EE7\uFF08\u6CA1\u6709 URL \u4E0D\u6E32\u67D3\u6309\u94AE\uFF09\u3002\u4E2D\u7EE7\u4E0D\u5728\u8FDB\u73AF\u524D\u62C9\u2014\u2014\u90A3\u4F1A\u8BA9\u5B50\u8FDB\u7A0B
  # \u665A\u542F\u52A8\uFF1B\u73AF\u5185 D \u6BB5\u9996\u8F6E\u7684\u63A2\u9488\u5C31\u4F1A\u62C9\u8D77\u5B83\uFF0C\u90A3\u65F6\u5B50\u8FDB\u7A0B\u5DF2\u5728\u8DD1\u3002
  t0 <- Sys.time()
  # deadline \u662F\u65F6\u523B\uFF0C\u6BD4\u8F83\u5FC5\u987B\u540C\u4E3A\u65F6\u523B\u30020.11 \u8D77\u66FE\u62FF\u201C\u5DF2\u8017\u79D2\u6570\u201D\u53BB\u6BD4\u5B83\u2014\u2014\u6C38\u5047\uFF0C
  # \u5899\u949F\u4ECE\u672A\u751F\u6548\u3002\u5355\u4F4D\u4E0D\u540C\u7684\u91CF\u4E0D\u80FD\u76F4\u63A5\u6BD4\u8F83\u3002
  deadline <- t0 + as.numeric(wall_s %||% 600)
  last_probe <- NULL
  last_card <- NULL
  seen <- character(0)
  queue <- seq_along(subs)
  slots <- max(1L, as.integer(slots %||% 1L))
  slots_max <- slots
  retries <- integer(length(subs))
  backoff_until <- t0
  cancelled <- FALSE
  main_cancelled <- FALSE
  wall_hit <- FALSE
  repeat {
    now <- Sys.time()
    # A) \u69FD\u4F4D\u63A8\u8FDB\uFF1A\u7A7A\u69FD\u542F\u52A8\u961F\u5217\u4E2D\u4F9D\u8D56\u5DF2\u7EC8\u6001\u7684\u4E0B\u4E00\u4E2A\uFF08\u77AC\u65F6\u9519\u8BEF
    # \u9000\u907F\u671F\u5185\u4E0D\u542F\u65B0\u8FDB\u7A0B\uFF09\u30020.14 \u8D77\u6309 depends_on \u8C03\u5EA6\uFF1A\u4E0A\u6E38\u672A\u51FA\u62A5\u544A
    # \uFF08\u542B\u91CD\u8BD5\u4E2D\u88AB\u5220\u62A5\u544A\uFF09\u65F6\u4E0D\u542F\u52A8\u4E0B\u6E38\uFF1Bdeps \u4E3A\u7A7A\u65F6\u884C\u4E3A\u4E0E 0.13
    # \u7684\u987A\u5E8F\u961F\u5217\u5B8C\u5168\u4E00\u81F4\u3002
    if (now >= backoff_until) {
      running <- sum(vapply(subs, function(s) {
        !is.null(s$proc) && isTRUE(s$proc$is_alive())
      }, TRUE))
      ready <- vapply(queue, function(i) {
        d <- if (!is.null(subs[[i]]$deps)) subs[[i]]$deps else integer(0)
        !length(d) || all(vapply(d, function(j) !is.null(subs[[j]]$report), TRUE))
      }, TRUE)
      cand <- queue[ready]
      to_launch <- min(.dairh_swarm_schedule(running, length(cand), slots),
        length(cand))
      for (k in seq_len(to_launch)) {
        i <- cand[[k]]
        queue <- queue[queue != i]
        subs[[i]]$proc <- tryCatch(
          {
            p <- .dairh_swarm_launch(subs[[i]], cfg, state, handoff)
            .dairh_swarm_live_add(subs[[i]]$id, p)
            p
          },
          error = function(e) NULL
        )
      }
    }
    # B) \u62A5\u544A\u6536\u96C6\uFF08\u5B50\u8FDB\u7A0B\u5199\u5B8C report.json \u5373\u7B97\u4EA4\u8D26\uFF09
    for (i in seq_along(subs)) {
      if (!is.null(subs[[i]]$report)) next
      rep <- tryCatch(
        .dairh_handoff_read(handoff, "report", subs[[i]]$id),
        error = function(e) NULL
      )
      if (is.null(rep)) next
      # \u77AC\u65F6\u9519\u8BEF\uFF08\u9650\u6D41/\u8D85\u65F6/5xx\uFF09\uFF1A\u5220\u65E7\u62A5\u544A\u540E\u91CD\u65B0\u6392\u961F\uFF0C\u6BCF\u4EFB\u52A1\u6700\u591A\u91CD\u8BD5\u4E00\u6B21\uFF1B
      # \u69FD\u4F4D\u51CF\u534A\uFF08\u4E0B\u9650 1\uFF09\u5E76\u9000\u907F 2 \u79D2\u2014\u2014\u5E76\u53D1\u628A\u7AEF\u70B9\u6253\u5230\u9650\u6D41\u65F6\u81EA\u52A8\u6536\u624B\u3002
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
    # C0) \u7528\u6237\u505C\u6B62\uFF1A\u4E2D\u7EE7\u843D\u4E86 .cancel \u2192 \u6740\u6389\u5168\u90E8\u5B50\u8FDB\u7A0B\u5E76\u6536\u5C3E
    if (has_gate && file.exists(cancel_file)) {
      cancelled <- TRUE
      kill_all()
      break
    }
    # 0.14 \u4E3B\u8F6E\u505C\u6B62\u7EA7\u8054\uFF1Aswarm \u7B49\u5F85\u671F\u95F4\u7528\u6237\u70B9\u4E86\u4E3B\u8F6E\u201C\u505C\u6B62\u201D \u2192 \u7ACB\u5373\u56DE\u6536\u5168\u90E8
    # \u5B50\u8FDB\u7A0B\u5E76\u7ED3\u675F\u7B49\u5F85\u73AF\uFF08\u672C\u5904\u5148\u64A4\u6807\u8BB0\u6587\u4EF6\uFF0C\u5426\u5219\u4E0B\u4E00\u8DF3\u7684\u68C0\u67E5\u70B9\u518D\u8BB0\u4E00\u6B21
    # interrupt trace\uFF09\uFF1B\u63D2\u8BDD\u6587\u4EF6\u4E0D\u5728\u73AF\u5185\u6D88\u8D39\uFF0C\u7559\u7ED9 delegate \u8FD4\u56DE\u540E\u7684\u4E0B\u4E00\u8DF3\u3002
    if (has_gate && file.exists(file.path(gate_dir, "main.cancel"))) {
      main_cancelled <- TRUE
      cancelled <- TRUE
      kill_all()
      break
    }
    # C) \u5899\u949F\uFF1A\u5230\u70B9 kill \u5269\u4F59\uFF08\u62A5\u544A\u7531\u8C03\u5EA6\u5668\u5408\u6210 failed\uFF09
    if (now >= deadline) {
      wall_hit <- TRUE
      kill_all()
      break
    }
    # D) \u95E8\uFF1A\u626B\u5B50\u8BF7\u6C42\u6CE8\u5361\uFF1B\u5DF2\u51B3 \u2192 \u64A4\u5361 + always \u63D0\u5347\uFF1B\u4E2D\u7EE7\u63A2\u9488
    if (!is.null(gate_dir) && nzchar(gate_dir)) {
      allow <- character(0)
      if (!is.null(ui) && !is.null(ui$allow_env)) {
        allow <- ui$allow_env$allow %||% character(0)
      }
      sc <- tryCatch(.dairh_gate_scan(gate_dir, allow), error = function(e) NULL)
      if (!is.null(sc)) {
        new_ids <- setdiff(sc$ids, seen)
        for (id in new_ids) {
          it <- sc$items[[id]]
          html <- .dairh_gate_panel_card(id, it$tool, it$agent, it$summary,
            as.character((ui$relay_box$url %||% "") %||% ""),
            brief = it$brief %||% "", detail = it$detail %||% "",
            relay_token = as.character(ui$relay_box$token %||% ""))
          sw_send("dairh-gate-append", list(html = html))
        }
        seen <- c(seen, new_ids)
        decided <- character(0)
        for (id in seen) {
          if (file.exists(file.path(gate_dir, paste0(id, ".decision")))) {
            .dairh_gate_promote_always(ui, gate_dir, id)
            sw_send("dairh-gate-clear", list(id = id))
            decided <- c(decided, id)
          }
        }
        seen <- setdiff(seen, decided)
      }
      if (is.null(last_probe) ||
          as.numeric(difftime(now, last_probe, units = "secs")) >= 3) {
        last_probe <- now
        .dairh_gate_relay_ensure(ui, gate_dir)
      }
    }
    # E) \u8FDB\u5EA6\u5361\uFF081s \u8282\u6D41\uFF0C\u539F\u5730\u66F4\u65B0\uFF09\uFF1Brelay URL \u5C31\u7EEA\u540E\u5361\u7247\u624D\u5E26\u201C\u505C\u6B62\u201D\u6309\u94AE
    if (is.null(last_card) ||
        as.numeric(difftime(now, last_card, units = "secs")) >= 1) {
      last_card <- now
      sw_send("dairh-gate-replace", list(
        id = paste0("swarm-", delegation_id),
        html = .dairh_swarm_card_html(delegation_id, subs,
          relay_url = as.character((if (is.null(ui)) NULL else ui$relay_box$url) %||% ""),
          relay_token = as.character((if (is.null(ui)) NULL else ui$relay_box$token) %||% ""))
      ))
    }
    Sys.sleep(0.5)
  }
  # \u6536\u5C3E\uFF1A\u64A4 swarm \u5361\uFF08\u672A\u4EA7\u51FA\u62A5\u544A\u7684\u5B50\u7531\u8C03\u5EA6\u5668\u5408\u6210 failed\uFF09
  sw_send("dairh-gate-clear", list(id = paste0("swarm-", delegation_id)))
  # \u5FC5\u987B\u663E\u5F0F\u8FD4\u56DE subs\uFF1A\u5217\u8868\u6309\u503C\u62F7\u8D1D\uFF0C\u73AF\u5185\u586B\u597D\u7684 proc/report
  # \u4E0D\u4F1A\u81EA\u52A8\u5199\u56DE\u8C03\u7528\u65B9\u2014\u2014\u4E0D\u8FD4\u56DE\u7684\u8BDD\u8C03\u7528\u65B9\u62FF\u5230\u7684\u662F\u7A7A\u58F3\uFF0C
  # \u5168\u90E8\u8D70\u201C0 \u6B65\u88AB\u7EC8\u6B62\u201D\u515C\u5E95\uFF08\u771F\u5B9E\u9762\u677F\u5B9E\u6D4B 2/2 \u590D\u73B0\uFF0C\u62F7\u8D1D\u8BED\u4E49
  # \u7B2C\u4E09\u6B21\u5751\u4EBA\uFF1Arelay_box/allow_env \u4E4B\u540E\u7684\u540C\u6B3E\u5751\uFF09\u3002
  # 0.13\uFF1A\u64A4 .cancel \u6807\u8BB0\uFF1B\u628A\u201C\u4E3A\u4F55\u4E2D\u6B62\u201D\u4EE5\u5C5E\u6027\u5E26\u56DE\u7ED9\u8C03\u5EA6\u5668\uFF08\u8C03\u7528\u65B9\u8BFB\u540E\u5373\u5265\uFF09\u3002
  if (has_gate) unlink(cancel_file, force = TRUE)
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
  finished <- TRUE
  subs
}

# ---- \u63A7\u5236\u53F0\u540E\u7AEF\uFF08\u7EC8\u7AEF\u63D0\u793A\uFF09------------------------------------------------

# \u56DE\u7B54\u5F52\u4E00\uFF1Ay/a = allow\uFF1B\u5176\u5B83\uFF08\u542B\u7A7A\u56DE\u8F66\uFF09= deny
.dairh_gate_cli_decide <- function(ans) {
  a <- tolower(trimws(paste(ans, collapse = " ")))
  if (identical(a, "y") || identical(a, "a")) "allow" else "deny"
}

.dairh_gate_cli_ask <- function(tool, args, gate, agent = "main") {
  if (!interactive()) return("deny")
  allow <- .dairh_harness_env$gate_allow %||% character(0)
  if (tool %in% allow) return("allow")
  cat(sprintf(
    "\n  [\u6279\u51C6\u95E8] %s\u8BF7\u6C42\u8C03\u7528 %s \uFF08\u672C\u4F1A\u8BDD\u5DF2\u653E\u884C\uFF1A%s\uFF09\n",
    if (identical(agent, "sub")) "\u5B50\u4EE3\u7406" else "Agent",
    tool,
    if (length(allow)) paste(allow, collapse = ", ") else "\u65E0"
  ))
  cat("    ", .dairh_gate_summary(args, tool), "\n", sep = "")
  ans <- readline(prompt = "    y=\u5141\u8BB8\u4E00\u6B21 / a=\u672C\u4F1A\u8BDD\u603B\u662F\u5141\u8BB8 / \u5176\u5B83=\u62D2\u7EDD\uFF1A ")
  dec <- .dairh_gate_cli_decide(ans)
  if (identical(dec, "allow") && identical(tolower(trimws(ans)), "a")) {
    .dairh_harness_env$gate_allow <- c(allow, tool)
  }
  dec
}

# ---- \u7EDF\u4E00\u5165\u53E3\uFF08.dairh_tool_invoke \u8C03\u7528\uFF09--------------------------------------

# \u8FD4\u56DE "none"\uFF08\u672A\u542F\u7528/\u975E\u53D7\u95E8\u5DE5\u5177\uFF0C\u4E0D\u8BB0 trace\uFF09\u6216 "allow"/"deny"/"timeout"
.dairh_gate_ask <- function(tool, args, state) {
  gate <- state$gate
  if (is.null(gate)) return("none")
  if (!(tool %in% (gate$tools %||% character(0)))) return("none")
  agent <- state$tag %||% "main"
  if (is.function(gate$ask_fn)) {
    d <- tryCatch(gate$ask_fn(tool, args, gate), error = function(e) "deny")
    # \u5F52\u4E00\u5316\uFF1Aas.character \u5265\u6389\u9644\u4EF6\uFF08\u5982 stub \u6302\u7684 note attr\uFF09\u2014\u2014
    # \u4E0D\u5265\u7684\u8BDD identical(d, "allow") \u4F1A\u56E0\u5C5E\u6027\u5DEE\u5F02\u8BEF\u5224\u4E3A\u62D2\u7EDD\uFF1B
    # note \u5355\u72EC\u6302\u56DE\uFF0C\u4F9B harness \u8BFB\u3002
    dec <- if (d %in% c("allow", "deny", "timeout")) as.character(d) else "deny"
    note <- attr(d, "note")
    if (!is.null(note)) attr(dec, "note") <- note
    return(dec)
  }
  if (identical(gate$mode, "panel")) {
    # 0.11 \u4FEE\u590D\uFF1A\u4F1A\u8BDD\u7EA7\u653E\u884C\u540D\u5355\u5728 ask \u8DEF\u5F84\u6B64\u524D\u4ECE\u672A\u88AB\u67E5\u8BE2\u2014\u2014
    # \u201C\u672C\u4F1A\u8BDD\u603B\u662F\u5141\u8BB8\u201D\u70B9 N \u6B21\u90FD\u50CF\u5141\u8BB8\u4E00\u6B21\uFF08\u63D0\u5347\u5199\u8FDB
    # allow_env \u4F46\u4E3B\u7EBF\u7A0B\u8C03\u7528\u6CA1\u4EBA\u8BFB\uFF1B\u53EA\u6709 swarm \u5B50\u8BF7\u6C42\u7684\u626B
    # \u63CF\u8DEF\u5F84\u5403\u5230\u540D\u5355\uFF09\u3002\u547D\u4E2D\u5373\u76F4\u63A5\u653E\u884C\uFF0C\u4E0D\u51FA\u5361\u3002
    ui <- .dairh_gate_ui_for(gate$dir)
    if (!is.null(ui) && !is.null(ui$allow_env) &&
        tool %in% (ui$allow_env$allow %||% character(0))) {
      return("allow")
    }
    return(.dairh_gate_panel_ask(tool, args, gate, agent))
  }
  .dairh_gate_cli_ask(tool, args, gate, agent)
}

# \u62D2\u7EDD/\u8D85\u65F6 \u2192 FAIL \u6587\u672C\uFF08\u6A21\u578B\u636E\u6B64\u6536\u5C3E\u6C47\u62A5\uFF0C\u4E0D\u91CD\u8BD5\uFF09\uFF1B
# note = \u7528\u6237\u5728\u5361\u7247\u8F93\u5165\u6846\u7684\u9644\u8A00\uFF08\u62D2\u7EDD\u65F6\u643A\u5E26\uFF09\uFF0C\u539F\u6587\u8FDB FAIL \u6587\u672C\u2192\u6A21\u578B\u636E\u6B64\u8C03\u6574
.dairh_gate_result <- function(tool, decision, note = NULL) {
  why <- if (identical(decision, "timeout")) {
    "\u7B49\u5F85\u6279\u51C6\u8D85\u65F6\uFF08\u81EA\u52A8\u62D2\u7EDD\uFF09"
  } else {
    "\u7528\u6237\u62D2\u7EDD"
  }
  base_txt <- paste0(
    "FAIL: \uFF08\u6279\u51C6\u95E8\uFF09", why, "\uFF1A\u672C\u6B21 ", tool,
    " \u8C03\u7528\u672A\u83B7\u6279\u51C6\uFF0C\u5DF2\u62E6\u622A\u3002",
    "\u4E0D\u8981\u7ACB\u5373\u91CD\u8BD5\uFF1A\u5148\u5411\u7528\u6237\u8BF4\u660E\u8FD9\u4E00\u6B65\u4F1A\u505A\u4EC0\u4E48\u3001\u5F71\u54CD\u54EA\u4E9B\u6587\u4EF6\uFF0C",
    "\u7528\u6237\u8C03\u6574\u6279\u51C6\u8BBE\u7F6E\u6216\u660E\u786E\u540C\u610F\u540E\u624D\u7EE7\u7EED\u3002"
  )
  if (!is.null(note) && is.character(note) && length(note) == 1L && nzchar(note)) {
    paste0(
      base_txt, "\n\u7528\u6237\u9644\u8A00\uFF08\u8BF7\u4F18\u5148\u6309\u6B64\u610F\u89C1\u8C03\u6574\u65B9\u6848\uFF09\uFF1A",
      paste(note, collapse = "\n")
    )
  } else {
    base_txt
  }
}

# ---- \u9762\u677F\u4E3B\u7EBF\u7A0B\u4FA7\uFF08\u626B\u63CF/\u51B3\u5B9A\uFF0Capp_shiny \u8C03\u7528\uFF09--------------------------

# \u626B\u63CF\u5F85\u6279\u51C6\u8BF7\u6C42\uFF1B\u4F1A\u8BDD\u540D\u5355\u547D\u4E2D\u7684\u76F4\u63A5\u5199\u51B3\u5B9A\uFF08\u4E0D\u51FA\u5361\uFF09\uFF0C
# \u5176\u4F59\u4F5C\u4E3A\u5F85\u5904\u7406\u5217\u8868\u8FD4\u56DE\uFF08list(ids, items)\uFF09
.dairh_gate_scan <- function(dir, allow = character(0)) {
  reqs <- list.files(dir, pattern = "\\.request\\.json$", full.names = TRUE)
  ids <- character(0)
  items <- list()
  for (rp in reqs) {
    id <- sub("\\.request$", "", tools::file_path_sans_ext(basename(rp)))
    dec <- file.path(dir, paste0(id, ".decision"))
    if (file.exists(dec)) next
    info <- tryCatch(
      jsonlite::fromJSON(rp, simplifyVector = TRUE),
      error = function(e) NULL
    )
    if (is.null(info) || is.null(info$tool)) next
    if (as.character(info$tool) %in% allow) {
      .dairh_gate_decide(dir, id, "allow")
      next
    }
    ids <- c(ids, id)
    items[[id]] <- list(
      id = id,
      tool = as.character(info$tool),
      agent = as.character(info$agent %||% "main"),
      summary = as.character(info$summary %||% ""),
      # 0.11 \uFF1A\u5361\u7247\u7626\u7248\u53EF\u89C1\u533A\u4E0E\u6298\u53E0\u5757\uFF08swarm \u6CE8\u5361\u7528\uFF1B\u65E7 request.json
      # \u65E0\u8FD9\u4E24\u5B57\u6BB5\u65F6\u4E3A\u7A7A\uFF0C\u5361\u7247\u81EA\u52A8\u56DE\u843D summary\uFF09
      brief = as.character(info$brief %||% ""),
      detail = as.character(info$detail %||% "")
    )
  }
  list(ids = ids, items = items)
}

# \u5199\u51B3\u5B9A\u6587\u4EF6\uFF08\u4EC5 allow/deny\uFF1B\u5176\u5B83\u503C\u5FFD\u7565\uFF09
.dairh_gate_decide <- function(dir, id, decision) {
  d <- switch(decision, allow = "allow", deny = "deny", NULL)
  if (is.null(d)) return(invisible(FALSE))
  # atomic publish: tmp+rename so the wait loops never observe a 0-byte file
  fin <- file.path(dir, paste0(id, ".decision"))
  tmp <- paste0(fin, ".tmp")
  ok <- tryCatch({
    con <- file(tmp, open = "wb")
    writeBin(charToRaw(d), con)
    close(con)
    TRUE
  }, error = function(e) FALSE)
  if (!ok) {
    unlink(tmp, force = TRUE)
    return(invisible(FALSE))
  }
  if (!isTRUE(file.rename(tmp, fin))) unlink(tmp, force = TRUE)
  invisible(TRUE)
}
