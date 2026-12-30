# manual board confirmation fallback (0.14)
# ASCII-only; Chinese via \uXXXX escapes

# mirror of the writer-side pointer naming (gate.R): one pointer file per
# (gate token, board id) under pending-board/
ptr_for <- function(gd, id) {
  tok <- gsub("[^A-Za-z0-9-]", "",
    sub("^.*dairh-gate-", "", as.character(gd)[[1]]))
  if (!nzchar(tok)) tok <- "anon"
  file.path(tools::R_user_dir("daiRH", "data"), "pending-board",
    paste0(tok, "-", id, ".txt"))
}

board_fix <- function(gd, id, goal = "g") {
  js <- jsonlite::toJSON(list(id = id, goal = goal, round = "\u8702\u7FA4\u7B2C 1/2 \u8F6E",
    overlap = character(0),
    tasks = list(list(name = "A", objective = "x", files = character(0),
      depends_on = character(0), acceptance = ""))),
    auto_unbox = TRUE, null = "null")
  writeLines(as.character(js), file.path(gd, paste0(id, ".board.json")))
}

test_that("dairh_board_confirm writes decisions through the pending pointer", {
  gd <- tempfile(pattern = "daiRH-board-manual-")
  dir.create(gd, recursive = TRUE, showWarnings = FALSE)
  on.exit(unlink(gd, recursive = TRUE, force = TRUE), add = TRUE)
  id <- "b-test-manual"
  board_fix(gd, id)
  pd <- ptr_for(gd, id)
  dir.create(dirname(pd), showWarnings = FALSE, recursive = TRUE)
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
  pend_dir <- file.path(tools::R_user_dir("daiRH", "data"), "pending-board")
  # nothing pending -> FALSE (only assertable when the dir is empty)
  if (length(list.files(pend_dir, pattern = "\\.txt$")) == 0L) {
    expect_false(isTRUE(dairh_board_confirm(answer = "y")))
  }
  # expired: pointer to a board that no longer exists
  pd <- ptr_for(gd, "b-gone")
  dir.create(pend_dir, showWarnings = FALSE, recursive = TRUE)
  on.exit(unlink(pd, force = TRUE), add = TRUE)
  writeLines(c(gd, "b-gone"), pd)
  expect_false(isTRUE(dairh_board_confirm(answer = "y")))
  expect_false(file.exists(pd))
})

# 0.14 isolation: two panels confirm in parallel without clobbering each
# other's pointer (a single shared pending-board.txt made the first confirm
# delete the other panel's pointer while it was still waiting).
test_that("two panels keep isolated pending pointers", {
  gdA <- tempfile(pattern = "daiRH-board-A-")
  gdB <- tempfile(pattern = "daiRH-board-B-")
  dir.create(gdA, recursive = TRUE, showWarnings = FALSE)
  dir.create(gdB, recursive = TRUE, showWarnings = FALSE)
  on.exit({
    unlink(gdA, recursive = TRUE, force = TRUE)
    unlink(gdB, recursive = TRUE, force = TRUE)
  }, add = TRUE)
  idA <- "b-test-dual-a"
  idB <- "b-test-dual-b"
  board_fix(gdA, idA, goal = "alpha")
  board_fix(gdB, idB, goal = "beta")
  pdA <- ptr_for(gdA, idA)
  pdB <- ptr_for(gdB, idB)
  dir.create(dirname(pdA), showWarnings = FALSE, recursive = TRUE)
  on.exit({
    unlink(pdA, force = TRUE)
    unlink(pdB, force = TRUE)
  }, add = TRUE)
  writeLines(c(gdA, idA), pdA)
  Sys.sleep(0.03) # distinct mtimes -> deterministic which=1 ordering
  writeLines(c(gdB, idB), pdB)

  out1 <- dairh_board_confirm(answer = "y", which = 1)
  expect_true(isTRUE(out1))
  # exactly one of the two pointers survived; the consumed board got its
  # decision file, the surviving one did not (order-agnostic assertions)
  leftA <- file.exists(pdA)
  leftB <- file.exists(pdB)
  expect_true(xor(leftA, leftB))
  decA <- file.path(gdA, paste0(idA, ".decision"))
  decB <- file.path(gdB, paste0(idB, ".decision"))
  expect_identical(file.exists(decA), !leftA)
  expect_identical(file.exists(decB), !leftB)

  # the surviving pointer confirms on its own (no which= needed)
  out2 <- dairh_board_confirm(answer = "y")
  expect_true(isTRUE(out2))
  expect_true(file.exists(decA))
  expect_true(file.exists(decB))
})
