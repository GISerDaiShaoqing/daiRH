# 转义审计：ascii_escape.R 的配套检查。ascii_escape.R 只保证"是转义形态"，本脚本
# 保证"转义出来的字没敲错"。背景：手敲 \uXXXX 码点敲偏时，parse()、字节扫描、
# R CMD check 全绿，直到界面上出现错字——「见」U+89C1 曾被写成 U+89CF「觏」。
#
# 硬错误（退出码 1）：
#   1) `#` 后紧跟 \uXXXX：CSS 色值被转义吞掉（color: #\u46466b 解出来是汉字，
#      整条声明被浏览器丢弃）；
#   2) 字符串与注释之外的 \uXXXX / \UXXXXXXXX——按 parse() 的记号流判定，合法
#      转义只存在于 STR_CONST 与 COMMENT 里；
#   3) R/*.R、tests/testthat/*.R 含非 ASCII 字节（先跑 ascii_escape.R）；
#   4) 文件 parse() 失败。
# 人工复核（有新字符时同样退出码 1）：
#   基线 ascii_audit_baseline.txt 之外的非 ASCII 字符逐个列出（带出处与解码后的
#   上下文）。基线里的字 = 上次目检通过的字；只报新字，不用每次翻全量。
#   目检无误后更新基线，与改动一起提交：
#     Rscript scripts/ascii_audit.R <包目录> --update-baseline
# 范围：R/*.R、tests/testthat/*.R（与 ascii_escape.R 一致）+ inst/ 下的
#   .R/.js/.html/.css/.svg。不联网；除更新基线外不写任何文件。
# 用法：Rscript scripts/ascii_audit.R [包目录] [--update-baseline]
#       （默认仓库根 = 本脚本上级目录的上级）

args_in <- commandArgs(trailingOnly = TRUE)
script_file <- sub("^--file=", "", grep("^--file=", commandArgs(), value = TRUE))
update_baseline <- "--update-baseline" %in% args_in
args_in <- args_in[!startsWith(args_in, "--")]
pkg <- if (length(args_in) >= 1) args_in[[1]] else file.path(dirname(script_file), "..")
pkg <- normalizePath(pkg, winslash = "/", mustWork = TRUE)
here <- dirname(normalizePath(script_file, winslash = "/", mustWork = TRUE))
baseline_file <- file.path(here, "ascii_audit_baseline.txt")

files_r <- c(
  list.files(file.path(pkg, "R"), pattern = "[.]R$", full.names = TRUE),
  list.files(file.path(pkg, "tests", "testthat"), pattern = "[.]R$", full.names = TRUE))
files_inst <- if (dir.exists(file.path(pkg, "inst"))) {
  list.files(file.path(pkg, "inst"), pattern = "[.](R|js|html|css|svg)$",
    full.names = TRUE, recursive = TRUE)
} else character(0)
rel <- function(f) sub(paste0(pkg, "/"), "", f, fixed = TRUE)

# 一个转义记号：反斜杠 + u/U + 4 或 8 位十六进制
TOK <- "\\\\u[0-9A-Fa-f]{4}|\\\\U[0-9A-Fa-f]{8}"
decode <- function(s) {
  m <- gregexpr(TOK, s, perl = TRUE)
  regmatches(s, m) <- lapply(regmatches(s, m), function(t) {
    if (!length(t)) return(character(0))
    vapply(t, function(x) intToUtf8(strtoi(sub("^\\\\[uU]", "", x), 16L)), "",
      USE.NAMES = FALSE)
  })
  s
}

report <- character(0)
say <- function(..., console = TRUE) {
  txt <- paste0(...)
  report <<- c(report, txt)
  if (console) cat(txt, "\n", sep = "")
  invisible(NULL)
}

hard <- list(colour = character(0), bare = character(0), non_ascii = character(0),
  parse = character(0), utf8 = character(0))
seen <- new.env(parent = emptyenv())   # code point -> c(count, first location)

census_line <- function(f, i, line) {
  dec <- tryCatch(decode(line), error = function(e) line)
  cps <- tryCatch(utf8ToInt(dec), error = function(e) NULL)
  if (is.null(cps)) {
    hard$utf8 <<- c(hard$utf8, sprintf("%s:%d", rel(f), i))
    return(invisible(NULL))
  }
  for (cp in cps[cps > 127L]) {
    key <- as.character(cp)
    prev <- seen[[key]]
    if (is.null(prev)) {
      seen[[key]] <- c("1", sprintf("%s:%d  %s", rel(f), i, substr(trimws(dec), 1, 90)))
    } else {
      seen[[key]] <- c(as.character(as.integer(prev[[1]]) + 1L), prev[[2]])
    }
  }
  invisible(NULL)
}

say("== daiRH 转义审计 ==")
say("包目录: ", pkg)
for (f in c(files_r, files_inst)) {
  ln <- readLines(f, warn = FALSE, encoding = "UTF-8")
  is_r <- grepl("[.]R$", f)
  for (i in seq_along(ln)) {
    # 非 R 文件（inst 的 css/html/js/svg）只能按行看；R 文件走下面 parse() 的记号流，
    # 否则 "#\uFF08..." 这类以全角括号开头的注释会被误判成色值
    if (!is_r && grepl("#\\\\u[0-9A-Fa-f]{4}", ln[i], perl = TRUE)) {
      hard$colour <- c(hard$colour, sprintf("%s:%d  %s", rel(f), i, substr(trimws(ln[i]), 1, 90)))
    }
    census_line(f, i, ln[i])
  }
  if (f %in% files_r) {
    bytes <- readBin(f, "raw", n = file.info(f)$size)
    if (any(bytes >= as.raw(0x80))) hard$non_ascii <- c(hard$non_ascii, rel(f))
  }
  if (is_r) {
    pd <- tryCatch(utils::getParseData(parse(f, keep.source = TRUE, encoding = "UTF-8")),
      error = function(e) e)
    if (inherits(pd, "error")) {
      hard$parse <- c(hard$parse, sprintf("%s  %s", rel(f), conditionMessage(pd)))
    } else {
      txt <- pd$text[!is.na(pd$text)]
      tok <- pd$token[!is.na(pd$text)]
      # CSS 色值被吞只可能发生在字符串字面量里（面板样式串）
      hit <- tok == "STR_CONST" & grepl("#\\\\u[0-9A-Fa-f]{4}", txt, perl = TRUE)
      for (t in txt[hit]) {
        hard$colour <- c(hard$colour, sprintf("%s  %s", rel(f),
          substr(regmatches(t, regexpr("#\\\\u[0-9A-Fa-f]{4}", t, perl = TRUE)), 1, 60)))
      }
      lit <- tok %in% c("STR_CONST", "COMMENT")
      for (t in txt[!lit & grepl(TOK, txt, perl = TRUE)]) {
        hard$bare <- c(hard$bare, sprintf("%s  %s", rel(f), substr(t, 1, 90)))
      }
    }
  }
}

say(sprintf("扫描文件: %d (R + tests: %d, inst: %d)", length(files_r) + length(files_inst),
  length(files_r), length(files_inst)))
say(sprintf("硬错误: %d", sum(lengths(hard))))
show <- function(title, items) {
  if (!length(items)) return(invisible(NULL))
  say("  [", title, "] ", length(items))
  for (x in utils::head(items, 20)) say("    ", x)
}
show("#\\uXXXX（CSS 色值被吞）", hard$colour)
show("字符串/注释之外的裸转义", hard$bare)
show("R/tests 非 ASCII 字节", hard$non_ascii)
show("parse() 失败", hard$parse)
show("非法 UTF-8", hard$utf8)

cps_all <- sort(as.integer(ls(seen)))
has_baseline <- file.exists(baseline_file)
baseline <- if (has_baseline) scan(baseline_file, what = character(), quiet = TRUE) else character(0)
new_keys <- setdiff(sprintf("%04X", cps_all), unique(toupper(baseline)))
say(sprintf("非 ASCII 字符: %d 种；基线: %s；新出现: %d", length(cps_all),
  if (has_baseline) paste0(length(unique(baseline)), " 种") else "无", length(new_keys)))
if (length(new_keys)) {
  say("  [新出现的字，逐个目检] ", length(new_keys))
  for (k in utils::head(new_keys, 60)) {
    v <- seen[[as.character(strtoi(k, 16L))]]
    say(sprintf("    U+%s %s  x%s  %s", k, intToUtf8(strtoi(k, 16L)), v[[1]], v[[2]]))
  }
  for (k in utils::tail(new_keys, max(0L, length(new_keys) - 60L))) {
    v <- seen[[as.character(strtoi(k, 16L))]]
    say(sprintf("    U+%s %s  x%s  %s", k, intToUtf8(strtoi(k, 16L)), v[[1]], v[[2]]),
      console = FALSE)
  }
}

report_file <- file.path(tempdir(), "daiRH-ascii-audit.txt")
con <- file(report_file, open = "wb", encoding = "UTF-8")
writeLines(enc2utf8(report), con, useBytes = TRUE)
close(con)
say("详细报告: ", report_file)

if (update_baseline) {
  keys <- sprintf("%04X", cps_all)
  lines <- if (length(keys)) unname(tapply(keys, ceiling(seq_along(keys) / 16), paste, collapse = " ")) else character(0)
  con <- file(baseline_file, open = "wb")
  writeLines(as.character(lines), con, sep = "\n", useBytes = TRUE)
  close(con)
  say("已更新基线: ", basename(baseline_file), " (", length(cps_all), " 字符)")
  quit(save = "no", status = 0)
}
if (sum(lengths(hard)) > 0L) {
  say("AUDIT FAIL")
  quit(save = "no", status = 1L)
}
if (length(new_keys)) {
  say("目检无误后: Rscript scripts/ascii_audit.R <包目录> --update-baseline")
  say("AUDIT REVIEW")
  quit(save = "no", status = 1L)
}
say("AUDIT OK")
