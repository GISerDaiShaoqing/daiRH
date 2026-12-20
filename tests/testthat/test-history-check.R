# 0.12 history health check. Read-only by default: no file is touched. repair
# = TRUE only normalises recorded versions (integer/string 1 -> double 1),
# backs the file up first, and leaves every conversation with any other
# problem exactly as it was. Fixtures are recorded by ellmer itself.
# ASCII-only; Chinese via \uXXXX escapes

# a real archived line, the way shinychat stores it: {seq, data = serializeJSON(recorded)}
.hc_line <- function(turn, seq = 1L, mutate = NULL) {
  rec <- jsonlite::unserializeJSON(
    jsonlite::serializeJSON(ellmer::contents_record(turn), digits = 17))
  if (!is.null(mutate)) rec <- mutate(rec)
  as.character(jsonlite::toJSON(list(seq = seq,
    data = jsonlite::serializeJSON(rec, digits = 17)), auto_unbox = TRUE,
    null = "null"))
}
.hc_text_turn <- function(text) {
  ellmer::Turn(role = "user", contents = list(ellmer::ContentText(text = text)))
}
.hc_conv <- function(base, id, lines) {
  d <- file.path(base, "chat-x", "scope", id)
  dir.create(d, recursive = TRUE, showWarnings = FALSE)
  writeLines("{}", file.path(d, "record.json"))
  writeLines('{"note":"ui"}', file.path(d, "ui.jsonl"))
  writeLines(lines, file.path(d, "turns.jsonl"))
  d
}
.hc_bytes <- function(f) readBin(f, "raw", n = file.info(f)$size)
.hc_replays_file <- function(f) {
  all(vapply(readLines(f, warn = FALSE), function(l) {
    s <- daiRH:::.dairh_history_line_state(l)
    isTRUE(s$ok)
  }, TRUE))
}

# three conversations: healthy; one fixable line; one fixable + two hopeless lines
.hc_fixture <- function(base) {
  int_version <- function(rec) {
    rec$version <- 1L
    rec
  }
  unknown_class <- function(rec) {
    rec$props$contents[[1]]$class <- "ellmer::NoSuchContent"
    rec
  }
  a <- .hc_conv(base, "c_ok", c(
    .hc_line(.hc_text_turn("first"), 1L), .hc_line(.hc_text_turn("second"), 2L)))
  b <- .hc_conv(base, "c_fixable", c(
    .hc_line(.hc_text_turn("keep me byte for byte"), 1L),
    .hc_line(.hc_text_turn("integer version"), 2L, int_version)))
  c3 <- .hc_conv(base, "c_hopeless", c(
    .hc_line(.hc_text_turn("fixable here"), 1L, int_version),
    .hc_line(.hc_text_turn("unknown class"), 2L, unknown_class),
    "not json at all"))
  list(a = a, b = b, c = c3,
    turns = vapply(list(a, b, c3), function(d) file.path(d, "turns.jsonl"), ""),
    cfg = utils::modifyList(dairh_config_default(), list(history_dir = base)))
}

local_hc_fixture <- function(env = parent.frame()) {
  base <- file.path(tempdir(), paste0("daiRH-hc-", as.integer(Sys.time()), "-",
    Sys.getpid(), "-", sample(10000L, 1L)))
  fx <- .hc_fixture(base)
  withr::defer(unlink(base, recursive = TRUE, force = TRUE), envir = env)
  fx
}

test_that("history check is read-only and names the lines that cannot replay", {
  fx <- local_hc_fixture()
  before <- lapply(fx$turns, .hc_bytes)
  res <- dairh_history_check(fx$cfg)
  expect_s3_class(res, "dairh_history_check")
  expect_identical(res$conversations, 3L)
  expect_identical(res$lines, 7L) # 2 + 2 + 3
  expect_identical(res$repaired, 0L)
  bad <- res$bad
  expect_identical(nrow(bad), 4L)
  # which conversation, which line, and whether it is only the version type
  expect_identical(bad$conversation, c("c_fixable", "c_hopeless", "c_hopeless", "c_hopeless"))
  expect_identical(bad$line, c(2L, 1L, 2L, 3L))
  expect_identical(bad$fixable, c(TRUE, TRUE, FALSE, FALSE))
  expect_match(bad$problem[[1]], "Unsupported version", fixed = TRUE)
  expect_match(bad$problem[[4]], "JSON", fixed = TRUE)
  # nothing on disk changed: same bytes, no backups anywhere
  expect_identical(lapply(fx$turns, .hc_bytes), before)
  expect_length(list.files(dirname(fx$a), pattern = "[.]bak$", recursive = TRUE), 0L)
  # the summary prints the counts (the class's own print method, not a raw list)
  out <- capture.output(print(res))
  expect_match(out[[1]], "\u5386\u53F2\u4F1A\u8BDD\u4F53\u68C0", fixed = TRUE)
  expect_match(out[[2]], "3", fixed = TRUE)
  expect_false(any(grepl("pre-repair.bak", out, fixed = TRUE)))
})

test_that("history check repair fixes only what the version normaliser can fix", {
  fx <- local_hc_fixture()
  before <- lapply(fx$turns, .hc_bytes)
  res <- dairh_history_check(fx$cfg, repair = TRUE)
  expect_identical(res$repaired, 1L)
  # the fixable conversation opens line by line; its healthy line is byte-identical
  expect_true(.hc_replays_file(fx$turns[[2]]))
  after_b <- readLines(fx$turns[[2]], warn = FALSE)
  expect_identical(after_b[[1]], readLines(textConnection(rawToChar(before[[2]])),
    warn = FALSE)[[1]])
  fixed <- jsonlite::unserializeJSON(
    jsonlite::fromJSON(after_b[[2]], simplifyVector = FALSE)$data)
  expect_type(fixed$version, "double")
  # the backup is the untouched original; ui.jsonl was not touched either
  bak <- paste0(fx$turns[[2]], ".pre-repair.bak")
  expect_true(file.exists(bak))
  expect_identical(.hc_bytes(bak), before[[2]])
  expect_identical(readLines(file.path(fx$b, "ui.jsonl"), warn = FALSE), '{"note":"ui"}')
  # the hopeless conversation is left exactly as it was, and reported
  expect_identical(.hc_bytes(fx$turns[[3]]), before[[3]])
  expect_false(file.exists(paste0(fx$turns[[3]], ".pre-repair.bak")))
  expect_identical(res$bad$conversation, c("c_fixable", "c_hopeless", "c_hopeless", "c_hopeless"))
  expect_true(any(grepl("pre-repair.bak", capture.output(print(res)), fixed = TRUE)))

  # a second pass: nothing left to fix there, the first backup is kept
  again <- dairh_history_check(fx$cfg, repair = TRUE)
  expect_identical(again$repaired, 0L)
  expect_identical(again$bad$conversation, rep("c_hopeless", 3L))
  expect_identical(.hc_bytes(bak), before[[2]])
})

test_that("history check on a missing directory reports zeros", {
  cfg <- utils::modifyList(dairh_config_default(),
    list(history_dir = file.path(tempdir(), "daiRH-hc-no-such-dir")))
  res <- dairh_history_check(cfg, repair = TRUE)
  expect_identical(res$conversations, 0L)
  expect_identical(res$lines, 0L)
  expect_identical(res$repaired, 0L)
  expect_identical(nrow(res$bad), 0L)
  expect_output(print(res), "0")
})
