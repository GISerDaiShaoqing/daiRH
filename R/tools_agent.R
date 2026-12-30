# DaiRH Agent \u5DE5\u5177\u96C6 --------------------------------------------------------
# \u63D0\u4F9B\u7ED9 LLM \u7684\u5DE5\u5177\uFF1A\u8BFB/\u5217/\u5199/\u6539\u6587\u4EF6\u3001\u5B50\u8FDB\u7A0B\u8FD0\u884C R \u4EE3\u7801\u3001\u67E5 R \u6587\u6863\u3001
# \u5DE5\u4F5C\u533A\u6458\u8981\u3001\u7F16\u8F91\u5668\u4E0A\u4E0B\u6587\u3002
# \u5B89\u5168\u6A21\u578B\uFF1A
#   - \u6587\u4EF6\u5DE5\u5177\u9ED8\u8BA4\u9650\u5236\u5728 dairh_base_dir()\uFF08\u9879\u76EE/\u5DE5\u4F5C\u76EE\u5F55\uFF09\u5185\uFF08restrict_paths\uFF09
#   - run_r_code \u5728 callr \u5B50\u8FDB\u7A0B\u6267\u884C\uFF0C\u4E0D\u6C61\u67D3\u5F53\u524D\u4F1A\u8BDD\uFF0C\u5E26\u8D85\u65F6
#   - allow_edit / allow_run \u4E3A FALSE \u65F6\u4E0D\u6CE8\u518C\u5BF9\u5E94\u5DE5\u5177

# ---- \u8DEF\u5F84\u5B88\u536B --------------------------------------------------------------
.dai_path_guard <- function(path, base = dairh_base_dir(), restrict = TRUE) {
  if (!is.character(path) || length(path) != 1L || !nzchar(path) || is.na(path)) {
    stop("path \u5FC5\u987B\u662F\u975E\u7A7A\u5B57\u7B26\u4E32", call. = FALSE)
  }
  # base \u5148\u5F52\u4E00\u5316\uFF08\u4E00\u6B21\uFF09\uFF0C\u76F8\u5BF9\u8DEF\u5F84\u4ECE\u5F52\u4E00\u5316\u540E\u7684 base \u62FC\u63A5\u2014\u2014
  # base \u4E0E\u5019\u9009\u8DEF\u5F84\u5FC5\u987B\u8D70\u540C\u4E00\u6761\u89E3\u6790\u8DEF\u5F84\uFF0C\u5426\u5219 macOS \u7684 /var
  # \u7B26\u53F7\u94FE\u63A5\u5728\u4E24\u6B21 normalizePath \u95F4\u53EF\u80FD\u89E3\u6790\u4E0D\u4E00\u81F4\uFF0C\u524D\u7F00\u6BD4\u5BF9\u8BEF\u5224\u8D8A\u754C
  # \uFF08CI macOS \u5B9E\u6D4B\uFF0C0.10\uFF09\u3002
  base_n <- normalizePath(base, winslash = "/", mustWork = FALSE)
  base_n <- sub("/*$", "", base_n)
  if (!grepl("^([A-Za-z]:[/\\\\]|[\\\\/]|~)", path)) {
    path <- file.path(base_n, path)
  }
  norm <- normalizePath(path, winslash = "/", mustWork = FALSE)
  if (!file.exists(norm)) {
    # \u4E0D\u5B58\u5728\u7684\u8DEF\u5F84\u5728 Windows/mac \u4E0A\u4E0D\u4F1A\u5C55\u5F00 8.3 \u77ED\u540D\uFF08RUNNER~1\uFF09
    # \u4E0E\u7B26\u53F7\u94FE\u63A5\uFF08/var \u2192 /private/var\uFF09\uFF0C\u800C\u5DF2\u5B58\u5728\u7684 base \u4F1A\u2014\u2014
    # \u524D\u7F00\u6BD4\u5BF9\u5FC5\u9519\u3002\u5148\u5F52\u4E00\u5316\u5DF2\u5B58\u5728\u7684\u7236\u76EE\u5F55\u518D\u62FC\u53F6\u540D\u3002
    parent <- normalizePath(dirname(norm), winslash = "/", mustWork = FALSE)
    if (nzchar(parent)) {
      norm <- paste0(sub("/*$", "", parent), "/", basename(norm))
    }
  }
  if (restrict) {
    if (!identical(norm, base_n) && !startsWith(norm, paste0(base_n, "/"))) {
      stop(
        sprintf("\u51FA\u4E8E\u5B89\u5168\u8003\u8651\uFF0C\u6587\u4EF6\u64CD\u4F5C\u53EA\u5141\u8BB8\u5728 %s \u5185\u8FDB\u884C\uFF08\u53EF\u5728\u8BBE\u7F6E\u91CC\u5173\u95ED restrict_paths\uFF09\u3002", base_n),
        call. = FALSE
      )
    }
  }
  norm
}

# show_plot \u6821\u9A8C\u5668\uFF080.5 \u8D77\u56FE\u4E0D\u8FDB\u9762\u677F\u603B\u7EBF\uFF1A\u5DE5\u5177\u76F4\u63A5\u8FD4\u56DE Content \u5217\u8868\u8FDB\u5BF9\u8BDD\uFF0C
# shinychat 0.5 \u7684\u5DE5\u5177\u5361\u7247\u539F\u751F\u6E32\u67D3\uFF0C\u5386\u53F2\u91CD\u653E\u4E5F\u4E0D\u4E22\u2014\u2014\u603B\u7EBF/\u9759\u6001\u56FE\u76EE\u5F55\u5DF2\u9000\u5F79\uFF09\u3002
# \u8FD4\u56DE list(ok, msg)\uFF1Bok=TRUE \u65F6 msg \u4E3A\u7EDD\u5BF9\u8DEF\u5F84
.dai_show_plot_prep <- function(path, base, restrict) {
  p <- tryCatch(.dai_path_guard(path, base = base, restrict = restrict),
    error = function(e) NULL)
  if (is.null(p)) {
    return(list(ok = FALSE,
      msg = paste0("FAIL: \u8DEF\u5F84\u4E0D\u53EF\u7528\u6216\u8D85\u51FA\u9879\u76EE\u8303\u56F4: ", path)))
  }
  if (!file.exists(p)) {
    return(list(ok = FALSE, msg = paste0("FAIL: \u56FE\u7247\u4E0D\u5B58\u5728: ", p)))
  }
  ext <- tolower(tools::file_ext(p))
  kind <- switch(ext,
    png = "image/png", jpg = "image/jpeg", jpeg = "image/jpeg",
    webp = "image/webp", NULL
  )
  if (is.null(kind)) {
    return(list(ok = FALSE,
      msg = paste0("FAIL: \u4EC5\u652F\u6301 png/jpg/jpeg/webp\uFF0C\u5F53\u524D\u6269\u5C55\u540D: ",
        if (nzchar(ext)) ext else "\uFF08\u65E0\uFF09")))
  }
  size <- tryCatch(file.info(p)$size, error = function(e) NA_real_)
  if (!is.finite(size) || size <= 0) {
    return(list(ok = FALSE, msg = paste0("FAIL: \u56FE\u7247\u4E3A\u7A7A\u6216\u4E0D\u53EF\u8BFB: ", p)))
  }
  if (size > 4e6) {
    return(list(ok = FALSE, msg = paste0(
      "FAIL: \u56FE\u7247\u8FC7\u5927\uFF08", round(size / 1e6, 1),
      " MB > 4 MB\uFF09\u3002\u8BF7\u7528 png(..., width=, height=, res=) \u751F\u6210\u66F4\u5C0F\u7684\u56FE\u540E\u91CD\u8BD5\u3002")))
  }
  list(ok = TRUE, msg = p)
}

# show_html \u5DE5\u5177\u4F53\uFF1A\u6821\u9A8C\u540E\u7ECF\u80FD\u529B\u6865\u5728 RStudio Viewer \u6253\u5F00\uFF08leaflet/mapview \u7B49
# \u4EA4\u4E92\u5730\u56FE\u3001htmlwidgets \u8F93\u51FA\u7684\u6700\u8F7B\u901A\u9053\uFF09\uFF1B\u6865\u4E0D\u53EF\u7528\u9000\u7CFB\u7EDF\u6D4F\u89C8\u5668\u3002\u53EF\u5355\u6D4B\u3002
.dai_show_html <- function(path, base = dairh_base_dir(), restrict = TRUE) {
  p <- tryCatch(.dai_path_guard(path, base = base, restrict = restrict),
    error = function(e) NULL)
  if (is.null(p)) {
    return(paste0("FAIL: \u8DEF\u5F84\u4E0D\u53EF\u7528\u6216\u8D85\u51FA\u9879\u76EE\u8303\u56F4: ", path))
  }
  if (!file.exists(p)) return(paste0("FAIL: \u6587\u4EF6\u4E0D\u5B58\u5728: ", p))
  ext <- tolower(tools::file_ext(p))
  if (!identical(ext, "html") && !identical(ext, "htm")) {
    return(paste0("FAIL: \u4EC5\u652F\u6301 html/htm\uFF0C\u5F53\u524D\u6269\u5C55\u540D: ",
      if (nzchar(ext)) ext else "\uFF08\u65E0\uFF09"))
  }
  size <- tryCatch(file.info(p)$size, error = function(e) NA_real_)
  if (!is.finite(size) || size <= 0) {
    return(paste0("FAIL: \u6587\u4EF6\u4E3A\u7A7A\u6216\u4E0D\u53EF\u8BFB: ", p))
  }
  if (size > 20e6) {
    return(paste0("FAIL: \u6587\u4EF6\u8FC7\u5927\uFF08", round(size / 1e6, 1),
      " MB > 20 MB\uFF09\uFF0C\u8BF7\u7CBE\u7B80\u540E\u518D\u6253\u5F00\u3002"))
  }
  res <- .dairh_bridge_call("viewer", list(path = p), timeout_s = 5)
  if (length(res) > 0L && is.null(attr(res, "bridge_fail"))) {
    return(paste0("OK: \u5DF2\u5728 RStudio Viewer \u6253\u5F00 ", p))
  }
  # \u6865\u4E0D\u53EF\u7528\uFF08CLI/gadget/\u6865\u6389\u7EBF\uFF09\uFF1A\u9000\u7CFB\u7EDF\u6D4F\u89C8\u5668
  shown <- tryCatch({ utils::browseURL(p); TRUE }, error = function(e) FALSE)
  if (isTRUE(shown)) {
    paste0("OK: \u672A\u8FDE\u4E0A RStudio \u80FD\u529B\u6865\uFF0C\u5DF2\u7528\u7CFB\u7EDF\u6D4F\u89C8\u5668\u6253\u5F00 ", p)
  } else {
    paste0("FAIL: \u65E0\u6CD5\u6253\u5F00 ", p, "\uFF08\u6865\u4E0D\u53EF\u7528\u4E14\u6D4F\u89C8\u5668\u8C03\u7528\u5931\u8D25\uFF09")
  }
}

# ---- \u7EAF\u903B\u8F91\uFF1A\u552F\u4E00\u5339\u914D\u66FF\u6362\uFF08\u53EF\u5355\u6D4B\uFF09 -----------------------------------------
# \u8FD4\u56DE list(ok, text, msg)\uFF1Bok=FALSE \u65F6 msg \u8BF4\u660E\u539F\u56E0
.dai_replace_once <- function(text, old_string, new_string) {
  if (!is.character(old_string) || length(old_string) != 1L || !nzchar(old_string)) {
    return(list(ok = FALSE, msg = "FAIL: old_string \u5FC5\u987B\u662F\u975E\u7A7A\u5B57\u7B26\u4E32\u3002"))
  }
  if (is.null(new_string) || !is.character(new_string) || length(new_string) != 1L) {
    return(list(ok = FALSE, msg = "FAIL: new_string \u5FC5\u987B\u662F\u5B57\u7B26\u4E32\uFF08\u53EF\u4E3A\u7A7A\u4E32\uFF09\u3002"))
  }
  pos <- gregexpr(old_string, text, fixed = TRUE)[[1]]
  real <- pos[pos != -1L]
  n1 <- length(real)
  if (n1 == 0L) {
    return(list(
      ok = FALSE,
      msg = paste0(
        "FAIL: \u5728\u6587\u4EF6\u4E2D\u627E\u4E0D\u5230 old_string\uFF08\u8BF7\u786E\u4FDD\u4E0E\u6587\u4EF6\u5185\u5BB9\u9010\u5B57\u7B26\u76F8\u540C\uFF0C\u5305\u62EC\u7A7A\u683C\u3001\u7F29\u8FDB\u3001\u6362\u884C\uFF09\u3002",
        "\u53EF\u4EE5\u5148\u8C03\u7528 read_file \u6838\u5BF9\u539F\u6587\u3002"
      )
    ))
  }
  if (n1 > 1L) {
    return(list(
      ok = FALSE,
      msg = sprintf(
        "FAIL: old_string \u5728\u6587\u4EF6\u4E2D\u51FA\u73B0\u4E86 %d \u6B21\uFF0C\u649E\u4E0A\u591A\u5904\u5339\u914D\u3002\u8BF7\u5728 old_string \u524D\u540E\u591A\u5E26\u4E0A\u51E0\u884C\u72EC\u7279\u4E0A\u4E0B\u6587\uFF0C\u8BA9\u5339\u914D\u552F\u4E00\u3002",
        n1
      )
    ))
  }
  ml <- attr(pos, "match.length")[[1L]]
  new_text <- paste0(
    substring(text, 1L, real[[1L]] - 1L),
    new_string,
    substring(text, real[[1L]] + ml)
  )
  list(ok = TRUE, text = new_text)
}

# \u4E24\u6BB5\u884C\u5411\u91CF\u4E4B\u95F4\u7684\u53D8\u66F4\u7247\u6BB5\uFF08\u4F9B edit/create \u8FD4\u56DE\u7ED9\u6A21\u578B\u770B\uFF1B
# 0.10 \u8D77 12 \u884C\u2014\u2014\u201C\u53D8\u66F4\u75D5\u8FF9\u201D\u53EF\u8BFB\u6027\u7684\u57FA\u7EBF\uFF09
.dai_diff_excerpt <- function(old_lines, new_lines, max_each = 12L) {
  lo <- length(old_lines)
  ln <- length(new_lines)
  if (lo == 0L && ln == 0L) return(character(0))
  i <- 1L
  while (i <= min(lo, ln) && identical(old_lines[[i]], new_lines[[i]])) i <- i + 1L
  j <- 0L
  while (j < min(lo, ln) - i + 1L &&
    identical(old_lines[[lo - j]], new_lines[[ln - j]])) j <- j + 1L
  # \u4E2D\u6BB5\u4E3A\u7A7A\u65F6\u4E0D\u5F3A\u884C\u5939\u53D6\uFF1A\u65E7\u7248 max() \u94B3\u4F4D\u4F1A\u628A\u533A\u95F4\u5012\u7F6E\u3001\u8D8A\u754C
  # \u8BFB\u51FA NA \u5783\u573E\u884C\uFF08\u65B0\u65E7\u5B8C\u5168\u4E00\u81F4\u7684\u8FB9\u754C\u5B9E\u6D4B\u547D\u4E2D\uFF0C0.11 \u6279\u51C6\u5361\u6539\u5F62\u65F6\u53D1\u73B0\uFF09
  removed <- if (i <= lo - j) old_lines[i:(lo - j)] else character(0)
  added <- if (i <= ln - j) new_lines[i:(ln - j)] else character(0)
  head_rm <- if (length(removed) > max_each) c(removed[seq_len(max_each)], "...") else removed
  head_ad <- if (length(added) > max_each) c(added[seq_len(max_each)], "...") else added
  c(
    if (length(removed)) paste0("- ", head_rm),
    if (length(added)) paste0("+ ", head_ad)
  )
}

# ---- \u8BFB\u5199\u6587\u4EF6\u5DE5\u5177 -----------------------------------------------------------

# \u4F1A\u8BDD\u53D8\u66F4\u8D26\u672C\uFF080.10\uFF09\uFF1Acreate/edit \u6210\u529F\u540E\u8FFD\u52A0\u4E00\u884C\u7ED3\u6784\u5316\u8BB0\u5F55
# \uFF08\u65F6\u95F4/\u5DE5\u5177/\u8DEF\u5F84/\u589E\u5220\u884C\u6570/diff \u7247\u6BB5\uFF09\u5230\u4F1A\u8BDD\u7684 changes JSONL\uFF1B
# \u9762\u677F\u201C\u53D8\u66F4\u201D\u5F39\u7A97\u4E0E CLI /changes \u8BFB\u540C\u4E00\u6587\u4EF6\u3002\u6587\u4EF6\u5728 tempdir\uFF0C
# \u968F\u4F1A\u8BDD\u6D88\u5931\uFF1B\u53D8\u66F4\u5185\u5BB9\u672C\u8EAB\u5DF2\u5728\u804A\u5929\u5386\u53F2\u4E0E trace \u91CC\u53EF\u8FFD\u3002
.dairh_changes_record <- function(changes_file, entry) {
  if (is.null(changes_file) || !is.character(changes_file) ||
      !nzchar(changes_file[[1]])) return(invisible(FALSE))
  line <- tryCatch(
    jsonlite::toJSON(c(list(ts = format(Sys.time(), "%Y-%m-%d %H:%M:%OS3")), entry),
      auto_unbox = TRUE, null = "null"),
    error = function(e) NULL
  )
  if (is.null(line)) return(invisible(FALSE))
  con <- tryCatch(file(changes_file, open = "ab"), error = function(e) NULL)
  if (is.null(con)) return(invisible(FALSE))
  on.exit(close(con), add = TRUE)
  writeBin(charToRaw(paste0(enc2utf8(line), "\n")), con)
  invisible(TRUE)
}

.dai_read_file <- function(path, start_line = 1, end_line = NULL, base, restrict) {
  tryCatch(
    {
      p <- .dai_path_guard(path, base = base, restrict = restrict)
      if (dir.exists(p)) return(paste0("FAIL: \u8FD9\u662F\u4E00\u4E2A\u76EE\u5F55\u800C\u975E\u6587\u4EF6: ", p))
      if (!file.exists(p)) return(paste0("FAIL: \u6587\u4EF6\u4E0D\u5B58\u5728: ", p))
      info <- file.info(p)
      if (!is.na(info$size) && info$size > 3e6) {
        return(paste0("FAIL: \u6587\u4EF6\u8FC7\u5927\uFF08", format(info$size), " \u5B57\u8282\uFF09\uFF0C\u8BF7\u53EA\u5BF9\u5E38\u89C4\u6E90\u6587\u4EF6\u64CD\u4F5C\u3002"))
      }
      lines <- readLines(p, warn = FALSE, encoding = "UTF-8", skipNul = TRUE)
      n <- length(lines)
      sl <- max(1L, min(as.integer(start_line %||% 1L), n))
      el_ <- suppressWarnings(as.integer(end_line %||% NA_integer_))
      window <- min(400L, n - sl + 1L)
      el <- if (is.na(el_) || el_ < sl) min(n, sl + window - 1L) else min(n, el_, sl + window - 1L)
      header <- sprintf("[\u6587\u4EF6] %s\uFF08\u5171 %d \u884C\uFF0C\u663E\u793A\u7B2C %d\u2013%d \u884C\uFF09", p, n, sl, el)
      body <- .dai_numbered(lines[seq.int(sl, el)], sl)
      if (el < n) body <- c(body, sprintf("...\uFF08\u540E\u9762\u8FD8\u6709 %d \u884C\u672A\u663E\u793A\uFF09", n - el))
      paste0(c(header, body), collapse = "\n")
    },
    error = function(e) paste0("FAIL: ", conditionMessage(e))
  )
}

.dai_list_files <- function(dir = ".", pattern = NULL, base, restrict) {
  tryCatch(
    {
      d <- .dai_path_guard(
        if (is.null(dir) || !nzchar(dir)) "." else dir,
        base = base, restrict = restrict
      )
      if (!dir.exists(d)) return(paste0("FAIL: \u76EE\u5F55\u4E0D\u5B58\u5728: ", d))
      files <- list.files(
        d,
        pattern = if (is.null(pattern) || !nzchar(pattern) || is.na(pattern)) NULL else pattern,
        recursive = TRUE, all.files = FALSE, full.names = FALSE, ignore.case = TRUE
      )
      n0 <- length(files)
      if (n0 == 0L) {
        return(paste0("[\u76EE\u5F55] ", d, "\uFF08\u6CA1\u6709\u5339\u914D\u7684\u6587\u4EF6\uFF1B\u53EF\u5C1D\u8BD5 pattern \u5982 '\\.R$'\uFF09"))
      }
      show <- files[seq_len(min(n0, 200L))]
      tail_note <- if (n0 > 200L) sprintf("\uFF0C\u4EC5\u663E\u793A\u524D 200 \u4E2A") else ""
      paste0(
        c(
          sprintf("[\u76EE\u5F55] %s\uFF08\u5339\u914D %d \u4E2A\u6587\u4EF6%s\uFF09", d, n0, tail_note),
          paste0("  ", show)
        ),
        collapse = "\n"
      )
    },
    error = function(e) paste0("FAIL: ", conditionMessage(e))
  )
}

.dai_create_file <- function(path, content, base, restrict, changes_file = NULL) {
  tryCatch(
    {
      p <- .dai_path_guard(path, base = base, restrict = restrict)
      if (dir.exists(p)) return(paste0("FAIL: \u76EE\u6807\u662F\u4E00\u4E2A\u76EE\u5F55: ", p))
      existed <- file.exists(p)
      content <- if (is.null(content) || !length(content)) "" else content
      # \u7236\u76EE\u5F55\u4E0D\u5B58\u5728\u65F6\u81EA\u52A8\u521B\u5EFA\uFF08\u5B9E\u6D4B\uFF1A\u5426\u5219\u6A21\u578B\u5E38\u82B1 3 \u6B65\u53BB\u6392\u67E5 "cannot open the connection"\uFF09
      pdir <- dirname(p)
      if (!dir.exists(pdir)) {
        ok <- dir.create(pdir, recursive = TRUE, showWarnings = FALSE)
        if (!ok && !dir.exists(pdir)) {
          return(paste0("FAIL: \u65E0\u6CD5\u521B\u5EFA\u7236\u76EE\u5F55: ", pdir))
        }
      }
      lines <- strsplit(paste(content, collapse = "\n"), "\n", fixed = TRUE)[[1]]
      if (existed) {
        old_lines <- readLines(p, warn = FALSE, encoding = "UTF-8", skipNul = TRUE)
        writeLines(lines, p, useBytes = TRUE)
        diff <- .dai_diff_excerpt(old_lines, lines)
        .dairh_changes_record(changes_file, list(
          tool = "create_file", path = p, action = "overwrite",
          adds = length(lines), dels = length(old_lines), diff = diff
        ))
        paste0(
          c(
            sprintf("OK: \u5DF2\u8986\u76D6 %s\uFF08\u8986\u76D6\u524D %d \u884C\uFF0C\u73B0 %d \u884C\uFF09", p, length(old_lines), length(lines)),
            "\u53D8\u66F4\u7247\u6BB5\uFF08- =\u5220\u9664\uFF0C+ =\u65B0\u589E\uFF09\uFF1A",
            diff
          ),
          collapse = "\n"
        )
      } else {
        writeLines(lines, p, useBytes = TRUE)
        # 0.10 \u65B0\u5EFA\u6587\u4EF6\u4E5F\u7ED9\u9884\u89C8\uFF08\u524D 10 \u884C\uFF09\u2014\u2014\u201C\u6539\u4E86\u4EC0\u4E48\u201D\u4ECE\u5EFA\u6587\u4EF6\u5F00\u59CB
        preview <- if (length(lines) > 10L) c(lines[seq_len(10L)], "...") else lines
        .dairh_changes_record(changes_file, list(
          tool = "create_file", path = p, action = "create",
          adds = length(lines), dels = 0L,
          diff = if (length(preview)) paste0("+ ", preview) else character(0)
        ))
        paste0(
          c(
            sprintf("OK: \u5DF2\u521B\u5EFA\u65B0\u6587\u4EF6 %s\uFF08%d \u884C\uFF09", p, length(lines)),
            "\u5185\u5BB9\u9884\u89C8\uFF08\u524D 10 \u884C\uFF09\uFF1A",
            if (length(preview)) paste0("+ ", preview) else character(0)
          ),
          collapse = "\n"
        )
      }
    },
    error = function(e) paste0("FAIL: ", conditionMessage(e))
  )
}

.dai_edit_file <- function(path, old_string, new_string, base, restrict, changes_file = NULL) {
  tryCatch(
    {
      p <- .dai_path_guard(path, base = base, restrict = restrict)
      if (!file.exists(p)) return(paste0("FAIL: \u6587\u4EF6\u4E0D\u5B58\u5728: ", p))
      lines <- readLines(p, warn = FALSE, encoding = "UTF-8", skipNul = TRUE)
      text <- paste(lines, collapse = "\n")
      rep <- .dai_replace_once(text, old_string, new_string)
      if (!rep$ok) return(paste0(rep$msg, "\n\u6587\u4EF6: ", p))
      new_lines <- strsplit(rep$text, "\n", fixed = TRUE)[[1]]
      writeLines(new_lines, p, useBytes = TRUE)
      dairh_nav(p, 1L)
      diff <- .dai_diff_excerpt(lines, new_lines)
      .dairh_changes_record(changes_file, list(
        tool = "edit_file", path = p, action = "edit",
        adds = length(new_lines), dels = length(lines), diff = diff
      ))
      paste0(
        c(
          sprintf("OK: \u5DF2\u7F16\u8F91 %s", p),
          "\u53D8\u66F4\u7247\u6BB5\uFF08- =\u5220\u9664\uFF0C+ =\u65B0\u589E\uFF09\uFF1A",
          diff
        ),
        collapse = "\n"
      )
    },
    error = function(e) paste0("FAIL: ", conditionMessage(e))
  )
}

# 0.10 \u5220\u9664\u6587\u4EF6\uFF1A\u663E\u5F0F\u5DE5\u5177\u2014\u2014\u4EE5\u5F80\u6A21\u578B\u7ECF run_r_code \u7684 file.remove()
# \u5220\u6587\u4EF6\uFF0C\u8D26\u672C\u76F2\u533A\uFF1B\u73B0\u5728\u5220\u9664\u4E5F\u8FDB\u4F1A\u8BDD\u8D26\u672C\uFF08action=delete\uFF09\u4E14\u53D7\u6279\u51C6\u95E8\u7BA1\u3002
.dai_delete_file <- function(path, base, restrict, changes_file = NULL) {
  tryCatch(
    {
      p <- .dai_path_guard(path, base = base, restrict = restrict)
      if (!file.exists(p)) return(paste0("FAIL: \u6587\u4EF6\u4E0D\u5B58\u5728: ", p))
      if (dir.exists(p)) return(paste0("FAIL: \u8FD9\u662F\u4E00\u4E2A\u76EE\u5F55\u800C\u975E\u6587\u4EF6\uFF08\u4E0D\u652F\u6301\u9012\u5F52\u5220\u9664\uFF09: ", p))
      n <- suppressWarnings(length(readLines(p, warn = FALSE, skipNul = TRUE)))
      ok <- file.remove(p)
      if (!isTRUE(ok)) return(paste0("FAIL: \u5220\u9664\u5931\u8D25\uFF08\u6587\u4EF6\u53EF\u80FD\u88AB\u5360\u7528\uFF09: ", p))
      .dairh_changes_record(changes_file, list(
        tool = "delete_file", path = p, action = "delete",
        adds = 0L, dels = n, diff = character(0)
      ))
      sprintf("OK: \u5DF2\u5220\u9664 %s\uFF08\u539F %d \u884C\uFF09", p, n)
    },
    error = function(e) paste0("FAIL: ", conditionMessage(e))
  )
}

# ---- \u8FD0\u884C R \u4EE3\u7801\uFF08callr \u5B50\u8FDB\u7A0B\uFF09 ---------------------------------------------
# \u5B50\u8FDB\u7A0B\u56FE\u5F62\u63A9\u7801\uFF080.11\uFF09\uFF1A\u4E09\u4E2A\u804C\u8D23\u2014\u2014
# \u2460 type="cairo" \u7F3A\u7701\uFF08\u65E0\u663E\u793A\u73AF\u5883\u94FE\u4E0A GDI \u53EF\u80FD\u8D77\u4E0D\u6765\uFF0Ccairo
#    \u4E0D\u9700\u8981\u663E\u793A\u73AF\u5883\uFF1B\u663E\u5F0F\u4F20 type \u7684\u8C03\u7528\u4E0D\u53D7\u5F71\u54CD\uFF09\uFF1B
# \u2461 units \u7F3A\u7701\u5F3A\u5236 "px"\uFF1Araster \u8BBE\u5907\u7ED9\u4E86 res \u800C units \u672A\u5199\u65F6\u5BBD\u9AD8
#    \u6309\u82F1\u5BF8\u89E3\u91CA\uFF0C\u6A21\u578B\u6309\u50CF\u7D20\u601D\u7EF4\u4F20\u53C2\u5C31\u662F\u96F7\uFF08\u5B9E\u6D4B\uFF1A
#    units="in" + \u50CF\u7D20\u6570\u5B57 = \u5341\u4E8C\u4E07\u50CF\u7D20\u5BBD\uFF0C\u8BBE\u5907\u76F4\u63A5\u8D77\u4E0D\u6765\uFF09\uFF1B
# \u2462 \u76EE\u6807\u76EE\u5F55\u9884\u68C0\uFF1A\u4E0D\u5B58\u5728\u7684\u76EE\u5F55\u53EA\u4F1A\u5F97\u5230\u4E00\u53E5\u88F8\u7684
#    "unable to start device"\uFF0C\u4E0D\u6307\u8DEF\uFF08\u5B9E\u6D4B trace 2026-12-10
#    20:15 \u884C 2\uFF1Adairh-reg/ \u88AB\u6E05\u7406\u540E jpeg \u76F4\u63A5\u62A5\u9519\uFF09\u2014\u2014\u63D0\u524D
#    \u62A5\u51FA\u53EF\u6267\u884C\u7684\u4FEE\u6B63\u6307\u5F15\u3002\u53E6\uFF1Acapabilities \u5728 base \u5305
#    \uFF08\u4E0D\u5728 grDevices\uFF09\uFF0C\u5199\u6210 grDevices::capabilities \u4F1A\u9759\u9ED8\u5E9F\u6389
#    \u6574\u4E2A\u63A9\u7801\uFF08\u5B9E\u6D4B\u6559\u8BAD\uFF09\u3002
.dairh_graphics_prelude <- function(env) {
  ok <- tryCatch(isTRUE(capabilities("cairo")), error = function(e) FALSE)
  if (!isTRUE(ok)) return(invisible(FALSE))
  # cairo forcing is a WINDOWS-only rescue: nested callr children there
  # default png() to the GDI device, which cannot start without a display
  # context (0.11 real repro). On macOS/Linux the platform default
  # (quartz / cairo) renders reliably -- the 0.11 macOS CI runner proved
  # forcing cairo there regresses: the device opens, no error, no file,
  # while the platform default in the SAME process works. Minimal
  # intervention: fix the platform the bug touched, leave the rest on
  # their native devices.
  win <- identical(.Platform$OS.type, "windows")
  mk_call <- function(name, args, units, type) {
    if (!is.null(type)) args$type <- type
    args$units <- units
    fn <- args$filename %||% args$file
    if (is.null(fn)) fn <- args[[1L]]
    if (is.character(fn) && length(fn) == 1L && nzchar(fn)) {
      d <- dirname(fn)
      if (nzchar(d) && !identical(d, ".") && !dir.exists(d)) {
        stop("\u76EE\u6807\u76EE\u5F55\u4E0D\u5B58\u5728\uFF1A", d,
          "\uFF08\u5148 dir.create \u5EFA\u76EE\u5F55\uFF0C\u6216\u76F4\u63A5\u5199\u5230\u5F53\u524D\u76EE\u5F55\uFF09",
          call. = FALSE)
      }
    }
    do.call(name, args, envir = asNamespace("grDevices"))
  }
  mk <- function(name) {
    force(name)
    if (win) {
      function(..., units = "px", type = "cairo") {
        mk_call(name, list(...), units, type)
      }
    } else {
      function(..., units = "px") {
        mk_call(name, list(...), units, NULL)
      }
    }
  }
  for (nm in c("png", "jpeg", "bmp", "tiff")) {
    assign(nm, mk(nm), envir = env)
  }
  invisible(TRUE)
}

# ---- R \u6587\u6863 -----------------------------------------------------------------
# \u4ECE\u67D0\u4E2A\u5305\u76EE\u5F55\u7684 AnIndex\uFF08\u522B\u540D<TAB>\u4E3B\u9898\uFF09\u91CC\u89E3\u6790\u51FA\u53EF\u67E5\u7684 topic \u952E
.dai_help_keys <- function(pkgdir, topic) {
  an <- file.path(pkgdir, "help", "AnIndex")
  if (!file.exists(an)) return(character(0))
  idx <- tryCatch(
    read.table(an, sep = "\t", quote = "", comment.char = "",
      header = FALSE, colClasses = "character", fill = TRUE,
      blank.lines.skip = TRUE
    ),
    error = function(e) NULL
  )
  if (is.null(idx) || ncol(idx) < 2L || nrow(idx) == 0L) return(character(0))
  keys <- character(0)
  hit2 <- which(idx[[2]] == topic)
  if (length(hit2)) keys <- c(keys, utils::head(idx[[2]][hit2], 1L))
  hit1 <- which(idx[[1]] == topic)
  if (length(hit1)) keys <- c(keys, utils::head(idx[[2]][hit1], 1L))
  unique(keys)
}

.dai_get_r_help <- function(topic, package = NULL) {
  topic <- paste(as.character(topic), collapse = " ")
  tryCatch(
    {
      libs <- .libPaths()
      if (!is.null(package) && nzchar(package) && !is.na(package)) {
        pkg_list <- package
      } else {
        # \u65E0\u6307\u5B9A\u5305\uFF1A\u4F18\u5148\u6838\u5FC3\u5305\uFF0C\u6309\u6210\u672C\u987A\u5E8F\u5C1D\u8BD5
        core <- c("base", "stats", "utils", "graphics", "grDevices", "datasets")
        rest <- tryCatch(list.files(libs[[1]]), error = function(e) character(0))
        pkg_list <- c(core, setdiff(rest, core))
      }
      for (lib in libs) {
        for (p in pkg_list) {
          pkgdir <- file.path(lib, p)
          if (!dir.exists(pkgdir)) next
          keys <- .dai_help_keys(pkgdir, topic)
          for (key in keys) {
            rd <- tryCatch(
              # utils:::.getHelpFile \u662f\u552f\u4e00\u80fd\u8bfb Rd \u6570\u636e\u5e93\u7684\u5165\u53e3\uFF0c\u4f46\u672a\u5bfc\u51fa\uFF1b
              # \u7528 get() \u53d6\uFF0c\u907f\u514d ::: \u89e6\u53d1 R CMD check \u7684\u672a\u5bfc\u51fa\u8b66\u544a
              get(".getHelpFile", envir = asNamespace("utils"))(file.path(pkgdir, "help", key)),
              error = function(e) NULL
            )
            if (is.null(rd)) next
            txt <- capture.output(tools::Rd2txt(rd))
            return(paste0(
              c(
                sprintf("[\u5E2E\u52A9] topic=%s (package=%s)", topic, p),
                .dai_clip(txt, 18000)
              ),
              collapse = "\n"
            ))
          }
        }
      }
      paste0(
        "\u672A\u627E\u5230 topic=", topic,
        if (!is.null(package) && nzchar(package)) sprintf("\uFF08package=%s\uFF09", package) else "",
        " \u7684\u5E2E\u52A9\u9875\u3002\u8BF7\u786E\u8BA4\u51FD\u6570\u540D\u4E0E\u5305\u540D\u62FC\u5199\uFF08\u5DE5\u5177\u4E0D\u4F1A\u62FC\u63A5\u672A\u5B89\u88C5\u7684\u5305\uFF09\u3002"
      )
    },
    error = function(e) paste0("FAIL: \u83B7\u53D6\u5E2E\u52A9\u5931\u8D25\uFF1A", conditionMessage(e))
  )
}

# ---- \u73AF\u5883\u6458\u8981 ---------------------------------------------------------------
# 0.14 \u54E8\u5175\u4FEE\u590D\uFF1aget() \u5931\u8D25\u7684\u5360\u4F4D\u4E0D\u80FD\u7528 NA\u2014\u2014is.na \u5BF9 environment/function
# \u8FD4\u56DE logical(0)\uFF08[1] \u53D6\u51FA NA\uFF0Cif(NA) \u76F4\u63A5\u62A5\u9519\uFF09\uFF0C\u4E14\u4F1A\u628A\u9996\u5143\u7D20\u4E3A NA \u7684\u6B63\u5E38
# \u5411\u91CF\uFF08c(NA,1,2)\uFF09\u8BEF\u5224\u4E22\u5F03\u3002\u6539\u7528\u552F\u4E00\u73AF\u5883\u54E8\u5175 + identical \u7CBE\u786E\u5224\u522B\uFF1A
# \u4E09\u7C7B\u5BF9\u8C61\uFF08environment/function/c(NA,1,2)\uFF09\u96F6\u8B66\u544A\u3001\u5206\u7C7B\u6B63\u5E38\u3002
.dai_workspace_summary <- function() {
  objs <- ls(globalenv(), all.names = FALSE, sorted = TRUE)
  if (!length(objs)) return("\u5DE5\u4F5C\u533A\u76EE\u524D\u6CA1\u6709\u5168\u5C40\u5BF9\u8C61\u3002")
  objs <- utils::head(objs, 80)
  sentinel <- new.env(parent = emptyenv())
  info <- vapply(objs, function(nm) {
    o <- tryCatch(get(nm, envir = globalenv()), error = function(e) sentinel)
    if (identical(o, sentinel)) return(NA_character_)
    cls <- tryCatch(class(o)[1], error = function(e) "?")
    dim_txt <- tryCatch(
      {
        d <- dim(o)
        if (length(d) == 2L) sprintf(" [%d x %d]", d[1], d[2]) else sprintf(" (len %d)", length(o))
      },
      error = function(e) ""
    )
    paste0(cls, dim_txt)
  }, character(1), USE.NAMES = TRUE)
  paste0(
    c(
      sprintf("\u5168\u5C40\u73AF\u5883\u5BF9\u8C61\uFF08\u524D %d \u4E2A\uFF09\uFF1A", length(info)),
      sprintf("  %s : %s", names(info), info),
      "",
      paste0("\u5DF2\u52A0\u8F7D\u7684\u5305(", length(search()) - 1L, ")\uFF1A",
        paste(utils::head(search()[-1], 12), collapse = ", ")
      )
    ),
    collapse = "\n"
  )
}

# ---- \u7EC4\u88C5\u5E76\u6CE8\u518C\u5DE5\u5177 ---------------------------------------------------------

#' \u6784\u5EFA DaiRH Agent \u7684\u5168\u90E8\u5DE5\u5177
#'
#' \u4F9D\u636E\u914D\u7F6E\u51B3\u5B9A\u6CE8\u518C\u54EA\u4E9B\u5DE5\u5177\uFF1Aallow_edit \u63A7\u5236 create_file/edit_file\uFF0C
#' allow_run \u63A7\u5236 run_r_code\uFF1B\u8FD4\u56DE ellmer tool \u5BF9\u8C61\u5217\u8868\uFF08\u672A\u6CE8\u518C\u5230\u4F1A\u8BDD\uFF09\u3002
#' \u6BCF\u4E2A\u5DE5\u5177\u90FD\u4F1A\u7ECF [harness \u5C42][dairh_register_tool] \u5305\u88C5\uFF08\u94A9\u5B50/\u786C\u9884\u7B97/trace\uFF09\uFF0C
#' \u5E76\u5408\u5E76 `dairh_register_tool()` \u6CE8\u518C\u7684\u81EA\u5B9A\u4E49\u5DE5\u5177\u3002
#'
#' @param cfg [dairh_config_get()] \u7684\u914D\u7F6E\u5217\u8868
#' @param state harness \u4F1A\u8BDD\u72B6\u6001\uFF08\u4E00\u822C\u7531 [dairh_new_agent()] \u521B\u5EFA\u5E76\u6301\u6709\uFF1B
#'   \u76F4\u63A5\u8C03\u7528\u672C\u51FD\u6570\u65F6\u81EA\u52A8\u65B0\u5EFA\uFF09
#' @param exclude \u4ECE\u6700\u7EC8\u5DE5\u5177\u96C6\u91CC\u6392\u9664\u7684\u5DE5\u5177\u540D\uFF08\u5B50\u4EE3\u7406\u6784\u5EFA\u65F6\u7528\u5B83
#'   \u6392\u9664 delegate_task \u4E0E swarm \u81EA\u8EAB\uFF0C\u9632\u9012\u5F52\uFF1B\u4E00\u822C\u7528\u4E0D\u5230\uFF09
#' @return \u547D\u540D\u5217\u8868\uFF1B\u6BCF\u4E2A\u5143\u7D20\u662F ellmer Tool \u5BF9\u8C61\uFF08\u53EF\u7528 `chat$register_tool()` \u6CE8\u518C\uFF09\uFF1B
#'   \u9644\u5C5E\u5C5E\u6027 `.dairh_state` \u662F\u5BF9\u5E94\u7684\u72B6\u6001\u73AF\u5883
#' @export
dairh_agent_tools <- function(cfg = dairh_config_get(), state = .dairh_new_state(cfg),
                              exclude = character(0)) {
  base <- dairh_base_dir()
  restrict <- isTRUE(cfg$restrict_paths)
  allow_edit <- isTRUE(cfg$allow_edit)
  allow_run <- isTRUE(cfg$allow_run)
  # \u8BA1\u5212\u6A21\u5F0F\uFF1A\u6700\u7EC8\u5DE5\u5177\u96C6\u7269\u7406\u88C1\u6389\u5199\u6587\u4EF6/\u6267\u884C/\u4EA4\u4ED8\u7C7B\uFF08\u89C1 .dairh_plan_dropped_tools\uFF09
  plan <- .dairh_is_plan_mode(cfg)
  tools <- list()

  tools$read_file <- ellmer::tool(
    function(path, start_line = 1, end_line = NULL) {
      .dai_read_file(path, start_line, end_line, base = base, restrict = restrict)
    },
    "\u8BFB\u53D6\u9879\u76EE\u5185\u6587\u4EF6\u5185\u5BB9\uFF0C\u8FD4\u56DE\u5E26\u884C\u53F7\u7684\u6587\u672C\u3002\u8BFB\u5927\u6587\u4EF6\u65F6\u7528 start_line/end_line \u5206\u6BB5\u8BFB\u3002",
    arguments = list(
      path = ellmer::type_string("\u6587\u4EF6\u76F8\u5BF9\u8DEF\u5F84\u6216\u7EDD\u5BF9\u8DEF\u5F84", required = TRUE),
      start_line = ellmer::type_integer("\u8D77\u59CB\u884C\uFF0C\u9ED8\u8BA4 1", required = FALSE),
      end_line = ellmer::type_integer("\u7ED3\u675F\u884C\uFF08\u53EF\u9009\uFF0C\u9ED8\u8BA4\u8BFB\u5230\u7A97\u53E3\u4E0A\u9650\uFF09", required = FALSE)
    )
  )

  tools$list_files <- ellmer::tool(
    function(dir = ".", pattern = NULL) {
      .dai_list_files(dir, pattern, base = base, restrict = restrict)
    },
    "\u5217\u51FA\u9879\u76EE\u76EE\u5F55\u4E0B\u7684\u6587\u4EF6\uFF08\u9012\u5F52\uFF09\u3002pattern \u662F\u6B63\u5219\u8868\u8FBE\u5F0F\uFF0C\u4F8B\u5982 \\.R$ \u53EA\u770B R \u811A\u672C\u3002",
    arguments = list(
      dir = ellmer::type_string("\u76EE\u5F55\u8DEF\u5F84\uFF0C\u9ED8\u8BA4\u9879\u76EE\u6839\u76EE\u5F55", required = FALSE),
      pattern = ellmer::type_string("\u6587\u4EF6\u540D\u8FC7\u6EE4\u6B63\u5219\uFF0C\u53EF\u9009", required = FALSE)
    )
  )

  if (allow_edit) {
    # changes_file \u5728\u8C03\u7528\u65F6\u4ECE state \u8BFB\uFF08\u4E0D\u5728\u6784\u5EFA\u65F6\u6293\uFF09\uFF1A\u9762\u677F\u5728
    # agent \u6784\u5EFA\u4E4B\u540E\u624D\u8986\u76D6\u4E3A\u4F1A\u8BDD token \u6587\u4EF6\uFF0C\u6784\u5EFA\u65F6\u6293\u4F1A\u62FF\u5230
    # \u65E7\u9ED8\u8BA4\u503C\u2014\u2014\u8D26\u672C\u5199\u8FDB A \u6587\u4EF6\u3001\u5FBD\u7AE0\u8BFB B \u6587\u4EF6\uFF08\u5B9E\u6D4B\u8E29\u8FC7\uFF09\u3002
    tools$create_file <- ellmer::tool(
      function(path, content) {
        .dai_create_file(path, content, base = base, restrict = restrict,
          changes_file = if (!is.null(state)) state$changes_file else NULL)
      },
      "\u521B\u5EFA\u65B0\u6587\u4EF6\uFF08\u6216\u8986\u76D6\u5DF2\u6709\u6587\u4EF6\uFF09\u5E76\u5199\u5165\u5185\u5BB9\u3002\u8986\u76D6\u65F6\u540C\u6837\u5141\u8BB8\uFF0C\u4F46\u4F18\u5148\u4F7F\u7528 edit_file \u505A\u5C0F\u6539\u52A8\u3002",
      arguments = list(
        path = ellmer::type_string("\u76EE\u6807\u6587\u4EF6\u8DEF\u5F84", required = TRUE),
        content = ellmer::type_string("\u8981\u5199\u5165\u7684\u5B8C\u6574\u6587\u4EF6\u5185\u5BB9", required = TRUE)
      )
    )

    tools$edit_file <- ellmer::tool(
      function(path, old_string, new_string) {
        .dai_edit_file(path, old_string, new_string, base = base, restrict = restrict,
          changes_file = if (!is.null(state)) state$changes_file else NULL)
      },
      "\u5BF9\u6587\u4EF6\u505A\u7CBE\u786E\u66FF\u6362\uFF1Aold_string \u5FC5\u987B\u4E0E\u6587\u4EF6\u5185\u5BB9\u9010\u5B57\u7B26\u76F8\u540C\u4E14\u5728\u6587\u4EF6\u4E2D\u552F\u4E00\uFF08\u5EFA\u8BAE\u524D\u540E\u591A\u5E26\u51E0\u884C\u4E0A\u4E0B\u6587\u4FDD\u8BC1\u552F\u4E00\uFF09\u3002new_string \u4E3A\u66FF\u6362\u540E\u7684\u6587\u672C\uFF0C\u53EF\u4EE5\u4E3A\u7A7A\u4E32\uFF08\u5220\u9664\uFF09\u3002",
      arguments = list(
        path = ellmer::type_string("\u76EE\u6807\u6587\u4EF6\u8DEF\u5F84", required = TRUE),
        old_string = ellmer::type_string("\u8981\u66FF\u6362\u7684\u539F\u6587\uFF08\u9010\u5B57\u7B26\u4E00\u81F4\uFF09", required = TRUE),
        new_string = ellmer::type_string("\u66FF\u6362\u540E\u7684\u6587\u672C", required = TRUE)
      )
    )

    tools$delete_file <- ellmer::tool(
      function(path) {
        .dai_delete_file(path, base = base, restrict = restrict,
          changes_file = if (!is.null(state)) state$changes_file else NULL)
      },
      "\u5220\u9664\u6587\u4EF6\uFF08\u8FDB\u4F1A\u8BDD\u53D8\u66F4\u8D26\u672C\uFF1B\u9700\u6279\u51C6\u95E8\u786E\u8BA4\uFF09\u3002\u4E0D\u652F\u6301\u76EE\u5F55\uFF1B\u5220\u9664\u76EE\u5F55\u8BF7\u4E0E\u7528\u6237\u786E\u8BA4\u540E\u7528 run_r_code\u3002",
      arguments = list(
        path = ellmer::type_string("\u76EE\u6807\u6587\u4EF6\u8DEF\u5F84", required = TRUE)
      )
    )
  }

  if (allow_run) {
    # 0.13\uFF1Arun_r_session \u51B3\u5B9A\u8FD9\u6BB5\u4EE3\u7801\u8DD1\u5728\u5E38\u9A7B\u4F1A\u8BDD\u8FD8\u662F\u4E00\u6B21\u6027\u5B50\u8FDB\u7A0B\uFF1B\u5DE5\u5177\u63CF\u8FF0\u4E0E
    # reset \u53C2\u6570\u8DDF\u7740\u6863\u4F4D\u8D70\uFF08\u95ED\u5305\u968F .dairh_apply_cfg \u91CD\u5EFA\uFF0C\u8BBE\u7F6E\u4FDD\u5B58\u5373\u751F\u6548\uFF09\u3002
    run_persistent <- .dairh_run_r_persistent(state, cfg)
    run_desc <- if (run_persistent) {
      paste0("\u5728\u9694\u79BB\u7684\u5E38\u9A7B R \u5B50\u8FDB\u7A0B\u4E2D\u6267\u884C\u4E00\u6BB5 R \u4EE3\u7801\uFF08\u4E0D\u5F71\u54CD\u5F53\u524D RStudio \u4F1A\u8BDD\uFF09\uFF0C",
        "\u8FD4\u56DE\u8F93\u51FA\u4E0E\u7ED3\u679C\u6458\u8981\u3002\u62A5\u9519\u4F1A\u539F\u6837\u8FD4\u56DE\uFF0C\u8BF7\u6839\u636E\u62A5\u9519\u81EA\u884C\u4FEE\u6B63\u3002",
        "\u7ED8\u56FE\u7528 png()/dev.off()\uFF08\u5B50\u8FDB\u7A0B\u5DF2\u9884\u914D cairo \u8BBE\u5907\uFF0C\u65E0\u9700\u663E\u793A\u73AF\u5883\uFF09\uFF0C\u751F\u6210\u540E\u53EF\u7528 show_plot \u5C55\u793A\u3002",
        "\u4F1A\u8BDD\u5E38\u9A7B\uFF1A\u5BF9\u8C61\u4E0E\u5DF2\u52A0\u8F7D\u7684\u5305\u4F1A\u4FDD\u7559\u5230\u540E\u7EED\u8C03\u7528\uFF0C\u4E0D\u5FC5\u6BCF\u6BB5\u91CD\u590D library()\uFF1B",
        "\u9700\u8981\u5E72\u51C0\u73AF\u5883\u65F6\u4F20 reset=TRUE\u3002Sys.setenv()/options() \u7684\u6539\u52A8\u540C\u6837\u4F1A\u4FDD\u7559\u3002")
    } else {
      paste0("\u5728\u9694\u79BB\u5B50\u8FDB\u7A0B\u4E2D\u6267\u884C\u4E00\u6BB5 R \u4EE3\u7801\uFF08\u4E0D\u5F71\u54CD\u5F53\u524D RStudio \u4F1A\u8BDD\uFF09\uFF0C",
        "\u8FD4\u56DE\u8F93\u51FA\u4E0E\u7ED3\u679C\u6458\u8981\u3002\u62A5\u9519\u4F1A\u539F\u6837\u8FD4\u56DE\uFF0C\u8BF7\u6839\u636E\u62A5\u9519\u81EA\u884C\u4FEE\u6B63\u3002",
        "\u7ED8\u56FE\u7528 png()/dev.off()\uFF08\u5B50\u8FDB\u7A0B\u5DF2\u9884\u914D cairo \u8BBE\u5907\uFF0C\u65E0\u9700\u663E\u793A\u73AF\u5883\uFF09\uFF0C\u751F\u6210\u540E\u53EF\u7528 show_plot \u5C55\u793A\u3002",
        "\u6BCF\u6BB5\u4EE3\u7801\u8DD1\u5728\u5168\u65B0\u8FDB\u7A0B\u91CC\uFF1A\u4E0D\u80FD\u590D\u7528\u4E4B\u524D\u521B\u5EFA\u7684\u4E2D\u95F4\u53D8\u91CF\uFF0C\u6BCF\u6BB5\u8981\u81EA\u5E26 library() \u52A0\u8F7D\u3002")
    }
    tools$run_r_code <- ellmer::tool(
      function(code, timeout_sec = 60, reset = FALSE) {
        .dai_run_r_code(code, timeout_sec, reset = reset, state = state, cfg = cfg)
      },
      run_desc,
      arguments = list(
        code = ellmer::type_string("\u8981\u6267\u884C\u7684 R \u4EE3\u7801", required = TRUE),
        timeout_sec = ellmer::type_number("\u8D85\u65F6\u79D2\u6570\uFF0C\u9ED8\u8BA4 60\uFF0C\u8303\u56F4 5\u2013600", required = FALSE),
        reset = ellmer::type_boolean(
          "\u4E3A\u771F\u65F6\u5148\u6E05\u7A7A\u5E38\u9A7B R \u4F1A\u8BDD\uFF08\u4E22\u5F03\u5168\u90E8\u5BF9\u8C61\u4E0E\u5DF2\u52A0\u8F7D\u7684\u5305\uFF09\u518D\u6267\u884C\uFF1B\u4EC5\u5E38\u9A7B\u4F1A\u8BDD\u6A21\u5F0F\u4E0B\u6709\u6548",
          required = FALSE)
      )
    )
  }

  tools$get_r_help <- ellmer::tool(
    function(topic, package = NULL) {
      .dai_get_r_help(topic, package)
    },
    "\u67E5\u8BE2 R \u51FD\u6570/\u4E3B\u9898\u7684\u5E2E\u52A9\u6587\u6863\uFF08\u6309 Rd \u6E32\u67D3\u4E3A\u7EAF\u6587\u672C\uFF09\u3002",
    arguments = list(
      topic = ellmer::type_string("\u5E2E\u52A9\u4E3B\u9898\uFF0C\u901A\u5E38\u662F\u51FD\u6570\u540D", required = TRUE),
      package = ellmer::type_string("\u5305\u540D\uFF0C\u901A\u5E38\u7559\u7A7A\u81EA\u52A8\u5B9A\u4F4D", required = FALSE)
    )
  )

  tools$workspace_summary <- ellmer::tool(
    function() {
      ws <- .dairh_bridge_get("/workspace")
      if (length(ws) && nzchar(ws)) ws else .dai_workspace_summary()
    },
    "\u67E5\u770B\u5F53\u524D RStudio \u5DE5\u4F5C\u533A\u6458\u8981\uFF1A\u5168\u5C40\u53D8\u91CF\uFF08\u540D\u79F0/\u7C7B\u578B/\u5C3A\u5BF8\uFF09\u4E0E\u5DF2\u52A0\u8F7D\u7684\u5305\u3002",
    arguments = list()
  )

  tools$get_editor_context <- ellmer::tool(
    function() {
      # \u5FEB\u7167\u5F0F\u67B6\u6784\uFF1A\u9762\u677F\u53EA\u8BFB\u4E3B\u4F1A\u8BDD\u5199\u5165\u7684 context-snapshot.json\uFF08\u540C\u6B65\u3001\u77AC\u53D1\uFF09\u3002
      # \u5FEB\u7167\u7531\u4E3B\u4F1A\u8BDD\u6CF5\u5728\u6BCF\u6B21\u63A7\u5236\u53F0\u4EFB\u52A1\u8FB9\u754C\u5237\u65B0\uFF08\u4FDD\u5B58\u6587\u4EF6+\u6309\u56DE\u8F66\u5373\u53EF\u5F3A\u5236\u5237\u65B0\uFF09\u3002
      # \u5982\u5FEB\u7167\u8FC7\u671F\uFF0C\u6A21\u578B\u5E94\u6539\u7528 read_file \u6309\u8DEF\u5F84\u8BFB\u53D6\u6700\u65B0\u5185\u5BB9\u3002
      j <- .dairh_bridge_snapshot()
      if (!is.null(j) && !is.null(j$context) &&
          nzchar(as.character(j$context %||% ""))) {
        paste0(
          "\u3010\u6CE8\u610F\u3011\u7F16\u8F91\u5668\u4E0A\u4E0B\u6587\u4E3A\u5FEB\u7167\u5F0F\uFF0C\u5FEB\u7167\u65F6\u95F4: ",
          as.character(j$time %||% "?"),
          "\uFF08\u968F RStudio \u63A7\u5236\u53F0\u6D3B\u52A8\u81EA\u52A8\u5237\u65B0\uFF1B\u82E5\u65E9\u4E8E\u4F60\u6700\u8FD1\u7684\u4FEE\u6539\uFF0C\u8BF7\u6539\u7528 read_file \u6309\u8DEF\u5F84\u8BFB\u53D6\uFF09\u3002\n",
          "\u3010\u57FA\u7840\u4FE1\u606F\u3011\u5DE5\u4F5C\u76EE\u5F55: ",
          as.character(j$base_dir %||% dairh_base_dir()),
          "\n", as.character(j$context)
        )
      } else {
        snap <- getOption("daiRH.editor_snapshot")
        if (length(snap) && nzchar(snap)) {
          sbase <- getOption("daiRH.snapshot_base")
          paste0(
            "\u3010\u6CE8\u610F\u3011\u5FEB\u7167\u6587\u4EF6\u5C1A\u672A\u751F\u6210\uFF1B\u4EE5\u4E0B\u662F\u9762\u677F\u542F\u52A8\u90A3\u4E00\u523B\u7684\u7F16\u8F91\u5668\u5FEB\u7167\uFF0C",
            "\u53EF\u80FD\u4E0D\u542B\u542F\u52A8\u4E4B\u540E\u7684\u4FEE\u6539\u3002\u5982\u9700\u6700\u65B0\u5185\u5BB9\u8BF7\u7528 read_file \u6309\u8DEF\u5F84\u8BFB\u53D6\u3002\n",
            "\u3010\u57FA\u7840\u4FE1\u606F\u3011\u5DE5\u4F5C\u76EE\u5F55: ",
            if (length(sbase) && nzchar(sbase)) sbase else dairh_base_dir(),
            "\n", snap
          )
        } else {
          paste0(
            "\u3010\u57FA\u7840\u4FE1\u606F\u3011\u5DE5\u4F5C\u76EE\u5F55: ", dairh_base_dir(),
            "\n", dairh_editor_context_text()
          )
        }
      }
    },
    "\u8BFB\u53D6\u6211\u5F53\u524D\u5728 RStudio \u91CC\u6253\u5F00\u7684\u6587\u4EF6\u5185\u5BB9\u4E0E\u9009\u533A\u3002\u5F00\u59CB\u5904\u7406\u4E0E\u5F53\u524D\u6587\u4EF6\u76F8\u5173\u7684\u4EFB\u52A1\u524D\uFF0C\u5E94\u5148\u8C03\u7528\u6B64\u5DE5\u5177\u3002",
    arguments = list()
  )

  tools$show_plot <- ellmer::tool(
    function(path) {
      r <- .dai_show_plot_prep(path, base = base, restrict = restrict)
      if (isTRUE(r$ok)) {
        # 0.11 \u65E0\u89C6\u89C9\u6A21\u5F0F\uFF08image_results=off\uFF0C\u7EAF\u6587\u672C\u7AEF\u70B9\uFF09\uFF1A\u56FE\u7247\u4E0D\u8FDB
        # \u5BF9\u8BDD/\u5B58\u6863\u2014\u2014\u907F\u514D\u4E0B\u6B21\u8BF7\u6C42\u5E8F\u5217\u5316\u56FE\u7247\u88AB\u7AEF\u70B9\u62D2\u7EDD\u3001
        # \u4F1A\u8BDD\u88AB\u6BD2\uFF08\u5B9E\u6D4B\uFF1Astrata \u7EAF\u6587\u672C\u7AEF\u5230 show_plot \u76F4\u63A5\u62A5\u9519\u3001
        # \u91CD\u5F00\u4F1A\u8BDD\u4E5F\u4E0D\u80FD\u7EED\uFF09\u3002\u9762\u677F\u5361\u7247\u4ECD\u63D0\u793A\u6587\u4EF6\u8DEF\u5F84\u3002
        if (!isTRUE(cfg$image_results %||% TRUE)) {
          return(ellmer::ContentToolResult(list(ellmer::ContentText(
            paste0("OK: \u56FE\u7247\u5DF2\u751F\u6210\uFF08", r$msg, "\uFF09\u3002image_results=off\uFF1A",
              "\u56FE\u7247\u672A\u6CE8\u5165\u5BF9\u8BDD\uFF0C\u8BF7\u76F4\u63A5\u6253\u5F00\u6587\u4EF6\u67E5\u770B\uFF0C",
              "\u6216\u57FA\u4E8E\u751F\u6210\u4EE3\u7801\u4E0E\u6570\u636E\u7EE7\u7EED\u5206\u6790\u3002"))),
            extra = list(display = shinychat::tool_result_display(
              title = "\u56FE\u8868", open = TRUE, open_style = "minimal"))))
        }
        # magick \u4E0D\u662F\u786C\u4F9D\u8D56\uFF08\u4E0D\u58F0\u660E\u5728 DESCRIPTION\uFF09\uFF1Aresize="low" \u9700\u8981\u5B83\uFF0C
        # \u6CA1\u88C5\u65F6\uFF08\u5982 CI\uFF09\u4F1A\u5728 content_image_file \u5185\u90E8\u62FC\u63A5\u51FA\u9519\uFF1B\u964D\u7EA7 resize="none"
        # \uFF08\u53D1\u539F\u56FE\u4E0D\u538B\u7F29\uFF09\u529F\u80FD\u4E0D\u65AD\u3002
        r$img <- tryCatch(
          ellmer::content_image_file(r$msg, resize = "low"),
          error = function(e) ellmer::content_image_file(r$msg, resize = "none")
        )
        # 0.5 \u76F4\u8FD4\uFF1A\u6587\u672C + \u56FE\u7247\u4F5C\u4E3A\u5DE5\u5177\u7ED3\u679C\u8FDB\u5BF9\u8BDD\uFF08ellmer 0.5 \u5B98\u65B9\u652F\u6301 Content \u5217\u8868\uFF09\u3002
        # \u9762\u677F\u5DE5\u5177\u5361\u7247\u5185\u8054\u6E32\u67D3\u3001\u968F\u4F1A\u8BDD\u5386\u53F2\u91CD\u653E\uFF1B\u652F\u6301\u89C6\u89C9\u7684\u7AEF\u70B9\u4E0A\u6A21\u578B\u80FD\u771F\u6B63\u770B\u56FE\u5206\u6790\uFF0C
        # \u7EAF\u6587\u672C\u7AEF\u70B9\u53EA\u770B\u5230\u6587\u5B57\u90E8\u5206\uFF08openai_compatible \u8D70\u964D\u7EA7\u56DE\u9000\uFF0C\u5B9E\u6D4B\u65E0\u5BB3\uFF09\u3002
        # 0.8 \u81EA\u52A8\u5C55\u5F00\uFF1Ashinychat \u5B98\u65B9\u901A\u9053 = \u5DE5\u5177\u51FD\u6570\u76F4\u63A5\u8FD4\u56DE
        # ContentToolResult(value, extra$display = tool_result_display(open=TRUE))
        # \uFF08attr \u901A\u9053\u4E0D\u5B58\u5728\u2014\u20140.8 \u5B9E\u6D4B\uFF09\uFF1B\u5426\u5219\u56FE\u7247\u5361\u7247\u9ED8\u8BA4\u6298\u53E0\u3001\u6BCF\u6B21\u90FD\u8981\u624B\u70B9\u3002
        ellmer::ContentToolResult(
          list(
            ellmer::ContentText(text = paste0(
              "OK: \u56FE\u7247\u5DF2\u8FDB\u5165\u5BF9\u8BDD\uFF08", r$msg,
              "\uFF09\u3002\u8BF7\u57FA\u4E8E\u56FE\u7247\u7EE7\u7EED\u5206\u6790\u3002")),
            r$img
          ),
          extra = list(display = shinychat::tool_result_display(
            title = "\u56FE\u8868", open = TRUE, open_style = "minimal"
          ))
        )
      } else {
        r$msg
      }
    },
    "\u628A\u5DF2\u751F\u6210\u7684\u56FE\u7247\uFF08png/jpg/webp\uFF0C\u22644MB\uFF09\u76F4\u63A5\u8FD4\u56DE\u8FDB\u5BF9\u8BDD\uFF1A\u804A\u5929\u91CC\u5185\u8054\u663E\u793A\uFF0C\u652F\u6301\u89C6\u89C9\u7684\u6A21\u578B\u8FD8\u80FD\u770B\u56FE\u5206\u6790\u3002",
    arguments = list(
      path = ellmer::type_string("\u56FE\u7247\u6587\u4EF6\u8DEF\u5F84\uFF08\u76F8\u5BF9\u9879\u76EE\u76EE\u5F55\u6216\u7EDD\u5BF9\u8DEF\u5F84\uFF09", required = TRUE)
    )
  )

  tools$show_html <- ellmer::tool(
    function(path) {
      .dai_show_html(path, base = base, restrict = restrict)
    },
    "\u628A\u9879\u76EE\u91CC\u7684 HTML \u6587\u4EF6\uFF08\u5982 leaflet/mapview \u4EA4\u4E92\u5730\u56FE\u3001htmlwidgets \u8F93\u51FA\uFF09\u5728 RStudio Viewer \u91CC\u6253\u5F00\uFF1B\u672A\u8FDE\u4E0A\u80FD\u529B\u6865\u65F6\u9000\u7CFB\u7EDF\u6D4F\u89C8\u5668\u3002HTML \u9700\u5148\u4FDD\u5B58\u5230\u9879\u76EE\u76EE\u5F55\u5185\u3002",
    arguments = list(
      path = ellmer::type_string("HTML \u6587\u4EF6\u8DEF\u5F84\uFF08\u76F8\u5BF9\u9879\u76EE\u76EE\u5F55\u6216\u7EDD\u5BF9\u8DEF\u5F84\uFF09", required = TRUE)
    )
  )

  tools$read_skill <- ellmer::tool(
    function(name = "") {
      .dai_read_skill(name)
    },
    "\u67E5\u770B\u9879\u76EE\u6280\u80FD\u5E93\u5E76\u6309\u9700\u8BFB\u53D6\uFF1aname \u7559\u7A7A\u5217\u51FA\u53EF\u7528\u6280\u80FD\uFF0C\u7ED9\u5B9A\u540D\u5B57\u8FD4\u56DE\u8BE5\u6280\u80FD\u7684\u5B8C\u6574\u8BF4\u660E\uFF08\u89C4\u7A0B/\u6A21\u677F/\u9886\u57DF\u77E5\u8BC6\uFF09\u3002\u9762\u5BF9\u4E0D\u719F\u6089\u7684\u9886\u57DF\u4EFB\u52A1\u65F6\u5148\u5217\u4E00\u4E0B\u6280\u80FD\u5E93\u3002",
    arguments = list(
      name = ellmer::type_string("\u6280\u80FD\u540D\uFF1B\u7559\u7A7A\u5217\u51FA\u5168\u90E8", required = FALSE)
    )
  )

  if (isTRUE(cfg$allow_subagent)) {
    tools$delegate_task <- ellmer::tool(
      function(task = "", tasks = NULL) {
        .dairh_delegate_dispatch(task, tasks, cfg = cfg, state = state)
      },
      # 0.11\uFF1A\u5355\u4EFB\u52A1\u7528 task\uFF1B\u591A\u4EFB\u52A1\u4E00\u6B21\u7528 tasks\uFF08\u9762\u677F\u91CC\u5E76\u884C\u8DD1\u3001
      # \u63A7\u5236\u53F0\u9010\u4E2A\u8DD1\uFF09\uFF0C\u4EFB\u52A1\u7ED3\u679C\u4EE5\u7ED3\u6784\u5316\u62A5\u544A\u56DE\u4E3B\u4EE3\u7406\u3002
      "\u628A\u81EA\u5305\u542B\u7684\u5B50\u4EFB\u52A1\u59D4\u6D3E\u7ED9\u5B50\u4EE3\u7406\u6267\u884C\uFF08\u5B50\u4EE3\u7406\u6709\u540C\u6837\u7684\u5DE5\u5177\u4F46\u770B\u4E0D\u5230\u5F53\u524D\u5BF9\u8BDD\uFF09\uFF0C\u9002\u5408\u6279\u91CF\u9A8C\u8BC1\u3001\u72EC\u7ACB\u8C03\u7814\u7B49\u8DD1\u817F\u6D3B\u3002\u5355\u4EFB\u52A1\u586B task\uFF1B\u591A\u4E2A\u72EC\u7ACB\u5B50\u4EFB\u52A1\u4E00\u6B21\u586B tasks \u6570\u7EC4\uFF08\u6BCF\u9879 objective \u5FC5\u586B\uFF0C\u53EF\u9009 context/constraints/deliverable\uFF0C\u9762\u677F\u6A21\u5F0F\u4E0B\u5E76\u884C\u6267\u884C\u5E76\u5B9E\u65F6\u663E\u793A\u8FDB\u5EA6\uFF09\u3002\u4EFB\u52A1\u63CF\u8FF0\u5FC5\u987B\u81EA\u5305\u542B\uFF1A\u76EE\u6807\u3001\u6D89\u53CA\u7684\u6587\u4EF6\u8DEF\u5F84\u3001\u9A8C\u6536\u6807\u51C6\u3002",
      arguments = list(
        task = ellmer::type_string("\u5355\u4E2A\u5B50\u4EFB\u52A1\u63CF\u8FF0\uFF08\u81EA\u5305\u542B\uFF09\uFF1B\u4E0E tasks \u4E8C\u9009\u4E00"),
        tasks = ellmer::type_array(
          "\u591A\u4E2A\u72EC\u7ACB\u5B50\u4EFB\u52A1\uFF08\u4E00\u6B21\u59D4\u6D3E\u591A\u4E2A\u5B50\u4EE3\u7406\uFF09\uFF1B\u4E0E task \u4E8C\u9009\u4E00",
          items = ellmer::type_object(
            .description = "\u5355\u4E2A\u5B50\u4EFB\u52A1\u5DE5\u5355",
            objective = ellmer::type_string("\u5B50\u4EFB\u52A1\u76EE\u6807\uFF08\u4E00\u53E5\u8BDD\uFF0C\u5FC5\u586B\uFF09",
              required = TRUE),
            context = ellmer::type_string("\u5B50\u4EE3\u7406\u9700\u8981\u7684\u80CC\u666F\uFF08\u53EF\u7A7A\uFF09"),
            constraints = ellmer::type_string("\u786C\u7EA6\u675F\uFF1A\u7981\u6539\u6587\u4EF6/\u9884\u7B97\u7B49\uFF08\u53EF\u7A7A\uFF09"),
            deliverable = ellmer::type_string("\u671F\u671B\u4EA7\u7269\uFF08\u53EF\u7A7A\uFF09")
          )
        )
      )
    )
    # 0.14 /swarm \u8702\u7FA4\uFF1A\u4E3B\u4EE3\u7406\u8C03\u7814\u540E\u4EA7\u51FA\u4EFB\u52A1\u677F\uFF08\u4F9D\u8D56 + \u6587\u4EF6\u5F52\u5C5E + \u9A8C\u6536\uFF09
    # \u8C03\u7528\u672C\u5DE5\u5177\u2014\u2014\u9762\u677F\u5148\u5F39\u4EFB\u52A1\u677F\u786E\u8BA4\u5361\uFF08\u65E0\u6761\u4EF6\u786E\u8BA4\uFF0C\u53EF\u53D6\u6D88\u5E76\u9644\u8A00\uFF09\uFF0C
    # \u968F\u540E\u6309\u4F9D\u8D56\u8C03\u5EA6\u5E76\u884C\u6267\u884C\uFF0C\u8FD4\u56DE\u5168\u90E8\u62A5\u544A\u4E0E\u590D\u76D8\u6307\u4EE4\u3002
    tools$swarm <- ellmer::tool(
      function(goal = "", tasks = NULL) {
        .dairh_swarm_run(goal, tasks, cfg = cfg, state = state)
      },
      "\u53D1\u8D77\u4E00\u6B21\u8702\u7FA4\u59D4\u6D3E\uFF1A\u5148\u81EA\u884C\u8C03\u7814\u62C6\u89E3\uFF0C\u518D\u586B\u672C\u5DE5\u5177\u3002goal \u662F\u603B\u76EE\u6807\u4E00\u53E5\u8BDD\uFF1Btasks \u662F\u4EFB\u52A1\u677F\uFF08\u6BCF\u9879 name/objective \u5FC5\u586B\uFF0Cfiles \u5199\u8981\u4EA7\u51FA\u7684\u6587\u4EF6\uFF0Cdepends_on \u5F15\u7528\u5176\u5B83\u4EFB\u52A1\u7684 name \u8868\u793A\u5FC5\u987B\u7B49\u5B83\u5B8C\u6210\uFF0Cacceptance \u662F\u9A8C\u6536\u6807\u51C6\uFF09\u3002\u9762\u677F\u4F1A\u5148\u8BA9\u7528\u6237\u786E\u8BA4\u4EFB\u52A1\u677F\uFF08\u53EF\u53D6\u6D88\u5E76\u9644\u8A00\uFF09\uFF0C\u968F\u540E\u6309\u4F9D\u8D56\u987A\u5E8F\u5E76\u884C\u6267\u884C\uFF0C\u8FD4\u56DE\u5168\u90E8\u62A5\u544A\u4E0E\u590D\u76D8\u6307\u4EE4\u3002\u9002\u5408\u628A\u4E00\u4E2A\u76EE\u6807\u62C6\u6210\u591A\u6761\u817F\u5E76\u884C\u5E72\u6D3B\uFF1B\u5355\u4E2A\u8DD1\u817F\u6D3B\u7528 delegate_task \u5C31\u591F\u3002",
      arguments = list(
        goal = ellmer::type_string("\u8702\u7FA4\u603B\u76EE\u6807\uFF08\u4E00\u53E5\u8BDD\uFF0C\u5FC5\u586B\uFF09",
          required = TRUE),
        tasks = ellmer::type_array(
          "\u4EFB\u52A1\u677F\u6761\u76EE",
          items = ellmer::type_object(
            .description = "\u4EFB\u52A1\u677F\u6761\u76EE",
            name = ellmer::type_string("\u4EFB\u52A1\u77ED\u540D\uFF08\u4F9D\u8D56\u5F15\u7528\u7528\uFF1B\u7F3A\u7701 t<\u5E8F\u53F7>\uFF09"),
            objective = ellmer::type_string("\u4EFB\u52A1\u76EE\u6807\uFF08\u4E00\u53E5\u8BDD\uFF0C\u5FC5\u586B\uFF09",
              required = TRUE),
            files = ellmer::type_array("\u672C\u4EFB\u52A1\u8981\u5199\u5165\u7684\u6587\u4EF6\uFF08\u76F8\u5BF9\u9879\u76EE\u6839\uFF0C\u7528\u4E8E\u91CD\u53E0\u8B66\u793A\uFF09",
              items = ellmer::type_string("\u6587\u4EF6\u8DEF\u5F84")),
            depends_on = ellmer::type_array("\u4F9D\u8D56\u7684\u4EFB\u52A1 name\uFF08\u5B8C\u6210\u524D\u672C\u4EFB\u52A1\u4E0D\u542F\u52A8\uFF09",
              items = ellmer::type_string("\u4EFB\u52A1\u540D")),
            acceptance = ellmer::type_string("\u9A8C\u6536\u6807\u51C6\uFF08\u53EF\u7A7A\uFF09")
          )
        )
      )
    )
  }

  # harness \u5C42\uFF1A\u5185\u7F6E\u5DE5\u5177\u9010\u4E00\u5305\u88C5\uFF08\u94A9\u5B50/\u786C\u9884\u7B97/trace\uFF09\uFF0C
  # \u5E76\u4FEE\u6B63 ellmer \u5BF9\u533F\u540D\u51FD\u6570\u7684\u8BA1\u6570\u5668\u547D\u540D\uFF08\u5426\u5219\u6A21\u578B\u770B\u5230\u7684\u662F tool_001... \uFF09\u3002
  builtin_names <- names(tools)
  tools <- lapply(builtin_names, function(nm) {
    t <- tools[[nm]]
    .dairh_wrap_tool(nm, t, t@description, t@arguments, state)
  })
  names(tools) <- builtin_names

  # \u5408\u5E76\u6CE8\u518C\u8868\uFF1A\u81EA\u5B9A\u4E49\u5DE5\u5177\u8FFD\u52A0\uFF1B\u4E0E\u5185\u7F6E\u540C\u540D\u7684\u6CE8\u518C\u9879\u8986\u76D6\u5185\u7F6E\u3002
  reg <- .dairh_harness_env$tools
  keep <- setdiff(names(tools), names(reg))
  final <- tools[keep]
  for (nm in names(reg)) {
    spec <- reg[[nm]]
    t <- tryCatch(
      .dairh_wrap_tool(nm, spec$fn, spec$description, spec$arguments, state),
      error = function(e) {
        warning(sprintf("\u81EA\u5B9A\u4E49\u5DE5\u5177 %s \u6784\u5EFA\u5931\u8D25\uFF0C\u5DF2\u8DF3\u8FC7\uFF1A%s", nm, conditionMessage(e)),
          call. = FALSE)
        NULL
      }
    )
    if (!is.null(t)) final[[nm]] <- t
  }

  # \u8BA1\u5212\u6A21\u5F0F\uFF1A\u4ECE\u6700\u7EC8\u5DE5\u5177\u96C6\u7269\u7406\u88C1\u6389\u5199\u6587\u4EF6/\u6267\u884C/\u4EA4\u4ED8\u7C7B\uFF08\u975E\u63D0\u793A\u8BCD\u529D\u544A\uFF1B\u81EA\u5B9A\u4E49\u5DE5\u5177\u4E0D\u88C1\uFF09
  if (plan) final <- final[setdiff(names(final), .dairh_plan_dropped_tools)]

  # \u6DF1\u5EA6\u9501\uFF1A\u5B50\u4EE3\u7406\u6784\u5EFA\u5DE5\u5177\u96C6\u65F6\u6392\u9664 delegate_task\uFF08cfg$allow_subagent \u518D\u5173\u4E00\u5C42\u95F8\uFF09
  if (length(exclude)) final <- final[setdiff(names(final), exclude)]
  # 0.12 \u5BA1\u67E5\u94A9\u5B50\u968F\u5DE5\u5177\u96C6\u540C\u6B65\uFF08R/review.R\uFF09\uFF1A\u4E3B\u5BF9\u8BDD\u3001\u5B50\u4EE3\u7406\u3001\u70ED\u5207\u6362\u3001\u4FDD\u5B58\u540E\u7684\u5373\u65F6\u5E94\u7528
  # \u90FD\u7ECF\u7531\u8FD9\u91CC\u6784\u5EFA\u5DE5\u5177\u96C6\uFF0C\u94A9\u5B50\u95ED\u5305\u5929\u7136\u62FF\u5230\u6700\u65B0 cfg\uFF1Breview \u5173 = \u79FB\u9664\u3002
  .dairh_review_sync(cfg)
  attr(final, ".dairh_state") <- state
  final
}
