# DaiRH \u6279\u51C6\u95E8\uFF08approval gate\uFF09----------------------------------------------
# \u6CBB\u7406\u5149\u8C31\u4E2D\u95F4\u6863\uFF1A\u6784\u5EFA\uFF08\u5168\u4FE1\u4EFB\uFF09\u21C4 \u6279\u51C6\uFF08\u9010\u6B21/\u4F1A\u8BDD\u7EA7\u653E\u884C\uFF09\u21C4 \u8BA1\u5212\uFF08\u7269\u7406\u88C1\u526A\uFF09\u3002
# \u53D8\u66F4\u7C7B\u5DE5\u5177\uFF08\u9ED8\u8BA4 create_file/edit_file/run_r_code\uFF0Cconfirm_tools \u53EF\u914D\uFF09\u5728\u9884\u94A9\u5B50\u653E\u884C\u540E\u3001
# \u6267\u884C\u524D\u6302\u95F8\uFF1A\u7B49\u7528\u6237\u51B3\u5B9A\uFF0C\u8D85\u65F6\u81EA\u52A8\u62D2\u7EDD\uFF08\u5411\u5B89\u5168\u4FA7\u5931\u8D25\uFF09\u3002
# \u4E24\u4E2A\u5185\u7F6E\u540E\u7AEF + \u4E00\u4E2A\u6CE8\u5165\u70B9\uFF1A
#   - \u9762\u677F\uFF08mode="panel"\uFF09\uFF1A\u5DE5\u5177\u5FAA\u73AF\u8DD1\u5728 shinychat ExtendedTask \u7684 mirai worker
#     \u8FDB\u7A0B\uFF08\u524D\u63D0\uFF1A\u9762\u677F\u5DF2\u8BBE mirai::daemons\u2014\u2014\u4E0D\u8BBE\u65F6 ExtendedTask \u540C\u6B65\u56DE\u9000\u3001
#     \u5DE5\u5177\u5FAA\u73AF\u5360\u6B7B\u4E3B\u7EBF\u7A0B\uFF0C\u8F6E\u8BE2\u4F1A\u81EA\u9501\uFF1Bapp_shiny \u5DF2\u5728 server \u5934\u90E8\u8BBE\u597D\uFF09\uFF0C
#     \u4E0E Shiny \u4E3B\u7EBF\u7A0B\u8DE8\u8FDB\u7A0B\u2014\u2014\u7528\u6587\u4EF6\u534F\u8BAE\u63E1\u624B\uFF08<dir>/<id>.request.json \u2192 .decision\uFF09\uFF1B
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

# ---- \u9762\u677F\u540E\u7AEF\uFF08\u6587\u4EF6\u534F\u8BAE\uFF09------------------------------------------------

# \u843D\u4E00\u4E2A\u6279\u51C6\u8BF7\u6C42\u6587\u4EF6\uFF0C\u8FD4\u56DE\u4F1A\u8BDD\u5185\u552F\u4E00 id\uFF08\u4EC5 [A-Za-z0-9-]\uFF0C\u9009\u62E9\u5668/\u6587\u4EF6\u540D\u4E24\u5B89\u5168\uFF09
.dairh_gate_panel_request <- function(dir, tool, agent, summary = "") {
  id <- sprintf(
    "g%d-%s",
    as.integer(Sys.time()),
    paste0(sprintf("%04x", sample.int(65535, 4L)), collapse = "")
  )
  body <- jsonlite::toJSON(list(
    id = id, tool = tool, agent = agent, summary = summary,
    pid = Sys.getpid(), # \u53D1\u8D77\u65B9 pid\uFF08\u5BF9\u8D26\u7528\uFF1A\u4E3B\u7EBF\u7A0B\u540C pid\uFF0Cworker \u4E3A\u5B50 pid\uFF09
    ts = format(Sys.time(), "%Y-%m-%d %H:%M:%OS3")
  ), auto_unbox = TRUE, null = "null")
  con <- file(file.path(dir, paste0(id, ".request.json")), open = "wb")
  on.exit(close(con), add = TRUE)
  writeBin(charToRaw(enc2utf8(paste0(body, "\n"))), con)
  id
}

# \u8F6E\u8BE2\u51B3\u5B9A\u6587\u4EF6\uFF1B\u5230\u671F\u4ECD\u65E0\u51B3\u5B9A \u2192 "timeout"\uFF08\u8C03\u7528\u65B9\u8D1F\u8D23\u81EA\u52A8\u62D2\u7EDD\u8BED\u4E49\uFF09\u3002
# \u5173\u952E\uFF1A\u7B49\u5F85\u4E0D\u80FD\u949F\u6B7B\u4E8B\u4EF6\u5FAA\u73AF\u2014\u2014\u5DE5\u5177\u5FAA\u73AF\u5B9E\u6D4B\u53EF\u80FD\u540C\u6B65\u8DD1\u5728 Shiny \u4E3B\u7EBF\u7A0B
# \uFF08shiny 1.14.0 \u5B9E\u6D4B\uFF1AExtendedTask \u5728 daemons \u5DF2\u8BBE\u65F6\u4ECD\u540C\u6B65\u6267\u884C invoke\uFF09\uFF0C\u6545\u7528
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
      break
    }
    if (difftime(Sys.time(), t0, units = "secs") >= timeout) break
    tryCatch(later::run_now(poll), error = function(e) Sys.sleep(poll))
  }
  if (!length(out) || is.na(out) || !nzchar(out)) out <- "timeout"
  out
}

# ---- \u9762\u677F\u76F4\u8FDE\u6A21\u5F0F\uFF08\u5DE5\u5177\u5FAA\u73AF\u540C\u6B65\u8DD1\u5728 Shiny \u4E3B\u7EBF\u7A0B\u65F6\u7684\u552F\u4E00\u6D3B\u8DEF\uFF09--------
# \u5B9E\u6D4B\u57FA\u51C6\uFF08daiRH-outputs/tmp-e2e\uFF0Cshiny 1.14.0 + mirai 2.7.1\uFF09\uFF1A
#   - mirai::mirai() \u5728 daemons \u5DF2\u8BBE\u65F6\u6B63\u5E38\u5F02\u6B65\u6D3E\u53D1\uFF1B
#   - \u4F46 shiny::ExtendedTask$invoke \u5728 daemons \u5DF2\u8BBE\u65F6\u4ECD\u540C\u6B65\u6267\u884C\uFF08\u5DE5\u5177\u5FAA\u73AF\u5360\u636E\u4E3B\u7EBF\u7A0B\uFF09\uFF1B
#   - shiny \u7684 invalidateLater \u56DE\u8C03\u4E0D\u5728\u5168\u5C40 later \u961F\u5217\u4E0A\uFF0Crun_now \u6CF5\u4E0D\u52A8\u5B83\u2014\u2014
#     \u56E0\u6B64 observer \u679C\u6784\uFF08\u626B\u63CF/\u6E32\u67D3/\u70B9\u51FB\uFF09\u5728\u540C\u6B65\u5DE5\u5177\u5FAA\u73AF\u91CC\u5168\u90E8\u9965\u6B7B\uFF0C
#     \u6279\u51C6\u5361\u6C38\u8FDC\u51FA\u4E0D\u6765\u3002
# \u76F4\u8FDE\u6A21\u5F0F\uFF1A\u7B49\u5F85\u5FAA\u73AF\u81EA\u5DF1\u626B\u63CF\u6587\u4EF6\u3001\u81EA\u5DF1\u6CE8\u5165\u5361\uFF08sendCustomMessage\uFF09\u3001
# \u81EA\u5DF1\u76F4\u8BFB session$input \u62FF\u70B9\u51FB\u3001\u81EA\u5DF1\u6CF5 httpuv/later I/O\u3002\u4E0D\u4F9D\u8D56\u4EFB\u4F55
# \u54CD\u5E94\u5F0F\u673A\u5236\uFF0C\u5BF9\u540C\u6B65/\u5F02\u6B65\u4E24\u79CD\u4E16\u754C\u90FD\u9C81\u68D2\u3002
# \u6CE8\u518C\u8868\uFF1Aharness env \u91CC\u6302\u9762\u677F\u4E3B\u7EBF\u7A0B\u7684 session/\u653E\u884C\u540D\u5355\uFF08\u4E0D\u8FDB state\uFF0C
# \u907F\u514D session \u88AB\u5E8F\u5217\u5316\u8FDB worker\uFF09\uFF1Bworker \u4FA7\u8BFB\u5230 NULL \u65F6\u56DE\u843D\u7EAF\u6587\u4EF6\u8F6E\u8BE2\u3002

# ---- \u51B3\u7B56\u4E2D\u7EE7\uFF08\u72EC\u7ACB\u5B50\u8FDB\u7A0B\uFF09----------------------------------------------
# \u5DE5\u5177\u5FAA\u73AF\u540C\u6B65\u5360\u636E\u9762\u677F\u4E3B\u7EBF\u7A0B\u65F6\uFF0Cshiny \u8F93\u5165\u961F\u5217\u88AB busyCount \u51BB\u7ED3
# \uFF08shiny 1.15 \u6E90\u7801\uFF1acycleStartAction \u4EC5\u5728 busyCount==0 \u65F6\u6D88\u8D39\uFF09\uFF0C\u6D4F\u89C8\u5668\u7684
# Shiny.onInputChange \u51B3\u5B9A\u6C38\u8FDC\u843D\u4E0D\u4E0B\uFF1B\u800C\u9762\u677F\u8FDB\u7A0B\u5185\u7684 httpuv \u56DE\u8C03\u4E5F\u6CF5\u4E0D\u52A8\u3002
# \u89E3\u6CD5\uFF1A\u4E2D\u7EE7\u8DD1\u5728\u72EC\u7ACB\u5B50\u8FDB\u7A0B\uFF08callr::r_bg\uFF0C\u81EA\u5E26 service \u5FAA\u73AF\u2014\u2014\u4E0E\u672C\u9879\u76EE
# \u8DE8\u8FDB\u7A0B\u56DE\u5F52\u6D4B\u8BD5\u540C\u673A\u5236\uFF09\uFF1A\u5361\u7247 onclick fetch \u5B83\uFF0C\u5B83\u76F4\u63A5\u5199\u51B3\u5B9A\u6587\u4EF6\uFF1B
# \u7B49\u5F85\u5FAA\u73AF\u7EAF\u6587\u4EF6\u8F6E\u8BE2\u5373\u53EF\u3002\u4E2D\u7EE7\u4EC5\u76D1 127.0.0.1\uFF0C\u968F\u9762\u677F\u505C\u6B62\u800C\u9000\u51FA\u3002

.dairh_gate_relay_start <- function(dir, mins = 30) {
  px <- callr::r_bg(
    func = function(d, minutes) {
      # httpuv \u7ECF :: \u8C03\u7528\u81EA\u52A8\u52A0\u8F7D\u547D\u540D\u7A7A\u95F4\uFF08\u5305\u5185\u4EE3\u7801\u7981\u7528 library()\uFF0C
      # R CMD check \u9759\u6001\u626B\u63CF\u4F1A\u62A5 WARNING\uFF0C\u56db\u5E73\u53F0\u540C\u65F6\u547D\u4E2D\uFF09
      decide <- function(dir0, id, what) {
        if (!(what %in% c("allow", "deny")) || !nzchar(id) ||
            !grepl("^[A-Za-z0-9-]+$", id)) return(FALSE)
        con <- tryCatch(file(file.path(dir0, paste0(id, ".decision")),
          open = "wb"), error = function(e) NULL)
        if (is.null(con)) return(FALSE)
        writeBin(charToRaw(what), con)
        close(con)
        TRUE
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
      for (pt in sample.int(20000, 50L) + 20000L) {
        srv <- tryCatch(httpuv::startServer("127.0.0.1", pt, list(
          call = function(req) {
            qs <- req$QUERY_STRING %||% ""
            id <- getq(qs, "id")
            what <- getq(qs, "what")
            note <- getq(qs, "note")
            always <- identical(what, "always")
            ok <- decide(d, id, if (always) "allow" else what)
            if (ok && always) {
              con <- tryCatch(file(file.path(d, paste0(id, ".always")),
                open = "wb"), error = function(e) NULL)
              if (!is.null(con)) { writeBin(charToRaw("1"), con); close(con) }
            }
            # \u9644\u8A00\uFF08\u53EF\u9009\uFF09\uFF1A\u7528\u6237\u5728\u5361\u7247\u8F93\u5165\u6846\u91CC\u7684\u610F\u89CF\uFF0C
            # \u843D <id>.note \u6587\u4EF6\uFF0C\u7B49\u5F85\u6BB5\u8BFB\u540E\u9644\u8FDB\u5DE5\u5177\u7ED3\u679C/\u62D2\u7EDD\u6587\u672C
            if (ok && nzchar(note)) {
              con <- tryCatch(file(file.path(d, paste0(id, ".note")),
                open = "wb"), error = function(e) NULL)
              if (!is.null(con)) {
                writeBin(charToRaw(enc2utf8(note)), con)
                close(con)
              }
            }
            list(status = 200L, headers = list(
              "Content-Type" = "text/plain",
              "Access-Control-Allow-Origin" = "*",
              "Access-Control-Allow-Headers" = "*"),
              body = if (ok) "daiRH-gate-ok" else "daiRH-gate-reject")
          }
        )), error = function(e) NULL)
        if (!is.null(srv)) { port <- pt; break }
      }
      if (is.null(srv)) return("no-port")
      # \u53D1\u5E03\u4E2D\u7EE7 URL\uFF08\u7236\u8FDB\u7A0B\u8F6E\u8BE2\u8FD9\u4E2A\u6587\u4EF6\u62FF\u5730\u5740\uFF09
      con <- tryCatch(file(file.path(d, "relay-url.txt"), open = "wb"),
        error = function(e) NULL)
      if (!is.null(con)) {
        writeBin(charToRaw(sprintf("http://127.0.0.1:%d/decide", pt)), con)
        close(con)
      }
      end <- Sys.time() + minutes * 60
      while (Sys.time() < end) {
        # httpuv \u540E\u53F0\u7EBF\u7A0B\u6A21\u5F0F\u4E0B\u56DE\u8C03\u6392\u5728\u5168\u5C40 later \u961F\u5217\uFF0C
        # \u5FC5\u987B\u7528 run_now \u6CF5\uFF08service() \u5728\u8BE5\u6A21\u5F0F\u4E0B\u4E0D\u8BFB\u5E27\uFF09
        tryCatch(later::run_now(0.1), error = function(e) NULL)
        Sys.sleep(0.02)
      }
      srv$stopServer()
      "done"
    },
    args = list(d = dir, minutes = mins)
  )
  # \u7B49\u5B50\u8FDB\u7A0B\u628A\u7AEF\u53E3\u5199\u51FA\uFF08\u5E26\u8D85\u65F6\u517C\u5BB9\uFF09\uFF1A\u5B50\u8FDB\u7A0B\u628A URL \u843D\u5728 gate \u76EE\u5F55\u3002
  # \u9884\u7B97 20s\uFF08\u5D4C\u5957 callr \u542F\u52A8\u6162\uFF1A\u771F\u9762\u677F\u91CC relay \u5B50\u8FDB\u7A0B\u8981\u51B7\u542F R+httpuv\uFF09
  url <- ""
  for (i in 1:200) {
    f <- file.path(dir, "relay-url.txt")
    if (file.exists(f)) {
      url <- trimws(readLines(f, warn = FALSE)[[1]])
      break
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
  list(process = px, url = url)
}

.dairh_gate_relay_stop <- function(relay) {
  if (is.null(relay)) return(invisible(FALSE))
  tryCatch(relay$process$kill(), error = function(e) NULL)
  invisible(TRUE)
}

.dairh_gate_panel_card <- function(id, tool, agent, summary, relay_url = "") {
  who <- if (identical(agent, "sub")) "\u5B50\u4EE3\u7406" else "Agent"
  btn <- function(what, label, cls, with_note = FALSE) {
    # \u51B3\u7B56\u8D70\u4E2D\u7EE7 fetch\uFF08\u5199\u51B3\u5B9A\u6587\u4EF6\uFF0C\u4E0D\u7ECF shiny \u8F93\u5165\u961F\u5217\u2014\u2014\u540C\u6B65\u5DE5\u5177
    # \u5FAA\u73AF\u671F\u95F4\u8BE5\u961F\u5217\u88AB busyCount \u51BB\u7ED3\uFF09\uFF1B\u65E0\u4E2D\u7EE7\u65F6\u56DE\u843D onInputChange\u3002
    # with_note = TRUE \u65F6\u643A\u5E36\u8F93\u5165\u6846\u91CC\u7684\u9644\u8A00\uFF08encodeURIComponent \u540E\u8D70 note \u53C2\u6570\uFF09
    if (nzchar(relay_url)) {
      note_js <- if (with_note) {
        paste0(
          "var n=document.getElementById('gate_note_", id, "').value;",
          "u += '&note=' + encodeURIComponent(n);"
        )
      } else ""
      sprintf(
        "<button class='btn %s btn-sm' style='margin-left:6px' onclick=\"(function(){var u='%s?id=%s&what=%s';%sfetch(u)})()\">%s</button>",
        cls, relay_url, id, what, note_js, label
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
    if (nzchar(summary)) paste0(
      "<div style='color:#666;margin-top:2px;word-break:break-all;'>",
      htmltools::htmlEscape(.dai_clip(summary, 200)), "</div>"
    ) else "",
    if (nzchar(relay_url)) paste0(
      "<div style='margin:6px 0 2px 0;'>",
      "<input id='gate_note_", id, "' type='text' placeholder='\u9644\u8A00\uFF1A\u7ED9 Agent \u7684\u610F\u89CF / \u8C03\u6574\u8981\u6C42\uFF08\u53EF\u7A7A\uFF09'",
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
  ui <- .dairh_harness_env$panel_gate_ui
  relay_url_now <- as.character(ui$relay_url %||% "")
  card_url <- "" # \u5DF2\u53D1\u5361\u7247\u6240\u7528\u7684\u4E2D\u7EE7 URL\uFF08\u7A7A = \u56DE\u843D\u7248\uFF09\uFF1B\u4E2D\u7EE7\u665A\u5230\u65F6\u6362\u7247
  last_tick <- NULL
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
            # \u64A4\u5361\uFF1A\u547B\u6D4F\u89C8\u89C8\u5668\u7AEF\u79FB\u9664\u5BF9\u5E94\u5361\u7247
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
      # \u4E2D\u7EE7\u7684\u201C\u672C\u4F1A\u8BDD\u603B\u662F\u5141\u8BB8\u201D\uFF1A\u51B3\u5B9A=allow \u4E14\u5B58\u5728 .always \u6807\u8BB0
      # \u2192 \u628A\u5DE5\u5177\u63D0\u8FDB\u4F1A\u8BDD\u7EA7\u653E\u884C\u540D\u5355\uFF08\u540E\u7EED\u8C03\u7528\u4E0D\u518D\u51FA\u5361\uFF09
      if (identical(out, "allow") &&
          file.exists(file.path(dir, paste0(id, ".always")))) {
        tg_tool <- tryCatch({
          info0 <- jsonlite::fromJSON(file.path(dir, paste0(id, ".request.json")),
            simplifyVector = TRUE)
          as.character(info0$tool)
        }, error = function(e) "")
        if (nzchar(tg_tool) && !is.null(ui) &&
            !(tg_tool %in% ui$allow_env$allow)) {
          ui$allow_env$allow <- c(ui$allow_env$allow, tg_tool)
        }
      }
      # \u9644\u8A00\uFF08\u53EF\u9009\uFF09\uFF1A\u7528\u6237\u5728\u5361\u7247\u8F93\u5165\u6846\u7684\u610F\u89CF\uFF0C\u6302 attr \u5E26\u51FA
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
    if (difftime(Sys.time(), t0, units = "secs") >= timeout) break
    # \u5065\u5EB7\u63A2\u9488\uFF1A\u9ED8\u8BA4\u9759\u9ED8\uFF1B\u8BBE DAIRH_GATE_DEBUG=1 \u624D\u843D stderr\uFF08\u6392\u969C\u7528\uFF09
    if (identical(Sys.getenv("DAIRH_GATE_DEBUG"), "1")) {
      tick <- as.integer(floor(as.numeric(difftime(Sys.time(), t0, units = "secs"))))
      if (!identical(tick, last_tick)) {
        last_tick <- tick
        if (tick %% 3 == 0) {
          cat(sprintf("GATE-WAIT t=%ds relay-alive=%s dir-files=%s\n",
            tick,
            if (!is.null(ui$relay_process)) isTRUE(ui$relay_process$is_alive()) else NA,
            paste(list.files(dir), collapse = ",")), file = stderr())
        }
      }
    }
    # \u4E2D\u7EE7 URL \u53EF\u80FD\u8FDF\u5230\uFF08\u5D4C\u5957 callr \u51B7\u542F\u52A8\u6162\uFF09\uFF1A\u6BCF\u8F6E\u91CD\u8BFB\uFF0C
    # \u4E4B\u524D\u5DF2\u53D1\u7684\u56DE\u843D\u7248\u5361\uFF08onInputChange \u5728\u540C\u6B65\u5FAA\u73AF\u91CC\u6B7B\u8DEF\uFF09\u8981\u6362\u6210 fetch \u7248
    if (!nzchar(relay_url_now)) {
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
        relay_url_now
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
      id <- .dairh_gate_panel_request(dir, tool, agent, .dairh_gate_summary(args, tool))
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
  ui <- .dairh_harness_env$panel_gate_ui
  if (!is.null(ui) && !is.null(ui$session)) {
    tryCatch(
      ui$session$sendCustomMessage("dairh-gate-clear", list(id = id)),
      error = function(e) NULL
    )
  }
  dec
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
    # \u5F52\u4E00\u5316\uFF1Aas.character \u5265\u63C9\u9644\u4EF6\uFF08\u5982 stub \u6302\u7684 note attr\uFF09\u2014\u2014
    # \u4E0D\u5265\u7684\u8BDD identical(d, "allow") \u4F1A\u56E0\u5C5E\u6027\u5DEE\u5F02\u8BEF\u5224\u4E3A\u62D2\u7EDD\uFF1B
    # note \u5355\u72EC\u6302\u56DE\uFF0C\u4F9B harness \u8BFB\u3002
    dec <- if (d %in% c("allow", "deny", "timeout")) as.character(d) else "deny"
    note <- attr(d, "note")
    if (!is.null(note)) attr(dec, "note") <- note
    return(dec)
  }
  if (identical(gate$mode, "panel")) {
    return(.dairh_gate_panel_ask(tool, args, gate, agent))
  }
  .dairh_gate_cli_ask(tool, args, gate, agent)
}

# \u62D2\u7EDB/\u8D85\u65F6 \u2192 FAIL \u6587\u672C\uFF08\u6A21\u578B\u636E\u6B64\u6536\u5C3E\u6C47\u62A5\uFF0C\u4E0D\u91CD\u8BD5\uFF09\uFF1B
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
      summary = as.character(info$summary %||% "")
    )
  }
  list(ids = ids, items = items)
}

# \u5199\u51B3\u5B9A\u6587\u4EF6\uFF08\u4EC5 allow/deny\uFF1B\u5176\u5B83\u503C\u5FFD\u7565\uFF09
.dairh_gate_decide <- function(dir, id, decision) {
  d <- switch(decision, allow = "allow", deny = "deny", NULL)
  if (is.null(d)) return(invisible(FALSE))
  con <- file(file.path(dir, paste0(id, ".decision")), open = "wb")
  on.exit(close(con), add = TRUE)
  writeBin(charToRaw(d), con)
  invisible(TRUE)
}
