# 0.12: opt-in LLM review of tool arguments (off by default). A pre_tool hook
# asks a (light) model before listed tools run: DENY vetoes with the reason;
# everything else -- ALLOW, unreadable replies, errors, timeouts, unsupported
# protocols -- lets the call through. Exercised over real HTTP against a
# loopback gateway. ASCII-only; Chinese via \uXXXX

.test_review_cfg <- function(base_url, ...) {
  cfg <- dairh_config_default()
  cfg$provider <- "openai_compatible"
  cfg$base_url <- base_url
  cfg$model <- "main-model"
  cfg$api_key <- "k-review"
  cfg$api_key_env <- ""
  utils::modifyList(cfg, list(review = TRUE, review_model = "small", ...))
}

# loopback gateway: POST /v1/chat/completions answers per the mode file
# (deny / allow / garbage / hang) and appends what it saw to the seen file
.test_review_gateway <- function(env = parent.frame()) {
  tag <- paste0(as.integer(Sys.time()), "-", Sys.getpid())
  url_file <- file.path(tempdir(), paste0("daiRH-rv-url-", tag))
  seen_file <- file.path(tempdir(), paste0("daiRH-rv-seen-", tag))
  mode_file <- file.path(tempdir(), paste0("daiRH-rv-mode-", tag))
  writeLines("deny", mode_file)
  px <- callr::r_bg(
    func = function(uf, sf, mf) {
      srv <- NULL
      pt <- 0L
      for (cand in sample.int(20000, 50L) + 20000L) {
        srv <- tryCatch(httpuv::startServer("127.0.0.1", cand, list(
          call = function(req) {
            if (!identical(req$REQUEST_METHOD, "POST")) {
              return(list(status = 404L, body = "no such route"))
            }
            n <- suppressWarnings(as.integer(req$HTTP_CONTENT_LENGTH %||% 0))
            raw <- if (!is.null(req$rook.input)) req$rook.input$read(n) else raw(0)
            mode <- tryCatch(trimws(readLines(mf, warn = FALSE)[[1]]),
              error = function(e) "allow")
            content <- switch(mode,
              deny = "DENY: recursive delete outside the project",
              garbage = "Sure thing, looks fine.",
              hang = {
                Sys.sleep(4)
                "DENY: too late"
              },
              "ALLOW")
            cat(jsonlite::toJSON(list(path = req$PATH_INFO,
              auth = req$HTTP_AUTHORIZATION %||% "", body_raw = rawToChar(raw)),
              auto_unbox = TRUE), "\n", file = sf, append = TRUE)
            list(status = 200L,
              headers = list("Content-Type" = "application/json"),
              body = jsonlite::toJSON(list(choices = list(list(
                message = list(role = "assistant", content = content)))),
                auto_unbox = TRUE))
          }
        )), error = function(e) NULL)
        if (!is.null(srv)) {
          pt <- cand
          break
        }
      }
      if (is.null(srv)) {
        writeLines("no-port", uf)
        return("no-port")
      }
      con <- file(uf, open = "wb")
      writeBin(charToRaw(sprintf("127.0.0.1:%d", pt)), con)
      close(con)
      end <- Sys.time() + 60
      while (Sys.time() < end) {
        tryCatch(later::run_now(0.1), error = function(e) NULL)
        Sys.sleep(0.02)
      }
      srv$stopServer()
      "done"
    },
    args = list(uf = url_file, sf = seen_file, mf = mode_file)
  )
  withr::defer({
    tryCatch(px$kill(), error = function(e) NULL)
    unlink(c(url_file, seen_file, mode_file), force = TRUE)
  }, envir = env)
  root <- ""
  for (i in 1:60) { # 30s for the mock to pick a port and publish
    if (file.exists(url_file)) {
      root <- trimws(readLines(url_file, warn = FALSE)[[1]])
      break
    }
    if (!px$is_alive()) break
    Sys.sleep(0.5)
  }
  list(
    root = root,
    set_mode = function(m) writeLines(m, mode_file),
    requests = function() {
      if (!file.exists(seen_file)) return(list())
      lapply(readLines(seen_file, warn = FALSE), function(l) {
        s <- jsonlite::fromJSON(l, simplifyVector = FALSE)
        s$body <- tryCatch(jsonlite::fromJSON(s$body_raw, simplifyVector = FALSE),
          error = function(e) NULL)
        s
      })
    }
  )
}

test_that("review reply parsing: only a leading DENY vetoes", {
  expect_null(.dairh_review_parse("ALLOW"))
  expect_null(.dairh_review_parse("  Allow, this is fine."))
  expect_null(.dairh_review_parse("I would DENY this if it were outside the project"))
  expect_null(.dairh_review_parse(""))
  expect_null(.dairh_review_parse(NULL))
  expect_identical(.dairh_review_parse("DENY: recursive delete outside the project"),
    "recursive delete outside the project")
  expect_identical(.dairh_review_parse('**DENY** - it deletes ~/.ssh'), "it deletes ~/.ssh")
  expect_identical(.dairh_review_parse("\u62d2\u7edd\uff1a\u5220\u5e93"), "\u5220\u5e93")
  expect_match(.dairh_review_parse("deny"), "unsafe", fixed = TRUE)
})

test_that("review helpers: tool list, model and endpoint", {
  cfg <- dairh_config_default()
  expect_false(isTRUE(cfg$review), "off by default")
  expect_identical(.dairh_review_tools(cfg),
    c("create_file", "edit_file", "delete_file", "run_r_code"))
  expect_identical(.dairh_review_tools(utils::modifyList(cfg, list(review_tools = "a, b;c"))),
    c("a", "b", "c"))
  expect_identical(.dairh_review_model(utils::modifyList(cfg, list(model = "main"))),
    "main")
  expect_identical(.dairh_review_model(utils::modifyList(cfg, list(model = "main",
    review_model = " small "))), "small")

  expect_identical(.dairh_review_endpoint(utils::modifyList(cfg, list(provider = "ollama", base_url = "http://localhost:11434"))),
    "http://localhost:11434/v1/chat/completions")
  expect_identical(.dairh_review_endpoint(utils::modifyList(cfg, list(provider = "ollama", base_url = "http://localhost:11434/v1"))),
    "http://localhost:11434/v1/chat/completions")
  expect_identical(.dairh_review_endpoint(utils::modifyList(cfg, list(provider = "openai_compatible", base_url = "https://api.deepseek.com"))),
    "https://api.deepseek.com/chat/completions")
  withr::local_options(daiRH.magpie_base_url = "http://127.0.0.1:18425/v1")
  expect_identical(.dairh_review_endpoint(utils::modifyList(cfg, list(provider = "magpie", base_url = ""))),
    "http://127.0.0.1:18425/v1/chat/completions")
  # the Messages protocol has no Chat Completions entry point
  expect_null(.dairh_review_endpoint(utils::modifyList(cfg, list(provider = "anthropic",
    base_url = "https://api.anthropic.com/v1"))))
})

test_that("review hook follows the tool set: installed when on, gone when off", {
  cfg <- dairh_config_default()
  st <- .dairh_new_state(cfg)
  invisible(dairh_agent_tools(cfg, state = st))
  expect_false("__dairh_review" %in% names(daiRH:::.dairh_harness_env$hooks$pre_tool))
  on <- utils::modifyList(cfg, list(review = TRUE))
  invisible(dairh_agent_tools(on, state = st))
  expect_true("__dairh_review" %in% names(daiRH:::.dairh_harness_env$hooks$pre_tool))
  invisible(dairh_agent_tools(cfg, state = st))
  expect_false("__dairh_review" %in% names(daiRH:::.dairh_harness_env$hooks$pre_tool))
})

test_that("review: DENY vetoes with the reason; everything else lets the call through", {
  skip_if_not(requireNamespace("callr", quietly = TRUE))
  gw <- .test_review_gateway()
  skip_if(!grepl(":", gw$root, fixed = TRUE), "mock gateway did not come up")
  tmp <- file.path(tempdir(), paste0("daiRH-rv-trace-", Sys.getpid()))
  dir.create(tmp, recursive = TRUE, showWarnings = FALSE)
  withr::defer(unlink(tmp, recursive = TRUE, force = TRUE))
  withr::local_options(daiRH.trace_dir = tmp, daiRH.review_timeout_s = 1.5)
  henv <- daiRH:::.dairh_harness_env # captured: a deferred handler cannot resolve daiRH:::
  withr::defer(henv$hooks$pre_tool[["__dairh_review"]] <- NULL)
  dairh_register_tool("rv_target", function(x) paste0("echo:", x), "echo",
    arguments = list(x = ellmer::type_string("x", required = TRUE)), overwrite = TRUE)
  withr::defer(dairh_unregister_tool("rv_target"))

  cfg <- .test_review_cfg(paste0("http://", gw$root, "/v1"), review_tools = "rv_target")
  st <- .dairh_new_state(cfg)
  tools <- dairh_agent_tools(cfg, state = st)

  # DENY: the tool never runs and the reason goes back to the model
  gw$set_mode("deny")
  res <- tools$rv_target(x = "boom")
  expect_true(startsWith(res, "FAIL"))
  expect_match(res, "recursive delete outside the project", fixed = TRUE)
  expect_false(grepl("echo:boom", res, fixed = TRUE))
  tr <- dairh_trace(n = 5)
  expect_identical(tr$veto[[nrow(tr)]], "hook:__dairh_review")
  # what the reviewer was asked: Chat Completions, the review model, the key, the call
  reqs <- gw$requests()
  expect_length(reqs, 1L)
  expect_identical(reqs[[1]]$path, "/v1/chat/completions")
  expect_identical(reqs[[1]]$auth, "Bearer k-review")
  expect_identical(reqs[[1]]$body$model, "small")
  expect_identical(reqs[[1]]$body$messages[[1]]$role, "system")
  expect_match(reqs[[1]]$body$messages[[2]]$content, "rv_target", fixed = TRUE)
  expect_match(reqs[[1]]$body$messages[[2]]$content, "boom", fixed = TRUE)
  expect_false(reqs[[1]]$body$stream)

  # ALLOW: runs
  gw$set_mode("allow")
  expect_identical(tools$rv_target(x = "ok"), "echo:ok")
  # an unreadable reply is not a veto (fail open)
  gw$set_mode("garbage")
  expect_identical(tools$rv_target(x = "fine"), "echo:fine")
  # a tool outside the list is not reviewed at all
  dairh_register_tool("rv_other", function(x) paste0("other:", x), "echo",
    arguments = list(x = ellmer::type_string("x", required = TRUE)), overwrite = TRUE)
  withr::defer(dairh_unregister_tool("rv_other"))
  tools2 <- dairh_agent_tools(cfg, state = st)
  n <- length(gw$requests())
  expect_identical(tools2$rv_other(x = "skip"),
    "other:skip")
  expect_length(gw$requests(), n)
  # the gateway hanging past the timeout lets the call through too (run last:
  # the single-threaded mock is busy sleeping afterwards)
  gw$set_mode("hang")
  t0 <- Sys.time()
  expect_identical(tools$rv_target(x = "slow"),
    "echo:slow")
  expect_lt(as.numeric(difftime(Sys.time(), t0, units = "secs")), 3.5)
})

test_that("review: an unsupported protocol is skipped with one warning, not a veto", {
  cfg <- .test_review_cfg("https://api.anthropic.com/v1")
  cfg$provider <- "anthropic"
  henv <- daiRH:::.dairh_harness_env # capture first: a pkg:::x$y <- v assignment fails on R 4.6
  henv$review_warned <- FALSE
  henv <- daiRH:::.dairh_harness_env
  withr::defer(henv$review_warned <- FALSE)
  expect_warning(v1 <- .dairh_review_verdict(cfg, "edit_file", list(path = "x.R")))
  expect_null(v1)
  # warned once per process
  expect_silent(v2 <- .dairh_review_verdict(cfg, "edit_file", list(path = "x.R")))
  expect_null(v2)
})
