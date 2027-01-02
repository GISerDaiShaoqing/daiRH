# 0.15 runtime worker tests: runtime.lock, file command queue, events.jsonl, pure-JSON cards,
# approval gate / board / swarm wait through the command queue, DAG scheduler, in-process
# worker main loop, observability log, externalized presets.
# ASCII-only; package messages are asserted by type/code, never by (localized) text.

# ---- helpers (dot-prefixed so test_that() can see them) -----------------------------------------

# Isolate everything a controller touches: config file, trace dir, conversations-v2 root,
# legacy history dir, debug flag; drop the global tool hooks when the test ends.
# withr rule: local_*/defer() inside a helper bind to the HELPER's frame unless the caller's
# frame is forwarded through `.local_envir` (withr 3.x spelling; an unknown `.local_env=`
# would silently become an option!) -- without this the scoping ends when the helper returns
# and writes would land in the real user config/data directories.
.rt_isolate <- function(tag, .local_envir = parent.frame()) {
  tmp <- withr::local_tempdir(pattern = paste0("dairh-rt-", tag, "-"),
    .local_envir = .local_envir)
  config_path <- file.path(tmp, "config.json")
  withr::local_options(list(
    daiRH.config_path = config_path,
    daiRH.trace_dir = file.path(tmp, "traces"),
    daiRH.conversations_v2_dir = file.path(tmp, "conversations-v2")
  ), .local_envir = .local_envir)
  withr::local_envvar(DAIRH_DEBUG = "", .local_envir = .local_envir)
  withr::defer(.dairh_rt_remove_hooks(), envir = .local_envir)
  dairh_config_set(history_dir = file.path(tmp, "legacy"), trace = FALSE,
    project_brief = FALSE)
  list(
    tmp = tmp,
    config_path = config_path,
    session_dir = file.path(tmp, "session"),
    store_root = getOption("daiRH.conversations_v2_dir")
  )
}

# Fake ellmer client: records turns, counts chat() calls, carries a harness state like
# dairh_new_agent() does, and exposes the setters the runtime calls on hot-reload paths.
.rt_fake_client <- function(cfg) {
  st <- .dairh_new_state(cfg)
  cl <- new.env(parent = emptyenv())
  cl$turns <- list()
  cl$n_chat <- 0L
  cl$tools <- NULL
  cl$system_prompt <- NULL
  cl$get_turns <- function() cl$turns
  cl$set_turns <- function(turns) {
    cl$turns <- turns
    invisible(turns)
  }
  cl$register_tool <- function(tool) invisible(TRUE)
  cl$set_system_prompt <- function(x) {
    cl$system_prompt <- x
    invisible(TRUE)
  }
  cl$set_tools <- function(tools) {
    cl$tools <- tools
    invisible(TRUE)
  }
  cl$chat <- function(text, ...) {
    cl$n_chat <- cl$n_chat + 1L
    cl$turns <- c(cl$turns, list(
      ellmer::Turn(role = "user", contents = list(ellmer::ContentText(text = text))),
      ellmer::Turn(role = "assistant",
        contents = list(ellmer::ContentText(text = paste0("echo: ", text))))))
    invisible(cl$turns[[length(cl$turns)]])
  }
  attr(cl, ".dairh_state") <- st
  cl
}

.rt_events_file <- function(sd) file.path(sd, "events.jsonl")

.rt_events <- function(sd) .dairh_rt_events_read(.rt_events_file(sd))

.rt_types <- function(ev) vapply(ev, function(e) as.character(e$type %||% ""), "")

.rt_last <- function(ev, type) {
  x <- Filter(function(e) identical(e$type, type), ev)
  if (length(x)) x[[length(x)]] else NULL
}

.rt_of_type <- function(ev, type) Filter(function(e) identical(e$type, type), ev)

.rt_json <- function(x) as.character(jsonlite::toJSON(x, auto_unbox = TRUE, null = "null"))

.rt_iso <- "^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}\\.[0-9]{3}Z$"

# on_tick closure: calls fun() at the (after)-th tick after the hook first fires. The tick
# base is taken on the first tick, so it also works on a controller whose counter is running.
.rt_at_tick <- function(fun, after = 1L) {
  base <- NULL
  function(rt) {
    if (is.null(base)) base <<- rt$tick
    if (!identical(rt$tick, base + as.integer(after))) return(invisible(NULL))
    fun()
    invisible(NULL)
  }
}

# Answer the first pending card of the given kind with ONE card_action frame
# (card_id + action + note together, as the Gateway sends it).
.rt_decide_at <- function(sd, action, note = "", kind = "approval", after = 1L) {
  .rt_at_tick(function() {
    rt <- .dairh_harness_env$rt
    ids <- Filter(function(c) identical(c$kind, kind), .dairh_rt_st_pending_cards(rt$st))
    if (length(ids)) {
      .dairh_rt_cmd_write(sd, list(type = "card_action", card_id = ids[[1L]]$card_id,
        action = action, note = note))
    }
  }, after = after)
}

# Write a command file at the (after)-th tick after the hook first fires.
.rt_cmd_at <- function(sd, cmd, after = 1L) {
  .rt_at_tick(function() .dairh_rt_cmd_write(sd, cmd), after = after)
}

# Poll events.jsonl until predicate(ev) holds or timeout; returns the last read.
.rt_wait_events <- function(sd, predicate, timeout = 60, poll = 0.2) {
  t0 <- Sys.time()
  repeat {
    ev <- .rt_events(sd)
    if (length(ev) && isTRUE(predicate(ev))) return(ev)
    if (as.numeric(difftime(Sys.time(), t0, units = "secs")) >= timeout) return(ev)
    Sys.sleep(poll)
  }
}

# Capture stderr lines produced by expr (errors inside expr are re-raised after unsinking).
.rt_capture_stderr <- function(expr) {
  f <- tempfile()
  zz <- file(f, open = "wb")
  sink(zz, type = "message")
  ok <- TRUE
  res <- tryCatch(expr, error = function(e) {
    ok <<- FALSE
    e
  })
  flush(zz)
  sink(type = "message")
  close(zz)
  if (!ok) stop(res)
  readLines(f, warn = FALSE)
}

# ---- test isolation -------------------------------------------------------------------------------

test_that("test isolation: .rt_isolate() scopes config/store/trace/debug to the whole test", {
  # Guards the guard: a write after the helper returned must land in the temp config, never
  # in the user's real config.json / conversations-v2 / trace dir.
  iso <- .rt_isolate("scope")
  expect_identical(dairh_config_path(), iso$config_path)
  expect_identical(.dairh_store_dir(), iso$store_root)
  expect_identical(.dairh_trace_dir(), file.path(iso$tmp, "traces"))
  expect_identical(Sys.getenv("DAIRH_DEBUG"), "")
  dairh_config_set(confirm = "on", max_steps = 3)
  expect_true(file.exists(iso$config_path))
  expect_identical(dairh_config_get()$max_steps, 3)
  expect_true(dir.exists(iso$tmp))
  .dairh_store_create("c_scope", root = iso$store_root)
  expect_true(file.exists(file.path(iso$store_root, "c_scope", "meta.json")))
  expect_true(grepl(iso$tmp, .dairh_store_dir(), fixed = TRUE))
})

# ---- runtime.lock -------------------------------------------------------------------------------

test_that("runtime.lock: live holder never displaced, stale/dead holder healed, release only own", {
  iso <- .rt_isolate("lock")
  sd <- iso$session_dir
  dir.create(sd, recursive = TRUE, showWarnings = FALSE)
  lock <- .dairh_rt_lock_path(sd)
  expect_null(.dairh_rt_lock_info(sd))
  expect_false(.dairh_rt_pid_alive(999999))
  expect_false(.dairh_rt_pid_alive(NA))
  expect_true(.dairh_rt_lock_acquire(sd))
  info <- .dairh_rt_lock_info(sd)
  expect_identical(as.integer(info$pid), Sys.getpid())
  expect_match(as.character(info$started_at), .rt_iso)
  expect_false(is.null(info$created))
  # a live lock (even our own) is not stolen: no double runtime on one session dir
  expect_false(.dairh_rt_lock_acquire(sd))
  expect_identical(as.integer(.dairh_rt_lock_info(sd)$pid), Sys.getpid())
  expect_true(.dairh_rt_lock_release(sd))
  expect_false(file.exists(lock))
  expect_true(.dairh_rt_lock_release(sd))
  # dead pid -> stale -> overwritten by the new holder
  writeLines('{"pid":999999,"started_at":"x","created":""}', lock)
  expect_true(.dairh_rt_lock_acquire(sd))
  expect_identical(as.integer(.dairh_rt_lock_info(sd)$pid), Sys.getpid())
  # same pid but a different process creation time (pid reuse) is stale too
  j <- .dairh_rt_lock_info(sd)
  j$created <- as.numeric(j$created) - 100
  writeLines(.rt_json(j), lock)
  expect_true(.dairh_rt_lock_acquire(sd))
  expect_identical(as.integer(.dairh_rt_lock_info(sd)$pid), Sys.getpid())
  # a corrupt lock file never blocks a worker
  writeLines("{not json", lock)
  expect_true(.dairh_rt_lock_acquire(sd))
  # release never removes a lock owned by another live process
  j <- .dairh_rt_lock_info(sd)
  j$pid <- ps::ps_ppid()
  j$created <- NULL
  writeLines(.rt_json(j), lock)
  expect_false(.dairh_rt_lock_acquire(sd))
  expect_false(.dairh_rt_lock_release(sd))
  expect_true(file.exists(lock))
  .dairh_rt_lock_release_if_dead(sd)
  expect_false(file.exists(lock))
})

test_that("worker main: owns runtime.lock while running, releases it on every exit path, refuses a held lock", {
  iso <- .rt_isolate("worker-lock")
  sd <- iso$session_dir
  lock <- .dairh_rt_lock_path(sd)
  factory <- function(cfg) {
    cl <- .rt_fake_client(cfg)
    .dairh_harness_env$rt$on_tick <- function(rt) {
      rt$saw_lock <- c(rt$saw_lock %||% logical(0), file.exists(lock))
      invisible(NULL)
    }
    cl
  }
  out <- .dairh_runtime_worker_main(sd, client_factory = factory, poll = 0.01,
    idle_timeout_s = 0, max_ticks = 3L)
  expect_identical(out, "max_ticks")
  rt <- .dairh_harness_env$rt
  expect_true(all(rt$saw_lock))
  expect_false(file.exists(lock))
  expect_null(.dairh_harness_env$hooks$pre_tool$dairh_rt)
  expect_null(.dairh_harness_env$hooks$post_tool$dairh_rt)
  expect_false(rt$hooks_installed)
  ev <- .rt_events(sd)
  expect_identical(.rt_types(ev)[length(ev)], "notice")
  # pre-held lock (a live runtime): exit without touching anything
  expect_true(.dairh_rt_lock_acquire(sd))
  n_before <- length(ev)
  out2 <- .dairh_runtime_worker_main(sd, client_factory = factory, poll = 0.01,
    idle_timeout_s = 0, max_ticks = 3L)
  expect_identical(out2, "locked")
  expect_true(file.exists(lock))
  expect_identical(as.integer(.dairh_rt_lock_info(sd)$pid), Sys.getpid())
  expect_length(.rt_events(sd), n_before)
  expect_true(.dairh_rt_lock_release(sd))
})

# ---- command queue + events.jsonl ------------------------------------------------------------------

test_that("command queue: claimed in file-name order, atomically moved, bad payloads reported as events", {
  iso <- .rt_isolate("queue")
  sd <- iso$session_dir
  rt <- .dairh_rt_new(sd, client_factory = .rt_fake_client, install_hooks = FALSE)
  cmd_dir <- .dairh_rt_cmd_dir(sd)
  expect_identical(basename(cmd_dir), "commands")
  expect_true(dir.exists(file.path(sd, "gate")))
  expect_true(dir.exists(file.path(sd, "handoff")))
  # write order differs from name order: consumption follows the 13-digit ms stamp
  .dairh_rt_cmd_write(sd, list(type = "mode_set", mode = "plan"), name = "0000000000003-a.json")
  .dairh_rt_cmd_write(sd, list(type = "mode_set", mode = "build"), name = "0000000000001-c.json")
  .dairh_rt_cmd_write(sd, list(type = "shutdown"), name = "0000000000002-b.json")
  .dairh_store_atomic_write(file.path(cmd_dir, "0000000000000-bad.json"), "{not json")
  .dairh_rt_cmd_write(sd, list(type = "teleport"), name = "0000000000004-d.json")
  expect_error(.dairh_rt_cmd_write(sd, list(type = "shutdown"), name = "../x.json"))
  got <- .dairh_rt_cmd_take(cmd_dir)
  expect_identical(basename(vapply(got, function(x) x$path, "")),
    c("0000000000000-bad.json", "0000000000001-c.json", "0000000000002-b.json",
      "0000000000003-a.json", "0000000000004-d.json"))
  expect_null(got[[1L]]$data)
  expect_identical(got[[2L]]$data$type, "mode_set")
  # claimed = gone from the inbox: a second consumer finds nothing
  expect_length(.dairh_rt_cmd_take(cmd_dir), 0L)
  expect_length(list.files(cmd_dir, pattern = "\\.json$"), 0L)
  expect_length(list.files(file.path(cmd_dir, "processing")), 5L)
  # put them back and let the controller consume them for real
  for (x in got) file.rename(x$path, file.path(cmd_dir, basename(x$path)))
  .dairh_rt_poll(rt)
  ev <- .rt_events(sd)
  expect_identical(.rt_types(ev), c("error", "snapshot", "notice", "snapshot", "error"))
  expect_identical(vapply(ev, function(e) as.integer(e$seq), 1L), 1:5)
  expect_true(all(grepl(.rt_iso, vapply(ev, function(e) as.character(e$ts), ""))))
  expect_identical(ev[[1L]]$code, "bad_command")
  expect_identical(ev[[5L]]$code, "invalid_command")
  expect_identical(ev[[5L]]$command, "teleport")
  expect_identical(rt$st$mode, "plan")
  expect_identical(rt$exit, "shutdown")
  expect_length(list.files(file.path(cmd_dir, "processing")), 0L)
  expect_length(list.files(cmd_dir, pattern = "\\.json$"), 0L)
  # one line per event, every line is standalone JSON with seq/ts/type
  lines <- readLines(.rt_events_file(sd), warn = FALSE, encoding = "UTF-8")
  expect_length(lines, 5L)
  for (l in lines) {
    e <- jsonlite::fromJSON(l, simplifyVector = FALSE)
    expect_true(all(c("seq", "ts", "type") %in% names(e)))
  }
  # seq continues where the file left off (controller restart on the same session dir)
  expect_identical(.dairh_rt_events_last_seq(.rt_events_file(sd)), 5L)
  rt2 <- .dairh_rt_new(sd, client_factory = .rt_fake_client, install_hooks = FALSE)
  expect_identical(rt2$seq, 5L)
  .dairh_rt_emit(rt2, "notice", list(level = "info", text = "again"))
  .dairh_rt_emit(rt2, "notice", list(level = "info", text = "again"))
  expect_identical(.dairh_rt_events_last_seq(.rt_events_file(sd)), 7L)
  expect_identical(.dairh_rt_sync_seq(rt2), 7L)
  # a throwing handler is reported as an error event and never stalls the queue
  # (gate/ cannot be created under a file path -> turn_cancel marker write fails)
  rt2$session_dir <- .rt_events_file(sd)
  .dairh_rt_cmd_write(sd, list(type = "turn_cancel"))
  .dairh_rt_cmd_write(sd, list(type = "shutdown"))
  expect_no_error(.dairh_rt_poll(rt2))
  errs <- Filter(function(e) identical(e$code, "handler_error"), .rt_events(sd))
  expect_length(errs, 1L)
  expect_identical(errs[[1L]]$command, "turn_cancel")
  expect_identical(errs[[1L]]$type, "error")
  expect_identical(rt2$exit, "shutdown")
  expect_length(list.files(.dairh_rt_cmd_dir(sd), recursive = TRUE), 0L)
  # generated names: 13-digit ms stamp (epoch ms exceeds int32, must not become NA) + hex suffix
  .dairh_runtime_send(sd, list(type = "settings_get"))
  nm <- list.files(cmd_dir, pattern = "\\.json$")
  expect_length(nm, 1L)
  expect_match(nm, "^[0-9]{13}-[0-9a-f]{8}[.]json$")
  .dairh_runtime_send(sd, list(type = "settings_get"))
  expect_length(list.files(cmd_dir, pattern = "\\.json$"), 2L)
  expect_identical(anyDuplicated(list.files(cmd_dir, pattern = "\\.json$")), 0L)
})

test_that("pure state machine: queueing, cancel scopes, atomic card decision, command validation", {
  st <- .dairh_rt_state_new("build", "")
  expect_identical(st$status, "idle")
  expect_false(.dairh_rt_st_busy(st))
  expect_identical(.dairh_rt_st_on_message(st, "  hi  ")$action, "start")
  expect_identical(.dairh_rt_st_on_message(st, "   ")$action, "rejected")
  .dairh_rt_st_on_turn_start(st, "t1")
  expect_true(.dairh_rt_st_busy(st))
  expect_identical(.dairh_rt_st_on_message(st, "a")$action, "queued")
  expect_identical(.dairh_rt_st_on_message(st, "b")$n_queue, 2L)
  expect_identical(.dairh_rt_st_take_queue_first(st), "a")
  expect_identical(.dairh_rt_st_take_queue_all(st), "b")
  expect_length(st$queue, 0L)
  expect_null(.dairh_rt_st_take_queue_first(st))
  .dairh_rt_st_on_turn_end(st)
  expect_identical(st$status, "idle")
  # cancel scopes are separate flags; a new turn clears the main one
  .dairh_rt_st_on_cancel(st, "swarm", "d1")
  expect_identical(st$cancel_swarm, "d1")
  expect_false(st$cancel_main)
  .dairh_rt_st_on_cancel(st, "swarm", "d1")
  expect_identical(st$cancel_swarm, "d1")
  .dairh_rt_st_on_cancel(st, "swarm", "")
  expect_identical(st$cancel_swarm, "d1")
  .dairh_rt_st_on_cancel(st, "main")
  expect_true(st$cancel_main)
  .dairh_rt_st_on_turn_start(st, "t2")
  expect_false(st$cancel_main)
  .dairh_rt_st_on_turn_end(st)
  # mode / effort normalization
  expect_identical(.dairh_rt_st_on_mode_set(st, "plan"), "plan")
  expect_identical(.dairh_rt_st_on_mode_set(st, "yolo"), "build")
  expect_identical(.dairh_rt_st_on_effort_set(st, "HIGH"), "high")
  expect_identical(.dairh_rt_st_on_effort_set(st, "x"), "")
  # cards: shown -> pending; decision lands as one unit (action + note)
  .dairh_rt_st_on_card_show(st, "ap1", "approval", list(tool = "create_file"))
  pend <- .dairh_rt_st_pending_cards(st)
  expect_identical(pend[[1L]]$card_id, "ap1")
  expect_identical(pend[[1L]]$kind, "approval")
  d <- .dairh_rt_st_on_card_action(st, "ap1", "deny", "please simplify")
  expect_true(d$ok)
  expect_true(d$known)
  expect_identical(d$decision$action, "deny")
  expect_identical(d$decision$note, "please simplify")
  expect_match(d$decision$ts, .rt_iso)
  expect_length(.dairh_rt_st_pending_cards(st), 0L)
  expect_false(.dairh_rt_st_on_card_action(st, "ap1", "explode")$ok)
  # unknown card id: accepted (recorded) but flagged, never an error
  u <- .dairh_rt_st_on_card_action(st, "ghost", "allow")
  expect_true(u$ok)
  expect_false(u$known)
  expect_identical(.dairh_rt_st_on_card_action(st, "", "allow")$error, "card_id missing")
  .dairh_rt_st_reset(st)
  expect_length(st$cards, 0L)
  expect_length(st$cancel_swarm, 0L)
  # command validation covers all 15 RFC 3.2 types
  ok <- function(cmd) isTRUE(.dairh_rt_cmd_validate(cmd)$ok)
  expect_true(ok(list(type = "chat_send", text = "x")))
  expect_true(ok(list(type = "chat_insert", text = "x")))
  expect_true(ok(list(type = "turn_cancel")))
  expect_true(ok(list(type = "card_action", card_id = "a", action = "allow")))
  expect_true(ok(list(type = "mode_set", mode = "build")))
  expect_true(ok(list(type = "effort_set", effort = "")))
  expect_true(ok(list(type = "compact")))
  expect_true(ok(list(type = "session_select", conv_id = "c_1")))
  expect_true(ok(list(type = "session_delete", conv_id = "c_1")))
  expect_true(ok(list(type = "changes_get")))
  expect_true(ok(list(type = "settings_get")))
  expect_true(ok(list(type = "settings_save", patch = list(max_steps = 3))))
  expect_true(ok(list(type = "models_list", base_url = "http://127.0.0.1:1/v1")))
  expect_true(ok(list(type = "shutdown")))
  expect_false(ok(list()))
  expect_false(ok(list(type = "nope")))
  expect_false(ok(list(type = "chat_send", text = " ")))
  expect_false(ok(list(type = "turn_cancel", scope = "all")))
  expect_false(ok(list(type = "card_action", card_id = "a", action = "maybe")))
  expect_false(ok(list(type = "card_action", action = "allow")))
  expect_false(ok(list(type = "mode_set", mode = "yolo")))
  expect_false(ok(list(type = "effort_set", effort = "ultra")))
  expect_false(ok(list(type = "session_select", conv_id = "../x")))
  expect_false(ok(list(type = "session_delete", conv_id = "a/b")))
  expect_false(ok(list(type = "settings_save", patch = list(1))))
  expect_false(ok(list(type = "models_list")))
  v <- .dairh_rt_cmd_validate(list(type = "chat_send", text = c("a", "b")))
  expect_identical(v$cmd$text, "a\nb")
  expect_identical(.dairh_rt_cmd_validate(list(type = "turn_cancel"))$cmd$scope, "main")
  expect_identical(.dairh_rt_cmd_types, c("chat_send", "chat_insert", "turn_cancel",
    "card_action", "mode_set", "effort_set", "compact", "session_new", "session_select",
    "session_delete", "changes_get", "settings_get", "settings_save", "models_list", "shutdown"))
})

test_that("cards are pure JSON: HTML-like strings dropped, pending in snapshot, update/clear lifecycle", {
  iso <- .rt_isolate("cards")
  sd <- iso$session_dir
  rt <- .dairh_rt_new(sd, client_factory = .rt_fake_client, install_hooks = FALSE)
  card <- .dairh_rt_card_show(rt, "approval", list(
    tool = "create_file",
    brief = "<div onclick=\"x\">hi</div>",
    args = list(path = "a.R", content = "x <- 1"),
    nested = list(html = "<script>alert(1)</script>", ok = "plain", url = "javascript:void(0)"),
    marker = "data-gate-id=42"))
  expect_match(card$id, "^ap[0-9]+-[0-9a-f]{12}$")
  expect_identical(card$kind, "approval")
  ev <- .rt_events(sd)
  expect_identical(.rt_types(ev), "card_show")
  expect_identical(ev[[1L]]$card_id, card$id)
  expect_identical(ev[[1L]]$payload$tool, "create_file")
  expect_identical(ev[[1L]]$payload$args$path, "a.R")
  expect_identical(ev[[1L]]$payload$nested$html, "")
  expect_identical(ev[[1L]]$payload$nested$ok, "plain")
  expect_identical(ev[[1L]]$payload$nested$url, "")
  expect_identical(ev[[1L]]$payload$marker, "")
  expect_false(grepl("<div|onclick|<script|javascript:|data-gate-id", .rt_json(ev), perl = TRUE))
  # sanitize is recursive, only touches strings
  expect_identical(.dairh_rt_sanitize(list(a = "<b>", b = c("ok", "</p>"), n = 1:2, l = list(c = "<br/>"))),
    list(a = "", b = c("ok", ""), n = 1:2, l = list(c = "")))
  expect_identical(.dairh_rt_sanitize(NULL), NULL)
  expect_error(.dairh_rt_card_show(rt, "html_card", list()))
  # fixed id (swarm progress card), pending cards listed in the snapshot
  c2 <- .dairh_rt_card_show(rt, "swarm_progress", list(n_total = 2L), card_id = "sw-d1")
  expect_identical(c2$id, "sw-d1")
  snap <- .dairh_rt_snapshot_fields(rt)
  expect_identical(sort(vapply(snap$pending_cards, function(c) c$card_id, "")),
    sort(c(card$id, "sw-d1")))
  expect_identical(snap$status, "idle")
  # update replaces the payload while undecided; decided cards are frozen
  expect_true(.dairh_rt_card_update(rt, "sw-d1", "swarm_progress", list(n_total = 1L)))
  upd <- .rt_last(.rt_events(sd), "card_update")
  expect_identical(upd$card_id, "sw-d1")
  expect_identical(upd$kind, "swarm_progress")
  expect_identical(upd$payload$n_total, 1L)
  expect_false(.dairh_rt_card_update(rt, "no-such-card", "swarm_progress", list()))
  .dairh_rt_st_on_card_action(rt$st, "sw-d1", "allow")
  expect_false(.dairh_rt_card_update(rt, "sw-d1", "swarm_progress", list(n_total = 0L)))
  expect_true(.dairh_rt_card_clear(rt, "sw-d1", reason = "allow"))
  expect_false(.dairh_rt_card_clear(rt, "sw-d1"))
  expect_false(.dairh_rt_card_clear(rt, "no-such-card"))
  clr <- .rt_last(.rt_events(sd), "card_clear")
  expect_identical(clr$card_id, "sw-d1")
  expect_identical(clr$reason, "allow")
  expect_true(.dairh_rt_card_clear(rt, card$id))
  clr2 <- .rt_last(.rt_events(sd), "card_clear")
  expect_false("reason" %in% names(clr2))
  expect_length(.dairh_rt_st_pending_cards(rt$st), 0L)
  expect_length(.rt_events(sd), 5L)
})

# ---- approval gate through the real harness ------------------------------------------------------

test_that("approval gate via command queue: deny+note in one frame, allow, always, main stop", {
  iso <- .rt_isolate("gate")
  sd <- iso$session_dir
  dairh_config_set(confirm = "on", confirm_tools = "create_file,edit_file", confirm_timeout = 30)
  rt <- .dairh_rt_new(sd, client_factory = .rt_fake_client)
  .dairh_rt_session_new(rt)
  expect_true(isTRUE(rt$state$panel_session))
  expect_identical(rt$state$gate$mode, "cmd")
  expect_identical(rt$state$gate$dir, rt$gate_dir)
  expect_identical(rt$state$gate$tools, c("create_file", "edit_file"))
  expect_true(is.function(rt$state$gate$ask_fn))
  tools <- dairh_agent_tools(rt$cfg, state = rt$state)
  target <- file.path(dairh_base_dir(), sprintf("rt-gate-probe-%d.R", Sys.getpid()))
  target2 <- file.path(dairh_base_dir(), sprintf("rt-gate-probe2-%d.R", Sys.getpid()))
  on.exit(unlink(c(target, target2), force = TRUE), add = TRUE)
  n_show <- function() length(Filter(function(e) identical(e$type, "card_show") &&
      identical(e$kind, "approval"), .rt_events(sd)))

  # 1) deny + note arrive together; the tool is refused with the note attached
  # (dairh_agent_tools() returns harness-WRAPPED tools: calling them directly IS the real
  # invoke path -- hooks, gate, budget, trace; never wrap them in .dairh_tool_invoke again)
  rt$on_tick <- .rt_decide_at(sd, "deny", "please simplify")
  out <- tools$create_file(path = basename(target), content = "a <- 1\n")
  expect_true(startsWith(out, "FAIL: "))
  expect_true(grepl("please simplify", out, fixed = TRUE))
  expect_false(file.exists(target))
  ev <- .rt_events(sd)
  expect_identical(n_show(), 1L)
  ap <- Filter(function(e) identical(e$type, "card_show") && identical(e$kind, "approval"), ev)[[1L]]
  expect_identical(ap$payload$tool, "create_file")
  expect_identical(ap$payload$agent, "main")
  expect_identical(ap$payload$args$path, basename(target))
  expect_true(isTRUE(ap$payload$allow_always))
  expect_false(grepl("<[a-zA-Z!/]", .rt_json(ap), perl = TRUE))
  expect_identical(.rt_last(ev, "card_clear")$reason, "deny")
  te <- .rt_of_type(ev, "tool_event")
  expect_identical(vapply(te, function(e) e$status, ""), "running")
  expect_identical(rt$state$n_calls, 1L)

  # 2) allow: the tool runs, the note is prefixed to its result, terminal event ok
  rt$on_tick <- .rt_decide_at(sd, "allow", "looks good")
  out2 <- tools$create_file(path = basename(target), content = "a <- 1\n")
  expect_true(grepl("looks good", out2, fixed = TRUE))
  expect_true(grepl("OK: ", out2, fixed = TRUE))
  expect_false(startsWith(out2, "FAIL"))
  expect_true(file.exists(target))
  expect_identical(paste(readLines(target, warn = FALSE), collapse = "\n"), "a <- 1")
  expect_identical(n_show(), 2L)
  expect_identical(vapply(.rt_of_type(.rt_events(sd), "tool_event"), function(e) e$status, ""),
    c("running", "running", "ok"))

  # 3) always: tool goes onto the session allow list, no second card for it
  rt$on_tick <- .rt_decide_at(sd, "always")
  out3 <- tools$edit_file(path = basename(target), old_string = "a <- 1", new_string = "a <- 2")
  expect_true(startsWith(out3, "OK: "))
  expect_identical(rt$allow, "edit_file")
  out4 <- tools$edit_file(path = basename(target), old_string = "a <- 2", new_string = "a <- 3")
  expect_true(startsWith(out4, "OK: "))
  expect_identical(n_show(), 3L)
  expect_identical(.rt_last(.rt_events(sd), "card_clear")$reason, "always")

  # 4) main stop during the wait: interrupt bit set, tool vetoed, marker consumed
  rt$on_tick <- .rt_cmd_at(sd, list(type = "turn_cancel", scope = "main"))
  out5 <- tools$create_file(path = basename(target2), content = "b <- 1\n")
  expect_true(startsWith(out5, "FAIL: "))
  expect_false(file.exists(target2))
  expect_true(isTRUE(rt$state$interrupted))
  expect_false(file.exists(file.path(rt$gate_dir, "main.cancel")))
  expect_identical(.rt_last(.rt_events(sd), "card_clear")$reason, "cancel")
  expect_identical(.rt_last(.rt_events(sd), "notice")$level, "info")
  # afterwards every tool is vetoed at the entry checkpoint without asking
  out6 <- tools$read_file(path = "test-config.R", start_line = 1L, end_line = 5L)
  expect_true(startsWith(out6, "FAIL: "))
  expect_identical(n_show(), 4L)
  # 5) nobody answers -> timeout -> refused, card cleared (a new turn clears the stop bit)
  rt$state$interrupted <- FALSE
  rt$st$cancel_main <- FALSE
  rt$on_tick <- NULL
  rt$cfg$confirm_timeout <- 0.3
  rt$state$gate$timeout <- 0.3
  out7 <- tools$create_file(path = basename(target2), content = "b <- 1\n")
  expect_true(startsWith(out7, "FAIL: "))
  expect_identical(.rt_last(.rt_events(sd), "card_clear")$reason, "timeout")
  expect_length(.dairh_rt_st_pending_cards(rt$st), 0L)
})

# ---- board confirm (swarm rounds are not burned on deny) --------------------------------------------

test_that("board confirm via command queue: deny with note returns FAIL and burns no swarm round", {
  iso <- .rt_isolate("board")
  sd <- iso$session_dir
  rt <- .dairh_rt_new(sd, client_factory = .rt_fake_client)
  .dairh_rt_session_new(rt)
  rt$on_tick <- .rt_decide_at(sd, "deny", "simplify first", kind = "board")
  out <- .dairh_swarm_run("goal", list(list(name = "A", objective = "do a")), rt$cfg, rt$state)
  expect_true(startsWith(out, "FAIL: "))
  expect_true(grepl("simplify first", out, fixed = TRUE))
  expect_null(rt$state$swarm_rounds)
  ev <- .rt_events(sd)
  bc <- Filter(function(e) identical(e$type, "card_show") && identical(e$kind, "board"), ev)
  expect_length(bc, 1L)
  expect_identical(bc[[1L]]$payload$goal, "goal")
  expect_identical(bc[[1L]]$payload$round, 1L)
  expect_identical(bc[[1L]]$payload$max_rounds, as.integer(rt$cfg$swarm_max_rounds))
  expect_length(bc[[1L]]$payload$tasks, 1L)
  expect_identical(bc[[1L]]$payload$tasks[[1L]]$name, "A")
  expect_identical(.rt_last(ev, "card_clear")$reason, "deny")
  expect_false(grepl("<[a-zA-Z!/]", .rt_json(bc[[1L]]), perl = TRUE))
  # cancel on the board card = main stop (same contract as the old panel wait)
  rt$on_tick <- .rt_cmd_at(sd, list(type = "turn_cancel", scope = "main"))
  out2 <- .dairh_swarm_run("goal", list(list(name = "A", objective = "do a")), rt$cfg, rt$state)
  expect_true(startsWith(out2, "FAIL: "))
  expect_true(isTRUE(rt$state$interrupted))
  expect_null(rt$state$swarm_rounds)
  # timeout: no answer inside the window -> "timeout" without attributes
  # (the turn ended: stop bit cleared, like .dairh_rt_st_on_turn_end() does)
  rt$state$interrupted <- FALSE
  rt$st$cancel_main <- FALSE
  rt$on_tick <- NULL
  board <- .dairh_swarm_board_normalize(list(list(name = "B", objective = "x")))
  res <- .dairh_board_confirm_cmd(rt, rt$state, board, "g", timeout = 0.3)
  expect_identical(res, "timeout")
  expect_null(attributes(res))
  expect_false(file.exists(file.path(rt$gate_dir, "main.cancel")))
  expect_error(.dairh_board_confirm_cmd(NULL, rt$state, board, "g"), "rt")
})

# ---- all 15 commands through the controller -------------------------------------------------------

test_that("commands: mode/effort/settings/models/chat/changes/sessions/compact/insert/shutdown", {
  iso <- .rt_isolate("commands")
  sd <- iso$session_dir
  counter <- new.env(parent = emptyenv())
  counter$n <- 0L
  factory <- function(cfg) {
    counter$n <- counter$n + 1L
    .rt_fake_client(cfg)
  }
  rt <- .dairh_rt_new(sd, client_factory = factory)
  .dairh_rt_session_new(rt)
  expect_identical(counter$n, 1L)
  send <- function(cmd) {
    .dairh_runtime_send(sd, cmd)
    .dairh_rt_poll(rt)
  }
  inbox_empty <- function() expect_length(list.files(.dairh_rt_cmd_dir(sd), recursive = TRUE), 0L)

  # mode_set: hot switch through the same .dairh_set_mode() the panel uses
  send(list(type = "mode_set", mode = "plan"))
  expect_identical(rt$st$mode, "plan")
  expect_identical(rt$state$mode, "plan")
  expect_false(is.null(rt$client$tools$read_file))
  expect_null(rt$client$tools$create_file)
  expect_identical(.rt_last(.rt_events(sd), "snapshot")$mode, "plan")
  inbox_empty()

  # effort_set: persisted (restart-class), echoed in settings_data + snapshot
  send(list(type = "effort_set", effort = "high"))
  expect_identical(rt$st$effort, "high")
  expect_identical(dairh_config_get()$reasoning_effort, "high")
  sd_ev <- .rt_last(.rt_events(sd), "settings_data")
  expect_null(sd_ev$config$api_key)
  expect_false(isTRUE(sd_ev$config$api_key_set))
  expect_identical(sd_ev$notice$restart, "reasoning_effort")
  expect_length(sd_ev$notice$hot, 0L)
  expect_identical(.rt_last(.rt_events(sd), "snapshot")$effort, "high")

  # settings_save: hot/restart split, api_key never echoed back, secret never in events
  send(list(type = "settings_save", patch = list(max_steps = 5, model = "m2",
    api_key = "rt-secret-value-0001")))
  expect_equal(rt$cfg$max_steps, 5)
  expect_identical(rt$state$budget, 5L)
  expect_identical(rt$cfg$model, "m2")
  expect_identical(rt$cfg$api_key, "rt-secret-value-0001")
  sd2 <- .rt_last(.rt_events(sd), "settings_data")
  expect_null(sd2$config$api_key)
  expect_true(isTRUE(sd2$config$api_key_set))
  expect_true("max_steps" %in% as.character(unlist(sd2$notice$hot)))
  expect_true(all(c("model", "api_key") %in% as.character(unlist(sd2$notice$restart))))
  expect_identical(.rt_last(.rt_events(sd), "snapshot")$cfg_summary$max_steps, 5L)
  raw <- paste(readLines(.rt_events_file(sd), warn = FALSE, encoding = "UTF-8"), collapse = "\n")
  expect_false(grepl("rt-secret-value-0001", raw, fixed = TRUE))
  expect_true(any(grepl("ollama.local", names(sd2$presets))))
  expect_identical(.dairh_rt_cfg_public(list(api_key = "k", model = "m")),
    list(model = "m", api_key_set = TRUE))
  expect_identical(.dairh_rt_cfg_summary(list(api_key = "k", model = "m", bogus = 1)),
    list(model = "m", api_key_set = TRUE))

  # settings_get: public config + presets table
  send(list(type = "settings_get"))
  sd3 <- .rt_last(.rt_events(sd), "settings_data")
  expect_null(sd3$config$api_key)
  expect_true("ollama.local" %in% names(sd3$presets))
  expect_null(sd3$notice)

  # models_list against an unreachable gateway: empty list, no crash
  send(list(type = "models_list", provider = "ollama", base_url = "http://127.0.0.1:1/v1"))
  sd4 <- .rt_last(.rt_events(sd), "settings_data")
  expect_length(sd4$models, 0L)
  expect_identical(sd4$models_for$base_url, "http://127.0.0.1:1/v1")

  # chat_send on an idle controller arms a turn; the turn lands in the v2 store
  send(list(type = "chat_send", text = "hello runtime"))
  expect_identical(rt$st$status, "idle")
  expect_identical(rt$pending_start$text, "hello runtime")
  expect_identical(rt$pending_start$source, "input")
  n_before <- length(.rt_events(sd))
  .dairh_rt_turn_run(rt, rt$pending_start$text, source = rt$pending_start$source)
  rt$pending_start <- NULL
  expect_identical(.rt_types(.rt_events(sd))[(n_before + 1L):length(.rt_events(sd))],
    c("user_message", "turn_start", "delta", "turn_end", "changes_update"))
  expect_identical(rt$client$n_chat, 1L)
  expect_identical(rt$st$status, "idle")
  expect_false(is.null(rt$conv_id))
  cid <- rt$conv_id
  entries <- .dairh_store_read(cid, iso$store_root)
  expect_identical(vapply(entries, function(e) e$role, ""), c("user", "assistant"))
  expect_identical(entries[[1L]]$text, "hello runtime")
  expect_identical(entries[[2L]]$text, "echo: hello runtime")
  expect_length(rt$entries, 2L)
  expect_identical(.rt_last(.rt_events(sd), "changes_update")$count, 0L)

  # changes_get: the session ledger as structured entries
  .dairh_changes_record(rt$state$changes_file, list(tool = "create_file", path = "x.R",
    action = "create", adds = 1L, dels = 0L))
  send(list(type = "changes_get"))
  ch <- .rt_last(.rt_events(sd), "changes_update")
  expect_identical(ch$count, 1L)
  expect_length(ch$entries, 1L)
  expect_identical(ch$entries[[1L]]$tool, "create_file")

  # session_new / session_select / session_delete
  send(list(type = "session_new"))
  expect_null(rt$conv_id)
  expect_length(rt$client$get_turns(), 0L)
  expect_identical(counter$n, 2L)
  cl_ev <- .rt_last(.rt_events(sd), "conversations_list")
  expect_true(cid %in% vapply(cl_ev$items, function(i) i$id, ""))
  send(list(type = "session_select", conv_id = cid))
  expect_identical(rt$conv_id, cid)
  expect_length(rt$client$get_turns(), 2L)
  expect_length(rt$entries, 2L)
  send(list(type = "session_select", conv_id = "c_missing"))
  expect_identical(.rt_last(.rt_events(sd), "error")$code, "conv_not_found")
  expect_identical(rt$conv_id, cid)

  # compact: new conversation holds the summary, the old one is untouched
  rt$compact_fn <- function(client, cfg) {
    client$set_turns(list(
      ellmer::Turn(role = "user", contents = list(ellmer::ContentText("SUMMARY"))),
      ellmer::Turn(role = "assistant", contents = list(ellmer::ContentText("ok")))))
    list(ok = TRUE, n_old = 2L, summary = "SUMMARY")
  }
  send(list(type = "compact"))
  new_id <- rt$conv_id
  expect_false(identical(new_id, cid))
  new_title <- .dairh_store_meta_read(new_id, iso$store_root)$title
  expect_true(startsWith(new_title, "hello runtime"))
  expect_gt(nchar(new_title), nchar("hello runtime"))
  expect_length(.dairh_store_read(new_id, iso$store_root), 2L)
  expect_length(.dairh_store_read(cid, iso$store_root), 2L)
  expect_identical(.rt_last(.rt_events(sd), "snapshot")$conv_id, new_id)
  rt$st$status <- "busy"
  send(list(type = "compact"))
  expect_identical(.rt_last(.rt_events(sd), "error")$code, "busy")
  rt$st$status <- "idle"
  rt$compact_fn <- function(client, cfg) list(ok = FALSE, msg = "no gateway")
  send(list(type = "compact"))
  expect_identical(.rt_last(.rt_events(sd), "notice")$level, "warn")

  # session_delete: only that conversation goes; the current one is kept
  send(list(type = "session_delete", conv_id = cid))
  expect_false(.dairh_store_exists(cid, iso$store_root))
  expect_true(.dairh_store_exists(new_id, iso$store_root))
  expect_identical(rt$conv_id, new_id)
  send(list(type = "session_delete", conv_id = cid))
  expect_identical(.rt_last(.rt_events(sd), "error")$code, "conv_not_found")
  # deleting the current conversation starts a fresh session
  send(list(type = "session_delete", conv_id = new_id))
  expect_false(.dairh_store_exists(new_id, iso$store_root))
  expect_null(rt$conv_id)
  expect_identical(counter$n, 4L)

  # chat_insert on an idle controller starts at once (source = interject); quick_task flag
  send(list(type = "chat_insert", text = "while idle"))
  expect_identical(rt$pending_start$source, "interject")
  .dairh_rt_turn_run(rt, rt$pending_start$text, source = rt$pending_start$source)
  rt$pending_start <- NULL
  ums <- .rt_of_type(.rt_events(sd), "user_message")
  expect_identical(ums[[length(ums)]]$source, "interject")
  send(list(type = "chat_send", text = "q", quick_task = TRUE))
  expect_identical(rt$pending_start$source, "quick_task")
  send(list(type = "chat_send", text = "   "))
  expect_identical(.rt_last(.rt_events(sd), "error")$code, "invalid_command")

  # shutdown arms the exit; no commands left behind
  expect_null(rt$exit)
  send(list(type = "shutdown"))
  expect_identical(rt$exit, "shutdown")
  expect_identical(.rt_last(.rt_events(sd), "notice")$level, "info")
  inbox_empty()
})

# ---- DAG scheduler (shared logic) ------------------------------------------------------------------

test_that("swarm scheduler: layered topological order, cycle detection, overlap, ready set, payloads", {
  board <- .dairh_swarm_board_normalize(list(
    list(name = "A", objective = "a"),
    list(name = "B", objective = "b", depends_on = "A"),
    list(name = "C", objective = "c", depends_on = "B"),
    list(name = "D", objective = "d", depends_on = "A")))
  chk <- .dairh_swarm_board_check(board)
  expect_null(chk$error)
  expect_identical(chk$deps, list(integer(0), 1L, 2L, 1L))
  expect_identical(.dairh_dag_layers(chk$deps), list(c(1L), c(2L, 4L), c(3L)))
  expect_identical(.dairh_dag_layers(list()), list())
  expect_identical(.dairh_dag_layers(list(integer(0), integer(0))), list(c(1L, 2L)))
  expect_null(.dairh_dag_layers(list(2L, 1L)))
  expect_null(.dairh_dag_layers(list(2L, 3L, 1L)))
  expect_null(.dairh_dag_layers(list(1L)))
  cyc <- .dairh_swarm_board_normalize(list(
    list(name = "A", objective = "a", depends_on = "B"),
    list(name = "B", objective = "b", depends_on = "A")))
  expect_false(is.null(.dairh_swarm_board_check(cyc)$error))
  expect_false(is.null(.dairh_swarm_board_check(
    list(list(name = "A", objective = "a"), list(name = "A", objective = "b")))$error))
  expect_false(is.null(.dairh_swarm_board_check(
    list(list(name = "A", objective = "a", depends_on = "Z")))$error))
  expect_identical(.dairh_swarm_board_check(list()), list(error = NULL, deps = list()))
  # ready set: an index runs once all its dependencies have reports; NULL deps = at once
  expect_identical(.dairh_swarm_ready(c(2L, 3L, 4L), chk$deps, c(TRUE, FALSE, FALSE, FALSE)),
    c(TRUE, FALSE, TRUE))
  expect_identical(.dairh_swarm_ready(c(3L), chk$deps, c(TRUE, TRUE, FALSE, TRUE)), TRUE)
  expect_identical(.dairh_swarm_ready(c(3L), chk$deps, c(TRUE, FALSE, FALSE, TRUE)), FALSE)
  expect_identical(.dairh_swarm_ready(integer(0), chk$deps, logical(4)), logical(0))
  expect_identical(.dairh_swarm_ready(1L, list(NULL), logical(1)), TRUE)
  expect_identical(.dairh_swarm_ready(1L, list(1L), FALSE), FALSE)
  expect_identical(.dairh_swarm_schedule(1L, 3L, 4L), 3L)
  expect_identical(.dairh_swarm_schedule(4L, 3L, 4L), 0L)
  expect_identical(.dairh_swarm_schedule(2L, 1L, 4L), 1L)
  expect_identical(.dairh_swarm_schedule(0L, 0L, 4L), 0L)
  # file overlap list
  ov <- .dairh_swarm_board_normalize(list(
    list(name = "A", objective = "a", files = "R/x.R"),
    list(name = "B", objective = "b", files = c("R/x.R", "R/y.R")),
    list(name = "C", objective = "c", files = "R/y.R")))
  overlap <- .dairh_swarm_files_overlap(ov)
  expect_length(overlap, 2L)
  expect_true(any(grepl("R/x.R", overlap, fixed = TRUE)))
  expect_true(any(grepl("R/y.R", overlap, fixed = TRUE)))
  expect_length(.dairh_swarm_files_overlap(.dairh_swarm_board_normalize(list(
    list(name = "A", objective = "a", files = "R/x.R"),
    list(name = "B", objective = "b", files = "R/y.R")))), 0L)
  # board / progress payloads are plain data (no card HTML is ever assembled on the R side)
  pl <- .dairh_board_payload(ov, "goal", overlap, round_label = "r", round = 2L,
    max_rounds = 3L, timeout_s = 60)
  expect_identical(pl$round, 2L)
  expect_identical(pl$max_rounds, 3L)
  expect_identical(pl$timeout_s, 60)
  expect_length(pl$tasks, 3L)
  expect_length(pl$overlap, 2L)
  expect_identical(pl$tasks[[2L]]$files, c("R/x.R", "R/y.R"))
  expect_false(grepl("<[a-zA-Z!/]", .rt_json(pl), perl = TRUE))
  pg <- .dairh_swarm_progress_payload("d1", list(
    list(id = "d1-1", report = list(status = "done", budget_used = 3L, budget = 8L, duration_s = 1.5),
      progress_file = NULL, proc = NULL),
    list(id = "d1-2", report = NULL, progress_file = NULL, proc = list(is_alive = function() TRUE)),
    list(id = "d1-3", report = NULL, progress_file = NULL, proc = NULL),
    list(id = "d1-4", report = NULL, progress_file = NULL,
      proc = list(is_alive = function() FALSE))))
  expect_identical(vapply(pg$tasks, function(t) t$status, ""), c("done", "running", "queued", "queued"))
  expect_identical(pg$n_total, 4L)
  expect_identical(pg$n_done, 1L)
  expect_identical(pg$tasks[[1L]]$n_calls, 3L)
  expect_identical(pg$tasks[[2L]]$index, "2")
  # sub-agent approval request files: plain-text detail, no HTML
  gd <- withr::local_tempdir(pattern = "dairh-gate-")
  id <- .dairh_cmd_gate_request(gd, "create_file", agent = "sub",
    args = list(path = "x.R", content = "a <- 1\nb <- 2"), timeout = 5)
  expect_match(id, "^g[0-9]+-[0-9a-f]{16}$")
  req <- jsonlite::fromJSON(file.path(gd, paste0(id, ".request.json")), simplifyVector = FALSE)
  expect_identical(req$tool, "create_file")
  expect_identical(req$agent, "sub")
  expect_identical(req$detail, "")
  expect_true(length(req$detail_text) >= 2L)
  expect_false(grepl("<[a-zA-Z!/]", paste(unlist(req$detail_text), collapse = "\n"), perl = TRUE))
  # a bare writer writes .note BEFORE .decision; the child sees both in one read
  .dairh_store_atomic_write(file.path(gd, paste0(id, ".note")), "use base R")
  .dairh_gate_decide(gd, id, "deny")
  dec <- .dairh_cmd_wait_decision(gd, id, timeout = 1)
  expect_identical(as.character(dec), "deny")
  expect_identical(attr(dec, "note"), "use base R")
  expect_null(attr(dec, "main_interrupted"))
  expect_length(list.files(gd), 0L)
  # timeout cleans up the request too
  id2 <- .dairh_cmd_gate_request(gd, "edit_file", args = list(path = "y.R", old_string = "a", new_string = "b"))
  dec2 <- .dairh_cmd_wait_decision(gd, id2, timeout = 0.2, poll = 0.05)
  expect_identical(as.character(dec2), "timeout")
  expect_null(attr(dec2, "note"))
  expect_length(list.files(gd), 0L)
  # main stop propagates to a waiting child as deny + main_interrupted
  id3 <- .dairh_cmd_gate_request(gd, "run_r_code", args = list(code = "stopifnot(TRUE)"))
  .dairh_store_atomic_write(file.path(gd, "main.cancel"), "1")
  dec3 <- .dairh_cmd_wait_decision(gd, id3, timeout = 1)
  expect_identical(as.character(dec3), "deny")
  expect_true(isTRUE(attr(dec3, "main_interrupted")))
  expect_false(file.exists(file.path(gd, "main.cancel")))
  expect_length(list.files(gd), 0L)
})

# ---- swarm wait loop through the command queue ----------------------------------------------------

.rt_sub <- function(id, deps = integer(0)) {
  list(id = id, tb = list(id = id), changes_file = "", progress_file = NULL,
    deps = deps, proc = NULL, report = NULL)
}

# Launch stub + tick hook: a launched sub stays alive until the next tick writes its report
# (reports_at_tick = FALSE keeps them running, for cancel / wall-clock scenarios).
.rt_stub_launch <- function(rt, handoff, reports = TRUE) {
  rt$launched <- character(0)
  rt$launch_tick <- list()
  rt$procs <- list()
  rt$launch_fn <- function(sub, cfg, state, handoff_dir) {
    rt$launched <- c(rt$launched, sub$id)
    rt$launch_tick[[sub$id]] <- rt$tick
    p <- new.env(parent = emptyenv())
    p$alive <- TRUE
    p$id <- sub$id
    p$is_alive <- function() p$alive
    p$kill <- function() {
      p$alive <- FALSE
      TRUE
    }
    rt$procs[[sub$id]] <- p
    p
  }
  rt$on_tick <- function(rt) {
    if (!reports) return(invisible(NULL))
    for (id in rt$launched) {
      if (!file.exists(file.path(handoff, paste0(id, ".report.json")))) {
        rt$procs[[id]]$alive <- FALSE
        .dairh_handoff_write(handoff, "report", id, .dairh_report_new(id, "done",
          findings = paste("ok", id), budget_used = 2L, budget = 8L, duration_s = 0.4))
      }
    }
    invisible(NULL)
  }
  invisible(NULL)
}

test_that("swarm wait via command queue: dependency order, progress card, reports collected", {
  iso <- .rt_isolate("swarm")
  sd <- iso$session_dir
  rt <- .dairh_rt_new(sd, client_factory = .rt_fake_client)
  .dairh_rt_session_new(rt)
  handoff <- file.path(rt$session_dir, "handoff")
  .rt_stub_launch(rt, handoff)
  subs <- list(.rt_sub("d1-1"), .rt_sub("d1-2", 1L), .rt_sub("d1-3", 2L), .rt_sub("d1-4"))
  out <- .dairh_swarm_wait_cmd(rt$state, subs, 2L, 600, handoff, "d1", cfg = rt$cfg, rt = rt)
  # roots first (slot-limited), a dependent only after its upstream reported
  expect_identical(rt$launched, c("d1-1", "d1-4", "d1-2", "d1-3"))
  expect_gt(rt$launch_tick[["d1-2"]], rt$launch_tick[["d1-1"]])
  expect_gt(rt$launch_tick[["d1-3"]], rt$launch_tick[["d1-2"]])
  expect_true(all(vapply(out, function(s) !is.null(s$report) && identical(s$report$status, "done"), TRUE)))
  expect_false(isTRUE(attr(out, "dairh_cancelled")))
  expect_false(isTRUE(attr(out, "dairh_main_cancelled")))
  expect_false(isTRUE(attr(out, "dairh_wall_hit")))
  expect_length(ls(.dairh_swarm_live_env()), 0L)
  ev <- .rt_events(sd)
  shows <- Filter(function(e) identical(e$type, "card_show") &&
      identical(e$kind, "swarm_progress"), ev)
  expect_length(shows, 1L)
  expect_identical(shows[[1L]]$card_id, "swarm-d1")
  expect_identical(shows[[1L]]$payload$delegation_id, "d1")
  expect_identical(shows[[1L]]$payload$n_total, 4L)
  expect_true(length(.rt_of_type(ev, "card_update")) >= 2L)
  updates <- .rt_of_type(ev, "card_update")
  n_done <- vapply(updates, function(e) as.integer(e$payload$n_done), 1L)
  expect_true(any(n_done >= 3L))
  expect_identical(n_done, sort(n_done))
  expect_false(grepl("<[a-zA-Z!/]", .rt_json(updates[[length(updates)]]), perl = TRUE))
  clr <- Filter(function(e) identical(e$type, "card_clear") && identical(e$card_id, "swarm-d1"), ev)
  expect_length(clr, 1L)
  expect_identical(clr[[1L]]$reason, "done")
  expect_length(.dairh_rt_st_pending_cards(rt$st), 0L)
  expect_false(file.exists(file.path(rt$gate_dir, "d1.cancel")))
})

test_that("swarm wait via command queue: turn_cancel scopes and the wall clock stop the delegation", {
  iso <- .rt_isolate("swarm-cancel")
  sd <- iso$session_dir
  rt <- .dairh_rt_new(sd, client_factory = .rt_fake_client)
  .dairh_rt_session_new(rt)
  handoff <- file.path(rt$session_dir, "handoff")
  .rt_stub_launch(rt, handoff, reports = FALSE)
  # scope = swarm: kills the children, flagged as a delegation-level cancel
  rt$on_tick <- .rt_cmd_at(sd, list(type = "turn_cancel", scope = "swarm", delegation_id = "d2"))
  out <- .dairh_swarm_wait_cmd(rt$state, list(.rt_sub("d2-1"), .rt_sub("d2-2")), 2L, 20,
    handoff, "d2", cfg = rt$cfg, rt = rt)
  expect_true(isTRUE(attr(out, "dairh_cancelled")))
  expect_false(isTRUE(attr(out, "dairh_main_cancelled")))
  expect_true(all(vapply(out, function(s) is.null(s$report), TRUE)))
  expect_false(rt$procs[["d2-1"]]$alive)
  expect_false(rt$procs[["d2-2"]]$alive)
  expect_false(file.exists(file.path(rt$gate_dir, "d2.cancel")))
  expect_identical(.rt_last(.rt_events(sd), "card_clear")$reason, "cancelled")
  expect_length(ls(.dairh_swarm_live_env()), 0L)
  # scope = main: both flags, marker file consumed by the loop; the next turn clears the bit
  rt$on_tick <- .rt_cmd_at(sd, list(type = "turn_cancel", scope = "main"))
  out2 <- .dairh_swarm_wait_cmd(rt$state, list(.rt_sub("d3-1")), 1L, 20, handoff, "d3",
    cfg = rt$cfg, rt = rt)
  expect_true(isTRUE(attr(out2, "dairh_cancelled")))
  expect_true(isTRUE(attr(out2, "dairh_main_cancelled")))
  expect_false(rt$procs[["d3-1"]]$alive)
  # the main stop marker outlives the delegation (every later tool in this turn is
  # vetoed until the turn ends); here the test plays the turn end
  expect_true(file.exists(file.path(rt$gate_dir, "main.cancel")))
  rt$st$cancel_main <- FALSE
  unlink(file.path(rt$gate_dir, "main.cancel"), force = TRUE)
  # legacy side channel (marker file written by another host while the loop runs)
  rt$on_tick <- .rt_at_tick(function() .dairh_rt_cancel_mark(sd, "swarm", "d4"))
  out3 <- .dairh_swarm_wait_cmd(rt$state, list(.rt_sub("d4-1")), 1L, 20, handoff, "d4",
    cfg = rt$cfg, rt = rt)
  expect_true(isTRUE(attr(out3, "dairh_cancelled")))
  expect_false(isTRUE(attr(out3, "dairh_main_cancelled")))
  expect_false(file.exists(file.path(rt$gate_dir, "d4.cancel")))
  expect_false(.dairh_rt_cancel_mark(sd, "swarm", ""))
  # wall clock
  rt$on_tick <- NULL
  out4 <- .dairh_swarm_wait_cmd(rt$state, list(.rt_sub("d5-1")), 1L, 0.3, handoff, "d5",
    cfg = rt$cfg, rt = rt)
  expect_true(isTRUE(attr(out4, "dairh_wall_hit")))
  expect_false(isTRUE(attr(out4, "dairh_cancelled")))
  expect_false(rt$procs[["d5-1"]]$alive)
  expect_error(.dairh_swarm_wait_cmd(rt$state, list(.rt_sub("d6-1")), 1L, 600, handoff, "d6",
    cfg = rt$cfg, rt = NULL), "rt")
})

# ---- in-process worker main loop -------------------------------------------------------------------

test_that("worker main in-process: chat_send -> turn -> shutdown; store written; lock released", {
  iso <- .rt_isolate("worker")
  sd <- iso$session_dir
  send_at <- function(rt) {
    if (identical(rt$tick, 1L)) .dairh_runtime_send(sd, list(type = "chat_send", text = "hello worker"))
    if (rt$tick >= 8L) .dairh_runtime_send(sd, list(type = "shutdown"))
    invisible(NULL)
  }
  factory <- function(cfg) {
    cl <- .rt_fake_client(cfg)
    .dairh_harness_env$rt$on_tick <- send_at
    cl
  }
  out <- .dairh_runtime_worker_main(sd, client_factory = factory, poll = 0.01,
    idle_timeout_s = 3, max_ticks = 500L)
  expect_identical(out, "shutdown")
  lock <- .dairh_rt_lock_path(sd)
  expect_false(file.exists(lock))
  expect_null(.dairh_harness_env$hooks$pre_tool$dairh_rt)
  ev <- .rt_events(sd)
  types <- .rt_types(ev)
  expect_true(all(c("snapshot", "user_message", "turn_start", "delta", "turn_end", "notice") %in% types))
  expect_identical(types[length(types)], "notice")
  expect_identical(vapply(ev, function(e) as.integer(e$seq), 1L), seq_along(ev))
  expect_identical(anyDuplicated(types[types %in% "turn_start"]), 0L)
  expect_identical(.rt_last(ev, "turn_end")$stopped, FALSE)
  convs <- .dairh_store_list(iso$store_root)
  expect_identical(nrow(convs), 1L)
  entries <- .dairh_store_read(convs$id[[1L]], iso$store_root)
  expect_identical(vapply(entries, function(e) e$role, ""), c("user", "assistant"))
  expect_identical(entries[[1L]]$text, "hello worker")
  expect_identical(entries[[2L]]$text, "echo: hello worker")
  expect_identical(convs$title, "hello worker")
  rt <- .dairh_harness_env$rt
  expect_false(is.null(rt$conv_id))
  expect_false(file.exists(file.path(sd, "commands", "processing", "x")))
  expect_length(list.files(.dairh_rt_cmd_dir(sd), recursive = TRUE), 0L)
  # idle timeout is a clean exit too, and seq keeps counting on the same session dir
  n1 <- length(ev)
  out2 <- .dairh_runtime_worker_main(sd, client_factory = .rt_fake_client, poll = 0.01,
    idle_timeout_s = 0.3, max_ticks = 2000L)
  expect_identical(out2, "idle_timeout")
  expect_false(file.exists(lock))
  ev2 <- .rt_events(sd)
  expect_gt(length(ev2), n1)
  expect_identical(as.integer(ev2[[n1 + 1L]]$seq), n1 + 1L)
  expect_identical(.rt_types(ev2)[length(ev2)], "notice")
})

test_that("chat_insert while busy is injected at the next tool boundary with a user_message echo", {
  iso <- .rt_isolate("interject")
  sd <- iso$session_dir
  rt <- .dairh_rt_new(sd, client_factory = .rt_fake_client)
  .dairh_rt_session_new(rt)
  tools <- dairh_agent_tools(rt$cfg, state = rt$state)
  rt$st$status <- "busy"
  .dairh_runtime_send(sd, list(type = "chat_insert", text = "use base R only"))
  .dairh_rt_poll(rt)
  expect_identical(rt$st$queue, "use base R only")
  expect_null(rt$pending_start)
  ev <- .rt_events(sd)
  expect_identical(.rt_types(ev)[length(ev)], "queued_update")
  expect_identical(.rt_last(ev, "queued_update")$items, list("use base R only"))
  # the tool entry is the checkpoint: command consumed, interjection attached to the result
  # (wrapped tools are called directly -- that IS the harness invoke path)
  out <- tools$read_file(path = file.path(dairh_base_dir(), "test-config.R"),
    start_line = 1L, end_line = 12L)
  expect_true(grepl("use base R only", out, fixed = TRUE))
  expect_true(grepl("daiRH.config_path", out, fixed = TRUE))
  expect_null(rt$state$interject)
  expect_length(rt$st$queue, 0L)
  ev <- .rt_events(sd)
  um <- .rt_of_type(ev, "user_message")
  expect_length(um, 1L)
  expect_identical(um[[1L]]$source, "interject")
  expect_identical(um[[1L]]$text, "use base R only")
  expect_match(um[[1L]]$msg_id, "^m[0-9]+-[0-9a-f]{12}$")
  expect_match(as.character(um[[1L]]$ts), .rt_iso)
  expect_length(.rt_last(ev, "queued_update")$items, 0L)
  te <- .rt_of_type(ev, "tool_event")
  expect_identical(vapply(te, function(e) e$status, ""), c("running", "ok"))
  expect_identical(te[[1L]]$tool, "read_file")
  expect_true(startsWith(te[[1L]]$call_id, "read_file-"))
  expect_identical(te[[2L]]$call_id, te[[1L]]$call_id)
  expect_true(is.numeric(te[[2L]]$duration_s))
  # busy: a normal chat_send queues and only starts when the turn ends
  .dairh_runtime_send(sd, list(type = "chat_send", text = "second"))
  .dairh_rt_poll(rt)
  expect_null(rt$pending_start)
  expect_identical(rt$st$queue, "second")
  rt$st$status <- "idle"
  # empty text never reaches the queue
  .dairh_runtime_send(sd, list(type = "chat_insert", text = "  "))
  .dairh_rt_poll(rt)
  expect_identical(.rt_last(.rt_events(sd), "error")$code, "invalid_command")
  expect_identical(rt$st$queue, "second")
})

# ---- observability log -------------------------------------------------------------------------------

test_that(".dairh_log: silent by default, gated by DAIRH_DEBUG=1 or option, secrets scrubbed", {
  expect_length(.rt_capture_stderr(.dairh_log("tag", "hidden")), 0L)
  withr::local_options(daiRH.debug = TRUE)
  out <- .rt_capture_stderr(.dairh_log("tag", paste(
    "api_key=sk-abc123456789 token=deadbeefdeadbeef Authorization: Bearer xyz.abc",
    "secret: 'hunter2' panel_token=\"pt-99001122\" plain text")))
  expect_length(out, 1L)
  expect_match(out, "^\\[daiRH:tag\\] [0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}\\.[0-9]{3} ")
  expect_false(grepl("sk-abc123456789|deadbeef|xyz[.]abc|hunter2|pt-99001122", out))
  expect_true(grepl("<redacted>", out, fixed = TRUE))
  expect_true(grepl("plain text", out, fixed = TRUE))
  expect_length(.rt_capture_stderr(.dairh_log(NULL, NULL)), 1L)
  expect_match(.rt_capture_stderr(.dairh_log(NULL, NULL)), "^\\[daiRH:general\\] ")
  # the error helper logs the message, then returns the fallback
  err <- tryCatch(stop("boom"), error = function(e) e)
  expect_null(.dairh_log_error("store", err))
  expect_false(.dairh_log_error("store", err, fallback = FALSE))
  expect_true(any(grepl("ERROR: boom", .rt_capture_stderr(.dairh_log_error("store", err)), fixed = TRUE)))
  # option off -> env var gate
  withr::local_options(daiRH.debug = NULL)
  expect_length(.rt_capture_stderr(.dairh_log("tag", "x")), 0L)
  withr::local_envvar(DAIRH_DEBUG = "1")
  expect_length(.rt_capture_stderr(.dairh_log("tag", "x")), 1L)
  # core paths log under debug: command consumption, archive write, worker exit
  iso <- .rt_isolate("debug")
  sd <- iso$session_dir
  withr::local_envvar(DAIRH_DEBUG = "1")
  rt <- .dairh_rt_new(sd, client_factory = .rt_fake_client, install_hooks = FALSE)
  .dairh_runtime_send(sd, list(type = "shutdown"))
  lines <- .rt_capture_stderr({
    .dairh_rt_poll(rt)
    .dairh_store_atomic_write(file.path(sd, "probe.json"), "{}")
    .dairh_rt_lock_acquire(sd)
    .dairh_rt_lock_release(sd)
  })
  txt <- paste(lines, collapse = "\n")
  expect_true(grepl("[daiRH:cmd] ", txt, fixed = TRUE))
  expect_true(grepl("consume shutdown", txt, fixed = TRUE))
  expect_true(grepl("\\[daiRH:store\\] .*atomic write probe\\.json", txt))
  expect_true(grepl("\\[daiRH:runtime\\] .*lock acquired", txt))
  expect_true(grepl("\\[daiRH:runtime\\] .*lock released", txt))
  # a failing store write is logged with its real error before FAIL is raised
  expect_error(.rt_capture_stderr(
    .dairh_store_atomic_write(file.path(sd, "events.jsonl", "x"), "{}")), "events.jsonl")
})

# ---- presets externalized ----------------------------------------------------------------------------

test_that("presets: inst/presets.json is the loaded table, builtin fallback keeps the API intact", {
  path <- .dairh_presets_path()
  expect_true(file.exists(path))
  expect_identical(basename(path), "presets.json")
  from_file <- .dairh_presets_load(path)
  expect_identical(names(from_file), names(DAI_LLM_PRESETS))
  expect_identical(from_file[["ollama.local"]], .dairh_presets_fallback[["ollama.local"]])
  expect_null(from_file[["ollama.local"]]$models)
  # hard rule: no key-shaped values or private addresses in the shipped table
  flat <- paste(unlist(from_file), collapse = " ")
  expect_false(grepl("sk-[A-Za-z0-9]|api_key|Bearer", flat, perl = TRUE))
  urls <- vapply(from_file, function(p) p$base_url, "")
  expect_false(any(grepl("192[.]168[.]|(^|[^0-9])10[.][0-9]+[.]|172[.](1[6-9]|2[0-9]|3[01])[.]|[.]local(hood)?[/:]", urls, perl = TRUE)))
  expect_true(all(grepl("^https?://", urls)))
  # missing / corrupt / empty files fall back to the builtin table (never NULL, never an error)
  expect_identical(names(.dairh_presets_load(file.path(tempdir(), "nope.json"))), "ollama.local")
  bad <- tempfile(fileext = ".json")
  writeLines("{not json", bad)
  expect_identical(.dairh_presets_load(bad), .dairh_presets_fallback)
  writeLines('{"schema":1,"presets":{}}', bad)
  expect_identical(.dairh_presets_load(bad), .dairh_presets_fallback)
  writeLines('{"schema":1,"presets":{"bad":{"provider":"openai_compatible"}}}', bad)
  expect_identical(.dairh_presets_load(bad), .dairh_presets_fallback)
  # invalid entries dropped, ollama.local re-added first, bare object form accepted
  writeLines(paste0('{"x.y":{"provider":"openai_compatible","base_url":"https://example.com",',
    '"model":"m","models":["m","m2"]},"bad":{"provider":"openai_compatible"}}'), bad)
  got <- .dairh_presets_load(bad)
  expect_identical(names(got), c("ollama.local", "x.y"))
  expect_identical(got[["x.y"]], list(provider = "openai_compatible",
    base_url = "https://example.com", model = "m", models = c("m", "m2")))
  # refresh swaps the table in place: the namespace binding is an active binding
  # (namespaces are sealed after .onLoad, a plain assign there would be swallowed).
  # Tests read it as daiRH:::DAI_LLM_PRESETS -- an unqualified name resolves to the
  # static copy pkgload exported into the attached package environment.
  live <- function() daiRH:::DAI_LLM_PRESETS
  expect_true(bindingIsActive("DAI_LLM_PRESETS", asNamespace("daiRH")))
  expect_identical(names(live()), names(from_file))
  withr::defer(.dairh_presets_refresh())
  .dairh_presets_refresh(bad)
  expect_identical(names(live()), c("ollama.local", "x.y"))
  expect_identical(.dairh_preset_get("x.y")$model, "m")
  expect_null(.dairh_preset_get("nope"))
  expect_null(.dairh_preset_get(NULL))
  .dairh_presets_refresh()
  expect_identical(names(live()), names(from_file))
  # option override of the table location
  withr::local_options(daiRH.presets_path = bad)
  expect_identical(.dairh_presets_path(), bad)
  .dairh_presets_refresh()
  expect_identical(names(live()), c("ollama.local", "x.y"))
  withr::local_options(daiRH.presets_path = NULL)
  .dairh_presets_refresh()
  expect_identical(names(live()), names(from_file))
})

# ---- real callr child (skips when the installed daiRH predates the runtime) --------------------------

test_that("real callr worker: holds runtime.lock while alive, shutdown releases it", {
  skip_on_cran()
  skip_if_not_installed("callr")
  iso <- .rt_isolate("callr")
  sd <- iso$session_dir
  .dairh_runtime_start(sd, config_path = iso$config_path, idle_timeout_s = 120, poll = 0.05)
  on.exit(.dairh_runtime_stop(sd, timeout_s = 5), add = TRUE)
  unavailable <- function(ev) {
    any(vapply(ev, function(e) identical(e$type, "error") &&
        identical(e$code, "runtime_unavailable"), logical(1)))
  }
  ev <- .rt_wait_events(sd, function(ev) {
    unavailable(ev) || length(.rt_of_type(ev, "snapshot")) > 0L
  }, timeout = 120)
  if (unavailable(ev)) {
    skip("installed daiRH predates the runtime worker (reinstall to run the child end-to-end)")
  }
  expect_true(.dairh_runtime_alive())
  expect_true(file.exists(.dairh_rt_lock_path(sd)))
  expect_false(.dairh_rt_lock_acquire(sd))
  expect_identical(.dairh_ws_env$runtime$session_dir, normalizePath(sd, winslash = "/"))
  .dairh_runtime_send(sd, list(type = "shutdown"))
  t0 <- Sys.time()
  while (.dairh_runtime_alive() && as.numeric(difftime(Sys.time(), t0, units = "secs")) < 30) {
    Sys.sleep(0.1)
  }
  expect_false(.dairh_runtime_alive())
  expect_false(file.exists(.dairh_rt_lock_path(sd)))
  .dairh_runtime_stop(sd, timeout_s = 5)   # idempotent: handle cleared, stale lock swept
  expect_null(.dairh_ws_env$runtime)
  ev <- .rt_events(sd)
  seqs <- vapply(ev, function(e) as.integer(e$seq), 1L)
  expect_false(anyDuplicated(seqs))
  expect_identical(seqs, seq_along(seqs))
  expect_true(all(grepl(.rt_iso, vapply(ev, function(e) as.character(e$ts), ""))))
  expect_identical(.rt_types(ev)[length(ev)], "notice")
})
