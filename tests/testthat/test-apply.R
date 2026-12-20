# 0.12: saving tool/prompt-level settings applies them to the running session
# in place -- the same mechanism as the plan/build hot switch (tools and
# system prompt rebuilt on the same state env; conversation and counters kept).
# ASCII-only; Chinese via \uXXXX

.test_apply_cfg <- function(...) {
  cfg <- dairh_config_default()
  # offline-constructible provider (no endpoint ping at construction)
  cfg$provider <- "openai_compatible"
  cfg$base_url <- "http://127.0.0.1:9/v1"
  cfg$model <- "m"
  cfg$restrict_paths <- FALSE # show_plot's path guard only admits the project dir
  utils::modifyList(cfg, list(...))
}

.test_apply_tmp <- function(env = parent.frame()) {
  tmp <- file.path(tempdir(), paste0("daiRH-apply-", Sys.getpid(), "-", sample(10000L, 1L)))
  dir.create(tmp, recursive = TRUE, showWarnings = FALSE)
  withr::defer(unlink(tmp, recursive = TRUE, force = TRUE), envir = env)
  withr::local_options(daiRH.trace_dir = tmp, .local_envir = env)
  tmp
}

test_that("apply_cfg rebuilds the tools with the new settings and keeps the conversation", {
  tmp <- .test_apply_tmp()
  png_path <- file.path(tmp, "p.png")
  grDevices::png(png_path, width = 240, height = 180)
  graphics::barplot(1:3)
  grDevices::dev.off()

  cfg <- .test_apply_cfg(image_results = TRUE)
  ag <- dairh_new_agent(cfg)
  st <- attr(ag, ".dairh_state")
  ag$set_turns(list(ellmer::Turn(role = "user",
    contents = list(ellmer::ContentText(text = "keep me")))))
  # image_results on: rich content (text + image)
  out1 <- ag$get_tools()$show_plot(path = png_path)
  expect_length(out1@value, 2L)

  cfg2 <- cfg
  cfg2$image_results <- FALSE # the setting this was built for
  cfg2$allow_run <- FALSE
  cfg2$max_steps <- 5L
  cfg2$system_prompt_extra <- "ALWAYS-ANSWER-IN-RHAI"
  st$n_calls <- 3L # below the new budget of 5: the call must not be refused as over budget
  expect_true(.dairh_apply_cfg(ag, cfg2))

  # the same client, the same state: turns and the per-turn counter survive
  expect_length(ag$get_turns(), 1L)
  expect_identical(st$n_calls, 3L)
  expect_identical(st$budget, 5L)
  # show_plot was rebuilt with image_results off: text only
  out2 <- ag$get_tools()$show_plot(path = png_path)
  expect_length(out2@value, 1L)
  expect_true(grepl("image_results=off", out2@value[[1]]@text, fixed = TRUE))
  expect_false("run_r_code" %in% names(ag$get_tools()))
  expect_match(paste(ag$get_system_prompt(), collapse = "\n"),
    "ALWAYS-ANSWER-IN-RHAI", fixed = TRUE)
  # auditable: the trace records that a config was applied
  p <- list.files(tmp, pattern = "^trace-.*[.]jsonl$", full.names = TRUE)
  types <- vapply(unlist(lapply(p, readLines, warn = FALSE)), function(l) {
    jsonlite::parse_json(l)$type %||% ""
  }, "")
  expect_true("apply_cfg" %in% types)
})

test_that("apply_cfg keeps the live plan/build mode and rejects foreign clients", {
  .test_apply_tmp()
  cfg <- .test_apply_cfg()
  ag <- dairh_new_agent(cfg)
  .dairh_set_mode(ag, "plan", cfg)
  expect_false("run_r_code" %in% names(ag$get_tools()))

  # the saved default says build; the mode the user switched to in the panel wins
  cfg2 <- cfg
  cfg2$mode <- "build"
  .dairh_apply_cfg(ag, cfg2)
  expect_identical(attr(ag, ".dairh_state")$mode, "plan")
  expect_false("run_r_code" %in% names(ag$get_tools()))

  # the mode the panel did switch to is what a fresh default falls back to
  ag2 <- dairh_new_agent(.test_apply_cfg(mode = "plan"))
  .dairh_apply_cfg(ag2, utils::modifyList(cfg, list(mode = "build")))
  expect_identical(attr(ag2, ".dairh_state")$mode, "build")
  expect_true("run_r_code" %in% names(ag2$get_tools()))

  bare <- ellmer::chat_openai_compatible(base_url = "http://127.0.0.1:9/v1",
    model = "m", credentials = function() "x")
  expect_error(.dairh_apply_cfg(bare, cfg2), "dairh_new_agent")
})
