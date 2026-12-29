# manual board confirmation fallback (0.14)
# ASCII-only; Chinese via \uXXXX escapes

test_that("dairh_board_confirm writes decisions through the pending pointer", {
  gd <- tempfile(pattern = "daiRH-board-manual-")
  dir.create(gd, recursive = TRUE, showWarnings = FALSE)
  on.exit(unlink(gd, recursive = TRUE, force = TRUE), add = TRUE)
  id <- "b-test-manual"
  js <- jsonlite::toJSON(list(id = id, goal = "g", round = "\u8702\u7FA4\u7B2C 1/2 \u8F6E",
    overlap = character(0),
    tasks = list(list(name = "A", objective = "x", files = character(0),
      depends_on = character(0), acceptance = ""))),
    auto_unbox = TRUE, null = "null")
  writeLines(as.character(js), file.path(gd, paste0(id, ".board.json")))
  pd <- file.path(tools::R_user_dir("daiRH", "data"), "pending-board.txt")
  on.exit(unlink(pd, force = TRUE), add = TRUE)
  writeLines(c(gd, id), pd)

  # allow via a pre-filled answer (no interactive readline)
  out <- dairh_board_confirm(answer = "y")
  expect_true(isTRUE(out))
  expect_false(file.exists(pd))
  expect_identical(trimws(readLines(file.path(gd, paste0(id, ".decision")),
    warn = FALSE)[[1]]), "allow")
  expect_false(file.exists(file.path(gd, paste0(id, ".note"))))

  # deny + note path (note must survive as UTF-8 bytes)
  writeLines(c(gd, id), pd)
  out2 <- dairh_board_confirm(answer = "n", note = "\u7b80\u5316\u4e00\u70b9")
  expect_true(isTRUE(out2))
  expect_identical(trimws(readLines(file.path(gd, paste0(id, ".decision")),
    warn = FALSE)[[1]]), "deny")
  expect_identical(
    readBin(file.path(gd, paste0(id, ".note")), "raw", n = 1e6),
    charToRaw("\u7b80\u5316\u4e00\u70b9"))
  expect_false(file.exists(pd))

  # "s" keeps the board waiting and the pointer alive
  # (clear the deny round's leftover decision first)
  unlink(file.path(gd, paste0(id, ".decision")), force = TRUE)
  writeLines(c(gd, id), pd)
  out3 <- dairh_board_confirm(answer = "s")
  expect_false(isTRUE(out3))
  expect_true(file.exists(pd))
  expect_false(file.exists(file.path(gd, paste0(id, ".decision"))))
  unlink(pd, force = TRUE)
})

test_that("expired or missing pending pointers clean themselves", {
  gd <- tempfile(pattern = "daiRH-board-manual-")
  dir.create(gd, recursive = TRUE, showWarnings = FALSE)
  on.exit(unlink(gd, recursive = TRUE, force = TRUE), add = TRUE)
  pd <- file.path(tools::R_user_dir("daiRH", "data"), "pending-board.txt")
  on.exit(unlink(pd, force = TRUE), add = TRUE)
  # no pending at all
  expect_false(isTRUE(dairh_board_confirm(answer = "y")))
  # expired: pointer to a board that no longer exists
  writeLines(c(gd, "b-gone"), pd)
  expect_false(isTRUE(dairh_board_confirm(answer = "y")))
  expect_false(file.exists(pd))
})
