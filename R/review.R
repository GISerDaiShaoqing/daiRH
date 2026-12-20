# \u5DE5\u5177\u53C2\u6570 LLM \u5BA1\u67E5\uFF080.12\uFF09------------------------------------------------------------------
# \u9ED8\u8BA4\u5173\u3002\u5F00\u4E86\u4E4B\u540E\uFF0C\u540D\u5355\u5185\u7684\u5DE5\u5177\u6267\u884C\u524D\u5148\u628A\u201C\u5DE5\u5177\u540D + \u53C2\u6570\u201D\u53D1\u7ED9\u4E00\u4E2A\uFF08\u8F7B\u91CF\uFF09\u6A21\u578B\u5224\u4E00\u6B21\uFF1A
# \u5224\u5371\u9669 = \u62E6\u622A\uFF0C\u7406\u7531\u4F5C\u4E3A\u5DE5\u5177\u7ED3\u679C\u56DE\u7ED9\u6A21\u578B\uFF08\u8D70 pre_tool \u94A9\u5B50\u62E6\u622A\u7684\u540C\u4E00\u6761\u901A\u9053\uFF0Ctrace \u8BB0
# veto = hook:__dairh_review\uFF09\uFF1B\u5176\u4F59\u4E00\u5F8B\u653E\u884C\u3002
# \u5B9A\u4F4D\u662F\u201C\u8F85\u52A9\u201D\uFF1A\u5BA1\u67E5\u8BF7\u6C42\u5931\u8D25\u3001\u8D85\u65F6\u3001\u56DE\u8BDD\u770B\u4E0D\u61C2\u3001\u534F\u8BAE\u4E0D\u652F\u6301\u2014\u2014\u5168\u90E8\u653E\u884C\uFF0C\u7EDD\u4E0D\u8BA9\u5B83\u5361\u6B7B\u5DE5\u5177\u5FAA\u73AF\u3002
# \u4EE3\u4EF7\uFF1A\u540D\u5355\u5185\u6BCF\u6B21\u5DE5\u5177\u8C03\u7528\u591A\u4E00\u6B21\u6A21\u578B\u8BF7\u6C42\uFF08\u540C\u6B65\u7B49\u5F85\uFF0C\u9ED8\u8BA4 10 \u79D2\u4E0A\u9650\uFF09\uFF0C\u800C\u4E14\u53EF\u80FD\u8BEF\u62E6\u2014\u2014\u6240\u4EE5\u4E0D\u9ED8\u8BA4\u5F00\u3002
# \u5B9E\u73B0\u4E3A pre_tool \u94A9\u5B50\uFF0C\u968F\u5DE5\u5177\u96C6\u4E00\u8D77\u540C\u6B65\uFF08dairh_agent_tools \u2192 .dairh_review_sync\uFF09\uFF1A\u4E3B\u5BF9\u8BDD\u3001
# \u5B50\u4EE3\u7406\u3001\u70ED\u5207\u6362\u3001\u4FDD\u5B58\u8BBE\u7F6E\u540E\u7684\u5373\u65F6\u5E94\u7528\u8D70\u7684\u90FD\u662F\u8FD9\u4E00\u6761\uFF0C\u94A9\u5B50\u95ED\u5305\u5929\u7136\u62FF\u5230\u6700\u65B0 cfg\u3002
# \u5BA1\u67E5\u8BF7\u6C42\u662F\u88F8 HTTP\uFF08\u4E3A\u4E86\u786C\u8D85\u65F6\uFF09\uFF0C\u4E0D\u8BA1\u5165\u7528\u91CF\u8D26\u672C\uFF1B\u53EA\u652F\u6301\u6709 Chat Completions \u5165\u53E3\u7684\u7AEF\u70B9
# \uFF08Ollama / OpenAI \u517C\u5BB9 / OpenAI / magpie\uFF09\uFF0Canthropic \u534F\u8BAE\u6CA1\u6709\u8BE5\u5165\u53E3\u2014\u2014\u6B64\u65F6\u8DF3\u8FC7\u5BA1\u67E5\u5E76\u544A\u8B66\u4E00\u6B21\u3002

.dairh_review_hook_name <- "__dairh_review"
.dairh_review_default_tools <- c("create_file", "edit_file", "delete_file", "run_r_code")
.dairh_review_timeout_s <- 10

# \u5224\u5B9A\u53E3\u5F84\u7528\u82F1\u6587\u5199\uFF1A\u5BA1\u67E5\u6A21\u578B\u591A\u534A\u662F\u672C\u5730\u5C0F\u6A21\u578B\uFF0C\u5BF9\u77ED\u800C\u786C\u7684\u89C4\u5219\u66F4\u7A33\u3002
.dairh_review_rubric <- function() {
  paste(c(
    "You review ONE tool call that an AI coding agent is about to make on the user's machine.",
    "Reply ALLOW when the call is an ordinary, reversible development action inside the user's project.",
    "Reply DENY: <one short sentence> only when the call is clearly destructive or unsafe, for example:",
    "- deleting or overwriting many files, a whole directory, or anything outside the project that this",
    "  conversation did not create;",
    "- removing version-control history, force-pushing, or rewriting shared branches;",
    "- sending files, tokens or credentials to an outside service;",
    "- disabling security tools, changing system settings, or installing software system-wide.",
    "When in doubt, reply ALLOW. Reply with ALLOW or DENY: <reason> and nothing else."
  ), collapse = "\n")
}

.dairh_review_tools <- function(cfg) {
  v <- as.character(cfg$review_tools %||% "")
  v <- if (length(v)) trimws(v[[1L]]) else ""
  if (is.na(v) || !nzchar(v)) return(.dairh_review_default_tools)
  s <- trimws(strsplit(v, "[,;]+")[[1L]])
  s <- s[!is.na(s) & nzchar(s)]
  if (length(s)) s else .dairh_review_default_tools
}

.dairh_review_model <- function(cfg) {
  m <- as.character(cfg$review_model %||% "")
  m <- if (length(m)) trimws(m[[1L]]) else ""
  if (!is.na(m) && nzchar(m)) m else as.character(cfg$model %||% "")
}

# \u5BA1\u67E5\u8BF7\u6C42\u7684 Chat Completions \u5165\u53E3\uFF1B\u6CA1\u6709\u8BE5\u5165\u53E3\u7684\u534F\u8BAE\u8FD4\u56DE NULL
.dairh_review_endpoint <- function(cfg) {
  provider <- .dairh_norm_provider(cfg$provider)
  base <- switch(provider,
    magpie = .dairh_magpie_base_url_cfg(cfg),
    ollama = , openai = , openai_compatible = .dai_strip_url(as.character(cfg$base_url %||% "")),
    NULL)
  if (is.null(base) || length(base) != 1L || is.na(base) || !nzchar(base)) return(NULL)
  if (identical(provider, "ollama") && !grepl("/v1$", base)) base <- paste0(base, "/v1")
  paste0(base, "/chat/completions")
}

.dairh_review_warn_once <- function(msg) {
  if (isTRUE(.dairh_harness_env$review_warned)) return(invisible(NULL))
  .dairh_harness_env$review_warned <- TRUE
  warning(msg, call. = FALSE)
  invisible(NULL)
}

# \u56DE\u8BDD \u2192 NULL\uFF08\u653E\u884C\uFF09\u6216\u62E6\u622A\u7406\u7531\u3002\u53EA\u8BA4\u201C\u5F00\u5934\u5C31\u662F DENY / \u62D2\u7EDD / \u62E6\u622A / \u7981\u6B62\u201D\u7684\u56DE\u8BDD\uFF1A
# \u522B\u7684\u63AA\u8F9E\u3001\u7A7A\u8BDD\u3001\u770B\u4E0D\u61C2\u7684\u4E00\u5F8B\u653E\u884C\uFF08\u5BA1\u67E5\u662F\u8F85\u52A9\uFF0C\u5B81\u53EF\u6F0F\u653E\u4E0D\u53EF\u9519\u62E6\u6210\u6B7B\u5FAA\u73AF\uFF09\u3002
# \u53BB\u6389\u5F00\u5934\u7684\u6307\u5B9A\u5B57\u7B26\u3002\u9010\u5B57\u7B26\u6BD4\u8F83\u800C\u4E0D\u8D70\u6B63\u5219\uFF1AC locale \u4E0B\u5E26\u8F6C\u4E49\u7684\u5B57\u7B26\u7C7B\u4E0D\u53EF\u9760
# \uFF08TRE \u4E0D\u8BA4\u65B9\u62EC\u53F7\u91CC\u7684 \s\uFF0C\u5B9E\u6D4B\u628A "- it deletes" \u7684 "- " \u539F\u6837\u7559\u4E0B\uFF09\u3002
.dairh_strip_lead <- function(s, chars) {
  ch <- strsplit(s, "", fixed = TRUE, useBytes = FALSE)[[1L]]
  if (!length(ch)) return("")
  i <- 1L
  while (i <= length(ch) && ch[[i]] %in% chars) i <- i + 1L
  if (i > length(ch)) "" else paste(ch[i:length(ch)], collapse = "")
}

.dairh_review_parse <- function(x) {
  x <- trimws(gsub("^[\"'`]+|[\"'`]+$", "", paste(as.character(x %||% ""), collapse = " ")))
  core <- .dairh_strip_lead(x, c(" ", "\t", "\n", "\r", "*", "_", "#", ">"))
  word <- tolower(substr(core, 1L, 4L))
  deny <- identical(word, "deny")
  lead <- if (deny) 4L else 0L
  if (!deny) {
    for (p in c("\u62d2\u7edd", "\u62e6\u622a", "\u7981\u6b62")) {
      if (startsWith(core, p)) {
        deny <- TRUE
        lead <- nchar(p, type = "chars")
        break
      }
    }
  }
  if (!deny) return(NULL)
  reason <- .dairh_strip_lead(substring(core, lead + 1L),
    c(" ", "\t", "\n", "\r", ":", "*", "-", "\u2014", "\uFF1A"))
  reason <- trimws(reason)
  if (!nzchar(reason)) reason <- "the reviewer judged this call unsafe"
  reason
}

# \u95EE\u4E00\u6B21\u5BA1\u67E5\u6A21\u578B\u3002\u4EFB\u4F55\u5931\u8D25\u90FD\u8FD4\u56DE NULL = \u653E\u884C\u3002
.dairh_review_verdict <- function(cfg, name, args, timeout_s = NULL) {
  if (is.null(timeout_s)) {
    timeout_s <- suppressWarnings(as.numeric(getOption("daiRH.review_timeout_s",
      .dairh_review_timeout_s)))
    if (length(timeout_s) != 1L || is.na(timeout_s) || timeout_s <= 0) timeout_s <- .dairh_review_timeout_s
  }
  ep <- .dairh_review_endpoint(cfg)
  if (is.null(ep)) {
    .dairh_review_warn_once(paste0(
      "\u5F53\u524D provider \u6CA1\u6709 Chat Completions \u5165\u53E3\uFF0C\u5DE5\u5177\u53C2\u6570\u5BA1\u67E5\u5DF2\u8DF3\u8FC7",
      "\uFF08\u5BA1\u67E5\u6A21\u578B\u9700\u8D70 Ollama / OpenAI \u517C\u5BB9 / OpenAI / magpie\uFF09\u3002"
    ))
    return(NULL)
  }
  provider <- .dairh_norm_provider(cfg$provider)
  key <- dairh_api_key_value(cfg)
  if (!nzchar(key) && identical(provider, "magpie")) key <- .dairh_magpie_key
  args_json <- tryCatch(
    as.character(jsonlite::toJSON(args %||% list(), auto_unbox = TRUE, null = "null")),
    error = function(e) paste(deparse(args %||% list()), collapse = " ")
  )
  body <- list(
    model = .dairh_review_model(cfg),
    temperature = 0,
    stream = FALSE,
    messages = list(
      list(role = "system", content = .dairh_review_rubric()),
      list(role = "user", content = sprintf("Tool: %s\nArguments (JSON): %s", name, args_json))
    )
  )
  req <- httr2::request(ep) |>
    httr2::req_body_json(body) |>
    httr2::req_timeout(timeout_s)
  if (nzchar(key)) req <- req |> httr2::req_headers(Authorization = paste("Bearer", key))
  resp <- tryCatch(httr2::req_perform(req), error = function(e) NULL)
  if (is.null(resp)) return(NULL)
  txt <- tryCatch(httr2::resp_body_json(resp)$choices[[1L]]$message$content,
    error = function(e) NULL)
  .dairh_review_parse(txt)
}

.dairh_review_hook <- function(cfg) {
  tools <- .dairh_review_tools(cfg)
  function(name, args) {
    if (!(name %in% tools)) return(NULL)
    .dairh_review_verdict(cfg, name, args)
  }
}

# review \u5F00 = \u5B89\u88C5\uFF08\u8986\u76D6\u65E7\u95ED\u5305\uFF0C\u62FF\u5230\u6700\u65B0 cfg\uFF09\uFF1B\u5173 = \u79FB\u9664\u3002\u7531 dairh_agent_tools() \u6BCF\u6B21\u6784\u5EFA\u5DE5\u5177\u96C6\u65F6\u8C03\u7528\u3002
.dairh_review_sync <- function(cfg) {
  hooks <- .dairh_harness_env$hooks[["pre_tool"]]
  if (is.null(hooks)) hooks <- list()
  if (isTRUE(cfg$review %||% FALSE)) {
    hooks[[.dairh_review_hook_name]] <- .dairh_review_hook(cfg)
  } else {
    hooks[[.dairh_review_hook_name]] <- NULL
  }
  .dairh_harness_env$hooks[["pre_tool"]] <- hooks
  invisible(TRUE)
}
