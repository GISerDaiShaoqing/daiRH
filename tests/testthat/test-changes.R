# session change-ledger tests (ASCII-only; Chinese via \uXXXX escapes)
test_that("changes record appends structured JSONL entries", {
  f <- file.path(tempdir(), paste0("daiRH-chg-", Sys.getpid(), ".jsonl"))
  on.exit(unlink(f), add = TRUE)
  .dairh_changes_record(f, list(tool = "create_file", path = "a.R",
    action = "create", adds = 3L, dels = 0L, diff = c("+ a", "+ b")))
  .dairh_changes_record(NULL, list(tool = "x")) # NULL file = no-op
  expect_true(file.exists(f))
  en <- jsonlite::fromJSON(readLines(f)[[1]], simplifyVector = TRUE)
  expect_identical(as.character(en$tool), "create_file")
  expect_identical(as.character(en$path), "a.R")
  expect_identical(as.character(en$action), "create")
  expect_identical(as.character(en$diff), c("+ a", "+ b"))
})

test_that("create_file records create and overwrite entries with preview", {
  tmp <- file.path(tempdir(), paste0("daiRH-chg-run-", Sys.getpid()))
  dir.create(tmp, recursive = TRUE)
  on.exit(unlink(tmp, recursive = TRUE, force = TRUE), add = TRUE)
  cf <- normalizePath(file.path(tmp, "changes.jsonl"), winslash = "/", mustWork = FALSE)

  r1 <- .dai_create_file("sub/new.R", "x <- 1\ny <- 2",
    base = tmp, restrict = TRUE, changes_file = cf)
  expect_true(startsWith(r1, "OK"), info = r1)
  expect_true(grepl("+ x <- 1", r1, fixed = TRUE)) # new-file preview

  r2 <- .dai_create_file("sub/new.R", "x <- 9",
    base = tmp, restrict = TRUE, changes_file = cf)
  expect_true(startsWith(r2, "OK"), info = r2)

  ens <- lapply(readLines(cf), jsonlite::fromJSON, simplifyVector = TRUE)
  expect_length(ens, 2L)
  en <- ens[[1]]
  en2 <- ens[[2]]
  expect_identical(as.character(en$action), "create")
  expect_identical(as.character(en2$action), "overwrite")
  expect_true(all(as.numeric(en$adds) >= 1))
})

test_that("edit_file records edit entry with line counts", {
  tmp <- file.path(tempdir(), paste0("daiRH-chg-edit-", Sys.getpid()))
  dir.create(tmp, recursive = TRUE)
  on.exit(unlink(tmp, recursive = TRUE, force = TRUE), add = TRUE)
  cf <- normalizePath(file.path(tmp, "changes.jsonl"), winslash = "/", mustWork = FALSE)
  writeLines(c("a <- 1", "b <- 2"), file.path(tmp, "f.R"))
  r <- .dai_edit_file("f.R", "b <- 2", "b <- 3",
    base = tmp, restrict = TRUE, changes_file = cf)
  expect_true(startsWith(r, "OK"))
  en <- jsonlite::fromJSON(readLines(cf)[[1]], simplifyVector = TRUE)
  expect_identical(as.character(en$tool), "edit_file")
  expect_identical(as.character(en$action), "edit")
  expect_true(as.numeric(en$dels) >= 1)
})

test_that("gate summary shows path and line counts for file tools", {
  s1 <- .dairh_gate_summary(list(path = "a.R", content = "x\ny"), "create_file")
  expect_true(grepl("a.R", s1, fixed = TRUE))
  expect_true(grepl("+2", s1, fixed = TRUE))
  s2 <- .dairh_gate_summary(list(path = "b.R", old_string = "a\nb",
    new_string = "a\nc"), "edit_file")
  expect_true(grepl("b.R", s2, fixed = TRUE))
  expect_true(grepl("-2/+2", s2, fixed = TRUE))
  # other tools keep the json fallback
  s3 <- .dairh_gate_summary(list(code = "1+1"), "run_r_code")
  expect_true(grepl("1+1", s3, fixed = TRUE))
})

test_that("state carries a default changes file; tools read it from state", {
  st <- .dairh_new_state(dairh_config_default())
  expect_true(is.character(st$changes_file) && nzchar(st$changes_file))
})

# 0.10: delete_file records a delete entry (the run_r_code file.remove blind spot)
test_that("delete_file records delete entry and fails gracefully", {
  tmp <- file.path(tempdir(), paste0("daiRH-chg-del-", Sys.getpid()))
  dir.create(tmp, recursive = TRUE)
  on.exit(unlink(tmp, recursive = TRUE, force = TRUE), add = TRUE)
  cf <- normalizePath(file.path(tmp, "changes.jsonl"), winslash = "/", mustWork = FALSE)
  writeLines(c("x <- 1", "y <- 2"), file.path(tmp, "gone.R"))

  r <- .dai_delete_file("gone.R", base = tmp, restrict = TRUE, changes_file = cf)
  expect_true(startsWith(r, "OK"))
  expect_false(file.exists(file.path(tmp, "gone.R")))

  en <- jsonlite::fromJSON(readLines(cf)[[1]], simplifyVector = TRUE)
  expect_identical(as.character(en$tool), "delete_file")
  expect_identical(as.character(en$action), "delete")
  expect_identical(as.numeric(en$dels), 2)

  # missing file / directory guard
  expect_true(startsWith(.dai_delete_file("gone.R", base = tmp,
    restrict = TRUE, changes_file = cf), "FAIL"))
  dir.create(file.path(tmp, "adir"))
  expect_true(startsWith(.dai_delete_file("adir", base = tmp,
    restrict = TRUE, changes_file = cf), "FAIL"))
})

test_that("delete_file joins builtin list, plan trim and gate defaults", {
  expect_true("delete_file" %in% .dairh_builtin_tools())
  expect_true("delete_file" %in% .dairh_plan_dropped_tools)
  expect_true(grepl("delete_file", dairh_config_default()$confirm_tools, fixed = TRUE))
})
