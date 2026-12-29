# persistent R session for run_r_code (0.13)
# ASCII-only; Chinese via \uXXXX escapes
#
# NOTE: the R worker and the swarm children are callr processes that load the
# INSTALLED daiRH through getFromNamespace(); pkgload::load_all() does not reach
# child processes. Run these through R CMD check or a fresh install, otherwise
# the children run whatever older build happens to be in the library.

test_that("run_r_session normalizer collapses to three tiers", {
  n <- .dairh_norm_run_r_session
  expect_identical(n(NULL), "sub")
  expect_identical(n(NA), "sub")
  expect_identical(n(""), "sub")
  expect_identical(n("subagent"), "sub")
  expect_identical(n("sub"), "sub")
  expect_identical(n("ON"), "on")
  expect_identical(n("yes"), "on")
  expect_identical(n("off"), "off")
  expect_identical(n("FALSE"), "off")
  expect_identical(n("banana"), "sub")
})

test_that("persistence decision follows the tier and the agent tag", {
  sub <- list(tag = "sub")
  main <- list(tag = "main")
  expect_true(.dairh_run_r_persistent(sub, list(run_r_session = "sub")))
  expect_false(.dairh_run_r_persistent(main, list(run_r_session = "sub")))
  expect_true(.dairh_run_r_persistent(main, list(run_r_session = "on")))
  expect_true(.dairh_run_r_persistent(NULL, list(run_r_session = "on")))
  expect_false(.dairh_run_r_persistent(sub, list(run_r_session = "off")))
  expect_false(.dairh_run_r_persistent(NULL, list(run_r_session = "off")))
  # configs saved before 0.13 have no such key: default is sub
  expect_true(.dairh_run_r_persistent(sub, list()))
  expect_false(.dairh_run_r_persistent(main, list()))
})

test_that("default config and config coercion carry the new fields", {
  cd <- dairh_config_default()
  expect_identical(cd$run_r_session, "sub")
  expect_identical(as.integer(cd$delegate_concurrency), 4L)
  expect_identical(.dai_cfg_coerce("run_r_session", "On", cd), "on")
  expect_identical(.dai_cfg_coerce("run_r_session", "junk", cd), "sub")
  expect_identical(.dai_cfg_coerce("delegate_concurrency", "6", cd), 6)
})

test_that("result text keeps the 0.12 shape and adds a session line only when persistent", {
  res <- list(status = "ok", output = "hi", value = " num 2",
    messages = character(0), n_objects = 1L, n_calls = 2L)
  once <- .dairh_r_format(res, persistent = FALSE)
  expect_true(startsWith(once, "OK: "))
  expect_false(grepl("\u5E38\u9A7B\u4F1A\u8BDD", once, fixed = TRUE))
  persist <- .dairh_r_format(res, persistent = TRUE)
  expect_true(grepl("\u5E38\u9A7B\u4F1A\u8BDD\uFF1A1 \u4E2A\u5BF9\u8C61", persist, fixed = TRUE))
  expect_true(grepl("\u7B2C 2 \u6B21", persist, fixed = TRUE))
  expect_true(grepl("reset=TRUE", persist, fixed = TRUE))
  reset <- .dairh_r_format(res, persistent = TRUE, reset = TRUE)
  expect_true(grepl("\u5DF2\u91CD\u7F6E", reset, fixed = TRUE))
  # failures never pretend the session survived with a stale object count
  expect_true(startsWith(.dairh_r_format(list(status = "timeout",
    message = "x"), persistent = TRUE), "FAIL: "))
  expect_true(grepl("\u89E3\u6790\u5931\u8D25", .dairh_r_format(list(
    status = "parse_error", message = "unexpected"), persistent = TRUE), fixed = TRUE))
})

test_that("run_r_code tool gains reset and a tier-specific description", {
  base <- dairh_config_default()
  make <- function(mode) {
    cfg <- base
    cfg$run_r_session <- mode
    st <- .dairh_new_state(cfg)
    dairh_agent_tools(cfg, state = st)$run_r_code
  }
  on_t <- make("on")
  off_t <- make("off")
  # tool argument schema: ellmer 0.5.x stores a TypeObject whose @properties
  # is the named list of argument types; older builds used a function or a list
  arg_names <- function(t) {
    a <- slot(t, "arguments")
    if (is.function(a)) a <- tryCatch(a(), error = function(e) a)
    p <- tryCatch(a@properties, error = function(e) NULL)
    if (is.list(p) && length(p)) return(names(p))
    names(a)
  }
  expect_true(all(c("code", "timeout_sec", "reset") %in% arg_names(on_t)))
  expect_true("reset" %in% arg_names(off_t))
  expect_true(grepl("reset=TRUE", on_t@description, fixed = TRUE))
  expect_false(grepl("\u6BCF\u6BB5\u8981\u81EA\u5E26 library()", on_t@description, fixed = TRUE))
  expect_true(grepl("\u6BCF\u6BB5\u8981\u81EA\u5E26 library()", off_t@description, fixed = TRUE))
  # the system prompt follows the same switch
  cfg <- base
  cfg$run_r_session <- "on"
  expect_true(grepl("reset=TRUE", dairh_system_prompt(cfg), fixed = TRUE))
  expect_true(grepl("reset=TRUE", .dairh_subagent_prompt(cfg), fixed = TRUE))
  cfg$run_r_session <- "off"
  expect_false(grepl("reset=TRUE", dairh_system_prompt(cfg), fixed = TRUE))
  expect_false(grepl("reset=TRUE", .dairh_subagent_prompt(cfg), fixed = TRUE))
})

test_that("session dir names are safe and distinct per key", {
  expect_identical(basename(.dairh_rsess_dir("d1-2a")), "dairh-rsess-d1-2a")
  expect_identical(basename(.dairh_rsess_dir("a b/c")), "dairh-rsess-abc")
  expect_true(nzchar(basename(.dairh_rsess_dir(NULL))))
  # a sub-agent gets its own session, never the main agent's
  cfg <- dairh_config_default()
  cfg$trace <- FALSE
  main <- .dairh_new_state(cfg)
  tb <- .dairh_taskbook_new("sess-1", "do nothing")
  expect_false(identical(.dairh_rsess_dir(tb$id), main$rsess))
})

# ---- end to end against real child processes -------------------------------------

.rs_cleanup <- function() {
  tryCatch(.dairh_rsess_stop_all(), error = function(e) NULL)
}
.rs_alive <- function(pid) {
  tryCatch(ps::ps_is_running(ps::ps_handle(pid)), error = function(e) FALSE)
}

test_that("one-shot path still runs every call in a fresh process", {
  skip_if_not_installed("callr")
  on.exit(.rs_cleanup(), add = TRUE)
  cfg <- dairh_config_default()
  cfg$run_r_session <- "off"
  cfg$trace <- FALSE
  st <- .dairh_new_state(cfg)
  r1 <- .dai_run_r_code("zz <- 41", 20, state = st, cfg = cfg)
  expect_true(startsWith(r1, "OK: "))
  expect_false(grepl("\u5E38\u9A7B\u4F1A\u8BDD", r1, fixed = TRUE))
  r2 <- .dai_run_r_code("zz + 1", 20, state = st, cfg = cfg)
  expect_true(startsWith(r2, "FAIL: "))
  expect_true(grepl("not found|could not find", r2))
  # reset is ignored on the one-shot path
  r3 <- .dai_run_r_code("1 + 1", 20, reset = TRUE, state = st, cfg = cfg)
  expect_true(startsWith(r3, "OK: "))
})

test_that("persistent session keeps objects, packages and a call counter", {
  skip_if_not_installed("callr")
  on.exit(.rs_cleanup(), add = TRUE)
  cfg <- dairh_config_default()
  cfg$run_r_session <- "on"
  cfg$trace <- FALSE
  st <- .dairh_new_state(cfg)
  r1 <- .dai_run_r_code("zz <- 41; library(tools); cat('hi\\n')", 20, state = st, cfg = cfg)
  expect_true(startsWith(r1, "OK:"))
  expect_true(grepl("hi", r1, fixed = TRUE))
  expect_true(grepl("\u5E38\u9A7B\u4F1A\u8BDD\uFF1A1 \u4E2A\u5BF9\u8C61", r1, fixed = TRUE))
  expect_true(grepl("\u7B2C 1 \u6B21", r1, fixed = TRUE))
  r2 <- .dai_run_r_code("zz + 1", 20, state = st, cfg = cfg)
  expect_true(grepl("42", r2, fixed = TRUE))
  r3 <- .dai_run_r_code("find('pskill')", 20, state = st, cfg = cfg)
  expect_true(grepl("package:tools", r3, fixed = TRUE))
  expect_true(grepl("\u7B2C 3 \u6B21", r3, fixed = TRUE))
  # an error in one call leaves the session usable
  r4 <- .dai_run_r_code("stop('boom')", 20, state = st, cfg = cfg)
  expect_true(startsWith(r4, "FAIL: "))
  r5 <- .dai_run_r_code("zz", 20, state = st, cfg = cfg)
  expect_true(grepl("41", r5, fixed = TRUE))
})

test_that("reset=TRUE starts a clean session", {
  skip_if_not_installed("callr")
  on.exit(.rs_cleanup(), add = TRUE)
  cfg <- dairh_config_default()
  cfg$run_r_session <- "on"
  cfg$trace <- FALSE
  st <- .dairh_new_state(cfg)
  .dai_run_r_code("zz <- 41", 20, state = st, cfg = cfg)
  r <- .dai_run_r_code("exists('zz')", 20, reset = TRUE, state = st, cfg = cfg)
  expect_true(startsWith(r, "OK:"))
  expect_true(grepl("FALSE", r, fixed = TRUE))
  expect_true(grepl("\u5DF2\u91CD\u7F6E", r, fixed = TRUE))
})

test_that("an unclosed graphics device does not leak into the next call", {
  skip_if_not_installed("callr")
  on.exit(.rs_cleanup(), add = TRUE)
  cfg <- dairh_config_default()
  cfg$run_r_session <- "on"
  cfg$trace <- FALSE
  st <- .dairh_new_state(cfg)
  r1 <- .dai_run_r_code("png(tempfile(fileext = '.png')); plot(1:3)", 20,
    state = st, cfg = cfg)
  expect_true(startsWith(r1, "OK:"))
  r2 <- .dai_run_r_code("as.integer(dev.cur())", 20, state = st, cfg = cfg)
  expect_true(grepl("1", r2, fixed = TRUE))
})

test_that("R-level timeout is reported and the worker survives it", {
  skip_if_not_installed("callr")
  on.exit(.rs_cleanup(), add = TRUE)
  cfg <- dairh_config_default()
  cfg$run_r_session <- "on"
  cfg$trace <- FALSE
  st <- .dairh_new_state(cfg)
  .dai_run_r_code("zz <- 7", 20, state = st, cfg = cfg)
  t0 <- proc.time()[["elapsed"]]
  r <- .dai_run_r_code("while (TRUE) {}", 5, state = st, cfg = cfg)
  expect_lt(proc.time()[["elapsed"]] - t0, 20)
  expect_true(startsWith(r, "FAIL: "))
  expect_true(grepl("5 \u79D2", r, fixed = TRUE))
  # setTimeLimit fired inside the worker: objects from before are still there
  r2 <- .dai_run_r_code("zz", 20, state = st, cfg = cfg)
  expect_true(grepl("7", r2, fixed = TRUE))
})

test_that("watchdog kills a worker that never claims the job", {
  skip_if_not_installed("callr")
  on.exit(.rs_cleanup(), add = TRUE)
  # a live process pretending to be the worker: it will never answer
  dummy <- callr::r_bg(function() Sys.sleep(120))
  on.exit(tryCatch(dummy$kill(), error = function(e) NULL), add = TRUE)
  d <- .dairh_rsess_dir(sprintf("watchdog-%d", Sys.getpid()))
  dir.create(d, recursive = TRUE, showWarnings = FALSE)
  ct <- format(as.numeric(ps::ps_create_time(ps::ps_handle(dummy$get_pid()))),
    digits = 12)
  writeLines(paste(dummy$get_pid(), ct), file.path(d, "pid"))
  expect_true(.dairh_rsess_alive(d))
  t0 <- proc.time()[["elapsed"]]
  res <- .dairh_rsess_run(d, "1", 5)
  took <- proc.time()[["elapsed"]] - t0
  expect_identical(res$status, "timeout")
  expect_gte(took, 9)
  expect_lt(took, 30)
  dead <- FALSE
  for (i in 1:40) {
    if (!.rs_alive(dummy$get_pid())) {
      dead <- TRUE
      break
    }
    Sys.sleep(0.1)
  }
  expect_true(dead)
  expect_false(dir.exists(d))
})

test_that("liveness check rejects a recycled pid", {
  skip_if_not_installed("callr")
  d <- .dairh_rsess_dir(sprintf("recycled-%d", Sys.getpid()))
  dir.create(d, recursive = TRUE, showWarnings = FALSE)
  on.exit(unlink(d, recursive = TRUE, force = TRUE), add = TRUE)
  # this very process, but with a create time that does not match
  writeLines(paste(Sys.getpid(), "1"), file.path(d, "pid"))
  expect_false(.dairh_rsess_alive(d))
})

test_that("worker exits once its session dir is gone", {
  skip_if_not_installed("callr")
  on.exit(.rs_cleanup(), add = TRUE)
  d <- .dairh_rsess_dir(sprintf("gone-%d", Sys.getpid()))
  expect_true(.dairh_rsess_ensure(d))
  pid <- as.integer(strsplit(trimws(readLines(file.path(d, "pid"),
    warn = FALSE)[1]), " ")[[1]][1])
  expect_true(.dairh_rsess_alive(d))
  unlink(d, recursive = TRUE, force = TRUE)
  gone <- FALSE
  for (i in 1:40) {
    if (!.rs_alive(pid)) {
      gone <- TRUE
      break
    }
    Sys.sleep(0.1)
  }
  expect_true(gone)
})

test_that("two clients share one session without mixing jobs", {
  skip_if_not_installed("callr")
  on.exit(.rs_cleanup(), add = TRUE)
  d <- .dairh_rsess_dir(sprintf("shared-%d", Sys.getpid()))
  expect_true(.dairh_rsess_ensure(d))
  client <- function(k) {
    callr::r_bg(
      func = function(d, k) {
        out <- character(0)
        for (i in 1:6) {
          code <- sprintf(
            "s <- (if (exists('s')) s else 0) + 1; sprintf('c%d-%s-%%d', s)",
            k, letters[i])
          res <- daiRH:::.dairh_rsess_run(d, code, 20)
          out <- c(out, if (identical(res$status, "ok")) res$value[[1]] else
            paste0("BAD:", res$status))
        }
        out
      },
      args = list(d = d, k = k)
    )
  }
  pa <- client(1L)
  pb <- client(2L)
  on.exit({
    tryCatch(pa$kill(), error = function(e) NULL)
    tryCatch(pb$kill(), error = function(e) NULL)
  }, add = TRUE)
  pa$wait(120000)
  pb$wait(120000)
  expect_identical(pa$get_exit_status(), 0L)
  expect_identical(pb$get_exit_status(), 0L)
  grab <- function(x, i) {
    m <- regmatches(x, regexpr("c[12]-[a-f]-[0-9]+", x))
    sub("^c([12])-([a-f])-([0-9]+)$", paste0("\\", i), m)
  }
  ra <- pa$get_result()
  rb <- pb$get_result()
  # each client sees its own tag, its own letters in order, a counter that only grows
  expect_identical(unique(grab(ra, 1L)), "1")
  expect_identical(unique(grab(rb, 1L)), "2")
  expect_identical(grab(ra, 2L), letters[1:6])
  expect_identical(grab(rb, 2L), letters[1:6])
  expect_true(all(diff(as.integer(grab(ra, 3L))) > 0L))
  expect_true(all(diff(as.integer(grab(rb, 3L))) > 0L))
  # one shared counter: twelve jobs, each executed exactly once
  expect_identical(sort(as.integer(c(grab(ra, 3L), grab(rb, 3L)))), 1:12)
  .dairh_rsess_kill(d)
  expect_false(dir.exists(d))
})

# The headline claim, end to end: a swarm sub-agent (default config, so
# run_r_session = "sub") calls run_r_code twice and the second call sees the
# object the first one created. The mock endpoint plays a model that always
# asks for two tool calls and then echoes the last tool result back.
.rs_tools_mock <- function() {
  url_file <- tempfile(pattern = "daiRH-mock-tools-")
  log_file <- paste0(url_file, ".log")
  px <- callr::r_bg(
    func = function(uf, lf) {
      srv <- NULL
      pt <- 0L
      for (p in sample.int(20000, 50L) + 20000L) {
        srv <- tryCatch(httpuv::startServer("127.0.0.1", p, list(
          call = function(req) {
            rb <- ""
            tryCatch(
              rb <- paste(req$rook.input$read_lines(), collapse = "\n"),
              error = function(e) NULL
            )
            body <- tryCatch(jsonlite::fromJSON(rb, simplifyVector = FALSE),
              error = function(e) NULL)
            msgs <- if (is.list(body)) body$messages else list()
            is_tc <- function(m) is.list(m) && !is.null(m$tool_calls) &&
              length(m$tool_calls) > 0L
            n_tc <- sum(vapply(msgs, is_tc, TRUE))
            last_tool <- ""
            for (m in msgs) {
              if (is.list(m) && identical(m$role, "tool") &&
                  is.character(m$content) && length(m$content) == 1L) {
                last_tool <- m$content
              }
            }
            cat(sprintf("%s n_tc=%d\n", format(Sys.time(), "%H:%M:%OS3"), n_tc),
              file = lf, append = TRUE)
            # the sub-agent chats synchronously (non-streaming): plain JSON
            ask <- function(id, code) list(role = "assistant", content = NULL,
              tool_calls = list(list(id = id, type = "function",
                "function" = list(name = "run_r_code",
                  arguments = jsonlite::toJSON(list(code = code),
                    auto_unbox = TRUE)))))
            msg <- if (n_tc == 0L) {
              ask("call_1", "zz <- 41")
            } else if (n_tc == 1L) {
              ask("call_2", "zz + 1")
            } else {
              list(role = "assistant",
                content = paste0("last-tool:", last_tool))
            }
            list(status = 200L,
              headers = list("Content-Type" = "application/json"),
              body = jsonlite::toJSON(list(id = "m", object = "chat.completion",
                choices = list(list(index = 0, message = msg,
                  finish_reason = if (n_tc >= 2L) "stop" else "tool_calls")),
                usage = list(prompt_tokens = 1, completion_tokens = 1,
                  total_tokens = 2)), auto_unbox = TRUE, null = "null"))
          }
        )), error = function(e) NULL)
        if (!is.null(srv)) { pt <- p; break }
      }
      if (is.null(srv)) return("no-port")
      con <- file(uf, open = "wb")
      writeBin(charToRaw(sprintf("http://127.0.0.1:%d/v1", pt)), con)
      close(con)
      end <- Sys.time() + 300
      while (Sys.time() < end) {
        tryCatch(later::run_now(0.1), error = function(e) NULL)
        Sys.sleep(0.02)
      }
      srv$stopServer()
      "done"
    },
    args = list(uf = url_file, lf = log_file)
  )
  base_url <- ""
  for (i in 1:60) {
    if (file.exists(url_file)) {
      base_url <- trimws(readLines(url_file, warn = FALSE)[[1]])
      break
    }
    if (!px$is_alive()) break
    Sys.sleep(0.5)
  }
  if (!nzchar(base_url)) {
    tryCatch(px$kill(), error = function(e) NULL)
    skip("mock endpoint did not come up")
  }
  list(url = base_url, proc = px, log = log_file, files = c(url_file, log_file))
}

test_that("sub-agent keeps R objects between run_r_code calls (default config)", {
  skip_if_not_installed("callr")
  skip_if_not_installed("httpuv")
  m <- .rs_tools_mock()
  on.exit({
    tryCatch(m$proc$kill(), error = function(e) NULL)
    unlink(m$files, force = TRUE)
  }, add = TRUE)
  cfg <- dairh_config_default()
  cfg$provider <- "openai_compatible"
  cfg$base_url <- m$url
  cfg$model <- "mock-model"
  cfg$api_key <- "not-needed"
  cfg$trace <- FALSE
  expect_identical(cfg$run_r_session, "sub")
  tb <- .dairh_taskbook_new(sprintf("rsess-%d", Sys.getpid()), "run two snippets")
  handoff <- file.path(tempdir(), paste0("daiRH-rsess-e2e-", Sys.getpid()))
  on.exit(unlink(handoff, recursive = TRUE, force = TRUE), add = TRUE)
  opts <- list(handoff_dir = handoff,
    changes_file = file.path(tempdir(), paste0("daiRH-rsess-chg-", Sys.getpid(), ".jsonl")),
    progress_file = file.path(handoff, paste0(tb$id, ".progress.json")),
    gate = NULL)
  px <- callr::r_bg(
    func = function(tb, c, o) {
      utils::getFromNamespace("dairh_delegate_child_main", "daiRH")(tb, c, o)
    },
    args = list(tb = tb, c = cfg, o = opts)
  )
  on.exit(tryCatch(px$kill(), error = function(e) NULL), add = TRUE)
  rep <- NULL
  for (i in 1:120) {
    rep <- tryCatch(.dairh_handoff_read(handoff, "report", tb$id),
      error = function(e) NULL)
    if (!is.null(rep)) break
    if (!px$is_alive()) break
    Sys.sleep(1)
  }
  px$wait(30000)
  expect_false(is.null(rep))
  if (is.null(rep)) {
    fail(paste0("child produced no report; err=",
      paste(utils::tail(px$read_all_error_lines(), 5), collapse = " | ")))
  } else {
    expect_identical(as.character(rep$status), "done")
    findings <- as.character(rep$findings)
    # the second call ran in the SAME session: it saw zz and was call number 2
    expect_true(grepl("last-tool:OK:", findings, fixed = TRUE))
    expect_true(grepl("42", findings, fixed = TRUE))
    expect_true(grepl("\u7B2C 2 \u6B21", findings, fixed = TRUE))
  }
  # the child removed its own session dir on exit
  expect_false(px$is_alive())
})

test_that("main-turn stop interrupts a long persistent-session job", {
  skip_if_not_installed("callr")
  on.exit(.rs_cleanup(), add = TRUE)
  d <- .dairh_rsess_dir(sprintf("interrupt-%d", Sys.getpid()))
  expect_true(.dairh_rsess_ensure(d))
  gd <- tempfile(pattern = "daiRH-int-rworker-")
  dir.create(gd, recursive = TRUE, showWarnings = FALSE)
  on.exit(unlink(gd, recursive = TRUE, force = TRUE), add = TRUE)
  cf <- file.path(gd, "main.cancel")
  # the "stop click" lands a moment into the run; the client loop polls the
  # marker at 50 ms, so the run must bail well before the 20 s job deadline
  stopper <- callr::r_bg(function(cf, delay) {
    Sys.sleep(delay)
    con <- file(cf, open = "wb")
    writeBin(charToRaw("1"), con)
    close(con)
  }, args = list(cf = cf, delay = 1))
  on.exit(tryCatch(stopper$kill(), error = function(e) NULL), add = TRUE)
  t0 <- proc.time()[["elapsed"]]
  res <- .dairh_rsess_run(d, "Sys.sleep(15)", 20, cancel_file = cf)
  took <- proc.time()[["elapsed"]] - t0
  expect_identical(res$status, "interrupt")
  expect_lt(took, 8)
  # the session was reset on the way out; the next call rebuilds it
  expect_false(dir.exists(d))
})
