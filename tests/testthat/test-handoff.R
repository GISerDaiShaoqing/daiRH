# structured handoff tests (0.11 L2): task book / report / progress / glob
# ASCII-only; Chinese via \uXXXX escapes

test_that("taskbook validates id and objective", {
  tb <- .dairh_taskbook_new("sw1-a", "\u5B8C\u6210\u5206\u5C42\u56DE\u5F52")
  expect_identical(tb$objective, "\u5B8C\u6210\u5206\u5C42\u56DE\u5F52")
  expect_identical(tb$context, "")
  expect_error(.dairh_taskbook_new("bad id!", "x"), "id")
  expect_error(.dairh_taskbook_new("sw2", "   "), "objective")
})

test_that("taskbook format renders sections and omits empty ones", {
  tb <- .dairh_taskbook_new("sw1", "obj", context = "ctx",
    constraints = "cons", deliverable = "del")
  f <- .dairh_taskbook_format(tb)
  expect_true(grepl("obj", f, fixed = TRUE))
  expect_true(grepl("ctx", f, fixed = TRUE))
  expect_true(grepl("cons", f, fixed = TRUE))
  expect_true(grepl("del", f, fixed = TRUE))
  f2 <- .dairh_taskbook_format(.dairh_taskbook_new("sw2", "only"))
  expect_false(grepl("\u80CC\u666F\uFF1A", f2, fixed = TRUE))
  expect_false(grepl("\u786C\u7EA6\u675F\uFF1A", f2, fixed = TRUE))
  expect_true(grepl("only", f2, fixed = TRUE))
})

test_that("report constructs, validates and formats", {
  rep <- .dairh_report_new("sw1", "done", findings = "found it",
    artifacts = c("a.R"), budget_used = 3L, budget = 8L, duration_s = 1.5)
  expect_identical(rep$status, "done")
  expect_identical(rep$next_steps, "")
  txt <- .dairh_report_format(rep)
  expect_true(grepl("sw1", txt, fixed = TRUE))
  expect_true(grepl("3/8", txt, fixed = TRUE))
  expect_true(grepl("a.R", txt, fixed = TRUE))
  expect_true(grepl("found it", txt, fixed = TRUE))
  expect_true(grepl("\u5B8C\u6210", txt, fixed = TRUE))
  expect_true(grepl("\u65E0\u6587\u4EF6\u53D8\u66F4", .dairh_report_format(
    .dairh_report_new("sw2", "done", findings = "x", budget = 0L)),
    fixed = TRUE))
  expect_true(grepl("\u5931\u8D25", .dairh_report_format(
    .dairh_report_new("sw4", "failed", findings = "boom")), fixed = TRUE))
  # unknown status coerces to failed; bad id rejected
  expect_identical(.dairh_report_new("sw3", "weird")$status, "failed")
  expect_error(.dairh_report_new("bad id!", "done"), "id")
})

test_that("artifacts read from changes files with since window", {
  dir <- file.path(tempdir(), paste0("daiRH-handoff-art-",
    as.integer(Sys.time()), "-", Sys.getpid()))
  dir.create(dir, recursive = TRUE, showWarnings = FALSE)
  on.exit(unlink(dir, recursive = TRUE, force = TRUE), add = TRUE)
  entry <- function(tool, path) {
    jsonlite::toJSON(list(ts = "t", tool = tool, path = path,
      action = "create", adds = 3, dels = 0, diff = "x"), auto_unbox = TRUE)
  }
  cf <- file.path(dir, "changes.jsonl")
  writeLines(c(entry("create_file", "a.R"), entry("edit_file", "b.R")), cf)
  arts <- .dairh_artifacts_from_changes(cf)
  expect_length(arts, 2)
  expect_true(grepl("a.R", arts[[1]], fixed = TRUE))
  # since=1 -> only entries after the first line
  arts2 <- .dairh_artifacts_from_changes(cf, since = 1L)
  expect_length(arts2, 1)
  expect_true(grepl("b.R", arts2[[1]], fixed = TRUE))
  # per-file since vector across two ledgers
  cf2 <- file.path(dir, "changes2.jsonl")
  writeLines(entry("delete_file", "c.R"), cf2)
  arts3 <- .dairh_artifacts_from_changes(c(cf, cf2), since = c(2L, 0L))
  expect_length(arts3, 1)
  expect_true(grepl("c.R", arts3[[1]], fixed = TRUE))
})

test_that("handoff write/read roundtrip and progress overwrite", {
  dir <- tempdir()
  tb <- .dairh_taskbook_new("rt1", "goal")
  expect_true(.dairh_handoff_write(dir, "taskbook", "rt1", tb))
  tb2 <- .dairh_handoff_read(dir, "taskbook", "rt1")
  expect_identical(as.character(tb2$objective), "goal")
  expect_null(.dairh_handoff_read(dir, "taskbook", "missing-id"))
  pf <- file.path(dir, paste0("rt1-", Sys.getpid(), ".progress.json"))
  .dairh_progress_write(pf, "running", n_calls = 2L, budget = 8L,
    tool = "read_file")
  pr <- .dairh_progress_read(pf)
  expect_identical(as.character(pr$status), "running")
  expect_identical(as.integer(pr$n_calls), 2L)
  .dairh_progress_write(pf, "done", n_calls = 8L, budget = 8L, tool = "")
  pr2 <- .dairh_progress_read(pf)
  expect_identical(as.character(pr2$status), "done") # overwrite, not append
  on.exit(unlink(pf, force = TRUE), add = TRUE)
})

test_that("changes glob and count merge per-sub ledgers", {
  token <- paste0("toktest", as.integer(Sys.time()))
  f1 <- file.path(tempdir(), paste0("dairh-changes-", token, ".jsonl"))
  f2 <- file.path(tempdir(), paste0("dairh-changes-", token, "-d1-1.jsonl"))
  writeLines("{}", f1)
  writeLines(c("{}", "{}"), f2)
  on.exit({ unlink(f1, force = TRUE); unlink(f2, force = TRUE) }, add = TRUE)
  files <- .dairh_changes_files_for_token(token)
  expect_length(files, 2)
  expect_identical(.dairh_changes_count(files), 3L)
})

test_that("swarm config defaults exist", {
  dflt <- dairh_config_default()
  # 0.13: four slots by default (was two)
  expect_identical(dflt$delegate_concurrency, 4)
  expect_identical(dflt$delegate_wall_s, 600)
  expect_identical(dflt$run_r_session, "sub")
})
