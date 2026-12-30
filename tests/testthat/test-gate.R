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
# (panel child <-> Shiny main thread). Sync-fallback deadlocks are invisible to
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

# 0.11 regression (real panel): "always allow" was written to allow_env but
# the ask path never consulted it -- every same-tool call re-carded (user
# clicked N times, each looked like allow-once; only swarm sub-requests got
# the list via the scan path). The ask path must short-circuit on a hit.
test_that("panel ask path honors the session allowlist", {
  dir <- file.path(tempdir(), paste0("daiRH-gate-allow-",
    as.integer(Sys.time()), "-", Sys.getpid()))
  dir.create(dir, recursive = TRUE, showWarnings = FALSE)
  on.exit(unlink(dir, recursive = TRUE, force = TRUE), add = TRUE)

  cfg <- dairh_config_default()
  cfg$confirm <- "on"
  state <- .dairh_new_state(cfg)
  state$gate <- list(mode = "panel", dir = dir, timeout = 5,
    tools = c("run_r_code", "create_file"))

  ui <- list(session = NULL, allow_env = new.env(parent = emptyenv()),
    relay_box = new.env(parent = emptyenv()))
  ui$allow_env$allow <- "run_r_code"
  .dairh_harness_env$panel_gate_ui <- ui
  on.exit(.dairh_harness_env$panel_gate_ui <- NULL, add = TRUE)

  dec <- .dairh_gate_ask("run_r_code", list(code = "1+1"), state)
  expect_identical(dec, "allow")
  # no card machinery ran: no request file was created for the hit
  expect_length(list.files(dir, pattern = "[.]request[.]json$"), 0L)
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

# 2026-12 regression: the relay child had a hard 30-min lifetime and nothing
# ever restarted it -- after expiry every card button fetched a dead port and
# the gate silently timed out (real session trace showed two timeouts past the
# 30-min mark). ensure() must notice a dead handle and spawn a replacement;
# handles live in an environment (relay_box) because list copies would drop
# the swap and re-spawn on every ask.
test_that("gate relay restarts after death and serves decisions", {
  dir <- file.path(tempdir(), paste0("daiRH-gate-restart-",
    as.integer(Sys.time()), "-", Sys.getpid()))
  dir.create(dir, recursive = TRUE, showWarnings = FALSE)
  on.exit(unlink(dir, recursive = TRUE, force = TRUE), add = TRUE)

  relay1 <- .dairh_gate_relay_start(dir, mins = 240)
  on.exit(tryCatch(relay1$process$kill(), error = function(e) NULL), add = TRUE)
  expect_true(nzchar(relay1$url))

  # simulate expiry/crash: kill the child and wait until the OS reaps it
  tryCatch(relay1$process$kill(), error = function(e) NULL)
  for (i in 1:100) {
    if (!relay1$process$is_alive()) break
    Sys.sleep(0.1)
  }
  expect_false(relay1$process$is_alive())

  ui <- list(session = NULL, allow_env = list(allow = character(0)),
    relay_box = new.env(parent = emptyenv()))
  expect_true(isTRUE(.dairh_gate_relay_ensure(ui, dir)))
  expect_true(isTRUE(ui$relay_box$process$is_alive()))
  expect_true(nzchar(ui$relay_box$url))
  on.exit(tryCatch(ui$relay_box$process$kill(), error = function(e) NULL),
    add = TRUE)

  # the replacement relay must actually listen: a raw TCP connect succeeds
  port <- as.integer(sub(".*:([0-9]+)/.*", "\\1", ui$relay_box$url))
  expect_true(isTRUE(tryCatch({
    sc <- suppressWarnings(socketConnection("127.0.0.1", port,
      open = "r+", timeout = 5))
    close(sc)
    TRUE
  }, error = function(e) FALSE)))

  # "always" must land its marker BEFORE the decision file so the 0.15s
  # wait-loop poll can never observe a decision without the promotion marker
  # 0.14: the relay is POST+token only, so the raw socket request carries the
  # token read back from ui$relay_box (the ensure() restart re-keyed it)
  req <- paste0("POST /decide?id=g-restart-1&what=always&token=",
    ui$relay_box$token, " HTTP/1.0\r\n",
    "Host: 127.0.0.1\r\nContent-Length: 0\r\nConnection: close\r\n\r\n")
  sc <- suppressWarnings(socketConnection("127.0.0.1", port,
    open = "r+b", timeout = 5))
  writeBin(charToRaw(req), sc)
  # keep the socket open until the handler has written both files: closing
  # early can RST the connection and discard the buffered request before
  # httpuv's background thread dispatches it (nondeterministic both ways)
  always_f <- file.path(dir, "g-restart-1.always")
  dec_f <- file.path(dir, "g-restart-1.decision")
  served <- FALSE
  for (i in 1:30) {
    if (file.exists(always_f) && file.exists(dec_f)) { served <- TRUE; break }
    Sys.sleep(0.1)
  }
  invisible(tryCatch(readBin(sc, "raw", n = 8192), error = function(e) raw(0)))
  close(sc)
  expect_true(served)
  expect_true(file.exists(always_f))
  expect_true(file.exists(dec_f))
  dec <- tryCatch(
    trimws(readLines(dec_f, warn = FALSE)[[1]]),
    error = function(e) ""
  )
  expect_identical(dec, "allow")
})

# 2026-12 regression: wait_direct must survive a relay that is already dead
# when the wait starts -- first probe restarts it (blocks up to ~20s, callr
# cold boot) and the decision still resolves. Bare ui: NULL session degrades
# card inject/clear to swallowed errors.
test_that("panel wait_direct restarts a dead relay and still resolves", {
  dir <- file.path(tempdir(), paste0("daiRH-gate-waitrec-",
    as.integer(Sys.time()), "-", Sys.getpid()))
  dir.create(dir, recursive = TRUE, showWarnings = FALSE)
  on.exit(unlink(dir, recursive = TRUE, force = TRUE), add = TRUE)

  id <- "g-waitrec-1"
  writeLines(jsonlite::toJSON(list(id = id, tool = "run_r_code",
    agent = "main", summary = "t", pid = 1L, ts = "x"), auto_unbox = TRUE),
    file.path(dir, paste0(id, ".request.json")))

  # sibling writes the decision ~6s in (the probe's restart happens meanwhile)
  px <- callr::r_bg(func = function(d, i) {
    Sys.sleep(6)
    con <- tryCatch(file(file.path(d, paste0(i, ".decision")), open = "wb"),
      error = function(e) NULL)
    if (!is.null(con)) { writeBin(charToRaw("allow"), con); close(con) }
  }, args = list(d = dir, i = id))
  on.exit(tryCatch(px$kill(), error = function(e) NULL), add = TRUE)

  # bare ui: NULL session (card inject/clear degrade to swallowed errors) and
  # an empty relay_box, so the very first probe has to spawn a relay. The ui
  # is read from the harness env inside wait_direct, so register it there.
  ui <- list(session = NULL, allow_env = list(allow = character(0)),
    relay_box = new.env(parent = emptyenv()))
  .dairh_harness_env$panel_gate_ui <- ui
  on.exit(.dairh_harness_env$panel_gate_ui <- NULL, add = TRUE)
  out <- .dairh_gate_panel_wait_direct(dir, id, timeout = 60)
  expect_identical(as.character(out), "allow")
  expect_true(isTRUE(ui$relay_box$process$is_alive()))
  on.exit(tryCatch(ui$relay_box$process$kill(), error = function(e) NULL),
    add = TRUE)
})

# 2026-12 CI win/mac red root cause, reproduced locally in 0.4s: decision
# writers create the file then fill it (fopen->writeBin->close exposes a
# 0-byte window). The old loop broke on the first empty read and returned
# "timeout" instantly despite a 60s budget (the CI suite ran 26s total, so
# the wait never spanned its budget). The reader must keep polling until the
# read is complete; daiRH writers are atomic (tmp+rename), and the tolerance
# is defense in depth for any foreign writer.
test_that("wait_direct tolerates a decision file caught mid-write", {
  has_callr <- requireNamespace("callr", quietly = TRUE)
  skip_if(!has_callr)
  dir <- file.path(tempdir(), paste0("daiRH-gate-midwrite-",
    as.integer(Sys.time()), "-", Sys.getpid()))
  dir.create(dir, recursive = TRUE, showWarnings = FALSE)
  on.exit(unlink(dir, recursive = TRUE, force = TRUE), add = TRUE)
  id <- "g-midwrite-1"
  writeLines(jsonlite::toJSON(list(id = id, tool = "run_r_code",
    agent = "main", summary = "t", pid = 1L, ts = "x"), auto_unbox = TRUE),
    file.path(dir, paste0(id, ".request.json")))
  # sibling HOLDS the decision file empty for 1.5s then fills it: the wait
  # loop is guaranteed to observe exists-but-empty at least once
  px <- callr::r_bg(func = function(d, i) {
    con <- file(file.path(d, paste0(i, ".decision")), open = "wb")
    Sys.sleep(1.5)
    writeBin(charToRaw("allow"), con)
    close(con)
  }, args = list(d = dir, i = id))
  on.exit(tryCatch(px$kill(), error = function(e) NULL), add = TRUE)
  ui <- list(session = NULL, allow_env = list(allow = character(0)),
    relay_box = new.env(parent = emptyenv()))
  .dairh_harness_env$panel_gate_ui <- ui
  on.exit(.dairh_harness_env$panel_gate_ui <- NULL, add = TRUE)
  out <- .dairh_gate_panel_wait_direct(dir, id, timeout = 30)
  expect_identical(as.character(out), "allow")
  on.exit(tryCatch(ui$relay_box$process$kill(), error = function(e) NULL),
    add = TRUE)
})

# same fix, writer side: the R-side decide drops the file atomically, so
# scanners can never observe a 0-byte decision from daiRH's own writers
test_that("gate decide drops the decision atomically", {
  dir <- file.path(tempdir(), paste0("daiRH-gate-atomic-",
    as.integer(Sys.time()), "-", Sys.getpid()))
  dir.create(dir, recursive = TRUE, showWarnings = FALSE)
  on.exit(unlink(dir, recursive = TRUE, force = TRUE), add = TRUE)
  expect_true(isTRUE(.dairh_gate_decide(dir, "g-atomic-1", "allow")))
  fin <- file.path(dir, "g-atomic-1.decision")
  expect_true(file.exists(fin))
  expect_identical(trimws(readLines(fin, warn = FALSE)[[1]]), "allow")
  expect_false(file.exists(paste0(fin, ".tmp")))
  # invalid decisions are still ignored
  expect_false(isTRUE(.dairh_gate_decide(dir, "g-atomic-1", "junk")))
})

# 0.11: the card's visible line is a slim count-only brief; the actual diff /
# code hides in a native <details> block (click-to-expand, no shiny input
# queue involved). CLI keeps the rich one-line summary.
test_that("gate brief is a slim count-only line per tool", {
  expect_identical(
    .dairh_gate_brief(list(path = "a.R", content = "x\ny\nz"), "create_file"),
    "a.R\uFF08\u65B0\u5EFA/\u8986\u76D6\uFF0C+3 \u884C\uFF09"
  )
  expect_identical(
    .dairh_gate_brief(list(path = "a.R", old_string = "p\nq", new_string = "r"),
      "edit_file"),
    "a.R\uFF08\u7F16\u8F91\uFF0C-2/+1 \u884C\uFF09"
  )
  expect_identical(
    .dairh_gate_brief(list(path = "x-missing.txt"), "delete_file"),
    "x-missing.txt\uFF08\u5220\u9664\uFF09"
  )
  expect_identical(
    .dairh_gate_brief(list(code = "1+1\n2+2"), "run_r_code"),
    "\u8FD0\u884C R \u4EE3\u7801\uFF082 \u884C\uFF09"
  )
  # unknown tools keep the generic json clip
  expect_true(grepl("zzz", .dairh_gate_brief(list(x = "zzz"), "list_files"),
    fixed = TRUE))
})

test_that("gate detail builds an escaped click-to-expand block", {
  d <- .dairh_gate_detail(
    list(path = "a.R", old_string = "keep\n<b>&x", new_string = "keep\ny"),
    "edit_file")
  expect_true(startsWith(d, "<details"))
  expect_true(endsWith(d, "</details>"))
  expect_true(grepl("\u67E5\u770B\u53D8\u66F4", d, fixed = TRUE))
  # diff markers present, html escaped (no raw <b> in the pre body)
  expect_true(grepl("- &lt;b&gt;&amp;x", d, fixed = TRUE))
  expect_true(grepl("+ y", d, fixed = TRUE))
  expect_false(grepl("<b>", d, fixed = TRUE))
  # identical old/new -> nothing to expand
  expect_identical(
    .dairh_gate_detail(list(path = "a.R", old_string = "same", new_string = "same"),
      "edit_file"),
    ""
  )
  # unknown tool -> no block
  expect_identical(.dairh_gate_detail(list(x = 1), "list_files"), "")
})

test_that("gate detail covers create/delete/run_r_code", {
  d <- .dairh_gate_detail(
    list(path = "n.R", content = paste(rep("line", 50), collapse = "\n")),
    "create_file")
  expect_true(grepl("\u67E5\u770B\u5C06\u5199\u5165\u7684\u5185\u5BB9", d, fixed = TRUE))
  expect_true(grepl("\u5DF2\u622A\u65AD", d, fixed = TRUE))

  dir <- file.path(tempdir(), paste0("daiRH-gate-detail-",
    as.integer(Sys.time()), "-", Sys.getpid()))
  dir.create(dir, recursive = TRUE, showWarnings = FALSE)
  on.exit(unlink(dir, recursive = TRUE, force = TRUE), add = TRUE)
  writeLines(c("l1", "l2"), file.path(dir, "d.txt"))
  d2 <- .dairh_gate_detail(list(path = file.path(dir, "d.txt")), "delete_file")
  expect_true(grepl("\u67E5\u770B\u5C06\u5220\u9664\u7684\u6587\u4EF6\u5F00\u5934", d2, fixed = TRUE))
  expect_true(grepl("l1", d2, fixed = TRUE))
  # missing file -> no block
  expect_identical(
    .dairh_gate_detail(list(path = file.path(dir, "nope.txt")), "delete_file"), "")

  d3 <- .dairh_gate_detail(list(code = "f <- function(x) x\nf(1)"), "run_r_code")
  expect_true(grepl("\u67E5\u770B\u5B8C\u6574\u4EE3\u7801", d3, fixed = TRUE))
  expect_true(grepl("f(1)", d3, fixed = TRUE))
})

test_that("panel card prefers brief and embeds the detail block", {
  h <- .dairh_gate_panel_card("g1", "edit_file", "main", "RICH-SUMMARY", "",
    brief = "a.R\uFF08\u7F16\u8F91\uFF0C-1/+1 \u884C\uFF09",
    detail = "<details><summary>s</summary>x</details>")
  expect_true(grepl("<details><summary>s</summary>", h, fixed = TRUE))
  expect_true(grepl("a.R\uFF08\u7F16\u8F91", h, fixed = TRUE))
  expect_false(grepl("RICH-SUMMARY", h, fixed = TRUE))
  # legacy request (no brief/detail) falls back to the rich summary, no block
  h2 <- .dairh_gate_panel_card("g1", "edit_file", "main", "RICH-SUMMARY", "")
  expect_true(grepl("RICH-SUMMARY", h2, fixed = TRUE))
  expect_false(grepl("<details", h2, fixed = TRUE))
})

test_that("panel request persists brief and detail fields", {
  dir <- file.path(tempdir(), paste0("daiRH-gate-req-",
    as.integer(Sys.time()), "-", Sys.getpid()))
  dir.create(dir, recursive = TRUE, showWarnings = FALSE)
  on.exit(unlink(dir, recursive = TRUE, force = TRUE), add = TRUE)
  id <- .dairh_gate_panel_request(dir, "edit_file", "main", "sum",
    brief = "BRIEF", detail = "<details>D</details>")
  info <- jsonlite::fromJSON(file.path(dir, paste0(id, ".request.json")),
    simplifyVector = TRUE)
  expect_identical(as.character(info$brief), "BRIEF")
  expect_identical(as.character(info$detail), "<details>D</details>")
  expect_identical(as.character(info$summary), "sum")
})

# 0.11.1 regression: the relay child is a BARE callr subprocess -- its
# closure cannot see daiRH-namespace helpers (serialization severs the link;
# exists() returns FALSE inside the child) and %||% only entered base in
# R 4.4.0 while DESCRIPTION declares R >= 4.1. On R 4.3.3 the click callback
# died with "could not find function \"%||%\"" and httpuv swallowed it into a
# 500 -- every card click silently failed until the timeout (real desktop
# repro: cards never respond). This test drives the REAL httpuv relay over
# real HTTP, so any future bare-closure regression (host-R base novelties,
# namespace helpers used across the wire) fails on CI's old-R runners instead
# of only on end-user machines.
test_that("relay child answers real HTTP decisions (bare-closure hygiene)", {
  skip_if_not_installed("httr2")
  dir <- tempfile(pattern = "daiRH-relay-http-")
  dir.create(dir, recursive = TRUE, showWarnings = FALSE)
  on.exit(unlink(dir, recursive = TRUE, force = TRUE), add = TRUE)
  relay <- tryCatch(.dairh_gate_relay_start(dir, mins = 1,
    origin = "http://127.0.0.1:7654"),
    error = function(e) NULL)
  if (is.null(relay) || !nzchar(relay$url)) {
    alive <- if (is.null(relay)) NA else isTRUE(relay$process$is_alive())
    fail(paste0("relay child never published a url; alive=", alive,
      " (handshake budget 20s)"))
  }
  on.exit(
    tryCatch(.dairh_gate_relay_stop(relay), error = function(e) NULL),
    add = TRUE
  )
  hit <- function(qs, body = NULL) {
    req <- httr2::request(paste0(relay$url, "?", qs))
    if (is.null(body)) req <- httr2::req_method(req, "POST")
    else req <- httr2::req_body_raw(req, body)
    httr2::req_perform(httr2::req_timeout(req, 15))
  }
  # 0.14: httr2 throws on 4xx/5xx; capture the condition and read the status
  # from its message (format "HTTP <code> ...")
  st_of <- function(qs, origin = NULL, method = "GET") {
    req <- httr2::request(paste0(relay$url, "?", qs))
    if (!is.null(origin)) req <- httr2::req_headers(req, Origin = origin)
    if (!identical(method, "GET")) req <- httr2::req_method(req, method)
    e <- tryCatch(httr2::req_perform(httr2::req_timeout(req, 15)),
      error = function(e) e)
    msg <- if (inherits(e, "error")) paste(conditionMessage(e)) else ""
    out <- NA_integer_
    m <- regmatches(msg, regexpr("HTTP [0-9]{3}", msg))
    if (length(m)) out <- as.integer(sub("HTTP ", "", m))
    out
  }
  # 0.14 security: POST-only + token + Origin whitelist
  tok <- relay$token
  okq <- function(qs) paste0(qs, "&token=", tok)
  # GET is rejected with 405 Method Not Allowed
  expect_identical(st_of("id=rel-http-1&what=allow&token=whatever"), 405L)
  expect_false(file.exists(file.path(dir, "rel-http-1.decision")))
  # POST without token -> 403, nothing lands
  expect_identical(st_of("id=rel-http-1&what=allow", method = "POST"), 403L)
  expect_false(file.exists(file.path(dir, "rel-http-1.decision")))
  # POST with wrong token -> 403
  expect_identical(st_of(paste0("id=rel-http-1&what=allow&token=",
    paste(rep("0", 32L), collapse = "")), method = "POST"), 403L)
  expect_false(file.exists(file.path(dir, "rel-http-1.decision")))
  # POST with foreign Origin -> 403 even with a good token
  expect_identical(
    st_of("id=rel-http-1&what=allow&token=whatever",
      origin = "http://evil.example:1", method = "POST"), 403L)
  expect_false(file.exists(file.path(dir, "rel-http-1.decision")))
  # POST with the panel's own Origin -> 200, response carries ACAO (not *)
  own <- httr2::req_perform(
    httr2::req_timeout(httr2::req_headers(
      httr2::req_method(httr2::request(paste0(relay$url,
        "?id=rel-http-1&what=allow&token=", tok)), "POST"),
      Origin = "http://127.0.0.1:7654"), 15))
  expect_identical(httr2::resp_status(own), 200L)
  expect_identical(httr2::resp_body_string(own), "daiRH-gate-ok")
  acao <- httr2::resp_header(own, "Access-Control-Allow-Origin")
  expect_identical(acao, "http://127.0.0.1:7654")
  # OPTIONS preflight from the whitelisted origin
  pf <- httr2::req_perform(
    httr2::req_timeout(httr2::req_method(httr2::req_headers(
      httr2::request(paste0(relay$url, "?id=x")),
      Origin = "http://127.0.0.1:7654"), "OPTIONS"), 15))
  expect_identical(httr2::resp_status(pf), 200L)
  expect_identical(httr2::resp_header(pf, "Access-Control-Allow-Methods"),
    "POST, OPTIONS")
  # allow over real HTTP POST -> atomic decision file (the card button's path)
  r <- hit(okq("id=rel-http-1&what=allow"))
  expect_identical(httr2::resp_status(r), 200L)
  expect_identical(httr2::resp_body_string(r), "daiRH-gate-ok")
  expect_identical(trimws(readLines(file.path(dir, "rel-http-1.decision"),
    warn = FALSE)[[1]]), "allow")
  # deny with note in the POST body -> .note BEFORE .decision
  r <- httr2::req_perform(
    httr2::req_timeout(
      httr2::req_body_raw(
        httr2::request(paste0(relay$url,
          "?id=rel-http-2&what=deny&token=", tok)),
        "fix it please"), 15))
  expect_identical(httr2::resp_body_string(r), "daiRH-gate-ok")
  expect_identical(trimws(readLines(file.path(dir, "rel-http-2.note"),
    warn = FALSE, encoding = "UTF-8") |> paste(collapse = "")), "fix it please")
  expect_identical(trimws(readLines(file.path(dir, "rel-http-2.decision"),
    warn = FALSE)[[1]]), "deny")
  # always -> .always marker lands before the allow decision
  r <- hit(okq("id=rel-http-3&what=always"))
  expect_true(file.exists(file.path(dir, "rel-http-3.always")))
  expect_identical(trimws(readLines(file.path(dir, "rel-http-3.decision"),
    warn = FALSE)[[1]]), "allow")
  # unknown what / illegal id rejected without touching the dir
  r <- hit(okq("id=rel-http-4&what=banana"))
  expect_identical(httr2::resp_body_string(r), "daiRH-gate-reject")
  expect_false(file.exists(file.path(dir, "rel-http-4.decision")))
  r <- hit(okq("id=%24bad%24&what=allow"))
  expect_identical(httr2::resp_body_string(r), "daiRH-gate-reject")
  # 0.13 cancel verb -> <id>.cancel marker only (the swarm stop button's path);
  # the id is a delegation id, not a gate request id
  r <- hit(okq("id=d1735000000000-1a2f&what=cancel"))
  expect_identical(httr2::resp_body_string(r), "daiRH-gate-ok")
  expect_true(file.exists(file.path(dir, "d1735000000000-1a2f.cancel")))
  expect_false(file.exists(file.path(dir, "d1735000000000-1a2f.decision")))
  # 0.14 insert verb: messages typed during a busy turn land as <id>.insert;
  # several pile up joined by a \u0002 byte; the note rides the POST body; an
  # empty body is rejected; the note is NOT duplicated as .note for inserts
  ins <- file.path(dir, "main.insert")
  r <- hit(okq("id=main&what=insert"), "\u4f60\u597d")
  expect_identical(httr2::resp_body_string(r), "daiRH-gate-ok")
  expect_identical(readBin(ins, "raw", n = 1e6), charToRaw("\u4f60\u597d"))
  r <- hit(okq("id=main&what=insert"), "second")
  expect_identical(httr2::resp_body_string(r), "daiRH-gate-ok")
  expect_identical(readBin(ins, "raw", n = 1e6),
    charToRaw("\u4f60\u597d\u0002second"))
  expect_false(file.exists(file.path(dir, "main.note")))
  r <- hit(okq("id=main&what=insert"))
  expect_identical(httr2::resp_body_string(r), "daiRH-gate-reject")
  # 0.14: the note must land BEFORE the decision (same-origin race as
  # .always) \u2014 a wait loop that reads the decision exits immediately, so a
  # note written after it would be lost for the whole round
  r <- hit(okq("id=rel-http-5&what=deny"), "fix it")
  expect_identical(httr2::resp_body_string(r), "daiRH-gate-ok")
  expect_true(file.exists(file.path(dir, "rel-http-5.note")))
  expect_true(file.exists(file.path(dir, "rel-http-5.decision")))
})

# 0.14 regression: shiny::HTML() joins its vector arguments with SPACES
# (newlines = 0), so a JS "//" comment swallows the rest of the block into a
# SyntaxError and none of the card handlers register. The scripts must carry
# real newlines and contain no JS-style comments; every inline script must
# parse as JavaScript.
test_that("panel inline scripts carry newlines and are syntax-clean", {
  html <- as.character(dairh_panel_ui(dairh_config_default()))
  scripts <- regmatches(html,
    gregexpr("(?s)<script[^>]*>(.*?)</script>", html, perl = TRUE))[[1]]
  inner <- gsub("^<script[^>]*>|</script>$", "", scripts)
  inner <- inner[nzchar(inner)]
  expect_gt(length(inner), 0)
  for (js in inner) {
    expect_true(grepl("\n", js, fixed = TRUE),
      info = paste0("script lacks newlines: ", substr(js, 1, 80)))
    expect_false(grepl("(^|[;\n ]) *//[^\"'\n]*$", js, perl = TRUE),
      info = paste0("script has a trailing // comment: ", substr(js, 1, 80)))
  }
  has_v8 <- requireNamespace("V8", quietly = TRUE)
  skip_if_not(has_v8, "V8 not installed")
  ctx <- V8::v8()
  for (js in inner) {
    expect_silent(tryCatch(ctx$eval(paste0("(function(){", js, "})")),
      error = function(e) stop(e$message)))
  }
})
