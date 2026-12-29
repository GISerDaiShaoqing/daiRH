# main-turn interrupt / interject checkpoints (0.14)
# ASCII-only; Chinese via \uXXXX escapes

.int_state <- function(gate = TRUE, tag = "main") {
  st <- .dairh_new_state(dairh_config_default())
  st$tag <- tag
  st$trace <- FALSE
  if (gate) {
    gd <- tempfile(pattern = "daiRH-int-")
    dir.create(gd, recursive = TRUE, showWarnings = FALSE)
    st$gate_dir <- gd
    attr(st, "tmp_dir") <- gd
  }
  st
}

.int_write <- function(path, parts) {
  con <- file(path, open = "wb")
  for (i in seq_along(parts)) {
    if (i > 1L) writeBin(charToRaw("\u0002"), con)
    writeBin(charToRaw(enc2utf8(parts[[i]])), con)
  }
  close(con)
}

test_that("main cancel file resolution respects agent tag and gate presence", {
  expect_null(.dairh_main_cancel_file(NULL))
  st <- .int_state(gate = FALSE)
  expect_null(.dairh_main_cancel_file(st))
  st2 <- .int_state(gate = TRUE)
  on.exit(unlink(attr(st2, "tmp_dir"), recursive = TRUE, force = TRUE), add = TRUE)
  expect_identical(
    normalizePath(.dairh_main_cancel_file(st2), mustWork = FALSE),
    normalizePath(file.path(st2$gate_dir, "main.cancel"), mustWork = FALSE))
  st2$tag <- "sub"
  expect_null(.dairh_main_cancel_file(st2))
})

test_that("checkpoint consumes cancel and interject markers once", {
  st <- .int_state(gate = TRUE)
  gd <- st$gate_dir
  on.exit(unlink(gd, recursive = TRUE, force = TRUE), add = TRUE)
  expect_false(.dairh_main_interrupt_check(st))
  writeLines("1", file.path(gd, "main.cancel"))
  expect_true(.dairh_main_interrupt_check(st))
  expect_true(isTRUE(st$interrupted))
  expect_false(file.exists(file.path(gd, "main.cancel")))
  # already interrupted: still a hit, no marker needed
  expect_true(.dairh_main_interrupt_check(st))
  # two queued messages joined by the \u0002 separator both come through
  .int_write(file.path(gd, "main.insert"),
    c("\u4f60\u597d", "\u518d\u770b\u770b"))
  expect_true(.dairh_main_interrupt_check(st))
  expect_identical(st$interject, c("\u4f60\u597d", "\u518d\u770b\u770b"))
  expect_false(file.exists(file.path(gd, "main.insert")))
  # sub agents are exempt from the main-turn checkpoint entirely
  st2 <- .int_state(gate = TRUE, tag = "sub")
  on.exit(unlink(attr(st2, "tmp_dir"), recursive = TRUE, force = TRUE), add = TRUE)
  writeLines("1", file.path(attr(st2, "tmp_dir"), "main.cancel"))
  expect_false(.dairh_main_interrupt_check(st2))
  expect_false(isTRUE(st2$interrupted))
})

test_that("tool invoke routes interrupt veto and interject notes", {
  st <- .int_state(gate = TRUE)
  gd <- st$gate_dir
  on.exit(unlink(gd, recursive = TRUE, force = TRUE), add = TRUE)
  st$budget <- 5L
  writeLines("1", file.path(gd, "main.cancel"))
  out <- .dairh_tool_invoke("read_file", function(path) "ok",
    list(path = "x"), st)
  expect_true(startsWith(out, "FAIL: "))
  expect_true(grepl("\u5df2\u505c\u6b62\u672c\u8f6e", out, fixed = TRUE))
  expect_true(isTRUE(st$interrupted))
  # the fn must not have run while interrupted
  ran <- FALSE
  .dairh_tool_invoke("read_file", function(path) {
    ran <<- TRUE
    "ok"
  }, list(path = "x"), st)
  expect_false(ran)
  # an interject note rides the tool result as a prefix (approval-note shape)
  st$interrupted <- FALSE
  .int_write(file.path(gd, "main.insert"), c("\u6362\u4e2a\u601d\u8def"))
  out3 <- .dairh_tool_invoke("read_file", function(path) "ok",
    list(path = "x"), st)
  expect_true(startsWith(out3, "\uff08\u7528\u6237\u63d2\u8bdd\uff09"))
  expect_true(grepl("ok", out3, fixed = TRUE))
  expect_null(st$interject)
})

test_that("a new user turn clears the interrupt flag and leftover notes", {
  st <- .int_state(gate = FALSE)
  st$interrupted <- TRUE
  st$interject <- "stale"
  st$last_user_n <- 0L
  st$n_calls <- 3L
  mk_turn <- function(txt) ellmer::Turn(role = "user",
    contents = list(ellmer::ContentText(text = txt)))
  st$client <- list(get_turns = function(...) list())
  expect_false(.dairh_budget_turn_reset(st))
  expect_true(isTRUE(st$interrupted))
  st$client <- list(get_turns = function(...) list(mk_turn("hello")))
  expect_true(.dairh_budget_turn_reset(st))
  expect_false(isTRUE(st$interrupted))
  expect_null(st$interject)
})

test_that("flush returns the first queued message and keeps the rest", {
  gd <- tempfile(pattern = "daiRH-flush-")
  dir.create(gd, recursive = TRUE, showWarnings = FALSE)
  on.exit(unlink(gd, recursive = TRUE, force = TRUE), add = TRUE)
  expect_null(.dairh_flush_insert_file(gd, NULL))
  .int_write(file.path(gd, "main.insert"), c("\u7b2c\u4e00\u6761", "\u7b2c\u4e8c\u6761"))
  env <- new.env(parent = emptyenv())
  msg <- .dairh_flush_insert_file(gd, env)
  expect_identical(msg, "\u7b2c\u4e00\u6761")
  # the remainder was written back for the next idle flush
  expect_true(file.exists(file.path(gd, "main.insert")))
  # the remainder was written back and comes out on the next flush
  msg2 <- .dairh_flush_insert_file(gd, env)
  expect_identical(msg2, "\u7b2c\u4e8c\u6761")
  # Content-result residue in state$interject flushes before file contents
  env$interject <- "\u6b8b\u7559"
  msg3 <- .dairh_flush_insert_file(gd, env)
  expect_identical(msg3, "\u6b8b\u7559")
  expect_null(.dairh_flush_insert_file(gd, env))
  expect_null(.dairh_flush_insert_file(tempdir(), env))
})
