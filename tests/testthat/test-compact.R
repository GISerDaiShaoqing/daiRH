# Context compaction (0.6): transcript rendering / summary + rehydration /
# budget reset + trace / CLI dispatch. All ASCII; Chinese must use \uXXXX.

# fake agent: environment with get_turns/set_turns + harness state attr
.dairh_test_fake_agent <- function(turns) {
  st <- new.env(parent = emptyenv())
  st$trace <- TRUE
  st$trace_file <- NULL
  st$n_calls <- 3L
  st$last_user_n <- 2L
  st$budget <- 12L
  st$tag <- "main"
  env <- new.env(parent = emptyenv())
  env$turns <- turns
  env$get_turns <- function() env$turns
  env$set_turns <- function(x) {
    env$turns <- x
    invisible(x)
  }
  attr(env, ".dairh_state") <- st
  env
}

test_that("turns transcript renders text turns and skips empty ones", {
  t1 <- ellmer::Turn(role = "user",
    contents = list(ellmer::ContentText(text = "hello world")))
  t2 <- ellmer::Turn(role = "assistant",
    contents = list(ellmer::ContentText(text = "hi there")))
  t3 <- ellmer::Turn(role = "user", contents = list())
  out <- .dairh_turns_transcript(list(t1, t2, t3))
  expect_match(out, "USER: hello world", fixed = TRUE)
  expect_match(out, "ASSISTANT: hi there", fixed = TRUE)
  expect_length(strsplit(out, "\n\n", fixed = TRUE)[[1]], 2L)
  # over-long transcript goes through .dai_clip: head+tail kept, middle dropped
  out2 <- .dairh_turns_transcript(list(t1, t2), max_chars = 10)
  expect_match(out2, "\u5185\u5BB9\u8FC7\u957F", fixed = TRUE)
  expect_false(grepl("ASSISTANT", out2, fixed = TRUE))
  expect_true(startsWith(out2, "USER:"))
})

test_that("empty conversation refuses compaction without touching turns", {
  a <- .dairh_test_fake_agent(list())
  res <- .dairh_compact_turns(a, dairh_config_default())
  expect_false(res$ok)
  expect_true(is.character(res$msg) && nzchar(res$msg))
  expect_length(a$turns, 0L)
})

test_that("compact: summary -> set_turns rehydration + budget reset + trace", {
  tmp <- file.path(tempdir(), paste0("dairh-cpt-", as.integer(Sys.time()),
    "-", Sys.getpid()))
  dir.create(tmp, recursive = TRUE, showWarnings = FALSE)
  withr::defer(unlink(tmp, recursive = TRUE, force = TRUE))
  withr::local_options(daiRH.trace_dir = tmp)
  turns <- list(
    ellmer::Turn(role = "user",
      contents = list(ellmer::ContentText(text = "please analyze iris"))),
    ellmer::Turn(role = "assistant",
      contents = list(ellmer::ContentText(text = "done, wrote analysis.R")))
  )
  a <- .dairh_test_fake_agent(turns)
  testthat::local_mocked_bindings(
    dairh_client = function(cfg = dairh_config_get(), system_prompt = NULL) {
      list(chat = function(prompt) "SUMMARY-BODY")
    },
    .package = "daiRH"
  )
  res <- .dairh_compact_turns(a, dairh_config_default())
  expect_true(res$ok)
  expect_equal(res$n_old, 2L)
  expect_identical(res$summary, "SUMMARY-BODY")
  # rehydration: two turns user/assistant, summary embedded in the user turn
  nt <- a$turns
  expect_length(nt, 2L)
  expect_identical(as.character(nt[[1]]@role), "user")
  expect_identical(as.character(nt[[2]]@role), "assistant")
  expect_match(paste(nt[[1]]@text, collapse = ""), "SUMMARY-BODY", fixed = TRUE)
  # budget state reset
  st <- attr(a, ".dairh_state")
  expect_identical(st$n_calls, 0L)
  expect_true(is.na(st$last_user_n))
  # trace compact event
  p <- list.files(tmp, pattern = "^trace-.*[.]jsonl$", full.names = TRUE)
  expect_length(p, 1L)
  ln <- jsonlite::parse_json(readLines(p, warn = FALSE)[[1]], simplifyVector = FALSE)
  expect_identical(ln$type, "compact")
  expect_equal(as.numeric(ln$n_old), 2)
  expect_equal(as.numeric(ln$summary_chars), nchar("SUMMARY-BODY"))
})

# 0.12: the summary is one real request -- compact_model lets it run on a cheap
# model, with the same cross-gateway surface the title/delegate models have.
test_that("compact_model sends the summary to the lighter model", {
  tmp <- file.path(tempdir(), paste0("dairh-cpt-model-", Sys.getpid()))
  dir.create(tmp, recursive = TRUE, showWarnings = FALSE)
  withr::defer(unlink(tmp, recursive = TRUE, force = TRUE))
  withr::local_options(daiRH.trace_dir = tmp)
  seen <- new.env(parent = emptyenv())
  seen$cfg <- NULL
  testthat::local_mocked_bindings(
    dairh_client = function(cfg = dairh_config_get(), system_prompt = NULL) {
      seen$cfg <- cfg
      list(chat = function(prompt) "SUMMARY-BODY")
    },
    .package = "daiRH"
  )
  turns <- list(ellmer::Turn(role = "user",
    contents = list(ellmer::ContentText(text = "long work here"))))
  agent <- function() .dairh_test_fake_agent(turns)
  base <- dairh_config_default()
  base$model <- "big-model"
  base$reasoning_effort <- "high"
  base$temperature <- 0.4

  # blank = the main model with the main parameters
  .dairh_compact_turns(agent(), base)
  expect_identical(seen$cfg$model, "big-model")
  expect_identical(seen$cfg$reasoning_effort, "high")
  # the same name as the main model is not a switch
  .dairh_compact_turns(agent(), utils::modifyList(base, list(compact_model = "big-model ")))
  expect_identical(seen$cfg$model, "big-model")
  expect_identical(seen$cfg$reasoning_effort, "high")

  # set and different: the lighter model, and no reasoning effort for a summary
  res <- .dairh_compact_turns(agent(), utils::modifyList(base, list(compact_model = "small-model")))
  expect_identical(seen$cfg$model, "small-model")
  expect_identical(seen$cfg$reasoning_effort, "")
  expect_identical(seen$cfg$temperature, 0.4)
  expect_identical(res$model, "small-model")
  p <- list.files(tmp, pattern = "^trace-.*[.]jsonl$", full.names = TRUE)
  p <- p[order(file.info(p)$mtime, decreasing = TRUE)][[1]]
  tl <- readLines(p, warn = FALSE)
  ln <- jsonlite::parse_json(tl[[length(tl)]])
  expect_identical(ln$model, "small-model")

  # second gateway for the summary: same six flat fields as delegate/title
  cross <- utils::modifyList(base, list(compact_model = "gemma4:12b",
    compact_provider = "ollama", compact_base_url = "http://localhost:11434",
    compact_api_key_env = "DAIRH_COMPACT_KEY"))
  withr::local_envvar(DAIRH_COMPACT_KEY = "k")
  .dairh_compact_turns(agent(), cross)
  expect_identical(seen$cfg$provider, "ollama")
  expect_identical(seen$cfg$base_url, "http://localhost:11434")
  expect_true(is.na(seen$cfg$temperature))
  expect_identical(seen$cfg$api_key_env, "DAIRH_COMPACT_KEY")
})

test_that("compact fields round-trip through config.json", {
  cfg_path <- file.path(tempdir(), paste0("dairh-cpt-cfg-", Sys.getpid(), ".json"))
  withr::defer(unlink(cfg_path, force = TRUE))
  withr::local_options(daiRH.config_path = cfg_path)
  got <- dairh_config_set(compact_model = "small-model", compact_provider = "magpie",
    compact_base_url = "", compact_api_key_env = "DAIRH_COMPACT_KEY")
  expect_identical(dairh_config_get()[c("compact_model", "compact_provider",
    "compact_base_url", "compact_api_key_env")],
    list(compact_model = "small-model", compact_provider = "magpie",
      compact_base_url = "", compact_api_key_env = "DAIRH_COMPACT_KEY"))
  # and the settings form offers the field with the saved value in it
  html <- as.character(daiRH:::.dairh_settings_fields(dairh_config_get()))
  expect_match(html, 'id="dai_compact_model"', fixed = TRUE)
  expect_match(html, 'id="dai_compact_key_env"', fixed = TRUE)
  expect_match(html, 'value="small-model"', fixed = TRUE)
})

test_that("summarizer failure propagates to caller (panel/CLI handle display)", {
  a <- .dairh_test_fake_agent(list(
    ellmer::Turn(role = "user",
      contents = list(ellmer::ContentText(text = "hi")))
  ))
  testthat::local_mocked_bindings(
    dairh_client = function(...) stop("boom", call. = FALSE),
    .package = "daiRH"
  )
  expect_error(.dairh_compact_turns(a, dairh_config_default()), "boom")
  # turns untouched
  expect_length(a$turns, 1L)
})

test_that("CLI /compact dispatch applies compaction", {
  a <- .dairh_test_fake_agent(list(
    ellmer::Turn(role = "user",
      contents = list(ellmer::ContentText(text = "task"))),
    ellmer::Turn(role = "assistant",
      contents = list(ellmer::ContentText(text = "ok")))
  ))
  testthat::local_mocked_bindings(
    dairh_client = function(...) list(chat = function(p) "CLI-SUMMARY"),
    .package = "daiRH"
  )
  act <- .dai_cli_command("/compact", agent = a, cfg = dairh_config_default())
  expect_identical(act, "ok")
  expect_length(a$turns, 2L)
  expect_match(paste(a$turns[[1]]@text, collapse = ""), "CLI-SUMMARY", fixed = TRUE)
  # agent unavailable degrades gracefully
  act2 <- .dai_cli_command("/compact", agent = NULL, cfg = dairh_config_default())
  expect_identical(act2, "ok")
})

test_that("CLI /compact on short conversation reports failure, keeps turns", {
  a <- .dairh_test_fake_agent(list())
  act <- .dai_cli_command("/compact", agent = a, cfg = dairh_config_default())
  expect_identical(act, "ok")
  expect_length(a$turns, 0L)
})

# 0.8: compaction backup entry (full 3-file store copy with shape check)

test_that(".dairh_compact_backup_record copies newest record and rewrites id/title", {
  store <- file.path(tempdir(), paste0("dairh-bk-",
    as.integer(Sys.time()), "-", Sys.getpid()))
  rec_dir <- file.path(store, "chat-x", "daiRH-test", "c_deadbeef")
  dir.create(rec_dir, recursive = TRUE)
  on.exit(unlink(store, recursive = TRUE, force = TRUE), add = TRUE)
  writeLines("{\"schema_version\":1,\"id\":\"c_deadbeef\",\"title\":\"t1\",\"response_count\":2}",
    file.path(rec_dir, "record.json"), useBytes = TRUE)
  writeLines("line-a\nline-b", file.path(rec_dir, "turns.jsonl"), useBytes = TRUE)
  out <- .dairh_compact_backup_record(store)
  expect_true(is.character(out) && dir.exists(out))
  nb <- basename(out)
  expect_identical(substr(nb, 1, nchar(nb) - 6), "c_deadbeef") # id prefix kept
  j <- jsonlite::fromJSON(file.path(out, "record.json"), simplifyVector = FALSE)
  expect_identical(j$id, nb)
  expect_match(j$title, "\u538B\u7F29\u524D\u5907\u4EFD", fixed = TRUE)
  # \u4E09\u4EF6\u5957\u968F\u884C\uFF1Aturns.jsonl \u526F\u672C\u5185\u5BB9\u9010\u5B57\u4E00\u81F4
  expect_identical(readLines(file.path(out, "turns.jsonl"), warn = FALSE),
    c("line-a", "line-b"))
})

test_that(".dairh_compact_backup_record returns NULL without records", {
  d <- tempfile("dairh-bk-empty")
  dir.create(d)
  on.exit(unlink(d, recursive = TRUE, force = TRUE), add = TRUE)
  expect_null(.dairh_compact_backup_record(d))
  expect_null(.dairh_compact_backup_record(tempfile("dairh-bk-missing")))
})
