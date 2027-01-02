# \u901A\u7528\u5C0F\u5DE5\u5177 ---------------------------------------------------------------

`%||%` <- function(x, y) if (is.null(x) || length(x) == 0L || is.na(x)[1]) y else x

# \u622A\u65AD\u5B57\u7B26\u4E32\uFF0C\u8D85\u957F\u53EA\u4FDD\u7559\u5934\u5C3E
.dai_clip <- function(x, max_chars = 6000) {
  x <- as.character(x)
  if (!length(x)) return("")
  s <- paste(x, collapse = "\n")
  if (nchar(s, type = "chars") <= max_chars) return(s)
  head <- substring(s, 1, floor(max_chars * 0.7))
  tailc <- substring(s, nchar(s, type = "chars") - floor(max_chars * 0.25) + 1)
  paste0(head, "\n...\uFF08\u5185\u5BB9\u8FC7\u957F\uFF0C\u5DF2\u622A\u65AD\uFF09...\n", tailc)
}

# \u884C\u53F7\u683C\u5F0F\u5316
.dai_numbered <- function(lines, from = 1L) {
  w <- max(3L, nchar(as.character(from + length(lines) - 1L)))
  paste0(sprintf(sprintf("%%%dd| ", w), seq.int(from, from + length(lines) - 1L)), lines)
}

# \u4ECE document_position \u63D0\u53D6\u884C\u53F7\u3002rstudioapi \u7684 document_position \u662F\u5E26\u540D\u5B57\u7684
# \u539F\u5B50\u6570\u503C\u5411\u91CF structure(c(row=, column=), class=...)\uFF0C\u4E0D\u662F list\u2014\u2014\u5BF9\u5B83\u7528
# $ \u53D6 row \u4F1A\u62A5 "$ operator is invalid for atomic vectors"\uFF080.4 \u73B0\u573A\u4E8B\u6545\uFF1A
# \u53EA\u8981\u771F\u6709\u9009\u533A\uFF0C\u4E0A\u4E0B\u6587\u9009\u533A\u5757\u5C31\u70B8/\u88AB\u541E\uFF09\u3002[[ ]] \u5BF9\u539F\u5B50\u547D\u540D\u5411\u91CF\u4E0E list \u90FD\u6210\u7ACB\u3002
.dairh_pos_row <- function(pos, default = 1L) {
  if (is.null(pos)) return(default)
  r <- tryCatch(pos[["row"]], error = function(e) NULL)
  if (is.null(r) && is.numeric(pos) && length(pos) >= 1L) r <- pos[[1L]]
  r <- suppressWarnings(as.integer(r))
  if (is.na(r)) default else r
}

# \u53EF\u89C2\u6D4B\u65E5\u5FD7\uFF080.15\uFF0C\uFF09-------------------------------------------------------------
# \u9ED8\u9ED8\u8BA4\u9759\u9ED8\uFF1A\u4EC5\u5F53 DAIRH_DEBUG=1 \u6216 option(daiRH.debug = TRUE \u65F6\u624D\u628A
# [daiRH:<tag>] <\u65F6\u95F4\u6233> <msg> \u5199\u5230 stderr()\u3002\u7ED9\u65B0\u94FE\u8DEF\uFF08\u6307\u4EE4\u6D88\u8D39\u3001\u5B58\u6863
# \u539F\u5B50\u5199\u3001worker \u542F\u505C\u3001swarm \u7B49\u5F85\uFF09\u7684 tryCatch \u964D\u7EA7\u5206\u652F\u7528\uFF1A\u964D\u7EA7\u524D\u5148
# \u628A\u771F\u5B9E\u5F02\u5E38\u8BB0\u4E0B\u6765\uFF0C\u4E0D\u518D\u65E0\u58F0\u541E\u6389\u3002
# \u7EA2\u7EBF\uFF1A\u65E5\u5FD7\u91CC\u4E0D\u5F97\u51FA\u73B0 panel_token / api_key / \u5BC6\u94A5\u5B57\u6BB5\u7684\u503C\u2014\u2014
# \u8C03\u7528\u65B9\u4E0D\u4F20\u5BC6\u94A5\uFF0C\u8FD9\u91CC\u518D\u6309\u5B57\u6BB5\u540D\u4E0E\u5BC6\u94A5\u5F62\u6001\u505A\u4E00\u9053\u515C\u5E95\u8131\u654F\u3002
.dairh_log_on <- function() {
  if (identical(Sys.getenv("DAIRH_DEBUG"), "1")) return(TRUE)
  isTRUE(getOption("daiRH.debug"))
}

# \u8131\u654F\uFF1A\u547D\u540D\u5B57\u6BB5\uFF08api_key / panel_token / relay_token / token / secret \u2026\uFF09\u7684\u503C\u3001
# Bearer \u51ED\u8BC1\u4E0E\u5BC6\u94A5\u5F62\u6001\u5B57\u9762\u91CF\uFF08sk-\u2026\uFF09\u4E00\u5F8B\u66FF\u6362\u4E3A <redacted>\u3002
.dairh_log_scrub <- function(x) {
  s <- paste(as.character(x %||% ""), collapse = " ")
  if (!nzchar(s)) return(s)
  s <- gsub("(?i)bearer[[:space:]]+[A-Za-z0-9._~+/=-]+", "Bearer <redacted>",
    s, perl = TRUE)
  s <- gsub("\\bsk-[A-Za-z0-9_-]{6,}", "sk-<redacted>", s, perl = TRUE)
  s <- gsub(
    paste0("(?i)(api[_-]?key|panel[_-]?token|relay[_-]?token|token|secret|",
      "password|authorization)([\"']?[[:space:]]*[:=][[:space:]]*)",
      "(\"[^\"]*\"|'[^']*'|[^[:space:],;}]+)"),
    "\\1\\2<redacted>", s, perl = TRUE
  )
  s
}

.dairh_log <- function(tag, msg) {
  if (!.dairh_log_on()) return(invisible(NULL))
  line <- paste0(
    "[daiRH:", as.character(tag %||% "general")[[1]], "] ",
    format(Sys.time(), "%Y-%m-%dT%H:%M:%OS3"), " ",
    .dairh_log_scrub(msg)
  )
  tryCatch(cat(line, "\n", sep = "", file = stderr()), error = function(e) NULL)
  invisible(NULL)
}

# \u964D\u7EA7\u524D\u7684\u7EDF\u4E00\u53E3\u5F84\uFF1A\u8BB0\u4E0B\u5F02\u5E38\u518D\u8FD4\u56DE fallback\uFF08\u4EC5\u5728 debug \u5F00\u65F6\u4EA7\u751F\u8F93\u51FA\uFF09\u3002
.dairh_log_error <- function(tag, e, fallback = NULL) {
  .dairh_log(tag, paste0("ERROR: ", conditionMessage(e)))
  fallback
}
