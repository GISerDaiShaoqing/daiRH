# \u5386\u53F2\u4F1A\u8BDD\u4F53\u68C0\uFF080.12\uFF09--------------------------------------------------------------------
# \u53EA\u8BFB\u626B\u63CF\u4F1A\u8BDD\u5386\u53F2\uFF1A\u6BCF\u4E2A\u4F1A\u8BDD\u7684 turns.jsonl \u9010\u884C\u8FC7 ellmer \u7684\u91CD\u653E\u6821\u9A8C\u5668\u2014\u2014\u9762\u677F\u6253\u5F00\u5386\u53F2\u4F1A\u8BDD\u65F6
# \u505A\u7684\u5C31\u662F\u8FD9\u4EF6\u4E8B\uFF0C\u4EFB\u4F55\u4E00\u884C\u653E\u4E0D\u8FC7\uFF0C\u6574\u5377\u4F1A\u8BDD\u5C31\u6253\u4E0D\u5F00\uFF08"Unsupported version 1." \u5373\u6B64\u7C7B\uFF09\u3002
# \u9ED8\u8BA4 repair = FALSE\uFF1A\u53EA\u62A5\u544A\uFF0C\u4E0D\u52A8\u4EFB\u4F55\u6587\u4EF6\uFF1B\u9762\u677F\u542F\u52A8\u65F6\u4E5F\u4E0D\u505A\u4EFB\u4F55\u81EA\u52A8\u6539\u5199\u3002
# repair = TRUE \u53EA\u4FEE\u4E00\u7C7B\u95EE\u9898\uFF1Arecorded \u7684 version \u88AB\u5B58\u6210\u6574\u6570\u6216\u5B57\u7B26\u4E32\uFF08\u6253\u5370\u51FA\u6765\u4E0E double \u7684 1
# \u4E00\u6A21\u4E00\u6837\uFF0Cellmer \u5374\u62D2\u6536\uFF09\u3002\u4FEE\u524D\u5728\u4F1A\u8BDD\u76EE\u5F55\u7559 .pre-repair.bak \u5907\u4EFD\uFF0C\u4FEE\u5B8C\u7684\u884C\u518D\u8FC7\u4E00\u904D\u6821\u9A8C\u5668
# \u624D\u843D\u76D8\uFF1B\u4F1A\u8BDD\u91CC\u8FD8\u6709\u522B\u7684\u95EE\u9898\u7684\uFF0C\u6574\u5377\u539F\u6837\u8DF3\u8FC7\u3001\u53EA\u62A5\u544A\u3002

.dairh_history_bad_frame <- function() {
  data.frame(conversation = character(0), path = character(0),
    line = integer(0), problem = character(0), fixable = logical(0),
    stringsAsFactors = FALSE)
}

# \u4E00\u884C\u5B58\u6863\u7684\u4F53\u68C0\u7ED3\u679C\uFF1Aok\uFF1B\u4E0D ok \u65F6\u5E26 ellmer \u7684\u62A5\u9519\u539F\u6587\u3001\u662F\u5426\u53EA\u5DEE version \u5F52\u4E00\uFF0C
# \u4EE5\u53CA\u5F52\u4E00\u540E\u53EF\u76F4\u63A5\u5199\u56DE\u7684\u6574\u884C\uFF08\u4E0E shinychat \u81EA\u5DF1\u7684\u5E8F\u5217\u5316\u5F62\u6001\u4E00\u81F4\uFF1Adigits = 17\uFF09\u3002
.dairh_history_line_state <- function(line) {
  bad <- function(problem, fixable = FALSE) {
    list(ok = FALSE, problem = substr(problem, 1L, 300L), fixable = isTRUE(fixable))
  }
  if (!nzchar(trimws(line))) return(bad("\u7A7A\u884C\uFF08\u4E0D\u662F\u5B58\u6863\u884C\uFF09"))
  entry <- tryCatch(jsonlite::fromJSON(line, simplifyVector = FALSE),
    error = function(e) NULL)
  if (is.null(entry) || is.null(entry$data)) return(bad("\u5916\u5C42 JSON \u89E3\u6790\u5931\u8D25\u6216\u7F3A data \u5B57\u6BB5"))
  turn <- tryCatch(jsonlite::unserializeJSON(entry$data), error = function(e) NULL)
  if (is.null(turn)) return(bad("data \u5B57\u6BB5\u65E0\u6CD5\u53CD\u5E8F\u5217\u5316"))
  err <- tryCatch({
    ellmer::contents_replay(turn, tools = list())
    NULL
  }, error = function(e) conditionMessage(e))
  if (is.null(err)) return(list(ok = TRUE))
  fixed <- .dairh_recorded_version_fix(turn)
  if (!.dairh_turn_replays(fixed)) return(bad(err))
  nd <- tryCatch(jsonlite::serializeJSON(fixed, digits = 17), error = function(e) NULL)
  if (is.null(nd) || !.dairh_turn_replays(
    tryCatch(jsonlite::unserializeJSON(nd), error = function(e) NULL))) {
    return(bad(err))
  }
  entry$data <- nd
  new_line <- tryCatch(
    as.character(jsonlite::toJSON(entry, auto_unbox = TRUE, null = "null")),
    error = function(e) NULL
  )
  if (is.null(new_line)) return(bad(err))
  list(ok = FALSE, problem = err, fixable = TRUE, new_line = new_line)
}

#' \u5386\u53F2\u4F1A\u8BDD\u4F53\u68C0\uFF1A\u54EA\u4E9B\u4F1A\u8BDD\u7684\u54EA\u51E0\u884C\u6253\u4E0D\u5F00
#'
#' \u53EA\u8BFB\u5730\u626B\u63CF\u4F1A\u8BDD\u5386\u53F2\u76EE\u5F55\uFF08[dairh_config_get()] \u7684 `history_dir`\uFF0C\u7559\u7A7A = \u9ED8\u8BA4\u7528\u6237\u6570\u636E
#' \u76EE\u5F55\uFF09\uFF0C\u5BF9\u6BCF\u4E2A\u4F1A\u8BDD\u7684 `turns.jsonl` \u9010\u884C\u7528 ellmer \u81EA\u5DF1\u7684\u91CD\u653E\u6821\u9A8C\u5668\u8BD5\u653E\u4E00\u904D\u2014\u2014\u8FD9\u6B63\u662F
#' \u9762\u677F\u6253\u5F00\u5386\u53F2\u4F1A\u8BDD\u65F6\u505A\u7684\u4E8B\uFF1B\u4EFB\u4F55\u4E00\u884C\u653E\u4E0D\u8FC7\uFF0C\u6574\u5377\u4F1A\u8BDD\u5C31\u6253\u4E0D\u5F00\u3002
#'
#' \u9ED8\u8BA4 `repair = FALSE`\uFF1A\u53EA\u62A5\u544A\uFF0C\u4E0D\u52A8\u4EFB\u4F55\u6587\u4EF6\u3002`repair = TRUE` \u4E5F\u53EA\u4FEE\u4E00\u7C7B\u95EE\u9898\u2014\u2014
#' recorded \u7684 `version` \u88AB\u5B58\u6210\u4E86\u6574\u6570\u6216\u5B57\u7B26\u4E32\uFF08\u6253\u5370\u51FA\u6765\u4E0E\u6B63\u5E38\u7684 1 \u4E00\u6A21\u4E00\u6837\uFF0Cellmer \u5374
#' \u5224 "Unsupported version 1."\uFF09\u3002\u4FEE\u590D\u524D\u5148\u5728\u4F1A\u8BDD\u76EE\u5F55\u91CC\u7559 `turns.jsonl.pre-repair.bak`
#' \u5907\u4EFD\uFF0C\u4FEE\u5B8C\u7684\u884C\u518D\u8FC7\u4E00\u904D\u6821\u9A8C\u5668\u624D\u843D\u76D8\uFF1B\u4F1A\u8BDD\u91CC\u8FD8\u6709\u5176\u4ED6\u95EE\u9898\u7684\uFF0C\u6574\u5377\u539F\u6837\u8DF3\u8FC7\u3001\u53EA\u62A5\u544A\u3002
#' \u9762\u677F\u542F\u52A8\u65F6\u4E0D\u505A\u4EFB\u4F55\u81EA\u52A8\u6539\u5199\u3002
#'
#' @param cfg \u914D\u7F6E\u5217\u8868\uFF08[dairh_config_get()] \u7684\u7ED3\u679C\u6216\u540C\u6784\u5B57\u6BB5\uFF09\u3002
#' @param repair \u662F\u5426\u4FEE\u590D\u53EA\u5DEE version \u5F52\u4E00\u7684\u884C\uFF1B\u9ED8\u8BA4 FALSE = \u53EA\u8BFB\u3002
#'
#' @return \u7ED3\u679C\u5217\u8868\uFF08\u7C7B `dairh_history_check`\uFF09\uFF1A`dir` \u626B\u63CF\u76EE\u5F55\u3001`conversations` \u4F1A\u8BDD\u6570\u3001
#'   `lines` \u6821\u9A8C\u8FC7\u7684\u5B58\u6863\u884C\u6570\u3001`bad` \u95EE\u9898\u884C data.frame\uFF08`conversation` / `path` / `line` /
#'   `problem` / `fixable`\uFF09\u3001`repaired` \u4FEE\u590D\u8FC7\u7684\u6587\u4EF6\u6570\uFF08\u53EA\u8BFB\u65F6\u6052\u4E3A 0\uFF09\u3002\u6253\u5370\u65B9\u6CD5\u7ED9\u51FA\u6458\u8981\u3002
#' @export
#' @examples
#' \dontrun{
#' dairh_history_check() # \u53EA\u8BFB\u4F53\u68C0
#' dairh_history_check(repair = TRUE) # \u5907\u4EFD\u540E\u4FEE\u590D\u53EA\u5DEE version \u5F52\u4E00\u7684\u884C
#' }
dairh_history_check <- function(cfg = dairh_config_get(), repair = FALSE) {
  base <- gsub("\\\\", "/", .dairh_history_dir(cfg))
  out <- list(dir = base, conversations = 0L, lines = 0L,
    bad = .dairh_history_bad_frame(), repaired = 0L)
  class(out) <- "dairh_history_check"
  if (!dir.exists(base)) return(out)
  repair <- isTRUE(repair)
  tfs <- list.files(base, pattern = "^turns[.]jsonl$", recursive = TRUE,
    full.names = TRUE)
  out$conversations <- length(tfs)
  for (tf in tfs) {
    d <- gsub("\\\\", "/", dirname(tf))
    conv <- basename(d)
    add_bad <- function(i, problem, fixable) {
      out$bad <<- rbind(out$bad, data.frame(conversation = conv, path = d,
        line = as.integer(i), problem = problem, fixable = isTRUE(fixable),
        stringsAsFactors = FALSE))
    }
    lines <- tryCatch(readLines(tf, warn = FALSE), error = function(e) NULL)
    if (is.null(lines)) {
      add_bad(NA, "turns.jsonl \u65E0\u6CD5\u8BFB\u53D6", FALSE)
      next
    }
    out$lines <- out$lines + length(lines)
    new_lines <- lines
    fixable_rows <- integer(0)
    unfixable <- FALSE
    for (i in seq_along(lines)) {
      st <- .dairh_history_line_state(lines[[i]])
      if (isTRUE(st$ok)) next
      add_bad(i, st$problem, st$fixable)
      if (!isTRUE(st$fixable)) {
        unfixable <- TRUE
      } else if (repair) {
        new_lines[[i]] <- st$new_line
        fixable_rows <- c(fixable_rows, i)
      }
    }
    if (!length(fixable_rows) || unfixable) next
    # \u843D\u76D8\u524D\u6700\u540E\u4E00\u9053\u81EA\u68C0\uFF1A\u6539\u5199\u540E\u7684\u884C\u9010\u6761\u518D\u8FC7\u6821\u9A8C\u5668\uFF0C\u4EFB\u4F55\u4E00\u6761\u4E0D\u8FC7\u5C31\u6574\u5377\u4E0D\u5199
    pass <- vapply(fixable_rows, function(i) {
      isTRUE(.dairh_history_line_state(new_lines[[i]])$ok)
    }, TRUE)
    if (!all(pass)) {
      add_bad(fixable_rows[[which(!pass)[[1L]]]], "version \u5F52\u4E00\u540E\u4ECD\u672A\u901A\u8FC7\u91CD\u653E\u6821\u9A8C\uFF0C\u672A\u5199\u56DE", FALSE)
      next
    }
    bak <- paste0(tf, ".pre-repair.bak")
    if (!file.exists(bak)) {
      tryCatch(file.copy(tf, bak, overwrite = FALSE), error = function(e) NULL)
    }
    if (!file.exists(bak)) {
      add_bad(fixable_rows[[1L]], "\u5907\u4EFD\u5931\u8D25\uFF0C\u672A\u5199\u56DE", FALSE)
      next
    }
    con <- tryCatch(file(tf, open = "wb"), error = function(e) NULL)
    if (is.null(con)) next
    writeBin(charToRaw(enc2utf8(paste0(paste0(new_lines, collapse = "\n"), "\n"))), con)
    close(con)
    out$repaired <- out$repaired + 1L
  }
  out
}

#' @export
print.dairh_history_check <- function(x, ...) {
  n_bad <- nrow(x$bad)
  cat(sprintf("\u5386\u53F2\u4F1A\u8BDD\u4F53\u68C0\uFF1A%s\n", x$dir))
  cat(sprintf("  \u4F1A\u8BDD %d \u4E2A\uFF0C\u5B58\u6863\u884C %d \u884C\uFF0C\u95EE\u9898\u884C %d \u884C\uFF08\u5176\u4E2D\u53EA\u5DEE version \u5F52\u4E00\u7684 %d \u884C\uFF09\n",
    x$conversations, x$lines, n_bad, if (n_bad) sum(x$bad$fixable) else 0L))
  if (n_bad) {
    print(x$bad[, c("conversation", "line", "problem", "fixable")], row.names = FALSE)
  }
  if (isTRUE(x$repaired > 0)) {
    cat(sprintf("  \u5DF2\u4FEE\u590D %d \u4E2A\u6587\u4EF6\uFF08\u540C\u76EE\u5F55\u7559\u6709 turns.jsonl.pre-repair.bak \u5907\u4EFD\uFF09\n",
      x$repaired))
  }
  invisible(x)
}
