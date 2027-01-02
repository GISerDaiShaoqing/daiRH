# 0.15 open conversation store (conversations-v2) tests
# ASCII-only; Chinese via \uXXXX escapes where unavoidable (none needed here)

# helpers (dot-prefixed so test_that() can see them)

# withr rule: local_* inside a helper binds to the HELPER's frame unless the caller's frame
# is forwarded through `.local_envir` (withr 3.x spelling); otherwise the option is restored
# as soon as the helper returns and .dairh_store_dir() falls back to the real user data dir.
.s2_root <- function(tag, .local_envir = parent.frame()) {
  d <- file.path(withr::local_tempdir(.local_envir = .local_envir),
    paste0("conversations-v2-", tag))
  withr::local_options(daiRH.conversations_v2_dir = d, .local_envir = .local_envir)
  d
}

.s2_png <- function(dir, seed = 1) {
  dir.create(dir, recursive = TRUE, showWarnings = FALSE)
  p <- file.path(dir, sprintf("p%d.png", seed))
  grDevices::png(p, width = 200, height = 140)
  graphics::plot(stats::runif(60))
  grDevices::dev.off()
  p
}

# byte-exact snapshot of a tree: path, size, mtime, md5
.s2_snapshot <- function(dir) {
  fs <- list.files(dir, recursive = TRUE, full.names = TRUE, all.files = TRUE)
  if (!length(fs)) {
    return(data.frame(path = character(0), size = numeric(0), mtime = numeric(0),
      md5 = character(0), stringsAsFactors = FALSE))
  }
  info <- file.info(fs)
  data.frame(path = gsub("\\\\", "/", fs), size = info$size,
    mtime = as.numeric(info$mtime), md5 = as.character(tools::md5sum(fs)),
    stringsAsFactors = FALSE)
}

.s2_fake_client <- function() {
  cl <- new.env(parent = emptyenv())
  cl$turns <- list()
  cl$get_turns <- function() cl$turns
  cl$set_turns <- function(turns) {
    cl$turns <- turns
    invisible(turns)
  }
  cl
}

# a real recorded line the way shinychat stores it (ellmer's own recorder)
.s2_legacy_line <- function(turn, seq) {
  as.character(jsonlite::toJSON(list(seq = seq,
    data = jsonlite::serializeJSON(ellmer::contents_record(turn))),
    auto_unbox = TRUE, null = "null"))
}

test_that("v2 store: create / meta update / append / read roundtrip", {
  root <- .s2_root("basic")
  expect_false(.dairh_store_exists("c1", root))
  meta <- .dairh_store_create("c1", title = "hello", provider = "ollama", model = "m", root = root)
  expect_identical(meta$id, "c1")
  expect_identical(meta$title, "hello")
  expect_identical(meta$schema, 1L)
  expect_identical(sort(list.files(file.path(root, "c1"))), c("attachments", "meta.json"))
  expect_true(.dairh_store_exists("c1", root))
  # exists -> refused (no overwrite)
  expect_false(.dairh_store_create("c1", title = "other", root = root))
  expect_identical(.dairh_store_meta_read("c1", root)$title, "hello")
  # meta update: whitelisted keys only, updated_at refreshed
  upd <- .dairh_store_meta_update("c1", list(title = "renamed", tokens_in = 7, bogus = 1), root = root)
  expect_identical(upd$title, "renamed")
  expect_identical(upd$tokens_in, 7)
  expect_null(upd$bogus)
  expect_identical(names(upd), c("id", "title", "created_at", "updated_at", "provider",
    "model", "tokens_in", "tokens_out", "schema"))
  expect_true(upd$updated_at >= upd$created_at)
  # auto id
  auto <- .dairh_store_create(title = "auto", root = root)
  expect_match(auto$id, "^c[0-9]{8}T[0-9]{6}-[0-9a-f]{12}$")
  # append + read
  e1 <- .dairh_store_append("c1", .dairh_store_entry_new("user", "hi there"), root = root)
  e2 <- .dairh_store_append("c1", .dairh_store_entry_new("assistant", "hello!",
    thinking = "hmm", tool_calls = list(list(id = "c1", name = "read_file",
      arguments = list(path = "x.R")))), root = root)
  e3 <- .dairh_store_append("c1", .dairh_store_entry_new("tool", tool_results = list(
    list(call_id = "c1", tool = "read_file", text = "ok"))), root = root)
  expect_identical(c(e1$seq, e2$seq, e3$seq), 1:3)
  lines <- .dairh_store_read_lines("c1", root)
  expect_length(lines, 3L)
  expect_true(all(nzchar(lines)))
  expect_false(any(grepl("\n", lines, fixed = TRUE)))
  got <- .dairh_store_read("c1", root)
  expect_length(got, 3L)
  expect_identical(vapply(got, function(e) e$role, ""), c("user", "assistant", "tool"))
  expect_identical(got[[1L]]$text, "hi there")
  expect_identical(got[[2L]]$thinking, "hmm")
  expect_identical(got[[2L]]$tool_calls[[1L]]$name, "read_file")
  expect_identical(got[[3L]]$tool_results[[1L]]$call_id, "c1")
  expect_identical(vapply(got, function(e) e$seq, 1L), 1:3)
  # meta only whitelisted fields survive a re-read; empty optional keys are omitted
  expect_null(got[[1L]]$tool_calls)
  # missing conversation
  expect_error(.dairh_store_append("nope", .dairh_store_entry_new("user", "x"), root = root,
    create = FALSE), "nope")
  expect_error(.dairh_store_meta_update("nope", root = root), "nope")
  # list is sorted by updated_at desc and carries a preview from the first user entry
  lst <- .dairh_store_list(root)
  expect_identical(lst$id[[1L]], "c1")
  expect_identical(lst$preview[[1L]], "hi there")
  expect_identical(lst$n_messages[[1L]], 3L)
  expect_false(any(lst$legacy))
  # delete removes only that conversation
  expect_true(.dairh_store_delete("c1", root))
  expect_false(.dairh_store_exists("c1", root))
  expect_true(.dairh_store_exists(auto$id, root))
  expect_false(.dairh_store_delete("c1", root))
})

test_that("v2 store: show_plot images land in attachments/ and never in messages.jsonl", {
  root <- .s2_root("attach")
  tmp <- withr::local_tempdir()
  png_path <- .s2_png(file.path(tmp, "plots"), seed = 2)
  src_raw <- readBin(png_path, "raw", n = file.info(png_path)$size)
  expect_gt(length(src_raw), 500L)
  .dairh_store_create("c2", title = "plots", root = root)
  a <- .dairh_store_attach_file("c2", png_path, call_id = "call_1", root = root)
  expect_match(a$name, "^call_1-[0-9a-f]{12}\\.png$")
  expect_identical(a$mime, "image/png")
  expect_identical(a$url, paste0("/files/c2/", a$name))
  expect_identical(a$bytes, length(src_raw))
  expect_match(a$hash, "^[0-9a-f]{32}$")
  p <- .dairh_store_attachment_path("c2", a$name, root)
  expect_true(file.exists(p))
  expect_identical(dirname(gsub("\\\\", "/", p)),
    gsub("\\\\", "/", file.path(root, "c2", "attachments")))
  # bytes roundtrip through the store API
  expect_identical(.dairh_store_attach_read("c2", a$name, root), src_raw)
  # same bytes + same call id -> same name, no duplicate file
  a2 <- .dairh_store_attach_file("c2", png_path, call_id = "call_1", root = root)
  expect_identical(a2$name, a$name)
  expect_length(list.files(.dairh_store_attach_dir("c2", root)), 1L)
  # a message row references the file by name only
  .dairh_store_append("c2", .dairh_store_entry_new("tool", tool_results = list(
    list(call_id = "call_1", tool = "show_plot", text = "OK: image", attachments = a$name)),
    attachments = list(a)), root = root)
  lines <- .dairh_store_read_lines("c2", root)
  expect_length(lines, 1L)
  expect_false(any(grepl("iVBORw0KGgo", lines, fixed = TRUE)))
  expect_false(any(grepl("base64", lines, fixed = TRUE)))
  expect_lt(file.size(.dairh_store_messages_path("c2", root)), 4000)
  got <- .dairh_store_read("c2", root)[[1L]]
  expect_identical(got$tool_results[[1L]]$attachments, a$name)
  expect_identical(got$attachments[[1L]]$url, a$url)
  # bad mime / empty content are refused
  expect_error(.dairh_store_attach_raw("c2", charToRaw("x"), "text/html", root = root))
  expect_error(.dairh_store_attach_raw("c2", raw(), "image/png", root = root))
  # unsupported file type
  txt <- file.path(tmp, "x.txt")
  writeLines("nope", txt)
  expect_error(.dairh_store_attach_file("c2", txt, root = root))
})

test_that("v2 store: path traversal in conv ids and file names is rejected", {
  root <- .s2_root("traversal")
  outside <- withr::local_tempdir()
  victim <- file.path(outside, "victim.txt")
  writeLines("secret", victim)
  for (bad in list("..", ".", "../x", "a/b", "a\\b", "", NA, "x y", "c;rm", c("a", "b"))) {
    expect_error(.dairh_store_conv_dir(bad, root), regexp = "conv_id")
    expect_false(.dairh_store_exists(bad, root))
  }
  expect_error(.dairh_store_meta_update("..", root = root))
  expect_error(.dairh_store_delete("..", root = root))
  expect_true(.dairh_store_conv_dir("ok_1-.x", root) == file.path(root, "ok_1-.x"))
  # attachment names: whitelist + normalized path must stay inside attachments/
  .dairh_store_create("c3", root = root)
  for (bad in c("..", "../meta.json", "../../victim.txt", "sub/x.png", "a\\b.png", "", NA)) {
    expect_error(.dairh_store_attachment_path("c3", bad, root))
    expect_null(tryCatch(.dairh_store_attach_read("c3", bad, root), error = function(e) NULL))
  }
  deep <- paste0("..", .Platform$file.sep, "..", .Platform$file.sep, "..",
    .Platform$file.sep, "..", .Platform$file.sep, "victim.txt")
  expect_error(.dairh_store_attachment_path("c3", deep, root))
  expect_identical(paste(readLines(victim, warn = FALSE), collapse = ""), "secret")
  # conv id itself cannot escape the root
  expect_error(.dairh_store_attach_file("..", victim, root = root))
})

test_that("v2 store: image_results = FALSE only changes the LLM payload, never the archive", {
  root <- .s2_root("vision")
  tmp <- withr::local_tempdir()
  png_path <- .s2_png(file.path(tmp, "plots"), seed = 3)
  .dairh_store_create("c4", title = "img", root = root)
  a <- .dairh_store_attach_file("c4", png_path, call_id = "call_9", root = root)
  .dairh_store_append("c4", .dairh_store_entry_new("user", "plot it"), root = root)
  .dairh_store_append("c4", .dairh_store_entry_new("assistant", "here",
    tool_calls = list(list(id = "call_9", name = "show_plot", arguments = list(path = "p.png")))),
    root = root)
  .dairh_store_append("c4", .dairh_store_entry_new("tool", tool_results = list(
    list(call_id = "call_9", tool = "show_plot", text = "OK: kept", attachments = a$name)),
    attachments = list(a)), root = root)
  before <- .s2_snapshot(file.path(root, "c4"))
  entries <- .dairh_store_read("c4", root)
  # no vision: the payload skips images but keeps every text
  cl <- .s2_fake_client()
  turns <- .dairh_store_hydrate(cl, entries, image_results = FALSE, root = root, conv_id = "c4")
  expect_identical(cl$turns, turns)
  expect_length(turns, 3L)
  expect_false(.dairh_store_has_image_content(turns))
  expect_identical(turns[[1L]]@role, "user")
  expect_identical(turns[[2L]]@role, "assistant")
  expect_identical(turns[[3L]]@role, "user")
  txt <- paste(vapply(turns[[3L]]@contents[[1L]]@value, function(v) {
    if (grepl("ContentText", class(v)[[1L]], fixed = TRUE)) v@text else class(v)[[1L]]
  }, ""), collapse = "|")
  expect_identical(txt, "OK: kept")
  expect_identical(turns[[2L]]@contents[[2L]]@name, "show_plot")
  # vision on: the image comes back from attachments/
  cl2 <- .s2_fake_client()
  turns2 <- .dairh_store_hydrate(cl2, entries, image_results = TRUE, root = root, conv_id = "c4")
  expect_true(.dairh_store_has_image_content(turns2))
  expect_length(turns2[[3L]]@contents[[1L]]@value, 2L)
  # the archive is byte-identical after both hydrations (no rewrite, no stripping)
  after <- .s2_snapshot(file.path(root, "c4"))
  expect_identical(after$path, before$path)
  expect_identical(after$size, before$size)
  expect_identical(after$md5, before$md5)
  expect_identical(after$mtime, before$mtime)
  expect_true(file.exists(.dairh_store_attachment_path("c4", a$name, root)))
  # a plain user attachment is also skipped without vision
  e <- .dairh_store_entry_new("user", "look", attachments = list(a))
  t3 <- .dairh_store_turns_from_entries(list(e), image_results = FALSE, root = root, conv_id = "c4")
  expect_false(.dairh_store_has_image_content(t3))
  t4 <- .dairh_store_turns_from_entries(list(e), image_results = TRUE, root = root, conv_id = "c4")
  expect_true(.dairh_store_has_image_content(t4))
})

test_that("legacy shinychat conversations import read-only into v2", {
  root <- .s2_root("legacy")
  base <- withr::local_tempdir()
  conv <- file.path(base, "chat-x", "scope", "c_img")
  dir.create(conv, recursive = TRUE, showWarnings = FALSE)
  writeLines('{"id":"c_img","title":"old plot chat"}', file.path(conv, "record.json"))
  writeLines("{\"note\":\"image/png marker\"}", file.path(conv, "ui.jsonl"))
  req <- ellmer::ContentToolRequest(id = "c1", name = "show_plot", arguments = list(path = "x.png"))
  t1 <- ellmer::Turn(role = "user", contents = list(ellmer::ContentText("draw it")))
  t2 <- ellmer::Turn(role = "assistant", contents = list(
    ellmer::ContentThinking(thinking = "thinking hard"), ellmer::ContentText("sure"), req))
  t3 <- ellmer::Turn(role = "user", contents = list(ellmer::ContentToolResult(request = req,
    value = list(ellmer::ContentText("OK: kept text"),
      ellmer::ContentImageInline(data = "iVBORw0KGgo", type = "image/png")))))
  t4 <- ellmer::Turn(role = "assistant", contents = list(ellmer::ContentText("done")))
  writeLines(c(.s2_legacy_line(t1, 1), .s2_legacy_line(t2, 2), .s2_legacy_line(t3, 3),
    .s2_legacy_line(t4, 4)), file.path(conv, "turns.jsonl"))
  before <- .s2_snapshot(base)
  # listing is read-only too
  lg <- .dairh_legacy_list(base)
  expect_identical(nrow(lg), 1L)
  expect_identical(lg$id, "c_img")
  expect_identical(lg$title, "old plot chat")
  res <- .dairh_import_legacy_conversations(base, root = root)
  expect_identical(nrow(res), 1L)
  expect_identical(res$status, "imported")
  expect_identical(res$id, "c_img")
  expect_identical(res$messages, 4L)
  expect_identical(res$attachments, 1L)
  # v2 layout
  expect_identical(sort(list.files(file.path(root, "c_img"))),
    c("attachments", "messages.jsonl", "meta.json"))
  meta <- .dairh_store_meta_read("c_img", root)
  expect_identical(meta$title, "old plot chat")
  expect_identical(meta$schema, 1L)
  lines <- .dairh_store_read_lines("c_img", root)
  expect_length(lines, 4L)
  expect_false(any(grepl("iVBORw0KGgo", lines, fixed = TRUE)))
  got <- .dairh_store_read("c_img", root)
  expect_identical(vapply(got, function(e) e$role, ""), c("user", "assistant", "tool", "assistant"))
  expect_identical(got[[2L]]$thinking, "thinking hard")
  expect_identical(got[[3L]]$tool_results[[1L]]$text, "OK: kept text")
  atts <- list.files(.dairh_store_attach_dir("c_img", root))
  expect_length(atts, 1L)
  expect_identical(.dairh_store_attach_read("c_img", atts[[1L]], root),
    base64enc::base64decode("iVBORw0KGgo"))
  expect_identical(got[[3L]]$attachments[[1L]]$name, atts[[1L]])
  # the imported conversation replays into a client
  cl <- .s2_fake_client()
  turns <- .dairh_store_hydrate(cl, got, image_results = TRUE, root = root, conv_id = "c_img")
  expect_length(turns, 4L)
  expect_true(.dairh_store_has_image_content(turns))
  # legacy tree untouched: every file's bytes and mtime are identical
  after <- .s2_snapshot(base)
  expect_identical(after, before)
  # second import is skipped; overwrite re-imports; unknown id imports nothing
  res2 <- .dairh_import_legacy_conversations(base, root = root)
  expect_identical(res2$status, "skipped")
  res3 <- .dairh_import_legacy_conversations(base, root = root, overwrite = TRUE)
  expect_identical(res3$status, "imported")
  expect_identical(.dairh_import_legacy_conversations(base, root = root, conv_id = "nope"), 
    .dairh_import_legacy_conversations(file.path(base, "missing"), root = root))
  expect_identical(.s2_snapshot(base), before)
})
