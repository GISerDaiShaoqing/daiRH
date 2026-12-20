# magpie \u672C\u5730\u7F51\u5173\uFF080.12\uFF09--------------------------------------------------------------
# magpie\uFF08github.com/yetone/magpie\uFF0CMIT\uFF09\u662F\u672C\u673A LLM \u7F51\u5173\uFF1A\u628A\u5404\u5BB6 API key\u3001\u8BA2\u9605\u4E0E
# \u672C\u5730\u6A21\u578B\u6C60\u6210\u4E00\u5F20 provider/model \u6E05\u5355\uFF0C\u5BF9\u5916\u540C\u65F6\u8BF4 OpenAI Chat / Responses /
# Anthropic Messages\u3002provider = "magpie" \u8D70\u5B83\u7684 OpenAI \u517C\u5BB9\u5165\u53E3\uFF08\u89C1 R/client.R\uFF09\uFF1A
#   base_url \u7559\u7A7A\uFF08\u6216\u5360\u4F4D\u503C auto\uFF09= \u81EA\u52A8\u53D1\u73B0\u7F51\u5173\u5730\u5740\uFF1Bapi_key \u7559\u7A7A = \u516C\u5F00\u5360\u4F4D\u7B26\uFF08\u4E0D\u662F\u5BC6\u94A5\uFF09\u3002
#
# \u5730\u5740\u56E0\u673A\u800C\u5F02\uFF1Amagpie \u9ED8\u8BA4 127.0.0.1:3425\uFF0C\u800C Windows \u4E0A\u8BE5\u7AEF\u53E3\u5E38\u843D\u8FDB\u7CFB\u7EDF\u4FDD\u7559\u6BB5
# \u88AB\u8FEB\u6539\u6389\uFF0C\u6240\u4EE5\u6BCF\u6B21\u6784\u9020\u5BA2\u6237\u7AEF\u65F6\u624D\u89E3\u6790\u2014\u2014magpie \u6362\u7AEF\u53E3\u540E\u91CD\u5F00\u9762\u677F\u5373\u751F\u6548\u3002
# \u89E3\u6790\u5168\u7A0B\u4E0D\u53D1\u7F51\u7EDC\u8BF7\u6C42\u3001\u4E0D\u62A5\u9519\uFF08\u53EF\u8FBE\u6027\u7531\u201C\u5217\u51FA\u6A21\u578B\u201D\u53BB\u63A2\uFF09\u3002\u4F18\u5148\u7EA7\u5BF9\u9F50 magpie \u81EA\u8EAB\uFF1A
#   MAGPIE_ADDR\uFF08\u5B98\u65B9\u73AF\u5883\u53D8\u91CF\uFF09> settings.json \u7684 port > gateway.json \u7684 addr
#   \uFF08\u7F51\u5173\u542F\u52A8\u65F6\u5199\u7684\u8FD0\u884C\u65F6\u8BB0\u5F55\uFF0C\u517C\u5BB9\u6CA1\u6709 port \u952E\u7684\u65E7\u7248\uFF09> \u9ED8\u8BA4\u5730\u5740\u3002
#
# \u6D4B\u8BD5\u4E0E\u9AD8\u7EA7\u7528\u6237\uFF1Aoptions(daiRH.magpie_base_url = ...) \u76F4\u7ED9\u5730\u5740\uFF1B\u914D\u7F6E\u76EE\u5F55\u53EF\u7528
# options(daiRH.magpie_dir = ...) \u6539\u5199\uFF08\u6D4B\u8BD5\u4E0D\u4F9D\u8D56\u5F00\u53D1\u673A\u4E0A\u6B63\u5728\u8DD1\u7684 magpie\uFF09\u3002

.dairh_magpie_default_root <- "127.0.0.1:3425"

# magpie \u7F51\u5173\u7684\u516C\u5F00\u5360\u4F4D key\uFF1A\u5B98\u65B9\u6587\u6863\u5199\u660E\u5FAA\u73AF\u5730\u5740\u4E0B\u7528\u5B83\u5373\u53EF\uFF0C\u4E0D\u662F\u5BC6\u94A5
# \uFF08\u540C\u7C7B\u5148\u4F8B\uFF1AR/client.R \u91CC Ollama \u7684 "not-needed"\uFF09\u3002\u7F51\u5173\u81EA\u5EFA\u4E86 key \u7684\u7528\u6237\u5728\u8BBE\u7F6E\u91CC\u586B\u81EA\u5DF1\u7684\u3002
.dairh_magpie_key <- "magpie"

# base_url \u7684\u5360\u4F4D\u503C\uFF1Amagpie \u7684 Agent \u63D2\u4EF6\u628A\u5B83\u5199\u8FDB config.json\uFF08\u89C1 dairh_magpie_plugin()\uFF09\uFF0C
# \u4E0E\u7559\u7A7A\u540C\u4E49\u2014\u2014\u90FD\u8D70\u81EA\u52A8\u53D1\u73B0\u3002\u4E0D\u5199\u7A7A\u4E32\u662F\u56E0\u4E3A\u63D2\u4EF6\u5BBF\u4E3B\u672A\u5FC5\u628A\u7A7A\u503C\u843D\u76D8\uFF0C\u5360\u4F4D\u503C\u4E24\u79CD\u60C5\u51B5\u90FD\u6210\u7ACB\u3002
.dairh_magpie_auto <- "auto"

.dairh_magpie_dir <- function() {
  d <- getOption("daiRH.magpie_dir")
  if (is.character(d) && length(d) == 1L && !is.na(d) && nzchar(d)) return(d)
  # \u6CE8\u610F\uFF1AR \u7684 ~ \u5728 Windows \u6307\u5411 Documents \u76EE\u5F55\uFF0C\u4E0D\u80FD\u62FF\u6765\u62FC\u7528\u6237\u4E3B\u76EE\u5F55
  if (.Platform$OS.type == "windows") {
    return(file.path(Sys.getenv("USERPROFILE"), ".config", "magpie"))
  }
  path.expand("~/.config/magpie")
}

.dairh_magpie_port <- function(x) {
  if (is.null(x) || is.list(x) || is.logical(x) || length(x) != 1L) return(NA_integer_)
  n <- suppressWarnings(as.numeric(x))
  if (!is.finite(n) || n != round(n) || n < 1L || n > 65535) return(NA_integer_)
  as.integer(n)
}

# "host:port"\uFF08\u5BB9\u5FCD\u5199\u6210 http://host:port/\u2026 \u6216\u53EA\u7ED9\u7AEF\u53E3\uFF09\u2192 c(host, port)\uFF1B\u89E3\u6790\u4E0D\u4E86\u8FD4\u56DE NULL
.dairh_magpie_split_addr <- function(a) {
  if (is.null(a) || length(a) == 0L) return(NULL)
  a <- trimws(as.character(a)[[1L]])
  if (!is.na(a) && nzchar(a)) {
    a <- sub("^https?://", "", a)
    a <- sub("[/\\?#].*$", "", a)
    p <- .dairh_magpie_port(sub("^.*:", "", a))
    if (!is.na(p)) {
      host <- if (grepl(":", a, fixed = TRUE)) sub(":[^:]*$", "", a) else "127.0.0.1"
      if (nzchar(host)) return(c(host, as.character(p)))
    }
  }
  NULL
}

# \u53EA\u8BFB magpie \u7684\u4E24\u4E2A\u975E\u654F\u611F\u6587\u4EF6\uFF1Asettings.json\uFF08\u7AEF\u53E3\u7B49\u8BBE\u7F6E\uFF09\u4E0E gateway.json\uFF08\u8FD0\u884C\u65F6\u8BB0\u5F55\uFF09\u3002
# \u5BC6\u94A5\u6587\u4EF6\uFF08providers.json / logins.json \u7B49\uFF09\u4E00\u5F8B\u4E0D\u78B0\u3002
.dairh_magpie_json <- function(name) {
  p <- file.path(.dairh_magpie_dir(), name)
  if (!file.exists(p)) return(NULL)
  tryCatch({
    txt <- paste(readLines(p, warn = FALSE, encoding = "UTF-8"), collapse = "\n")
    jsonlite::fromJSON(sub("^\uFEFF", "", txt), simplifyVector = FALSE)
  }, error = function(e) NULL)
}

.dairh_magpie_root_impl <- function() {
  oa <- Sys.getenv("MAGPIE_ADDR", "")
  if (nzchar(oa)) {
    a <- .dairh_magpie_split_addr(oa)
    if (!is.null(a)) return(paste(a, collapse = ":"))
  }
  st <- .dairh_magpie_json("settings.json")
  p <- if (is.list(st)) .dairh_magpie_port(st$port) else NA_integer_
  if (!is.na(p)) return(paste0("127.0.0.1:", p))
  gw <- .dairh_magpie_json("gateway.json")
  a <- if (is.list(gw)) .dairh_magpie_split_addr(gw$addr) else NULL
  if (!is.null(a)) return(paste(a, collapse = ":"))
  NULL
}

# \u7F51\u5173\u6839\u5730\u5740 host:port\uFF1B\u4EFB\u4F55\u5F02\u5E38\u90FD\u9000\u5230\u9ED8\u8BA4\u5730\u5740\uFF0C\u6C38\u4E0D\u629B\u9519
.dairh_magpie_root <- function() {
  out <- tryCatch(.dairh_magpie_root_impl(), error = function(e) NULL)
  if (is.null(out) || length(out) != 1L || is.na(out) || !nzchar(out)) {
    return(.dairh_magpie_default_root)
  }
  as.character(out)
}

# OpenAI \u517C\u5BB9 base_url\uFF08\u4EE5 /v1 \u6536\u5C3E\uFF09\uFF1Amagpie \u7684\u4E09\u79CD\u534F\u8BAE\u8DEF\u7531\u90FD\u6302\u5728 /v1 \u4E0B\u3002
# option daiRH.magpie_base_url \u975E\u7A7A\u65F6\u539F\u6837\u91C7\u7528\uFF08\u7F3A /v1 \u81EA\u52A8\u8865\uFF09\u3002
.dairh_magpie_base_url <- function() {
  ob <- getOption("daiRH.magpie_base_url")
  if (is.character(ob) && length(ob) == 1L && !is.na(ob) && nzchar(trimws(ob))) {
    u <- .dai_strip_url(trimws(ob))
    return(if (grepl("/v1$", u)) u else paste0(u, "/v1"))
  }
  paste0("http://", .dairh_magpie_root(), "/v1")
}

# \u914D\u7F6E\u91CC\u7684 base_url \u7559\u7A7A\u6216\u5360\u4F4D\u503C auto = \u81EA\u52A8\u53D1\u73B0\uFF1B\u5176\u4F59\u975E\u7A7A\u503C = \u624B\u52A8\u8986\u76D6\uFF08\u5982\u5C40\u57DF\u7F51\u53E6\u4E00\u53F0\u673A\u5668\u4E0A\u7684 magpie\uFF09
.dairh_magpie_base_url_cfg <- function(cfg) {
  u <- trimws(as.character(cfg$base_url %||% "")[[1L]])
  if (is.na(u) || !nzchar(u) || identical(tolower(u), .dairh_magpie_auto)) {
    return(.dairh_magpie_base_url())
  }
  .dai_strip_url(u)
}

# \u914D\u7F6E\u91CC\u6709 key \u7528\u914D\u7F6E\u7684\uFF1B\u7559\u7A7A = \u516C\u5F00\u5360\u4F4D\u7B26
.dairh_magpie_api_key <- function(cfg) {
  k <- dairh_api_key_value(cfg)
  if (nzchar(k)) k else .dairh_magpie_key
}

#' \u751F\u6210 magpie Agent \u63D2\u4EF6\uFF1A\u628A daiRH \u767B\u8BB0\u5230 magpie \u7684 Agent \u9875
#'
#' magpie\uFF08\u672C\u673A LLM \u7F51\u5173\uFF09\u7684 Agent \u9875\u9664\u4E86\u5185\u7F6E\u9002\u914D\u5668\u8BA4\u8BC6\u7684\u5DE5\u5177\uFF0C\u8FD8\u80FD\u5217\u51FA\u901A\u8FC7
#' \u201CAgent \u63D2\u4EF6\u201D\u767B\u8BB0\u7684\u7B2C\u4E09\u65B9\u5DE5\u5177\u3002\u672C\u51FD\u6570\u6309\u672C\u673A\u7684\u914D\u7F6E\u6587\u4EF6\u8DEF\u5F84\u4E0E\u5305\u76EE\u5F55\u751F\u6210 daiRH \u7684
#' \u63D2\u4EF6\u6587\u4EF6 `dairh.agent.js`\uFF0C\u5E76\u628A\u5F85\u6267\u884C\u7684\u5B89\u88C5\u547D\u4EE4\u653E\u5728\u8FD4\u56DE\u503C\u7684 `command` \u5C5E\u6027\u91CC\uFF1A
#' \u5728\u7EC8\u7AEF\uFF08magpie \u547D\u4EE4\u53EF\u7528\u5904\uFF09\u6267\u884C\u4E00\u6B21 `magpie plugin add` \u52A0\u63D2\u4EF6\u6587\u4EF6\u8DEF\u5F84\u5373\u767B\u8BB0\u5B8C\u6210\u3002
#'
#' \u767B\u8BB0\u540E\uFF0C\u5728 magpie \u91CC\u7ED9 daiRH \u9009\u6A21\u578B\uFF0Cmagpie \u4F1A\u628A `provider = "magpie"`\u3001`model`\u3001
#' \u8FD9\u4E2A agent \u4E13\u5C5E\u7684\u7F51\u5173 key \u4E0E\u5360\u4F4D\u503C `base_url = "auto"` \u5199\u8FDB daiRH \u7684 config.json
#' \uFF08`auto` \u4E0E\u7559\u7A7A\u540C\u4E49 = \u81EA\u52A8\u53D1\u73B0\u5730\u5740\uFF09\uFF1B\u5728 magpie \u91CC\u628A daiRH \u5207\u56DE\u81EA\u5DF1\u7684\u6A21\u578B\u6216\u65AD\u5F00\u65F6\uFF0C
#' \u8FD9\u51E0\u4E2A\u952E\u539F\u6837\u8FD8\u539F\u3002\u7F51\u5173\u5730\u5740 daiRH \u6BCF\u6B21\u90FD\u81EA\u5DF1\u53D1\u73B0\u2014\u2014magpie \u6362\u7AEF\u53E3\u4E5F\u4E0D\u8131\u8282\u3002
#' \u6539\u52A8\u5728\u91CD\u65B0\u6253\u5F00\u9762\u677F\u540E\u751F\u6548\u3002
#'
#' \u63D2\u4EF6\u7684 `dir` \u5B57\u6BB5\u6307\u5411 daiRH \u7684\u5305\u76EE\u5F55\uFF1Amagpie \u6587\u6863\u7528\u5B83\u5224\u65AD\u8BE5 agent \u5DF2\u5B89\u88C5\u3002
#'
#' \u672C\u51FD\u6570\u53EA\u5199\u63D2\u4EF6\u6587\u4EF6\uFF1A\u4E0D\u6267\u884C\u4EFB\u4F55\u5916\u90E8\u547D\u4EE4\uFF0C\u4E0D\u8BFB\u5199 magpie \u7684\u914D\u7F6E\u3002
#' magpie \u6309\u8DEF\u5F84\u5C31\u5730\u52A0\u8F7D\u63D2\u4EF6\uFF0C\u751F\u6210\u540E\u8BF7\u52FF\u5220\u9664\u8BE5\u76EE\u5F55\u3002
#'
#' @param dir \u63D2\u4EF6\u6587\u4EF6\u7684\u5B58\u653E\u76EE\u5F55\uFF1B\u7559\u7A7A = \u7528\u6237\u7F13\u5B58\u76EE\u5F55\u4E0B\u7684 `daiRH/magpie`\u3002
#'
#' @return \u63D2\u4EF6\u6587\u4EF6\u8DEF\u5F84\uFF0C\u5E26\u5C5E\u6027 `command`\uFF08\u5F85\u6267\u884C\u7684\u5B89\u88C5\u547D\u4EE4\u6587\u672C\uFF09\u3002
#' @export
#' @examples
#' \dontrun{
#' p <- dairh_magpie_plugin()
#' cat(attr(p, "command"), "\n") # \u590D\u5236\u5230\u7EC8\u7AEF\u6267\u884C
#' }
dairh_magpie_plugin <- function(dir = NULL) {
  dir <- dir %||% file.path(tools::R_user_dir("daiRH", "cache"), "magpie")
  dir.create(dir, recursive = TRUE, showWarnings = FALSE)
  tpl <- readLines(
    system.file("magpie", "dairh.agent.js", package = "daiRH", mustWork = TRUE),
    warn = FALSE
  )
  # \u914D\u7F6E\u6587\u4EF6\u53EF\u80FD\u5C1A\u672A\u521B\u5EFA\uFF08\u9996\u6B21\u4F7F\u7528\uFF09\uFF1AnormalizePath \u53D6\u4E0D\u5230\u89C4\u8303\u8DEF\u5F84\u65F6\u6309\u539F\u6837\u5199\u5165
  cfg_path <- suppressWarnings(normalizePath(dairh_config_path(), winslash = "/"))
  if (!nzchar(cfg_path)) cfg_path <- dairh_config_path()
  # \u5305\u76EE\u5F55\uFF1A\u5DF2\u5B89\u88C5 = \u5E93\u91CC\u7684 daiRH\uFF0Cdevtools::load_all() \u4E0B = \u6E90\u7801\u76EE\u5F55
  # load_all() \u4E0B system.file(package = ) \u6307\u5411 inst/\uFF0Cfind.package() \u4E24\u79CD\u52A0\u8F7D\u65B9\u5F0F\u4E0B\u90FD\u662F\u5305\u6839
  pkg_dir <- tryCatch(
    as.character(find.package("daiRH", quiet = TRUE))[[1L]],
    error = function(e) ""
  )
  if (!length(pkg_dir) || is.na(pkg_dir) || !nzchar(pkg_dir)) {
    pkg_dir <- dir # \u627E\u4E0D\u5230\u5305\u76EE\u5F55\u65F6\u9000\u56DE\u63D2\u4EF6\u76EE\u5F55\uFF08\u5FC5\u7136\u5B58\u5728\uFF09
  }
  pkg_dir <- suppressWarnings(normalizePath(pkg_dir, winslash = "/"))
  slots <- list("__DAIRH_CONFIG__" = cfg_path, "__DAIRH_DIR__" = pkg_dir)
  for (slot in names(slots)) {
    if (!any(grepl(slot, tpl, fixed = TRUE))) {
      stop("magpie \u63D2\u4EF6\u6A21\u677F\u635F\u574F\uFF1A\u7F3A\u5C11 ", slot, " \u5360\u4F4D\u7B26", call. = FALSE)
    }
    lit <- as.character(jsonlite::toJSON(slots[[slot]], auto_unbox = TRUE))
    tpl <- vapply(tpl, function(line) {
      i <- regexpr(slot, line, fixed = TRUE)[[1L]]
      if (i < 0L) return(line)
      paste0(substr(line, 1L, i - 1L), lit, substring(line, i + nchar(slot)))
    }, character(1), USE.NAMES = FALSE)
  }
  out <- file.path(dir, "dairh.agent.js")
  con <- file(out, open = "wb")
  writeLines(tpl, con, sep = "\n", useBytes = TRUE)
  close(con)
  out <- suppressWarnings(normalizePath(out, winslash = "/"))
  attr(out, "command") <- paste0("magpie plugin add \"", out, "\"")
  out
}
