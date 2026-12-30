# DaiRH \u4EFB\u52A1\u677F\u624B\u52A8\u786E\u8BA4\uFF08\u5E94\u6025\u515C\u5E95\u901A\u9053\uFF0C0.14\uFF09--------------------------------
# \u786E\u8BA4\u5361\u4F9D\u8D56\u9762\u677F\u7684\u5361\u7247\u6295\u9012\u901A\u9053\uFF08websocket \u81EA\u5B9A\u4E49\u6D88\u606F\uFF09\uFF0C\u591A\u8FDE\u63A5/\u91CD\u5F00\u7A97\u53E3
# \u5076\u53D1\u5931\u7075\u65F6\u786E\u8BA4\u6C38\u8FDC\u5230\u4E0D\u4E86\uFF08\u5B9E\u6D4B\u591A\u8F6E\u8D85\u65F6\uFF09\u3002\u8FD9\u91CC\u63D0\u4F9B\u4E00\u6761\u4E0D\u7ECF
# websocket \u7684\u6587\u4EF6\u76F4\u5199\u901A\u9053\uFF1A\u786E\u8BA4\u73AF\u843D\u76D8\u65F6\u5728\u7528\u6237\u6570\u636E\u76EE\u5F55\u7684
# pending-board/ \u4E0B\u6309\uFF08\u95E8\u76EE\u5F55 token + board id\uFF09\u7559\u4E00\u4E2A\u6307\u9488\u6587\u4EF6\uFF08\u591A\u9762\u677F
# \u4E92\u4E0D\u8986\u76D6\uFF09\uFF0C\u672C\u51FD\u6570\u5728\u4E3B\u4F1A\u8BDD\u8BFB\u5B83\u3001\u6253\u5370\u4EFB\u52A1\u677F\u6458\u8981\u3001\u63A5\u6536
# y/n/s\uFF0C\u76F4\u63A5\u5199\u51B3\u5B9A\u6587\u4EF6\u3002
# \u51B3\u5B9A\u4E0E\u610F\u89C1\u5747\u7528 tmp+rename \u539F\u5B50\u843D\uFF08\u7B49\u5F85\u73AF 0.15s \u8F6E\u8BE2\uFF0C\u7A7A\u7A97\u5BB9\u5FCD\u4F46\u4E0D\u5192\u9669\uFF09\u3002

.dairh_board_atomic_write <- function(path, raw) {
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

# \u6307\u9488\u5217\u8868\u7528\u7684\u4E00\u884C\u6458\u8981\uFF1A[\u8F6E\u6B21] \u76EE\u6807\uFF08\u622A 60 \u5B57\u7B26\uFF09\uFF1B\u6307\u9488/\u4EFB\u52A1\u677F\u5F02\u5E38\u65F6\u7ED9\u53EF\u8BFB\u5360\u4F4D\u3002
.dairh_board_pending_label <- function(p) {
  l <- tryCatch(trimws(readLines(p, warn = FALSE)), error = function(e) character(0))
  if (length(l) < 2L || !nzchar(l[[1L]]) || !nzchar(l[[2L]])) {
    return("(\u6307\u9488\u4E0D\u5B8C\u6574)")
  }
  bf <- file.path(l[[1L]], paste0(l[[2L]], ".board.json"))
  j <- tryCatch(jsonlite::fromJSON(bf, simplifyVector = TRUE), error = function(e) NULL)
  if (is.null(j)) return("(\u4EFB\u52A1\u677F\u5DF2\u8FC7\u671F)")
  lbl <- ""
  if (length(j$round) && nzchar(as.character(j$round %||% ""))) {
    lbl <- paste0("[", as.character(j$round), "] ")
  }
  paste0(lbl, substr(as.character(j$goal %||% ""), 1L, 60L))
}

#' \u624B\u52A8\u786E\u8BA4\u5F85\u5B9A\u7684\u4EFB\u52A1\u677F\uFF08\u786E\u8BA4\u5361\u4E0D\u53EF\u89C1\u65F6\u7684\u5E94\u6025\u515C\u5E95\u901A\u9053\uFF09
#'
#' \u8702\u7FA4\uFF08/swarm\uFF09\u7684\u4EFB\u52A1\u677F\u786E\u8BA4\u5361\u4F9D\u8D56\u9762\u677F\u7684\u5361\u7247\u6295\u9012\u901A\u9053\uFF1B\u901A\u9053\u5076\u53D1
#' \u5931\u7075\u65F6\uFF08\u591A\u8FDE\u63A5/\u91CD\u5F00\u7A97\u53E3\u540E\u786E\u8BA4\u5361\u4E0D\u51FA\u73B0\uFF09\uFF0C\u5728 RStudio \u63A7\u5236\u53F0\u8DD1
#' \u672C\u51FD\u6570\u5373\u53EF\u5B8C\u6210\u786E\u8BA4\uFF1A\u6253\u5370\u5F85\u786E\u8BA4\u7684\u4EFB\u52A1\u677F\u6458\u8981\uFF0C\u56DE
#' y\uFF08\u5F00\u59CB\u6267\u884C\uFF09/ n\uFF08\u53D6\u6D88\u5E76\u8F93\u5165\u610F\u89C1\uFF0C\u610F\u89C1\u539F\u6587\u9001\u56DE\u4E3B\u4EE3\u7406\u91CD\u65B0\u89C4\u5212\uFF09/
#' s\uFF08\u6682\u4E0D\u5904\u7406\uFF0C\u7A0D\u540E\u518D\u6765\uFF09\u3002\u786E\u8BA4\u8D70\u6587\u4EF6\u76F4\u5199\uFF0C\u4E0E\u5361\u7247\u70B9\u51FB\u7B49\u6548\uFF1B
#' \u786E\u8BA4\u73AF\u5883\u5728 0.15 \u79D2\u5185\u6D88\u8D39\u51B3\u5B9A\u3002
#'
#' \u591A\u9762\u677F\uFF08\u591A\u4E2A\u9879\u76EE/\u7A97\u53E3\u540C\u65F6\u8DD1 daiRH\uFF09\u65F6\u5404\u81EA\u7559\u6307\u9488\u6587\u4EF6\uFF0C\u672C\u51FD\u6570\u4F1A
#' \u5217\u51FA\u5168\u90E8\u5F85\u786E\u8BA4\u9879\u5E76\u8BA9\u4F60\u6311\u4E00\u4E2A\uFF1B\u786E\u8BA4\u5176\u4E00\u4E0D\u5F71\u54CD\u5176\u4F59\u3002
#'
#' @param answer \u9884\u586B\u7684\u56DE\u7B54\uFF08"y"/"n"/"s"\uFF1B\u7A7A = \u63A7\u5236\u53F0 readline \u4EA4\u4E92\uFF09\uFF0C
#'   \u4F9B\u6D4B\u8BD5\u4E0E\u811A\u672C\u5316\u4F7F\u7528
#' @param note \u9884\u586B\u7684\u53D6\u6D88\u610F\u89C1\uFF08answer="n" \u65F6\u751F\u6548\uFF1B\u7A7A = readline \u4EA4\u4E92\uFF09
#' @param which \u591A\u4E2A\u5F85\u786E\u8BA4\u65F6\u7684\u5E8F\u53F7\uFF081 \u8D77\uFF0C\u6309\u7B49\u5F85\u65F6\u95F4\u4ECE\u65E9\u5230\u665A\u6392\uFF1B
#'   \u7A7A = \u4EA4\u4E92\u6311\u9009\uFF0C\u811A\u672C\u5316\u8C03\u7528\u9ED8\u8BA4\u53D6\u7B2C 1 \u4E2A\uFF09
#' @return \u9690\u5F0F\uFF1B\u5DF2\u786E\u8BA4/\u5DF2\u53D6\u6D88\u4E3A TRUE\uFF0C\u65E0\u5F85\u786E\u8BA4\u6216\u5DF2\u8FC7\u671F\u4E3A FALSE\u3002
#' @export
dairh_board_confirm <- function(answer = NULL, note = NULL, which = NULL) {
  # 0.14 \u9694\u79BB\uFF1A\u6BCF\u4E2A\uFF08\u95E8\u76EE\u5F55 token, board id\uFF09\u4E00\u4E2A\u6307\u9488\u6587\u4EF6\uFF0C\u591A\u9762\u677F\u5E76\u53D1\u786E\u8BA4
  # \u4E92\u4E0D\u8986\u76D6\uFF08\u5171\u4EAB pending-board.txt \u662F\u201C\u6700\u540E\u5199\u8005\u8D62\u3001\u5148\u786E\u8BA4\u8005\u8BEF\u5220\u522B\u4EBA\u6307\u9488\u201D\uFF09\u3002
  pend_dir <- file.path(tools::R_user_dir("daiRH", "data"), "pending-board")
  ptrs <- list.files(pend_dir, pattern = "\\.txt$", full.names = TRUE)
  fi <- tryCatch(file.info(ptrs), error = function(e) NULL)
  if (!is.null(fi)) ptrs <- ptrs[!is.na(fi$size) & fi$size > 0]
  if (!length(ptrs)) {
    message("\u5F53\u524D\u6CA1\u6709\u5F85\u786E\u8BA4\u7684\u4EFB\u52A1\u677F\u3002")
    return(invisible(FALSE))
  }
  # \u6700\u65E7\u4F18\u5148\uFF08\u7B49\u5F97\u6700\u4E45\u7684\u5148\u786E\u8BA4\uFF09
  ptrs <- ptrs[order(file.info(ptrs)$mtime, na.last = TRUE)]
  pick <- 1L
  if (!is.null(which)) {
    p2 <- suppressWarnings(as.integer(which))
    if (length(p2) != 1L || is.na(p2) || p2 < 1L || p2 > length(ptrs)) {
      message("which \u5E8F\u53F7\u8D8A\u754C\uFF0C\u53D6\u7B2C 1 \u4E2A\u3002")
      pick <- 1L
    } else pick <- p2
  } else if (length(ptrs) > 1L) {
    cat(sprintf("\u68C0\u6D4B\u5230 %d \u4E2A\u5F85\u786E\u8BA4\u7684\u4EFB\u52A1\u677F\uFF1A\n", length(ptrs)))
    for (i in seq_along(ptrs)) {
      cat(sprintf("  %d. %s\n", i, .dairh_board_pending_label(ptrs[[i]])))
    }
    if (is.null(answer)) {
      p2 <- suppressWarnings(as.integer(readline(
        sprintf("\u786E\u8BA4\u54EA\u4E00\u4E2A (1-%d\uFF0C\u56DE\u8F66=1) > ", length(ptrs)))))
      if (length(p2) == 1L && !is.na(p2) && p2 >= 1L && p2 <= length(ptrs)) {
        pick <- p2
      }
    }
  }
  pend <- ptrs[[pick]]
  info <- trimws(readLines(pend, warn = FALSE))
  if (length(info) < 2L || !nzchar(info[[1L]]) || !nzchar(info[[2L]])) {
    message("\u5F85\u786E\u8BA4\u6307\u9488\u4E0D\u5B8C\u6574\uFF0C\u5DF2\u6E05\u7406\u3002")
    unlink(pend, force = TRUE)
    return(invisible(FALSE))
  }
  dir <- info[[1L]]
  id <- info[[2L]]
  bf <- file.path(dir, paste0(id, ".board.json"))
  if (!file.exists(bf)) {
    message("\u5F85\u786E\u8BA4\u7684\u4EFB\u52A1\u677F\u5DF2\u8FC7\u671F\uFF08\u786E\u8BA4\u5DF2\u53D6\u6D88\u6216\u8D85\u65F6\uFF09\u3002")
    unlink(pend, force = TRUE)
    return(invisible(FALSE))
  }
  j <- tryCatch(jsonlite::fromJSON(bf, simplifyVector = TRUE),
    error = function(e) NULL)
  cat("== \u5F85\u786E\u8BA4\u4EFB\u52A1\u677F ==")
  if (length(j$round) && nzchar(as.character(j$round %||% ""))) {
    cat(sprintf("\uFF08%s\uFF09", as.character(j$round)))
  }
  cat("\n\u76EE\u6807\uFF1A", as.character(j$goal %||% ""), "\n")
  if (!is.null(j$overlap) && length(j$overlap)) {
    cat("\u26A0 \u6587\u4EF6\u5F52\u5C5E\u91CD\u53E0\uFF1A", paste(as.character(j$overlap), collapse = "\uFF1B"), "\n")
  }
  if (!is.null(j$tasks) && length(j$tasks$name)) {
    gv <- function(l, i) {
      v <- tryCatch(l[[i]], error = function(e) NULL)
      if (is.null(v) || !length(v) || !nzchar(paste(as.character(unlist(v)),
        collapse = ""))) return("")
      paste(as.character(unlist(v)), collapse = ", ")
    }
    for (i in seq_along(j$tasks$name)) {
      cat(sprintf("\n%d. %s\n   \u76EE\u6807\uFF1A%s\n", i,
        gv(j$tasks$name, i), gv(j$tasks$objective, i)))
      dep <- gv(j$tasks$depends_on, i)
      fls <- gv(j$tasks$files, i)
      acc <- gv(j$tasks$acceptance, i)
      if (nzchar(dep)) cat("   \u4F9D\u8D56\uFF1A", dep, "\n", sep = "")
      if (nzchar(fls)) cat("   \u5199\uFF1A", fls, "\n", sep = "")
      if (nzchar(acc)) cat("   \u9A8C\u6536\uFF1A", acc, "\n", sep = "")
    }
  }
  ans <- tolower(trimws(if (!is.null(answer)) as.character(answer) else
    readline("\u786E\u8BA4\u6267\u884C\uFF1F(y=\u5F00\u59CB\u6267\u884C / n=\u53D6\u6D88\u5E76\u9644\u8A00 / s=\u6682\u4E0D\u5904\u7406) > ")))
  if (identical(ans, "s")) {
    message("\u5DF2\u8DF3\u8FC7\uFF1B\u4EFB\u52A1\u677F\u4ECD\u5728\u7B49\u5F85\uFF0C\u7A0D\u540E\u53EF\u518D\u6B21\u8FD0\u884C\u672C\u51FD\u6570\u3002")
    return(invisible(FALSE))
  }
  what <- if (ans %in% c("y", "yes")) "allow" else "deny"
  # \u53C2\u6570 note \u5148\u5B58\u6863\uFF1A\u4E0B\u9762\u7684\u5C40\u90E8\u8D4B\u503C note <- "" \u4F1A\u8986\u76D6\u540C\u540D\u53C2\u6570\uFF0C
  # \u81EA\u5F15\u7528 if (!is.null(note)) \u8BFB\u5230\u7684\u6C38\u8FDC\u662F ""\uFF08\u5B9E\u6D4B\uFF1A\u9644\u8A00\u6587\u4EF6\u4ECE\u4E0D\u843D\u5730\uFF09
  note_arg <- note
  note <- ""
  if (identical(what, "deny")) {
    note <- trimws(if (!is.null(note_arg)) as.character(note_arg) else
      readline("\u53D6\u6D88\u610F\u89C1\uFF08\u539F\u6587\u4F1A\u9001\u56DE\u4E3B\u4EE3\u7406\u91CD\u65B0\u89C4\u5212\uFF09> "))
  }
  # 0.14 note \u5FC5\u987B\u5148\u4E8E .decision \u843D\u76D8\uFF08\u4E0E .always \u540C\u6E90\u7ADE\u6001\uFF09\uFF1A\u7B49\u5F85\u73AF
  # 0.15s \u8BFB\u5230 decision \u5373\u9000\u51FA\uFF0C\u540E\u5199\u7684 note \u4F1A\u6574\u8F6E\u4E22\u5931\uFF08\u5B9E\u6D4B\uFF09\u3002
  if (identical(what, "deny") && nzchar(note)) {
    ok_n <- .dairh_board_atomic_write(file.path(dir, paste0(id, ".note")),
      charToRaw(enc2utf8(note)))
    if (!ok_n) message("\u610F\u89C1\u5199\u5165\u5931\u8D25\uFF0C\u4EC5\u6267\u884C\u53D6\u6D88\u3002")
  }
  ok <- .dairh_board_atomic_write(
    file.path(dir, paste0(id, ".decision")), charToRaw(what))
  if (!ok) {
    message("\u51B3\u5B9A\u5199\u5165\u5931\u8D25\uFF08\u95E8\u76EE\u5F55\u4E0D\u53EF\u5199\uFF09\u3002")
    return(invisible(FALSE))
  }
  unlink(pend, force = TRUE)
  message(if (identical(what, "allow"))
    "\u5DF2\u786E\u8BA4\uFF1A\u8702\u7FA4\u5F00\u59CB\u6267\u884C\uFF08\u53BB\u9762\u677F\u770B\u8FDB\u5EA6\u5361\uFF09\u3002"
  else
    "\u5DF2\u53D6\u6D88\uFF1A\u610F\u89C1\u5DF2\u9001\u56DE\u4E3B\u4EE3\u7406\u3002")
  invisible(TRUE)
}
