# parallel delegation (swarm, 0.11 L3) tests
# ASCII-only; Chinese via \uXXXX escapes

test_that("swarm slot scheduler is deterministic", {
  expect_identical(.dairh_swarm_schedule(0, 3, 2), 2L)
  expect_identical(.dairh_swarm_schedule(1, 3, 2), 1L)
  expect_identical(.dairh_swarm_schedule(2, 3, 2), 0L)
  expect_identical(.dairh_swarm_schedule(0, 0, 2), 0L)
  expect_identical(.dairh_swarm_schedule(5, 3, 2), 0L)
  # missing slots default to 1; missing counts default to 0
  expect_identical(.dairh_swarm_schedule(NULL, 2, NULL), 1L)
})

test_that("swarm tasks normalization drops objective-less elements", {
  tks <- .dairh_swarm_tasks_normalize(list(
    list(objective = "a"), list(objective = ""), list(objective = "b")
  ))
  expect_length(tks, 2)
  expect_identical(tks[[2]]$objective, "b")
  expect_identical(.dairh_swarm_tasks_normalize(NULL), list())
  expect_identical(.dairh_swarm_tasks_normalize("notalist"), list())
})

test_that("swarm card renders per-sub states", {
  dir <- file.path(tempdir(), paste0("daiRH-swarm-card-",
    as.integer(Sys.time()), "-", Sys.getpid()))
  dir.create(dir, recursive = TRUE, showWarnings = FALSE)
  on.exit(unlink(dir, recursive = TRUE, force = TRUE), add = TRUE)
  pf <- file.path(dir, "d1-2.progress.json")
  .dairh_progress_write(pf, "running", n_calls = 2L, budget = 8L, tool = "read_file")
  subs <- list(
    list(id = "d1-1", report = NULL, progress_file = NULL),
    list(id = "d1-2", report = NULL, progress_file = pf),
    list(id = "d1-3", report = .dairh_report_new("d1-3", "done",
      findings = "ok", budget_used = 5L, budget = 8L))
  )
  html <- .dairh_swarm_card_html("d1", subs)
  expect_true(grepl("swarm-d1", html, fixed = TRUE))
  expect_true(grepl("\u6392\u961F\u4E2D", html, fixed = TRUE))   # queued
  expect_true(grepl("\u8FD0\u884C\u4E2D", html, fixed = TRUE))   # running
  expect_true(grepl("\u2705 \u5B8C\u6210", html, fixed = TRUE))  # done
  expect_true(grepl("5/8", html, fixed = TRUE))
  expect_true(grepl("read_file", html, fixed = TRUE))
})

# 0.11 E2E: a REAL callr child runs dairh_delegate_child_main against a mock
# OpenAI endpoint. The mock itself lives in ANOTHER callr child -- a server in
# the test process would never get serviced while the parent main thread is
# busy polling (httpuv handlers sit on the later queue; this is exactly why
# the gate decision relay is a separate process). Same pump pattern: pick a
# port, publish the URL to a file, pump run_now in a loop.
test_that("swarm child main runs a sub end-to-end via files", {
  has_callr <- requireNamespace("callr", quietly = TRUE)
  skip_if_not(has_callr)

  url_file <- file.path(tempdir(), paste0("daiRH-mock-url-",
    as.integer(Sys.time()), "-", Sys.getpid()))
  on.exit(unlink(url_file, force = TRUE), add = TRUE)
  mock_px <- callr::r_bg(
    func = function(uf) {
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
            if (grepl("\"stream\":true", rb, fixed = TRUE)) {
              sse <- paste0(
                "data: {\"id\":\"m\",\"object\":\"chat.completion.chunk\",",
                "\"choices\":[{\"index\":0,\"delta\":{\"role\":\"assistant\",",
                "\"content\":\"mock-ok\"},\"finish_reason\":null}],",
                "\"usage\":null}\n\n",
                "data: {\"id\":\"m\",\"object\":\"chat.completion.chunk\",",
                "\"choices\":[{\"index\":0,\"delta\":{},",
                "\"finish_reason\":\"stop\"}],",
                "\"usage\":{\"prompt_tokens\":1,\"completion_tokens\":1,",
                "\"total_tokens\":2}}\n\n",
                "data: [DONE]\n\n")
              list(status = 200L,
                headers = list("Content-Type" = "text/event-stream"),
                body = sse)
            } else {
              list(status = 200L,
                headers = list("Content-Type" = "application/json"),
                body = jsonlite::toJSON(list(
                  id = "m", object = "chat.completion",
                  choices = list(list(index = 0,
                    message = list(role = "assistant", content = "mock-ok"),
                    finish_reason = "stop")),
                  usage = list(prompt_tokens = 1, completion_tokens = 1,
                    total_tokens = 2)
                ), auto_unbox = TRUE, null = "null"))
            }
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
    args = list(uf = url_file)
  )
  on.exit(tryCatch(mock_px$kill(), error = function(e) NULL), add = TRUE)

  base_url <- ""
  for (i in 1:60) { # 30s for the mock to pick a port and publish
    if (file.exists(url_file)) {
      base_url <- trimws(readLines(url_file, warn = FALSE)[[1]])
      break
    }
    if (!mock_px$is_alive()) break
    Sys.sleep(0.5)
  }
  skip_if(!nzchar(base_url), "mock endpoint did not come up")

  cfg <- dairh_config_default()
  cfg$provider <- "openai_compatible"
  cfg$base_url <- base_url
  cfg$model <- "mock-model"
  cfg$api_key <- "not-needed"
  cfg$trace <- FALSE
  tb <- .dairh_taskbook_new("e2e1", "say pong")
  handoff <- file.path(tempdir(), paste0("daiRH-handoff-e2e-",
    as.integer(Sys.time()), "-", Sys.getpid()))
  on.exit(unlink(handoff, recursive = TRUE, force = TRUE), add = TRUE)
  opts <- list(
    handoff_dir = handoff,
    changes_file = file.path(tempdir(), paste0("daiRH-child-chg-",
      as.integer(Sys.time()), "-", Sys.getpid(), ".jsonl")),
    progress_file = file.path(handoff, "e2e1.progress.json"),
    gate = NULL
  )
  px <- callr::r_bg(
    func = function(tb, c, o) {
      getFromNamespace("dairh_delegate_child_main", "daiRH")(tb, c, o)
    },
    args = list(tb = tb, c = cfg, o = opts)
  )
  on.exit(tryCatch(px$kill(), error = function(e) NULL), add = TRUE)

  rep <- NULL
  for (i in 1:120) { # 120s: child cold boot + one mock round trip
    rep <- tryCatch(
      .dairh_handoff_read(handoff, "report", "e2e1"), error = function(e) NULL)
    if (!is.null(rep)) break
    if (!px$is_alive()) break
    Sys.sleep(1)
  }
  expect_false(is.null(rep))
  if (is.null(rep)) {
    fail(paste0("child produced no report; alive=", px$is_alive(),
      " err=", paste(utils::tail(px$read_all_error_lines(), 5), collapse = " | ")))
  } else {
    expect_identical(as.character(rep$status), "done")
    expect_true(grepl("mock-ok", as.character(rep$findings), fixed = TRUE))
    pr <- .dairh_progress_read(opts$progress_file)
    expect_false(is.null(pr))
    expect_identical(as.character(pr$status), "done")
  }
})

# 0.11 regression (real panel, reproduced 2/2): the orchestrator must receive
# the subs the wait loop filled in. List copy semantics silently dropped
# proc/report, so every sub came back as the "0 steps killed" fallback while
# the children had actually finished their work. The child-only E2E above
# could not catch this -- this test runs the FULL orchestrator (mock in its
# own child; delegate children spawned by the loop itself).
test_that("swarm orchestrator collects real reports end-to-end", {
  has_callr <- requireNamespace("callr", quietly = TRUE)
  skip_if_not(has_callr)

  url_file <- file.path(tempdir(), paste0("daiRH-mock-url-orch-",
    as.integer(Sys.time()), "-", Sys.getpid()))
  on.exit(unlink(url_file, force = TRUE), add = TRUE)
  mock_px <- callr::r_bg(
    func = function(uf) {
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
            if (grepl("\"stream\":true", rb, fixed = TRUE)) {
              sse <- paste0(
                "data: {\"id\":\"m\",\"object\":\"chat.completion.chunk\",",
                "\"choices\":[{\"index\":0,\"delta\":{\"role\":\"assistant\",",
                "\"content\":\"mock-ok\"},\"finish_reason\":null}],",
                "\"usage\":null}\n\n",
                "data: {\"id\":\"m\",\"object\":\"chat.completion.chunk\",",
                "\"choices\":[{\"index\":0,\"delta\":{},",
                "\"finish_reason\":\"stop\"}],",
                "\"usage\":{\"prompt_tokens\":1,\"completion_tokens\":1,",
                "\"total_tokens\":2}}\n\n",
                "data: [DONE]\n\n")
              list(status = 200L,
                headers = list("Content-Type" = "text/event-stream"),
                body = sse)
            } else {
              list(status = 200L,
                headers = list("Content-Type" = "application/json"),
                body = jsonlite::toJSON(list(
                  id = "m", object = "chat.completion",
                  choices = list(list(index = 0,
                    message = list(role = "assistant", content = "mock-ok"),
                    finish_reason = "stop")),
                  usage = list(prompt_tokens = 1, completion_tokens = 1,
                    total_tokens = 2)
                ), auto_unbox = TRUE, null = "null"))
            }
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
    args = list(uf = url_file)
  )
  on.exit(tryCatch(mock_px$kill(), error = function(e) NULL), add = TRUE)

  base_url <- ""
  for (i in 1:60) {
    if (file.exists(url_file)) {
      base_url <- trimws(readLines(url_file, warn = FALSE)[[1]])
      break
    }
    if (!mock_px$is_alive()) break
    Sys.sleep(0.5)
  }
  skip_if(!nzchar(base_url), "mock endpoint did not come up")

  cfg <- dairh_config_default()
  cfg$provider <- "openai_compatible"
  cfg$base_url <- base_url
  cfg$model <- "mock-model"
  cfg$api_key <- "not-needed"
  cfg$trace <- FALSE

  handoff <- file.path(tempdir(), paste0("daiRH-swarm-orch-",
    as.integer(Sys.time()), "-", Sys.getpid()))
  on.exit(unlink(handoff, recursive = TRUE, force = TRUE), add = TRUE)
  state <- .dairh_new_state(cfg)
  state$panel_session <- TRUE
  state$handoff_dir <- handoff
  state$changes_file <- file.path(tempdir(), paste0("dairh-changes-orch-",
    as.integer(Sys.time()), "-", Sys.getpid(), ".jsonl"))

  out <- .dairh_delegate_swarm(list(
    list(objective = "say A"), list(objective = "say B")
  ), cfg, state)

  expect_true(startsWith(out, "OK: "))
  expect_true(grepl("2/2", out, fixed = TRUE))
  # two structured report blocks with live ids (not the zero-step fallback)
  expect_identical(
    length(gregexpr("\u5B50\u4EE3\u7406\u62A5\u544A", out, fixed = TRUE)[[1]]), 2L)
  expect_false(grepl("\u672A\u4EA7\u51FA\u62A5\u544A", out, fixed = TRUE))
  expect_true(grepl("mock-ok", out, fixed = TRUE))
})

# gate integration for the swarm loop: scan sees brief/detail; card builder
# embeds them; promote helper works with a real .always marker
test_that("swarm gate scan carries brief/detail and promote works", {
  dir <- file.path(tempdir(), paste0("daiRH-gate-swscan-",
    as.integer(Sys.time()), "-", Sys.getpid()))
  dir.create(dir, recursive = TRUE, showWarnings = FALSE)
  on.exit(unlink(dir, recursive = TRUE, force = TRUE), add = TRUE)
  id <- .dairh_gate_panel_request(dir, "run_r_code", "sub", "sum",
    brief = "BRIEF", detail = "<details>D</details>")
  sc <- .dairh_gate_scan(dir, character(0))
  expect_identical(sc$ids, id)
  expect_identical(as.character(sc$items[[id]]$brief), "BRIEF")
  expect_identical(as.character(sc$items[[id]]$detail), "<details>D</details>")
  html <- .dairh_gate_panel_card(id, sc$items[[id]]$tool,
    sc$items[[id]]$agent, sc$items[[id]]$summary, "",
    brief = sc$items[[id]]$brief, detail = sc$items[[id]]$detail)
  expect_true(grepl("<details>D</details>", html, fixed = TRUE))
  expect_true(grepl("BRIEF", html, fixed = TRUE))

  # allow_env must be an ENVIRONMENT (the promote helper writes it in place \u2014
  # list copies would drop the mutation, same trap as relay_box)
  ui <- list(session = NULL, allow_env = new.env(parent = emptyenv()),
    relay_box = new.env(parent = emptyenv()))
  ui$allow_env$allow <- character(0)
  # no .always marker -> no promotion, no error
  .dairh_gate_decide(dir, id, "allow")
  .dairh_gate_promote_always(ui, dir, id)
  expect_identical(ui$allow_env$allow, character(0))
  # with .always marker -> tool promoted into the session allowlist
  al <- file(file.path(dir, paste0(id, ".always")), open = "wb")
  writeBin(charToRaw("1"), al)
  close(al)
  .dairh_gate_promote_always(ui, dir, id)
  expect_true("run_r_code" %in% ui$allow_env$allow)
})

# ---- 0.13 -----------------------------------------------------------------------
# NOTE: swarm children are callr processes that load the INSTALLED daiRH via
# getFromNamespace(); pkgload::load_all() does not reach them. Run these through
# R CMD check or a fresh install, otherwise the children run the old code.

# mock OpenAI endpoint in its own process (a server in the test process would
# never get serviced while the parent is busy polling -- see the 0.11 E2E above).
#   ok    always completes
#   hang  blocks every request for two minutes (wall-clock / cancel tests)
#   flaky answers the first fail_n requests with HTTP 400 "rate limit exceeded"
#         -- a status ellmer does not retry itself -- then completes
# every request is appended to <url_file>.log, one line each.
.swarm_mock <- function(mode = c("ok", "hang", "flaky"), fail_n = 2L) {
  mode <- match.arg(mode)
  url_file <- tempfile(pattern = paste0("daiRH-mock-", mode, "-"))
  log_file <- paste0(url_file, ".log")
  px <- callr::r_bg(
    func = function(uf, lf, mode, fail_n) {
      n <- 0L
      srv <- NULL
      pt <- 0L
      for (p in sample.int(20000, 50L) + 20000L) {
        srv <- tryCatch(httpuv::startServer("127.0.0.1", p, list(
          call = function(req) {
            cat(sprintf("%s %s\n", format(Sys.time(), "%H:%M:%OS3"), req$PATH_INFO),
              file = lf, append = TRUE)
            rb <- ""
            tryCatch(
              rb <- paste(req$rook.input$read_lines(), collapse = "\n"),
              error = function(e) NULL
            )
            if (identical(mode, "hang")) Sys.sleep(120)
            n <<- n + 1L
            if (identical(mode, "flaky") && n <= fail_n) {
              return(list(status = 400L,
                headers = list("Content-Type" = "application/json"),
                body = jsonlite::toJSON(list(error = list(
                  message = "rate limit exceeded (mock)",
                  type = "invalid_request_error")), auto_unbox = TRUE)))
            }
            if (grepl("\"stream\":true", rb, fixed = TRUE)) {
              sse <- paste0(
                "data: {\"id\":\"m\",\"object\":\"chat.completion.chunk\",",
                "\"choices\":[{\"index\":0,\"delta\":{\"role\":\"assistant\",",
                "\"content\":\"mock-ok\"},\"finish_reason\":null}],",
                "\"usage\":null}\n\n",
                "data: {\"id\":\"m\",\"object\":\"chat.completion.chunk\",",
                "\"choices\":[{\"index\":0,\"delta\":{},",
                "\"finish_reason\":\"stop\"}],",
                "\"usage\":{\"prompt_tokens\":1,\"completion_tokens\":1,",
                "\"total_tokens\":2}}\n\n",
                "data: [DONE]\n\n")
              list(status = 200L,
                headers = list("Content-Type" = "text/event-stream"),
                body = sse)
            } else {
              list(status = 200L,
                headers = list("Content-Type" = "application/json"),
                body = jsonlite::toJSON(list(
                  id = "m", object = "chat.completion",
                  choices = list(list(index = 0,
                    message = list(role = "assistant", content = "mock-ok"),
                    finish_reason = "stop")),
                  usage = list(prompt_tokens = 1, completion_tokens = 1,
                    total_tokens = 2)
                ), auto_unbox = TRUE, null = "null"))
            }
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
    args = list(uf = url_file, lf = log_file, mode = mode, fail_n = fail_n)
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

.swarm_kill_mock <- function(m) {
  tryCatch(m$proc$kill(), error = function(e) NULL)
  unlink(m$files, force = TRUE)
}

.swarm_cfg <- function(base_url, wall = 600) {
  cfg <- dairh_config_default()
  cfg$provider <- "openai_compatible"
  cfg$base_url <- base_url
  cfg$model <- "mock-model"
  cfg$api_key <- "not-needed"
  cfg$trace <- FALSE
  cfg$delegate_wall_s <- wall
  cfg
}

.swarm_state <- function(cfg, with_gate_dir = FALSE) {
  handoff <- file.path(tempdir(), paste0("daiRH-swarm-013-",
    as.integer(Sys.time()), "-", sample.int(1e6, 1L)))
  state <- .dairh_new_state(cfg)
  state$panel_session <- TRUE
  state$handoff_dir <- handoff
  state$changes_file <- file.path(tempdir(), paste0("dairh-changes-013-",
    as.integer(Sys.time()), "-", sample.int(1e6, 1L), ".jsonl"))
  if (with_gate_dir) {
    gd <- file.path(tempdir(), paste0("daiRH-gate-013-",
      as.integer(Sys.time()), "-", sample.int(1e6, 1L)))
    dir.create(gd, recursive = TRUE, showWarnings = FALSE)
    state$gate_dir <- gd
    state$gate <- list(dir = gd, timeout = 120)
  }
  list(state = state, handoff = handoff)
}

# live callr R children of the test process, minus the mock (and any pids the
# caller wants ignored). ps::ps_children() returns handles, not pids, and the
# callr supervisor helper (spawned once per process by supervise = TRUE) is a
# child too: only count R children that are actually running.
.swarm_live_children <- function(ignore = integer(0)) {
  hs <- ps::ps_children(ps::ps_handle())
  if (!length(hs)) return(integer(0))
  keep <- vapply(hs, function(h) {
    pid <- tryCatch(ps::ps_pid(h), error = function(e) NA_integer_)
    cmd <- tryCatch(paste(ps::ps_cmdline(h), collapse = " "), error = function(e) "")
    !is.na(pid) && !(pid %in% ignore) &&
      grepl("--slave", cmd, fixed = TRUE) &&
      isTRUE(tryCatch(ps::ps_is_running(h), error = function(e) FALSE))
  }, TRUE)
  out <- vapply(hs[keep], function(h) ps::ps_pid(h), integer(1))
  if (length(out)) as.integer(out) else integer(0)
}

test_that("swarm progress card grows a stop button only with a relay url", {
  subs <- list(list(id = "d9-1", report = NULL, progress_file = NULL))
  bare <- .dairh_swarm_card_html("d9", subs)
  expect_false(grepl("what=cancel", bare, fixed = TRUE))
  with_url <- .dairh_swarm_card_html("d9", subs, relay_url = "http://127.0.0.1:1/decide")
  expect_true(grepl("http://127.0.0.1:1/decide?id=d9&what=cancel", with_url, fixed = TRUE))
  expect_true(grepl("\u505C\u6B62", with_url, fixed = TRUE))
  # the button disables itself through the handler's own element
  expect_true(grepl("(function(b){b.disabled=true;", with_url, fixed = TRUE))
})

test_that("transient-error classifier matches limits and outages only", {
  expect_true(.dairh_swarm_transient("FAIL: HTTP 429 Too Many Requests"))
  expect_true(.dairh_swarm_transient("HTTP 503 Service Unavailable"))
  expect_true(.dairh_swarm_transient("rate limit exceeded (mock)"))
  expect_true(.dairh_swarm_transient("upstream timed out"))
  expect_false(.dairh_swarm_transient("could not find function 'foo'"))
  expect_false(.dairh_swarm_transient(""))
  expect_false(.dairh_swarm_transient(NULL))
})

test_that("handoff unlink removes exactly one file", {
  d <- tempfile(pattern = "daiRH-ho-")
  dir.create(d, showWarnings = FALSE)
  on.exit(unlink(d, recursive = TRUE, force = TRUE), add = TRUE)
  .dairh_handoff_write(d, "report", "u-1", list(status = "failed"))
  .dairh_handoff_write(d, "report", "u-2", list(status = "done"))
  expect_true(.dairh_handoff_unlink(d, "report", "u-1"))
  expect_false(file.exists(file.path(d, "u-1.report.json")))
  expect_true(file.exists(file.path(d, "u-2.report.json")))
  expect_false(.dairh_handoff_unlink(d, "report", "u-1"))
})

# the wall clock never fired between 0.11 and 0.13: a POSIXct deadline was
# compared against elapsed seconds. This pins the fix at the orchestrator level.
test_that("wall clock kills hung children and reports the timeout", {
  skip_if_not_installed("callr")
  m <- .swarm_mock("hang")
  on.exit(.swarm_kill_mock(m), add = TRUE)
  withr::local_options(daiRH.swarm_wall_min = 1L)
  cfg <- .swarm_cfg(m$url, wall = 3)
  ss <- .swarm_state(cfg)
  on.exit(unlink(c(ss$handoff, ss$state$changes_file), recursive = TRUE,
    force = TRUE), add = TRUE)
  base <- .swarm_live_children(m$proc$get_pid())
  t0 <- proc.time()[["elapsed"]]
  out <- .dairh_delegate_swarm(list(list(objective = "a"), list(objective = "b")),
    cfg, ss$state)
  took <- proc.time()[["elapsed"]] - t0
  expect_lt(took, 15)
  expect_true(startsWith(out, "FAIL: "))
  expect_true(grepl("\u5899\u949F 3 \u79D2", out, fixed = TRUE))
  expect_identical(
    length(gregexpr("\u672A\u4EA7\u51FA\u62A5\u544A", out, fixed = TRUE)[[1]]), 2L)
  # children are gone shortly after the orchestrator returns
  dead <- FALSE
  for (i in 1:40) {
    if (!length(setdiff(.swarm_live_children(m$proc$get_pid()), base))) {
      dead <- TRUE
      break
    }
    Sys.sleep(0.1)
  }
  expect_true(dead)
  expect_length(ls(.dairh_swarm_live_env(), all.names = TRUE), 0L)
})

test_that("user cancel marker stops the swarm and is cleaned up", {
  skip_if_not_installed("callr")
  m <- .swarm_mock("hang")
  on.exit(.swarm_kill_mock(m), add = TRUE)
  withr::local_options(daiRH.swarm_wall_min = 1L)
  cfg <- .swarm_cfg(m$url, wall = 60)
  ss <- .swarm_state(cfg, with_gate_dir = TRUE)
  gd <- ss$state$gate_dir
  on.exit(unlink(c(ss$handoff, ss$state$changes_file, gd), recursive = TRUE,
    force = TRUE), add = TRUE)
  base <- .swarm_live_children(m$proc$get_pid())
  # the delegation id is minted inside the orchestrator, and the orchestrator
  # blocks this process: a helper child reads it off the first taskbook and
  # drops the marker the relay would write, 1.5s into the run
  helper <- callr::r_bg(
    func = function(handoff, gate_dir, delay) {
      id <- NULL
      for (i in 1:200) {
        tb <- list.files(handoff, pattern = "[.]taskbook[.]json$")
        if (length(tb)) {
          id <- sub("-[0-9]+[.]taskbook[.]json$", "", tb[[1]])
          break
        }
        Sys.sleep(0.1)
      }
      if (is.null(id)) return("no-taskbook")
      Sys.sleep(delay)
      tmp <- file.path(gate_dir, paste0(id, ".cancel.tmp"))
      con <- file(tmp, open = "wb")
      writeBin(charToRaw("1"), con)
      close(con)
      file.rename(tmp, file.path(gate_dir, paste0(id, ".cancel")))
      id
    },
    args = list(handoff = ss$handoff, gate_dir = gd, delay = 1.5)
  )
  on.exit(tryCatch(helper$kill(), error = function(e) NULL), add = TRUE)
  t0 <- proc.time()[["elapsed"]]
  out <- .dairh_delegate_swarm(list(list(objective = "a"), list(objective = "b")),
    cfg, ss$state)
  took <- proc.time()[["elapsed"]] - t0
  helper$wait(10000)
  id <- helper$get_result()
  expect_false(identical(id, "no-taskbook"))
  expect_lt(took, 15)
  expect_true(startsWith(out, "FAIL: "))
  expect_true(grepl("\u88AB\u7528\u6237\u7EC8\u6B62", out, fixed = TRUE))
  # marker consumed: a stale .cancel must not stop the NEXT delegation
  expect_false(file.exists(file.path(gd, paste0(id, ".cancel"))))
  dead <- FALSE
  for (i in 1:40) {
    live <- setdiff(.swarm_live_children(m$proc$get_pid()),
      c(base, helper$get_pid()))
    if (!length(live)) {
      dead <- TRUE
      break
    }
    Sys.sleep(0.1)
  }
  expect_true(dead)
  expect_length(ls(.dairh_swarm_live_env(), all.names = TRUE), 0L)
})

# ellmer retries transient HTTP errors itself (three tries), so what reaches the
# orchestrator is a child whose whole attempt failed. The mock answers with a
# non-transient status whose text still says "rate limit": the first attempt of
# each child fails, the retried one succeeds.
test_that("transient child failure is retried once and the swarm still succeeds", {
  skip_if_not_installed("callr")
  m <- .swarm_mock("flaky", fail_n = 2L)
  on.exit(.swarm_kill_mock(m), add = TRUE)
  cfg <- .swarm_cfg(m$url, wall = 120)
  # trace ON (the panel's default): the retry event's fields are evaluated for
  # real -- with trace off .dairh_trace_write() never forces its lazy argument
  withr::local_options(daiRH.trace_dir = tempfile(pattern = "daiRH-trace-"))
  cfg$trace <- TRUE
  ss <- .swarm_state(cfg)
  on.exit(unlink(c(ss$handoff, ss$state$changes_file), recursive = TRUE,
    force = TRUE), add = TRUE)
  out <- .dairh_delegate_swarm(list(list(objective = "a"), list(objective = "b")),
    cfg, ss$state)
  expect_true(startsWith(out, "OK: "))
  expect_true(grepl("2/2", out, fixed = TRUE))
  # no failed report block survived into the summary
  expect_false(grepl("\u72B6\u6001=\u5931\u8D25", out, fixed = TRUE), info = out)
  expect_true(grepl("mock-ok", out, fixed = TRUE))
  # two failed attempts + two successful ones = at least four model requests
  expect_gte(length(readLines(m$log, warn = FALSE)), 4L)
  # the retry left a trace row, and the run's done row says it was not stopped
  expect_false(is.null(ss$state$trace_file))
  tr <- paste(readLines(ss$state$trace_file, warn = FALSE), collapse = "\n")
  expect_gte(length(gregexpr("\"event\":\"retry\"", tr, fixed = TRUE)[[1]]), 2L)
  expect_true(grepl("\"stopped\":\"\"", tr, fixed = TRUE))
})

# ---- 0.14 /swarm task board -----------------------------------------------------

.board_state <- function(gate_dir = NULL) {
  cfg <- dairh_config_default()
  st <- .dairh_new_state(cfg)
  st$tag <- "main"
  st$trace <- FALSE
  st$panel_session <- FALSE
  if (!is.null(gate_dir)) {
    st$panel_session <- TRUE
    st$gate_dir <- gate_dir
  }
  st
}

# a helper child plays the user at the board confirmation: it waits for the
# <id>.board.json the confirm loop drops, then writes the decision (plus an
# optional note) exactly the way the relay would
.board_drop_decision <- function(gd, what, note = "") {
  callr::r_bg(func = function(gd, what, note) {
    id <- NULL
    for (i in 1:300) {
      fs <- list.files(gd, pattern = "\\.board\\.json$")
      if (length(fs)) {
        id <- sub("\\.board\\.json$", "", fs[[1]])
        break
      }
      Sys.sleep(0.1)
    }
    if (is.null(id)) return("no-board")
    con <- file(file.path(gd, paste0(id, ".decision")), open = "wb")
    writeBin(charToRaw(what), con)
    close(con)
    if (nzchar(note)) {
      con2 <- file(file.path(gd, paste0(id, ".note")), open = "wb")
      writeBin(charToRaw(enc2utf8(note)), con2)
      close(con2)
    }
    "ok"
  }, args = list(gd = gd, what = what, note = note))
}

test_that("swarm board normalize/check/overlap behave", {
  b <- .dairh_swarm_board_normalize(list(
    list(objective = "a", files = "x.R", depends_on = "t2"),
    list(name = "t2", objective = "b", files = c("x.R", "y.R")),
    list(objective = "c", depends_on = "missing")
  ))
  expect_length(b, 3L)
  expect_identical(b[[1]]$name, "t1")
  expect_identical(b[[1]]$depends_on, "t2")
  expect_identical(b[[1]]$files, "x.R")
  chk <- .dairh_swarm_board_check(b)
  expect_match(chk$error, "missing", fixed = TRUE)
  # a name that depends on itself never sorts -> cycle
  b2 <- .dairh_swarm_board_normalize(list(
    list(name = "t2", objective = "a", depends_on = "t2")))
  expect_match(.dairh_swarm_board_check(b2)$error,
    "\u73af", fixed = TRUE)
  b3 <- .dairh_swarm_board_normalize(list(
    list(name = "x", objective = "a"), list(name = "x", objective = "b")))
  expect_match(.dairh_swarm_board_check(b3)$error,
    "\u91cd\u590d", fixed = TRUE)
  ok <- .dairh_swarm_board_normalize(list(
    list(name = "A", objective = "a"),
    list(name = "B", objective = "b", depends_on = "A")))
  chko <- .dairh_swarm_board_check(ok)
  expect_null(chko$error)
  expect_identical(chko$deps[[2]], 1L)
  # comma-joined strings normalize into vectors; objective-less items drop
  b4 <- .dairh_swarm_board_normalize(list(
    list(objective = "a", files = "p,q", depends_on = "x, y"),
    list(objective = "")))
  expect_length(b4, 1L)
  expect_identical(b4[[1]]$files, c("p", "q"))
  expect_identical(b4[[1]]$depends_on, c("x", "y"))
  ov <- .dairh_swarm_files_overlap(.dairh_swarm_board_normalize(list(
    list(objective = "a", files = "same.R"),
    list(objective = "b", files = c("same.R", "other.R")))))
  expect_length(ov, 1L)
  expect_true(grepl("same.R", ov, fixed = TRUE))
  # 0.14 regression (root cause of "three duplicated cards"): board_card_html
  # must return a LENGTH-ONE string \u2014 paste0 over the rows vector without
  # collapse recycled one full card per task, all sharing the same
  # data-gate-id, and jsonlite serialized {"html": [...]} as an array
  b1 <- .dairh_swarm_board_normalize(list(list(name = "A", objective = "x")))
  h1 <- .dairh_board_card_html("bt1", "goal", b1)
  expect_length(h1, 1L)
  expect_identical(sum(gregexpr("data-gate-id", h1, fixed = TRUE)[[1]] > 0), 1L)
  b3 <- .dairh_swarm_board_normalize(list(
    list(name = "A", objective = "x"),
    list(name = "B", objective = "y", depends_on = "A"),
    list(name = "C", objective = "z", depends_on = "B")))
  h3 <- .dairh_board_card_html("bt3", "goal", b3)
  expect_length(h3, 1L)
  expect_identical(
    length(gregexpr("data-gate-id='bt3'", h3, fixed = TRUE)[[1]]), 1L)
  expect_true(grepl("A", h3, fixed = TRUE) && grepl("B", h3, fixed = TRUE) &&
    grepl("C", h3, fixed = TRUE))
  expect_true(is.character(
    jsonlite::toJSON(list(html = h3), auto_unbox = TRUE)))
  expect_false(grepl("\\[\\{", jsonlite::toJSON(list(html = h3),
    auto_unbox = TRUE), perl = TRUE))
  # 0.14 deparse residue (three real-world rounds): args collapsed into a
  # data.frame turn a whole vector into ONE deparsed string; the flattener
  # must recover atomic names so the checker sees legal references again
  b5 <- .dairh_swarm_board_normalize(list(
    list(name = "sum_csv", objective = "a", depends_on = "character(0)"),
    list(name = "box", objective = "b", depends_on = "sum_csv"),
    list(name = "readme", objective = "c",
      depends_on = "c(\"sum_csv\", \"box\")",
      files = "c(\"r1.csv\", \"r2.md\")")))
  expect_identical(b5[[1]]$depends_on, character(0))
  expect_identical(b5[[2]]$depends_on, "sum_csv")
  expect_identical(b5[[3]]$depends_on, c("sum_csv", "box"))
  expect_identical(b5[[3]]$files, c("r1.csv", "r2.md"))
  chkb5 <- .dairh_swarm_board_check(b5)
  expect_null(chkb5$error)
  expect_identical(chkb5$deps[[3]], c(1L, 2L))
  # the checker alone must also survive a raw board with deparsed deps
  raw_board <- list(
    list(name = "a", objective = "x", depends_on = "character(0)"),
    list(name = "b", objective = "y", depends_on = "c(\"a\")"))
  chkraw <- .dairh_swarm_board_check(raw_board)
  expect_null(chkraw$error)
})

test_that("swarm tool validates the board before any side effect", {
  out1 <- .dairh_swarm_run("goal", list(), dairh_config_default(), .board_state())
  expect_true(startsWith(out1, "FAIL: "))
  out2 <- .dairh_swarm_run("goal",
    list(list(name = "t2", objective = "a", depends_on = "t2")),
    dairh_config_default(), .board_state())
  expect_true(grepl("\u73af", out2, fixed = TRUE))
  out3 <- .dairh_swarm_run("goal",
    list(list(name = "x", objective = "a"), list(name = "x", objective = "b")),
    dairh_config_default(), .board_state())
  expect_true(grepl("\u91cd\u590d", out3, fixed = TRUE))
  out4 <- .dairh_swarm_run("goal",
    list(list(objective = "a", depends_on = "ghost")),
    dairh_config_default(), .board_state())
  expect_true(grepl("ghost", out4, fixed = TRUE))
})

test_that("swarm tool executes after a helper-dropped board approval", {
  skip_if_not_installed("callr")
  m <- .swarm_mock("ok")
  on.exit(.swarm_kill_mock(m), add = TRUE)
  cfg <- .swarm_cfg(m$url, wall = 60)
  ss <- .swarm_state(cfg, with_gate_dir = TRUE)
  gd <- ss$state$gate_dir
  on.exit(unlink(c(ss$handoff, ss$state$changes_file, gd), recursive = TRUE,
    force = TRUE), add = TRUE)
  h1 <- .board_drop_decision(gd, "allow")
  on.exit(tryCatch(h1$kill(), error = function(e) NULL), add = TRUE)
  board <- list(
    list(name = "A", objective = "task a"),
    list(name = "B", objective = "task b", depends_on = "A"))
  out <- .dairh_swarm_run("build a thing", board, cfg, ss$state)
  expect_true(startsWith(out, "OK: "))
  expect_true(grepl("\u590d\u76d8", out, fixed = TRUE))
  expect_true(grepl("\u5269\u4f59\u590d\u76d8\u8f6e\u6570 1", out, fixed = TRUE))
  expect_identical(as.integer(ss$state$swarm_rounds), 1L)
  tryCatch(h1$kill(), error = function(e) NULL)
  # same session, second swarm -> the round cap flips the closing script
  h2 <- .board_drop_decision(gd, "allow")
  on.exit(tryCatch(h2$kill(), error = function(e) NULL), add = TRUE)
  out2 <- .dairh_swarm_run("build a thing", board, cfg, ss$state)
  expect_true(grepl("\u5df2\u8fbe\u590d\u76d8\u8f6e\u6570\u4e0a\u9650", out2, fixed = TRUE))
})

test_that("a denied board returns the user's note to the model", {
  skip_if_not_installed("callr")
  gd <- tempfile(pattern = "daiRH-board-deny-")
  dir.create(gd, recursive = TRUE, showWarnings = FALSE)
  on.exit(unlink(gd, recursive = TRUE, force = TRUE), add = TRUE)
  st <- .board_state(gd)
  h <- .board_drop_decision(gd, "deny", "\u7b80\u5316\u4e00\u70b9")
  on.exit(tryCatch(h$kill(), error = function(e) NULL), add = TRUE)
  out <- .dairh_swarm_run("goal", list(list(objective = "a")),
    dairh_config_default(), st)
  expect_true(startsWith(out, "FAIL: "))
  expect_true(grepl("\u7528\u6237\u53d6\u6d88\u4e86\u4efb\u52a1\u677f", out, fixed = TRUE))
  expect_true(grepl("\u7b80\u5316\u4e00\u70b9", out, fixed = TRUE))
})

test_that("board confirmation yields to a main-turn stop", {
  gd <- tempfile(pattern = "daiRH-board-cancel-")
  dir.create(gd, recursive = TRUE, showWarnings = FALSE)
  on.exit(unlink(gd, recursive = TRUE, force = TRUE), add = TRUE)
  st <- .board_state(gd)
  writeLines("1", file.path(gd, "main.cancel"))
  out <- .dairh_swarm_run("goal", list(list(objective = "a")),
    dairh_config_default(), st)
  expect_true(startsWith(out, "FAIL: "))
  expect_true(grepl("\u5df2\u505c\u6b62\u672c\u8f6e", out, fixed = TRUE))
  expect_true(isTRUE(st$interrupted))
})

# 0.14 regression: the round counter must only burn when the board is
# actually EXECUTED \u2014 a deny, a timeout, or an attached note that sends the
# model back to planning must leave state$swarm_rounds untouched (a
# "\u7B2C 2/2 \u8F6E" preview label on the next confirmation made review impossible)
test_that("denied or timed-out boards do not burn review rounds", {
  cfg <- dairh_config_default()
  cfg$swarm_max_rounds <- 2L
  st <- .board_state()
  expect_identical(as.integer(st$swarm_rounds %||% 0L), 0L)
  # deny with a note \u2192 model replans \u2192 round must still be 0
  gd <- tempfile(pattern = "daiRH-board-deny2-")
  dir.create(gd, recursive = TRUE, showWarnings = FALSE)
  on.exit(unlink(gd, recursive = TRUE, force = TRUE), add = TRUE)
  st2 <- .board_state(gd)
  h <- .board_drop_decision(gd, "deny", "\u8c03\u6574\u4e00\u4e0b")
  on.exit(tryCatch(h$kill(), error = function(e) NULL), add = TRUE)
  out <- .dairh_swarm_run("goal", list(list(objective = "a")), cfg, st2)
  expect_true(startsWith(out, "FAIL: "))
  expect_identical(as.integer(st2$swarm_rounds %||% 0L), 0L)
})

test_that("dependent tasks wait for upstream reports before launching", {
  skip_if_not_installed("callr")
  m <- .swarm_mock("hang")
  on.exit(.swarm_kill_mock(m), add = TRUE)
  withr::local_options(daiRH.swarm_wall_min = 1L)
  cfg <- .swarm_cfg(m$url, wall = 3)
  ss <- .swarm_state(cfg)
  on.exit(unlink(c(ss$handoff, ss$state$changes_file), recursive = TRUE,
    force = TRUE), add = TRUE)
  t0 <- proc.time()[["elapsed"]]
  out <- .dairh_delegate_swarm(
    list(list(name = "A", objective = "task a"),
      list(name = "B", objective = "task b", depends_on = "A")),
    cfg, ss$state, deps = list(NULL, 1L))
  took <- proc.time()[["elapsed"]] - t0
  expect_lt(took, 15)
  expect_true(startsWith(out, "FAIL: "))
  expect_identical(
    length(gregexpr("\u672a\u4ea7\u51fa\u62a5\u544a", out, fixed = TRUE)[[1]]), 2L)
  # B never launched: hung task A produced exactly one endpoint request, so
  # the mock log holds one line; a second line would mean B's child started.
  # Under full-suite load A's child can take a moment to reach the mock, so
  # give the log a bounded 5s window to appear before asserting.
  for (i in 1:50) {
    if (file.exists(m$log)) break
    Sys.sleep(0.1)
  }
  expect_length(readLines(m$log, warn = FALSE), 1L)
})

