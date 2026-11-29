# approval gate tests (ASCII-only; Chinese via \uXXXX escapes)
# covers: normalizers, panel file protocol, stub backend, harness integration, config

test_that("confirm normalizer collapses junk to off", {
  expect_identical(.dairh_norm_confirm("on"), "on")
  expect_identical(.dairh_norm_confirm("OFF"), "off")
  expect_identical(.dairh_norm_confirm(""), "off")
  expect_identical(.dairh_norm_confirm(NULL), "off")
  expect_identical(.dairh_norm_confirm(NA), "off")
  expect_identical(.dairh_norm_confirm("yes please"), "off")
})

test_that("gate tools parser trims, drops empties and dedupes", {
  expect_identical(.dairh_gate_tools("a, b,c,"), c("a", "b", "c"))
  expect_identical(.dairh_gate_tools(""), character(0))
  expect_identical(.dairh_gate_tools(NULL), character(0))
  expect_identical(.dairh_gate_tools("run_r_code,run_r_code , x"),
    c("run_r_code", "x"))
})

test_that("gate timeout guard falls back to 120", {
  expect_identical(.dairh_gate_timeout(list()), 120)
  expect_identical(.dairh_gate_timeout(list(confirm_timeout = 30)), 30)
  expect_identical(.dairh_gate_timeout(list(confirm_timeout = -5)), 120)
  expect_identical(.dairh_gate_timeout(list(confirm_timeout = NA)), 120)
  expect_identical(.dairh_gate_timeout(list(confirm_timeout = 0)), 0)
})

test_that("gate cfg builders return NULL when confirm is off", {
  cfg <- dairh_config_default()
  expect_null(.dairh_gate_from_cfg(cfg))
  expect_null(.dairh_gate_panel_cfg(cfg, tempdir()))
  cfg_on <- cfg
  cfg_on$confirm <- "on"
  g <- .dairh_gate_from_cfg(cfg_on)
  expect_identical(g$mode, "cli")
  expect_identical(g$tools, c("create_file", "edit_file", "delete_file", "run_r_code"))
  expect_identical(g$timeout, 120)
  gp <- .dairh_gate_panel_cfg(cfg_on, "D:/gate-tmp")
  expect_identical(gp$mode, "panel")
  expect_identical(gp$dir, "D:/gate-tmp")
})

test_that("panel file protocol: request, decision, wait, timeout", {
  dir <- file.path(tempdir(), paste0("daiRH-gate-",
    as.integer(Sys.time()), "-", Sys.getpid()))
  on.exit(unlink(dir, recursive = TRUE, force = TRUE), add = TRUE)
  dir.create(dir, recursive = TRUE, showWarnings = FALSE)

  id <- .dairh_gate_panel_request(dir, "run_r_code", "main")
  expect_match(id, "^g[0-9]+-[0-9a-f]+$")
  expect_true(file.exists(file.path(dir, paste0(id, ".request.json"))))

  # timeout path: no decision file + 0 budget
  expect_identical(.dairh_gate_panel_wait(dir, id, timeout = 0), "timeout")

  # decision path
  .dairh_gate_decide(dir, id, "allow")
  expect_true(file.exists(file.path(dir, paste0(id, ".decision"))))
  expect_identical(.dairh_gate_panel_wait(dir, id, timeout = 1), "allow")
  .dairh_gate_decide(dir, id, "deny")
  expect_identical(.dairh_gate_panel_wait(dir, id, timeout = 1), "deny")

  # decide ignores junk
  expect_false(isTRUE(.dairh_gate_decide(dir, id, "banana")))
})

test_that("gate scan auto-approves allowlisted tools and lists others", {
  dir <- file.path(tempdir(), paste0("daiRH-gate-scan-",
    as.integer(Sys.time()), "-", Sys.getpid()))
  on.exit(unlink(dir, recursive = TRUE, force = TRUE), add = TRUE)
  dir.create(dir, recursive = TRUE, showWarnings = FALSE)
  id1 <- .dairh_gate_panel_request(dir, "edit_file", "main")
  id2 <- .dairh_gate_panel_request(dir, "run_r_code", "sub")

  pend <- .dairh_gate_scan(dir, character(0))
  expect_setequal(pend$ids, c(id1, id2))
  expect_identical(pend$items[[id2]]$agent, "sub")

  # allowlist hit: decision written on the spot, card list shrinks
  pend2 <- .dairh_gate_scan(dir, c("edit_file"))
  expect_identical(pend2$ids, id2)
  expect_true(file.exists(file.path(dir, paste0(id1, ".decision"))))
})

test_that("gate ask dispatch: none / stub decisions / broken stubs", {
  st <- .dairh_new_state(dairh_config_default())
  expect_identical(.dairh_gate_ask("edit_file", list(path = "x"), st), "none")

  st$gate <- list(mode = "stub", tools = c("edit_file"),
    ask_fn = function(tool, args, gate) "deny")
  expect_identical(.dairh_gate_ask("read_file", list(), st), "none")
  expect_identical(.dairh_gate_ask("edit_file", list(), st), "deny")

  st$gate$ask_fn <- function(tool, args, gate) "allow"
  expect_identical(.dairh_gate_ask("edit_file", list(), st), "allow")

  st$gate$ask_fn <- function(tool, args, gate) "timeout"
  expect_identical(.dairh_gate_ask("edit_file", list(), st), "timeout")

  # broken / lying stubs fail safe
  st$gate$ask_fn <- function(tool, args, gate) stop("boom")
  expect_identical(.dairh_gate_ask("edit_file", list(), st), "deny")
  st$gate$ask_fn <- function(tool, args, gate) "sure"
  expect_identical(.dairh_gate_ask("edit_file", list(), st), "deny")
})

test_that("gate result is a FAIL text naming the tool", {
  r1 <- .dairh_gate_result("run_r_code", "deny")
  r2 <- .dairh_gate_result("run_r_code", "timeout")
  expect_true(startsWith(r1, "FAIL"))
  expect_true(startsWith(r2, "FAIL"))
  expect_true(grepl("run_r_code", r1, fixed = TRUE))
  expect_false(identical(r1, r2))
})

test_that("harness integration: gated tool blocked on deny, runs on allow", {
  st <- .dairh_new_state(dairh_config_default())
  st$gate <- list(mode = "stub", tools = c("edit_file"),
    ask_fn = function(tool, args, gate) "deny")
  fn <- function(path = "x") paste0("wrote ", path)
  out <- .dairh_tool_invoke("edit_file", fn, list(path = "a.R"), st)
  expect_true(startsWith(out, "FAIL"))
  expect_false(file.exists("a.R"))

  st$gate$ask_fn <- function(tool, args, gate) "allow"
  out2 <- .dairh_tool_invoke("edit_file", fn, list(path = "a.R"), st)
  expect_identical(out2, "wrote a.R")
})

test_that("new state bakes a cli gate when confirm is on", {
  cfg <- dairh_config_default()
  expect_null(.dairh_new_state(cfg)$gate)
  cfg$confirm <- "on"
  g <- .dairh_new_state(cfg)$gate
  expect_identical(g$mode, "cli")
  expect_true("delete_file" %in% g$tools)
})

test_that("config roundtrip for gate fields", {
  tmp <- file.path(tempdir(), paste0("daiRH-test-gate-cfg-",
    as.integer(Sys.time()), "-", Sys.getpid()))
  dir.create(tmp, recursive = TRUE)
  p <- file.path(tmp, "config.json")
  options(daiRH.config_path = p)
  on.exit(options(daiRH.config_path = NULL), add = TRUE)

  dairh_config_set(confirm = "on", confirm_timeout = 45,
    confirm_tools = " run_r_code ,edit_file")
  got <- dairh_config_get()
  expect_identical(got$confirm, "on")
  expect_identical(got$confirm_timeout, 45)
  expect_identical(got$confirm_tools, "run_r_code,edit_file")

  # junk collapses to off on write
  dairh_config_set(confirm = "definitely")
  expect_identical(dairh_config_get()$confirm, "off")

  # defaults carry the fields
  dflt <- dairh_config_default()
  expect_identical(dflt$confirm, "off")
  expect_identical(dflt$confirm_timeout, 120)
  expect_identical(dflt$confirm_tools, "create_file,edit_file,delete_file,run_r_code")
})

# 0.10 regression: the panel gate handshake must survive a REAL second process
# (mirai worker <-> Shiny main thread). Sync-fallback deadlocks are invisible to
# single-process tests, so this exercises the file protocol across PIDs.
test_that("panel gate handshake works across real processes", {
  has_gate <- tryCatch(
    !is.null(getFromNamespace(".dairh_gate_panel_ask", "daiRH")),
    error = function(e) FALSE
  )
  skip_if_not(has_gate)

  dir <- file.path(tempdir(), paste0("daiRH-gate-xproc-",
    as.integer(Sys.time()), "-", Sys.getpid()))
  dir.create(dir, recursive = TRUE, showWarnings = FALSE)
  on.exit(unlink(dir, recursive = TRUE, force = TRUE), add = TRUE)

  # worker side: writes the request, polls for the decision (10s budget)
  px <- callr::r_bg(
    func = function(d) {
      ns <- asNamespace("daiRH")
      getFromNamespace(".dairh_gate_panel_ask", "daiRH")(
        "run_r_code", list(code = "1+1"),
        list(dir = d, timeout = 10, tools = "run_r_code"),
        agent = "main"
      )
    },
    args = list(d = dir)
  )
  on.exit(tryCatch(px$kill(), error = function(e) NULL), add = TRUE)

  # main-thread side: scan -> render would happen here -> click writes decision.
  # 30s budget: a freshly installed package can take ~10s to load in a cold
  # callr child (AV scan), so the first scan rounds may legitimately find nothing.
  decided <- FALSE
  for (i in 1:300) {
    p <- tryCatch(
      getFromNamespace(".dairh_gate_scan", "daiRH")(dir, character(0)),
      error = function(e) NULL
    )
    if (!is.null(p) && length(p$ids)) {
      getFromNamespace(".dairh_gate_decide", "daiRH")(dir, p$ids[[1]], "allow")
      decided <- TRUE
      break
    }
    Sys.sleep(0.1)
  }
  expect_true(decided)
  # child polls the decision file on a 0.15s cadence: poll for exit before
  # reading the result (get_result is a quick poll, not a wait)
  for (i in 1:200) {
    if (!px$is_alive()) break
    Sys.sleep(0.15)
  }
  expect_false(px$is_alive())
  expect_identical(px$get_result(), "allow")
})

# 0.10: approval-card note travels to the model (deny -> FAIL text; allow -> prefix)
test_that("gate result carries user note in FAIL text", {
  r <- .dairh_gate_result("run_r_code", "deny", note = "\u8bf7\u6539\u7528 data.table")
  expect_true(startsWith(r, "FAIL"))
  expect_true(grepl("data.table", r, fixed = TRUE))
  # timeout/empty note keep the base text
  r2 <- .dairh_gate_result("run_r_code", "timeout")
  expect_false(grepl("\u9644\u8A00", r2, fixed = TRUE))
})

test_that("harness: deny-with-note lands note in FAIL; allow-with-note prefixes result", {
  st <- .dairh_new_state(dairh_config_default())
  st$gate <- list(mode = "stub", tools = c("edit_file"),
    ask_fn = function(tool, args, gate) {
      d <- "deny"
      attr(d, "note") <- "use another file"
      d
    })
  out <- .dairh_tool_invoke("edit_file", function(path = "x") "done", list(), st)
  expect_true(startsWith(out, "FAIL"))
  expect_true(grepl("use another file", out, fixed = TRUE))

  st$gate$ask_fn <- function(tool, args, gate) {
    d <- "allow"
    attr(d, "note") <- "keep it short"
    d
  }
  out2 <- .dairh_tool_invoke("edit_file", function(path = "x") "done",
    list(path = "a.R"), st)
  expect_true(startsWith(out2, "\uFF08\u7528\u6237\u9644\u8A00\uFF09keep it short"))
  expect_true(grepl("done", out2, fixed = TRUE))
})
