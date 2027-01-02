# DaiRH \u5F00\u653E\u4F1A\u8BDD\u5B58\u6863\uFF080.15\uFF0Cconversations-v2\uFF0C------------------------------------
# \u5B8C\u5168\u66FF\u4EE3 shinychat \u79C1\u6709\u4E09\u4EF6\u5957\uFF08record.json + turns.jsonl + ui.jsonl\uFF09\uFF0CRFC-httpuv-ws.md \u7B2C 4 \u8282\uFF1A
#   <R_user_dir("daiRH", "data")>/conversations-v2/<conv_id>/
#     meta.json        {"id","title","created_at","updated_at","provider","model","tokens_in","tokens_out","schema":1}
#     messages.jsonl   \u7EAF\u5F00\u653E JSON \u884C\uFF1Arole / text / thinking / tool_calls / tool_results / attachments / ts / seq
#     attachments/     show_plot \u4EA7\u7269\uFF08png/jpg/webp\uFF0C\u6309 call_id + \u5185\u5BB9\u6458\u8981\u547D\u540D\uFF09
# \u539F\u5219\uFF1A
#   - \u6240\u6709\u5199\u76D8\uFF08meta.json \u66F4\u65B0\u3001attachments/ \u5199\u5165\u3001messages.jsonl \u8FFD\u52A0/\u6539\u5199\uFF09\u4E00\u5F8B tmp + rename \u539F\u5B50\u53D1\u5E03\uFF1B
#   - \u7981\u6B62\u628A base64 \u56FE\u7247\u5B57\u7B26\u4E32\u5185\u5D4C\u8FDB messages.jsonl\uFF08\u5B9E\u6D4B\u65E7 ui.jsonl \u5728 44 \u8F6E\u753B\u56FE\u4F1A\u8BDD\u91CC
#     \u81A8\u80C0\u5230 ~6 MB\uFF09\uFF0C\u56FE\u7247\u7EDF\u4E00\u590D\u5236\u5230 attachments/\uFF0C\u6D88\u606F\u884C\u53EA\u5B58\u76F8\u5BF9\u6587\u4EF6\u540D\u4E0E\u5143\u4FE1\u606F\uFF1B
#   - \u76EE\u5F55/\u6587\u4EF6\u540D\u4E25\u683C\u9650\u5236 [A-Za-z0-9_.-]\uFF08\u9632\u8DEF\u5F84\u7A7F\u8D8A\uFF09\uFF1B
#   - image_results = FALSE \u53EA\u5F71\u54CD\u7EC4\u88C5\u7ED9 LLM \u7684\u8F7D\u8377\uFF08\u8DF3\u8FC7\u56FE\u7247\uFF09\uFF0C\u7EDD\u4E0D\u4FEE\u6539\u6216\u62B9\u9664\u5DF2\u5B58\u7684 attachments/ \u4E0E
#     messages.jsonl\uFF1B
#   - \u65E7\u7248\uFF08shinychat conversations/\uFF09\u53EA\u8BFB\u5BFC\u5165\uFF1A.dairh_import_legacy_conversations() \u53EA\u8BFB\u65E7\u76EE\u5F55\uFF0C\u7EDD\u4E0D\u4FEE\u6539/\u79FB\u52A8/
#     \u5220\u9664\u65E7\u76EE\u5F55\u4E0B\u7684\u4EFB\u4F55\u6587\u4EF6\u3002
# \u6D4B\u8BD5\u53EF\u7528 options(daiRH.conversations_v2_dir = ...)\u8986\u76D6\u6839\u76EE\u5F55\u3002

.dairh_store_schema <- 1L

.dairh_store_dir <- function() {
  d <- getOption("daiRH.conversations_v2_dir")
  if (is.character(d) && length(d) == 1L && nzchar(d)) return(d[[1L]])
  file.path(tools::R_user_dir("daiRH", "data"), "conversations-v2")
}

.dairh_store_ts <- function(t = Sys.time()) {
  format(t, "%Y-%m-%dT%H:%M:%OS3Z", tz = "UTC")
}

# \u540D\u5B57\u767D\u540D\u5355\uFF1A\u4EC5 [A-Za-z0-9_.-]\uFF0C\u4E14\u4E0D\u5F97\u662F . / ..\uFF08\u9632\u8DEF\u5F84\u7A7F\u8D8A\uFF09\u3002
.dairh_store_name_ok <- function(x) {
  is.character(x) && length(x) == 1L && !is.na(x) && nzchar(x) &&
    !grepl("[^A-Za-z0-9_.-]", x) && !(x %in% c(".", ".."))
}

# \u628A\u5916\u6765 id \u5F52\u4E00\u5230\u5408\u6CD5\u5B57\u7B26\u96C6\uFF08\u65E7\u7248 id \u5982 c_abc \u539F\u6837\u4FDD\u7559\uFF09\u3002
.dairh_store_sanitize_id <- function(x) {
  x <- gsub("[^A-Za-z0-9_.-]", "-", as.character(x %||% "")[[1L]])
  x <- sub("^\\.+$", "c", x)
  if (!nzchar(x)) x <- "c"
  x
}

.dairh_store_conv_dir <- function(conv_id, root = .dairh_store_dir()) {
  if (!.dairh_store_name_ok(conv_id)) {
    stop("conv_id \u4E0D\u5408\u6CD5\uFF08\u4EC5\u5141\u8BB8 [A-Za-z0-9_.-]\uFF09: ",
      .dai_clip(as.character(conv_id %||% "")[[1L]], 60), call. = FALSE)
  }
  file.path(root, conv_id)
}

.dairh_store_meta_path <- function(conv_id, root = .dairh_store_dir()) {
  file.path(.dairh_store_conv_dir(conv_id, root), "meta.json")
}

.dairh_store_messages_path <- function(conv_id, root = .dairh_store_dir()) {
  file.path(.dairh_store_conv_dir(conv_id, root), "messages.jsonl")
}

.dairh_store_attach_dir <- function(conv_id, root = .dairh_store_dir()) {
  file.path(.dairh_store_conv_dir(conv_id, root), "attachments")
}

.dairh_store_new_id <- function() {
  sprintf("c%s-%s", format(Sys.time(), "%Y%m%dT%H%M%S", tz = "UTC"),
    paste0(sprintf("%04x", sample.int(65535, 3L)), collapse = ""))
}

# \u539F\u5B50\u5199\uFF1A\u540C\u76EE\u5F55 tmp + rename\uFF08\u8BFB\u7AEF\u6C38\u8FDC\u4E0D\u4F1A\u770B\u5230\u534A\u622A\u6587\u4EF6\uFF09\u3002data \u4E3A\u5B57\u7B26\u4E32\uFF08\u5411\u91CF\u4EE5\u6362\u884C\u8FDE\u63A5\uFF09\u6216 raw\u3002
.dairh_store_atomic_write <- function(path, data) {
  dir.create(dirname(path), recursive = TRUE, showWarnings = FALSE)
  tmp <- paste0(path, ".tmp-", Sys.getpid(), "-", sample.int(1e6, 1L))
  ok <- tryCatch({
    con <- suppressWarnings(file(tmp, open = "wb"))
    on.exit(tryCatch(close(con), error = function(e) NULL), add = TRUE)
    if (is.raw(data)) writeBin(data, con) else
      writeBin(charToRaw(enc2utf8(paste(data, collapse = "\n"))), con)
    close(con)
    TRUE
  }, error = function(e) .dairh_log_error("store", e, fallback = FALSE))
  if (!isTRUE(ok)) {
    unlink(tmp, force = TRUE)
    stop("\u5B58\u6863\u5199\u5165\u5931\u8D25: ", path, call. = FALSE)
  }
  if (!isTRUE(file.rename(tmp, path))) {
    # Windows \u4E0A\u76EE\u6807\u88AB\u5360\u7528\u65F6 rename \u4F1A\u5931\u8D25\uFF1A\u5220\u65E7\u518D\u8BD5\u4E00\u6B21\uFF08\u4ECD\u7ECF\u540C\u4E00\u4E2A tmp \u8DEF\u5F84\u53D1\u5E03\uFF09
    unlink(path, force = TRUE)
    if (!isTRUE(file.rename(tmp, path))) {
      unlink(tmp, force = TRUE)
      stop("\u5B58\u6863\u53D1\u5E03\u5931\u8D25: ", path, call. = FALSE)
    }
  }
  .dairh_log("store", paste0("atomic write ", basename(path), " (", length(data), ")"))
  invisible(path)
}

.dairh_store_json_line <- function(x) {
  paste0(jsonlite::toJSON(x, auto_unbox = TRUE, null = "null", pretty = FALSE,
    digits = NA), collapse = "")
}

# ---- \u4F1A\u8BDD\u521B\u5EFA / \u5143\u6570\u636E -----------------------------------------------------------------

.dairh_store_meta_new <- function(conv_id, title = "", provider = "", model = "",
                                  created_at = .dairh_store_ts()) {
  list(
    id = conv_id, title = as.character(title %||% ""),
    created_at = created_at, updated_at = created_at,
    provider = as.character(provider %||% ""), model = as.character(model %||% ""),
    tokens_in = 0, tokens_out = 0, schema = .dairh_store_schema
  )
}

# \u521B\u5EFA\u4F1A\u8BDD\u76EE\u5F55\uFF08attachments/ \u4E00\u5E76\u5EFA\u597D\uFF09\u5E76\u539F\u5B50\u5199 meta.json\uFF1B\u5DF2\u5B58\u5728\u65F6\u8FD4\u56DE FALSE\uFF08\u4E0D\u8986\u76D6\uFF09\u3002
.dairh_store_create <- function(conv_id = NULL, title = "", provider = "", model = "",
                                created_at = .dairh_store_ts(), root = .dairh_store_dir()) {
  conv_id <- if (is.null(conv_id)) .dairh_store_new_id() else
    .dairh_store_sanitize_id(conv_id)
  d <- .dairh_store_conv_dir(conv_id, root)
  mp <- file.path(d, "meta.json")
  if (file.exists(mp)) return(invisible(FALSE))
  dir.create(.dairh_store_attach_dir(conv_id, root), recursive = TRUE, showWarnings = FALSE)
  meta <- .dairh_store_meta_new(conv_id, title, provider, model, created_at)
  .dairh_store_atomic_write(mp, c(.dairh_store_json_line(meta), ""))
  .dairh_log("store", paste0("created ", conv_id))
  invisible(meta)
}

.dairh_store_meta_read <- function(conv_id, root = .dairh_store_dir()) {
  p <- .dairh_store_meta_path(conv_id, root)
  if (!file.exists(p)) return(NULL)
  j <- tryCatch(jsonlite::fromJSON(p, simplifyVector = FALSE, encoding = "UTF-8"),
    error = function(e) .dairh_log_error("store", e))
  if (is.null(j) || !is.list(j)) return(NULL)
  j
}

.dairh_store_exists <- function(conv_id, root = .dairh_store_dir()) {
  if (!.dairh_store_name_ok(conv_id)) return(FALSE)
  file.exists(.dairh_store_meta_path(conv_id, root))
}

# \u5143\u6570\u636E\u5C40\u90E8\u66F4\u65B0\uFF08\u53EA\u6539\u767D\u540D\u5355\u952E\uFF09\uFF1Bupdated_at \u6052\u5237\u65B0\uFF0Ctmp+rename \u53D1\u5E03\u3002
.dairh_store_meta_update <- function(conv_id, patch = list(), root = .dairh_store_dir()) {
  meta <- .dairh_store_meta_read(conv_id, root)
  if (is.null(meta)) {
    stop("\u4F1A\u8BDD\u4E0D\u5B58\u5728: ", conv_id, call. = FALSE)
  }
  allowed <- c("title", "provider", "model", "tokens_in", "tokens_out")
  patch <- patch[intersect(names(patch), allowed)]
  for (nm in names(patch)) meta[[nm]] <- patch[[nm]]
  meta$updated_at <- .dairh_store_ts()
  meta$schema <- .dairh_store_schema
  .dairh_store_atomic_write(.dairh_store_meta_path(conv_id, root),
    c(.dairh_store_json_line(meta), ""))
  invisible(meta)
}

# ---- messages.jsonl -------------------------------------------------------------------------

# \u4E00\u6761\u6D88\u606F\u7684\u5F52\u4E00\u5F62\u6001\uFF08\u5F00\u653E\u683C\u5F0F\uFF09\uFF1A
#   role = user | assistant | tool\uFF1Btext / thinking \u5B57\u7B26\u4E32\uFF1Btool_calls = [{id, name, arguments}]\uFF1B
#   tool_results = [{call_id, tool, text, attachments[]}]\uFF1Battachments = [{name, mime, url, bytes, hash}]\u3002
# \u53EA\u4FDD\u7559\u975E\u7A7A\u5B57\u6BB5\uFF08\u8BFB\u7AEF\u5BF9\u7F3A\u5931\u952E\u5F53\u7A7A\u5904\u7406\uFF09\u3002
.dairh_store_entry_new <- function(role, text = "", thinking = "",
                                   tool_calls = list(), tool_results = list(),
                                   attachments = list(), ts = .dairh_store_ts()) {
  e <- list(role = as.character(role), text = as.character(text %||% ""),
    ts = as.character(ts))
  if (length(thinking) && nzchar(paste(thinking, collapse = ""))) {
    e$thinking <- paste(thinking, collapse = "\n")
  }
  if (length(tool_calls)) {
    e$tool_calls <- lapply(tool_calls, function(tc) list(
      id = as.character(tc$id %||% ""), name = as.character(tc$name %||% ""),
      arguments = tc$arguments %||% list()))
  }
  if (length(tool_results)) {
    e$tool_results <- lapply(tool_results, function(tr) list(
      call_id = as.character(tr$call_id %||% ""), tool = as.character(tr$tool %||% ""),
      text = as.character(tr$text %||% ""),
      attachments = as.character(tr$attachments %||% character(0))))
  }
  if (length(attachments)) {
    e$attachments <- lapply(attachments, function(a) list(
      name = as.character(a$name), mime = as.character(a$mime %||% "application/octet-stream"),
      url = as.character(a$url %||% ""), bytes = as.integer(a$bytes %||% NA_integer_),
      hash = as.character(a$hash %||% "")))
  }
  e
}

.dairh_store_read_lines <- function(conv_id, root = .dairh_store_dir()) {
  p <- .dairh_store_messages_path(conv_id, root)
  if (!file.exists(p)) return(character(0))
  raw <- tryCatch(readBin(p, "raw", n = file.info(p)$size), error = function(e) raw(0))
  if (!length(raw)) return(character(0))
  s <- rawToChar(raw)
  Encoding(s) <- "UTF-8"
  lines <- strsplit(s, "\n", fixed = TRUE)[[1]]
  lines[nzchar(trimws(lines))]
}

.dairh_store_read <- function(conv_id, root = .dairh_store_dir()) {
  lines <- .dairh_store_read_lines(conv_id, root)
  out <- list()
  for (l in lines) {
    e <- tryCatch(jsonlite::fromJSON(l, simplifyVector = FALSE, encoding = "UTF-8"),
      error = function(err) .dairh_log_error("store", err))
    if (is.null(e) || !is.list(e)) next
    e$seq <- length(out) + 1L
    out[[length(out) + 1L]] <- e
  }
  out
}

.dairh_store_title_from <- function(text, max_chars = 40L) {
  t <- gsub("[\r\n]+", " ", trimws(as.character(text %||% "")))
  if (!nzchar(t)) return("")
  substr(t, 1L, min(nchar(t, type = "chars"), max_chars))
}

# \u8FFD\u52A0\u4E00\u884C\uFF1A\u8BFB\u5168\u91CF + \u65B0\u884C \u2192 tmp + rename \u6574\u4F53\u53D1\u5E03\uFF08\u4E0D\u7528\u88F8 append\uFF0C\u8BFB\u7AEF\u6C38\u8FDC
# \u4E0D\u4F1A\u8BFB\u5230\u534A\u884C\uFF09\u3002\u4F1A\u8BDD\u4E0D\u5B58\u5728\u65F6\u5148\u6309\u9996\u6761 user \u6D88\u606F\u521B\u5EFA\uFF08title\uFF09\u3002\u8FD4\u56DE\u5E26 seq \u7684\u6761\u76EE\u3002
.dairh_store_append <- function(conv_id, entry, root = .dairh_store_dir(),
                                create = TRUE, provider = "", model = "") {
  conv_id <- .dairh_store_sanitize_id(conv_id)
  if (!.dairh_store_exists(conv_id, root)) {
    if (!isTRUE(create)) stop("\u4F1A\u8BDD\u4E0D\u5B58\u5728: ", conv_id, call. = FALSE)
    title <- if (identical(entry$role, "user")) .dairh_store_title_from(entry$text) else
      as.character(entry$title %||% "")
    .dairh_store_create(conv_id, title = title, provider = provider, model = model, root = root)
  }
  lines <- .dairh_store_read_lines(conv_id, root)
  e <- entry
  e$seq <- length(lines) + 1L
  if (is.null(e$ts) || !nzchar(e$ts %||% "")) e$ts <- .dairh_store_ts()
  .dairh_store_atomic_write(.dairh_store_messages_path(conv_id, root),
    c(lines, .dairh_store_json_line(e)))
  .dairh_store_meta_update(conv_id, root = root)
  invisible(e)
}

# \u6574\u5377\u6539\u5199\uFF08\u538B\u7F29\u540E\u7684\u91CD\u6C34\u5408\u7B49\uFF09\uFF1Atmp + rename\u3002entries \u53EF\u4E3A\u6761\u76EE\u5217\u8868\u6216\u539F\u59CB\u884C\u5411\u91CF\u3002
.dairh_store_rewrite <- function(conv_id, entries, root = .dairh_store_dir()) {
  lines <- vapply(entries, function(e) {
    if (is.character(e)) e else .dairh_store_json_line(e)
  }, "")
  .dairh_store_atomic_write(.dairh_store_messages_path(conv_id, root), lines)
  .dairh_store_meta_update(conv_id, root = root)
  invisible(length(lines))
}

.dairh_store_delete <- function(conv_id, root = .dairh_store_dir()) {
  d <- .dairh_store_conv_dir(conv_id, root)
  if (!dir.exists(d)) return(invisible(FALSE))
  for (i in seq_len(20L)) {
    unlink(d, recursive = TRUE, force = TRUE)
    if (!dir.exists(d)) break
    Sys.sleep(0.05)
  }
  .dairh_log("store", paste0("deleted ", conv_id, " ok=", !dir.exists(d)))
  invisible(!dir.exists(d))
}

# \u4F1A\u8BDD\u5217\u8868\uFF08\u62BD\u5C49\u7528\uFF09\uFF1A\u6309 updated_at \u964D\u5E8F\uFF1Bpreview \u53D6\u9996\u6761 user \u6D88\u606F\u3002
.dairh_store_list <- function(root = .dairh_store_dir()) {
  out <- data.frame(id = character(0), title = character(0), created_at = character(0),
    updated_at = character(0), preview = character(0), n_messages = integer(0),
    provider = character(0), model = character(0), legacy = logical(0),
    stringsAsFactors = FALSE)
  if (!dir.exists(root)) return(out)
  dirs <- list.files(root, pattern = "^[A-Za-z0-9_.-]+$", full.names = FALSE)
  for (id in dirs) {
    if (!.dairh_store_exists(id, root)) next
    m <- .dairh_store_meta_read(id, root)
    lines <- .dairh_store_read_lines(id, root)
    preview <- ""
    for (l in utils::head(lines, 20L)) {
      e <- tryCatch(jsonlite::fromJSON(l, simplifyVector = FALSE), error = function(err) NULL)
      if (is.list(e) && identical(e$role, "user") && nzchar(e$text %||% "")) {
        preview <- .dairh_store_title_from(e$text, 80L)
        break
      }
    }
    out <- rbind(out, data.frame(id = id, title = as.character(m$title %||% ""),
      created_at = as.character(m$created_at %||% ""),
      updated_at = as.character(m$updated_at %||% ""),
      preview = preview, n_messages = length(lines),
      provider = as.character(m$provider %||% ""), model = as.character(m$model %||% ""),
      legacy = FALSE, stringsAsFactors = FALSE))
  }
  if (nrow(out)) out <- out[order(out$updated_at, decreasing = TRUE), , drop = FALSE]
  rownames(out) <- NULL
  out
}

# ---- attachments ---------------------------------------------------------------------------

.dairh_store_mime_ext <- function(mime) {
  switch(as.character(mime %||% ""),
    "image/png" = "png", "image/jpeg" = "jpg", "image/jpg" = "jpg", "image/webp" = "webp",
    NA_character_)
}

# \u9644\u4EF6\u8DEF\u5F84\uFF08\u9632\u7A7F\u8D8A\uFF09\uFF1A\u540D\u5B57\u767D\u540D\u5355 + normalizePath \u540E\u5FC5\u987B\u4F4D\u4E8E attachments/ \u5185\u3002
.dairh_store_attachment_path <- function(conv_id, name, root = .dairh_store_dir()) {
  if (!.dairh_store_name_ok(name)) {
    stop("\u9644\u4EF6\u540D\u4E0D\u5408\u6CD5\uFF08\u4EC5\u5141\u8BB8 [A-Za-z0-9_.-]\uFF09: ",
      .dai_clip(as.character(name %||% "")[[1L]], 60), call. = FALSE)
  }
  adir <- .dairh_store_attach_dir(conv_id, root)
  cand <- file.path(adir, name)
  n_adir <- normalizePath(adir, winslash = "/", mustWork = FALSE)
  n_cand <- normalizePath(cand, winslash = "/", mustWork = FALSE)
  # Windows \u4E0B\u76EE\u5F55\u540D\u5927\u5C0F\u5199\u4E0D\u654F\u611F\uFF1A\u524D\u7F00\u6BD4\u5BF9\u4E0D\u5206\u5927\u5C0F\u5199
  if (!dir.exists(adir) || !startsWith(tolower(n_cand), paste0(tolower(n_adir), "/"))) {
    stop("\u9644\u4EF6\u8DEF\u5F84\u8D8A\u51FA\u4F1A\u8BDD\u76EE\u5F55: ",
      .dai_clip(as.character(name)[[1L]], 60), call. = FALSE)
  }
  cand
}

# \u628A\u4E00\u6BB5\u56FE\u7247\u5B57\u8282\u5199\u5165 attachments/\uFF08tmp \u5199\u5165\u540E\u6309\u5185\u5BB9\u6458\u8981\u547D\u540D\u5E76 rename\uFF09\uFF0C\u8FD4\u56DE\u9644\u4EF6\u5143\u4FE1\u606F\u3002
# \u540C\u4E00 call_id \u4E0E\u540C\u4E00\u5185\u5BB9\u590D\u7528\u540C\u4E00\u6587\u4EF6\uFF08\u5185\u5BB9\u5730\u5740\u5B9A\u540D\uFF0C\u5929\u7136\u53BB\u91CD\uFF09\u3002
.dairh_store_attach_raw <- function(conv_id, raw, mime = "image/png", call_id = NULL,
                                    root = .dairh_store_dir()) {
  ext <- .dairh_store_mime_ext(mime)
  if (is.na(ext)) {
    stop("\u4EC5\u652F\u6301 png/jpg/jpeg/webp \u9644\u4EF6\uFF0C\u5F53\u524D: ", mime, call. = FALSE)
  }
  if (!is.raw(raw) || !length(raw)) stop("\u9644\u4EF6\u5185\u5BB9\u4E3A\u7A7A", call. = FALSE)
  adir <- .dairh_store_attach_dir(conv_id, root)
  dir.create(adir, recursive = TRUE, showWarnings = FALSE)
  tmp <- tempfile(pattern = "att-", tmpdir = adir, fileext = paste0(".", ext))
  con <- file(tmp, open = "wb")
  writeBin(raw, con)
  close(con)
  hash <- tryCatch(as.character(tools::md5sum(tmp))[[1L]],
    error = function(e) .dairh_log_error("store", e, ""))
  if (!length(hash) || is.na(hash) || !nzchar(hash)) {
    hash <- sprintf("%08x", as.integer(runif(1, 1, .Machine$integer.max)))
  }
  stem <- if (is.null(call_id) || !nzchar(as.character(call_id %||% ""))) "img" else
    gsub("[^A-Za-z0-9_-]", "-", as.character(call_id))[[1L]]
  name <- paste0(substr(stem, 1L, 48L), "-", substr(hash, 1L, 12L), ".", ext)
  final <- file.path(adir, name)
  if (file.exists(final)) {
    unlink(tmp, force = TRUE)
  } else if (!isTRUE(file.rename(tmp, final))) {
    unlink(tmp, force = TRUE)
    .dairh_log("store", paste0("attachment publish failed: ", name))
    stop("\u9644\u4EF6\u5199\u5165\u5931\u8D25: ", name, call. = FALSE)
  }
  list(name = name, mime = as.character(mime),
    url = paste0("/files/", conv_id, "/", name), bytes = length(raw), hash = hash)
}

.dairh_store_attach_file <- function(conv_id, path, call_id = NULL, root = .dairh_store_dir()) {
  if (!file.exists(path)) stop("\u56FE\u7247\u4E0D\u5B58\u5728: ", path, call. = FALSE)
  ext <- tolower(tools::file_ext(path))
  mime <- switch(ext, png = "image/png", jpg = "image/jpeg", jpeg = "image/jpeg",
    webp = "image/webp", NA_character_)
  if (is.na(mime)) {
    stop("\u4EC5\u652F\u6301 png/jpg/jpeg/webp \u9644\u4EF6\uFF0C\u5F53\u524D\u6269\u5C55\u540D: ", ext, call. = FALSE)
  }
  .dairh_store_attach_raw(conv_id, readBin(path, "raw", n = file.info(path)$size),
    mime, call_id = call_id, root = root)
}

.dairh_store_attach_read <- function(conv_id, name, root = .dairh_store_dir()) {
  p <- .dairh_store_attachment_path(conv_id, name, root)
  if (!file.exists(p)) return(NULL)
  readBin(p, "raw", n = file.info(p)$size)
}

# ---- ellmer Turn -> \u5F00\u653E\u6761\u76EE -------------------------------------------------------------------

.dairh_store_cls <- function(x) paste(class(x), collapse = "/")

.dairh_store_image_content <- function(a, conv_id, root) {
  raw <- .dairh_store_attach_read(conv_id, a$name, root)
  if (is.null(raw)) return(NULL)
  data <- gsub("[\r\n]", "", base64enc::base64encode(raw))
  ellmer::ContentImageInline(data = data, type = as.character(a$mime %||% "image/png"))
}

# \u6761\u76EE \u2192 ellmer Turn \u5217\u8868\uFF08\u5DE5\u5177\u7ED3\u679C\u56DE\u5230 user \u8F6E\u91CC\u2014\u2014\u4E0E ellmer 0.5 \u7684\u5B58\u6863\u5F62\u6001\u4E00\u81F4\uFF09\u3002
# image_results = FALSE\uFF1A\u8DF3\u8FC7\u6240\u6709\u56FE\u7247\u9644\u4EF6\uFF08\u53EA\u5F71\u54CD\u8FD9\u4EFD\u8F7D\u8377\uFF0C\u4E0D\u8BFB\u4E0D\u5199\u5B58\u6863\uFF09\u3002
.dairh_store_turns_from_entries <- function(entries, image_results = TRUE,
                                            root = .dairh_store_dir(), conv_id = NULL) {
  reqs <- list()
  turns <- list()
  for (e in entries) {
    role <- as.character(e$role %||% "")
    contents <- list()
    if (identical(role, "user")) {
      if (nzchar(e$text %||% "")) {
        contents[[length(contents) + 1L]] <- ellmer::ContentText(text = e$text)
      }
      if (isTRUE(image_results) && length(e$attachments %||% NULL)) {
        for (a in e$attachments) {
          ic <- .dairh_store_image_content(a, conv_id, root)
          if (!is.null(ic)) contents[[length(contents) + 1L]] <- ic
        }
      }
      turns[[length(turns) + 1L]] <- ellmer::Turn(role = "user", contents = contents)
    } else if (identical(role, "assistant")) {
      if (nzchar(e$thinking %||% "")) {
        contents[[length(contents) + 1L]] <- ellmer::ContentThinking(thinking = e$thinking)
      }
      if (nzchar(e$text %||% "")) {
        contents[[length(contents) + 1L]] <- ellmer::ContentText(text = e$text)
      }
      for (tc in (e$tool_calls %||% list())) {
        reqs[[as.character(tc$id)]] <- tc
        contents[[length(contents) + 1L]] <- ellmer::ContentToolRequest(
          id = as.character(tc$id), name = as.character(tc$name),
          arguments = tc$arguments %||% list())
      }
      turns[[length(turns) + 1L]] <- ellmer::Turn(role = "assistant", contents = contents)
    } else if (identical(role, "tool")) {
      for (tr in (e$tool_results %||% list())) {
        cid <- as.character(tr$call_id)
        rq <- reqs[[cid]]
        request <- ellmer::ContentToolRequest(id = cid,
          name = as.character(tr$tool %||% rq$name %||% ""),
          arguments = rq$arguments %||% list())
        value <- list()
        if (nzchar(tr$text %||% "")) {
          value[[length(value) + 1L]] <- ellmer::ContentText(text = tr$text)
        }
        if (isTRUE(image_results)) {
          # \u5DE5\u5177\u7ED3\u679C\u9644\u4EF6\u7684 mime \u5728\u6D88\u606F\u9876\u5C42 attachments \u91CC\uFF1B\u6309\u540D\u5B57\u67E5\u8868\uFF08\u65E7\u5BFC\u5165\u6570\u636E\u5141\u8BB8\u7F3A\u5931\uFF0C\u6309\u6269\u5C55\u540D\u63A8\uFF09
          mime_of <- setNames(vapply(e$attachments %||% list(), function(a) as.character(a$mime %||% "image/png"), ""),
            vapply(e$attachments %||% list(), function(a) as.character(a$name %||% ""), ""))
          for (nm in (tr$attachments %||% character(0))) {
            mime <- unname(mime_of[[as.character(nm)]] %||% .dairh_store_guess_mime(nm))
            ic <- .dairh_store_image_content(list(name = nm, mime = mime), conv_id, root)
            if (!is.null(ic)) value[[length(value) + 1L]] <- ic
          }
        }
        contents[[length(contents) + 1L]] <- ellmer::ContentToolResult(
          request = request, value = value)
      }
      turns[[length(turns) + 1L]] <- ellmer::Turn(role = "user", contents = contents)
    }
  }
  turns
}

.dairh_store_guess_mime <- function(name) {
  switch(tolower(tools::file_ext(as.character(name))), png = "image/png",
    jpg = , jpeg = "image/jpeg", webp = "image/webp", "image/png")
}

# \u628A\u5B58\u6863\u6761\u76EE\u91CD\u6C34\u5408\u8FDB\u4E00\u4E2A ellmer Chat\uFF08set_turns\uFF09\u3002\u53EA\u8BFB\u5B58\u6863\uFF0C\u4E0D\u5199\u4EFB\u4F55\u6587\u4EF6\u3002
.dairh_store_hydrate <- function(client, entries, image_results = TRUE,
                                 root = .dairh_store_dir(), conv_id = NULL) {
  turns <- .dairh_store_turns_from_entries(entries, image_results = image_results,
    root = root, conv_id = conv_id)
  client$set_turns(turns)
  invisible(turns)
}

# \u4E00\u7EC4\u5BF9\u8C61\u6811\u91CC\u6709\u6CA1\u6709\u56FE\u7247\u5185\u5BB9\uFF08\u6D4B\u8BD5/\u81EA\u68C0\u7528\uFF09\u3002
.dairh_store_has_image_content <- function(turns) {
  hit <- FALSE
  walk <- function(x) {
    if (hit) return(invisible(NULL))
    if (inherits(x, "ellmer::ContentImageInline") || inherits(x, "ellmer::ContentImageRemote")) {
      hit <<- TRUE
      return(invisible(NULL))
    }
    if (inherits(x, "ellmer::ContentToolResult")) {
      val <- tryCatch(x@value, error = function(e) NULL)
      if (is.list(val)) for (el in val) walk(el)
      return(invisible(NULL))
    }
    if (is.list(x)) for (el in x) walk(el)
    invisible(NULL)
  }
  for (t in turns) {
    cs <- tryCatch(t@contents, error = function(e) NULL)
    for (c in (cs %||% list())) walk(c)
  }
  hit
}

# ellmer Turn \u5217\u8868 \u2192 \u5F00\u653E\u6761\u76EE\uFF08attach_fn(raw, mime, call_id) \u8FD4\u56DE\u9644\u4EF6\u5143\u4FE1\u606F\uFF09\u3002
# \u6D88\u606F\u884C\u91CC\u4E0D\u4FDD\u7559 base64\uFF1A\u5DE5\u5177\u7ED3\u679C\u4E2D\u7684 ContentImageInline \u5168\u90E8\u7ECF attach_fn \u843D\u76D8\u3002
# user \u8F6E\u91CC\u6CA1\u6709\u6B63\u6587\u53EA\u6709\u5DE5\u5177\u7ED3\u679C \u2192 role = tool \u6761\u76EE\uFF1B\u6B63\u6587 + \u56FE\u7247 \u2192 role = user \u6761\u76EE\u3002
.dairh_store_entries_from_turns <- function(turns, attach_fn = NULL, ts_fn = .dairh_store_ts) {
  out <- list()
  for (t in turns) {
    role <- tryCatch(as.character(t@role), error = function(e) "")
    contents <- tryCatch(t@contents, error = function(e) list())
    if (!length(role)) role <- ""
    if (!identical(role, "user") && !identical(role, "system") && !identical(role, "assistant")) next
    e <- .dairh_store_entry_new(role, ts = ts_fn())
    tcs <- list()
    trs <- list()
    think <- character(0)
    for (c in contents) {
      cls <- .dairh_store_cls(c)
      if (grepl("ContentToolRequest", cls, fixed = TRUE)) {
        tcs[[length(tcs) + 1L]] <- list(
          id = tryCatch(as.character(c@id), error = function(err) ""),
          name = tryCatch(as.character(c@name), error = function(err) ""),
          arguments = tryCatch(c@arguments, error = function(err) list()))
      } else if (grepl("ContentToolResult", cls, fixed = TRUE)) {
        req <- tryCatch(c@request, error = function(err) NULL)
        value <- tryCatch(c@value, error = function(err) list())
        text <- character(0)
        tr_atts <- character(0)
        for (v in (value %||% list())) {
          vcls <- .dairh_store_cls(v)
          if (grepl("ContentText", vcls, fixed = TRUE)) {
            text <- c(text, tryCatch(v@text, error = function(err) ""))
          } else if (grepl("ContentImageInline", vcls, fixed = TRUE) && is.function(attach_fn)) {
            a <- .dairh_store_attach_inline(v, attach_fn,
              call_id = tryCatch(as.character(req@id), error = function(err) NULL))
            if (!is.null(a)) tr_atts <- c(tr_atts, a$name)
          }
        }
        trs[[length(trs) + 1L]] <- list(
          call_id = tryCatch(as.character(req@id), error = function(err) ""),
          tool = tryCatch(as.character(req@name), error = function(err) ""),
          text = paste(text, collapse = "\n"), attachments = tr_atts)
      } else if (grepl("ContentThinking", cls, fixed = TRUE)) {
        think <- c(think, tryCatch(c@thinking, error = function(err) ""))
      } else if (grepl("ContentText", cls, fixed = TRUE)) {
        e$text <- paste(c(e$text, tryCatch(c@text, error = function(err) "")), collapse = "\n")
      } else if (grepl("ContentImageInline", cls, fixed = TRUE) && is.function(attach_fn)) {
        a <- .dairh_store_attach_inline(c, attach_fn, call_id = NULL)
        if (!is.null(a)) e$attachments <- c(e$attachments, list(a))
      }
    }
    e$text <- sub("^\n", "", e$text)
    e$thinking <- paste(think, collapse = "\n")
    e$tool_calls <- tcs
    e$tool_results <- trs
    if (length(trs) && !nzchar(trimws(e$text))) e$role <- "tool"
    out[[length(out) + 1L]] <- e
  }
  out
}

.dairh_store_attach_inline <- function(c, attach_fn, call_id = NULL) {
  data <- tryCatch(c@data, error = function(e) NULL)
  type <- tryCatch(c@type, error = function(e) "image/png")
  if (is.null(data) || !nzchar(as.character(data))) return(NULL)
  raw <- tryCatch(base64enc::base64decode(sub("^data:[^,]*,", "", as.character(data))),
    error = function(e) NULL)
  if (is.null(raw) || !length(raw)) return(NULL)
  attach_fn(raw, as.character(type %||% "image/png"), call_id)
}

# ---- \u65E7\u7248\uFF08shinychat\uFF09\u5B58\u6863\u53EA\u8BFB\u5BFC\u5165-------------------------------------------------------

# \u626B\u65E7\u76EE\u5F55\uFF08conversations/<origin>/<scope>/c_*/record.json\uFF09\uFF0C\u53EA\u8BFB\uFF1B\u7A7A\u76EE\u5F55 \u2192 \u7A7A data.frame\u3002
.dairh_legacy_list <- function(legacy_dir = .dairh_history_dir()) {
  out <- data.frame(id = character(0), title = character(0), created_at = character(0),
    updated_at = character(0), path = character(0), stringsAsFactors = FALSE)
  if (is.null(legacy_dir) || !nzchar(legacy_dir) || !dir.exists(legacy_dir)) return(out)
  recs <- list.files(legacy_dir, pattern = "^record[.]json$", recursive = TRUE,
    full.names = TRUE)
  for (rp in recs) {
    j <- tryCatch(jsonlite::fromJSON(rp, simplifyVector = FALSE, encoding = "UTF-8"),
      error = function(e) .dairh_log_error("import", e))
    if (!is.list(j)) next
    id <- as.character(j$id %||% "")
    if (!nzchar(id)) next
    tf <- file.path(dirname(rp), "turns.jsonl")
    mt <- suppressWarnings(max(file.info(c(rp, tf))$mtime, na.rm = TRUE))
    mt_s <- if (is.finite(as.numeric(mt))) format(mt, "%Y-%m-%dT%H:%M:%OS3Z", tz = "UTC") else ""
    out <- rbind(out, data.frame(id = id,
      title = paste(as.character(j$title %||% ""), collapse = " "),
      created_at = mt_s, updated_at = mt_s, path = dirname(rp), stringsAsFactors = FALSE))
  }
  if (nrow(out)) out <- out[order(out$updated_at, decreasing = TRUE), , drop = FALSE]
  rownames(out) <- NULL
  out
}

# \u4E00\u4E2A\u5DF2\u5E8F\u5217\u5316\u7684 recorded \u5BF9\u8C61\u6811\uFF08contents_record \u5F62\u6001\uFF1Aversion/class/props\uFF09\u91CC\u7684\u5185\u5D4C\u56FE\u7247 \u2192 \u9644\u4EF6\u3002
.dairh_store_attach_recorded_image <- function(p, attach_fn, call_id = NULL) {
  data <- p$data
  if (is.null(data) || !nzchar(as.character(data %||% ""))) return(NULL)
  raw <- tryCatch(base64enc::base64decode(sub("^data:[^,]*,", "", as.character(data))),
    error = function(e) NULL)
  if (is.null(raw) || !length(raw)) return(NULL)
  attach_fn(raw, as.character(p$type %||% "image/png"), call_id)
}

# \u65E7\u7248\u5B58\u6863\u7684 recorded turns \u2192 \u5F00\u653E\u6761\u76EE\uFF08\u53EA\u8BFB\uFF09\u3002\u8FD4\u56DE entries\uFF08\u4E0D\u5199\u76D8\uFF09\u3002
.dairh_store_entries_from_recorded <- function(recs, attach_fn = NULL) {
  out <- list()
  for (rec in recs) {
    if (!is.list(rec) || !is.list(rec$props)) next
    role <- as.character(rec$props$role %||% "")
    if (!length(role) || !nzchar(role)) {
      cls <- as.character(rec$class %||% "")
      role <- switch(if (length(cls) == 1L) cls else "",
        "ellmer::UserTurn" = "user",
        "ellmer::AssistantTurn" = "assistant",
        "ellmer::SystemTurn" = "system",
        "")
    }
    if (!length(role) || !nzchar(role)) next
    e <- .dairh_store_entry_new(role)
    trs <- list()
    atts <- list()
    think <- character(0)
    tcs <- list()
    for (c in (rec$props$contents %||% list())) {
      cls <- paste(c$class %||% "", collapse = "/")
      p <- c$props
      if (!is.list(p)) next
      if (grepl("ContentToolRequest", cls, fixed = TRUE)) {
        tcs[[length(tcs) + 1L]] <- list(id = as.character(p$id %||% ""),
          name = as.character(p$name %||% ""), arguments = p$arguments %||% list())
      } else if (grepl("ContentToolResult", cls, fixed = TRUE)) {
        reqp <- if (is.list(p$request)) p$request$props else list()
        text <- character(0)
        tr_atts <- character(0)
        for (v in (p$value %||% list())) {
          if (!is.list(v)) next
          vcls <- paste(v$class %||% "", collapse = "/")
          if (grepl("ContentText", vcls, fixed = TRUE)) {
            text <- c(text, as.character(v$props$text %||% ""))
          } else if (grepl("ContentImageInline", vcls, fixed = TRUE) && is.function(attach_fn)) {
            a <- .dairh_store_attach_recorded_image(v$props, attach_fn,
              call_id = as.character(reqp$id %||% NULL))
            if (!is.null(a)) {
              atts[[length(atts) + 1L]] <- a
              tr_atts <- c(tr_atts, a$name)
            }
          }
        }
        trs[[length(trs) + 1L]] <- list(call_id = as.character(reqp$id %||% ""),
          tool = as.character(reqp$name %||% ""), text = paste(text, collapse = "\n"),
          attachments = tr_atts)
      } else if (grepl("ContentThinking", cls, fixed = TRUE)) {
        think <- c(think, as.character(p$thinking %||% ""))
      } else if (grepl("ContentText", cls, fixed = TRUE)) {
        e$text <- paste(c(e$text, as.character(p$text %||% "")), collapse = "\n")
      } else if (grepl("ContentImageInline", cls, fixed = TRUE) && is.function(attach_fn)) {
        a <- .dairh_store_attach_recorded_image(p, attach_fn, call_id = NULL)
        if (!is.null(a)) atts[[length(atts) + 1L]] <- a
      }
    }
    e$text <- sub("^\n", "", e$text)
    e$thinking <- paste(think, collapse = "\n")
    e$tool_calls <- tcs
    e$tool_results <- trs
    e$attachments <- atts
    # \u5DE5\u5177\u7ED3\u679C\u56DE\u5230 user \u8F6E\u91CC\u6CA1\u6709\u6B63\u6587 \u2192 \u8BB0\u4E3A tool \u6761\u76EE
    if (identical(role, "user") && length(trs) && !nzchar(trimws(e$text))) e$role <- "tool"
    out[[length(out) + 1L]] <- e
  }
  out
}

# \u65E7\u7248\u5B58\u6863\u53EA\u8BFB\u5BFC\u5165\uFF08\u6309\u9700\uFF09\uFF1A\u626B\u65E7\u76EE\u5F55\u7684 record.json\uFF0C\u628A\u6BCF\u4E2A\u4F1A\u8BDD\u7684 turns.jsonl
# \u8F6C\u6362\u6210 conversations-v2 \u683C\u5F0F\u5199\u5230\u65B0\u6839\u76EE\u5F55\u4E0B\u3002\u65E7\u76EE\u5F55\u4E0B\u53EA\u8C03\u7528\u8BFB\u64CD\u4F5C\uFF08readLines/readBin/
# file.info/fromJSON\uFF09\uFF0C\u7EDD\u4E0D\u5199/\u79FB/\u5220\u4EFB\u4F55\u6587\u4EF6\u3002conv_id \u7ED9\u5B9A\u65F6\u53EA\u5BFC\u5165\u90A3\u4E00\u4E2A\uFF1B\u5DF2\u5B58\u5728\uFF08\u4E14\u672A\u8981\u6C42 overwrite\uFF09
# \u7684\u8DF3\u8FC7\u3002\u8FD4\u56DE data.frame\uFF08id / legacy_id / title / status / messages / attachments / error\uFF09\u3002
.dairh_import_legacy_conversations <- function(legacy_dir = .dairh_history_dir(),
                                               root = .dairh_store_dir(),
                                               conv_id = NULL, overwrite = FALSE) {
  lst <- .dairh_legacy_list(legacy_dir)
  if (!is.null(conv_id) && length(conv_id) == 1L && nzchar(conv_id)) {
    lst <- lst[lst$id == conv_id, , drop = FALSE]
  }
  empty <- data.frame(id = character(0), legacy_id = character(0), title = character(0),
    status = character(0), messages = integer(0), attachments = integer(0),
    error = character(0), stringsAsFactors = FALSE)
  if (!nrow(lst)) return(empty)
  rows <- list()
  add <- function(id, legacy_id, title, status, n, k, err = "") {
    rows[[length(rows) + 1L]] <<- data.frame(id = id, legacy_id = legacy_id, title = title,
      status = status, messages = as.integer(n), attachments = as.integer(k),
      error = err, stringsAsFactors = FALSE)
  }
  for (i in seq_len(nrow(lst))) {
    legacy_id <- lst$id[[i]]
    title <- lst$title[[i]]
    src <- lst$path[[i]]
    target <- .dairh_store_sanitize_id(legacy_id)
    if (!.dairh_store_name_ok(target)) {
      add(legacy_id, legacy_id, title, "failed", 0L, 0L, "invalid id")
      next
    }
    if (.dairh_store_exists(target, root) && !isTRUE(overwrite)) {
      add(target, legacy_id, title, "skipped", 0L, 0L, "already exists")
      next
    }
    tf <- file.path(src, "turns.jsonl")
    lines <- tryCatch(readLines(tf, warn = FALSE, encoding = "UTF-8"),
      error = function(e) .dairh_log_error("import", e))
    if (is.null(lines)) {
      add(target, legacy_id, title, "failed", 0L, 0L, "turns.jsonl unreadable")
      next
    }
    if (isTRUE(overwrite) && dir.exists(.dairh_store_conv_dir(target, root))) {
      .dairh_store_delete(target, root)
    }
    recs <- list()
    for (l in lines) {
      if (!nzchar(trimws(l))) next
      entry <- tryCatch(jsonlite::fromJSON(l, simplifyVector = FALSE, encoding = "UTF-8"),
        error = function(e) .dairh_log_error("import", e))
      if (is.null(entry) || is.null(entry$data)) next
      rec <- tryCatch(jsonlite::unserializeJSON(entry$data), error = function(e) NULL)
      if (!is.null(rec)) recs[[length(recs) + 1L]] <- rec
    }
    n_att <- 0L
    attach_fn <- function(raw, mime, cid) {
      a <- .dairh_store_attach_raw(target, raw, mime, call_id = cid, root = root)
      n_att <<- n_att + 1L
      a
    }
    # \u5148\u5728\u5185\u5B58\u91CC\u628A\u5168\u90E8\u6761\u76EE\u8F6C\u597D\u5E76\u5199\u597D\u9644\u4EF6\uFF08\u9644\u4EF6\u5199\u5165\u8981\u5148\u6709\u76EE\u5F55\uFF09\uFF0C\u518D\u521B\u5EFA\u4F1A\u8BDD\u4E0E\u6D88\u606F\u884C
    .dairh_store_create(target, title = title, created_at = lst$created_at[[i]], root = root)
    entries <- tryCatch(.dairh_store_entries_from_recorded(recs, attach_fn = attach_fn),
      error = function(e) .dairh_log_error("import", e))
    n <- 0L
    for (e in (entries %||% list())) {
      ok <- tryCatch({
        .dairh_store_append(target, e, root = root, create = FALSE)
        TRUE
      }, error = function(err) .dairh_log_error("import", err, fallback = FALSE))
      if (isTRUE(ok)) n <- n + 1L
    }
    add(target, legacy_id, title, if (is.null(entries)) "failed" else "imported",
      n, n_att, if (is.null(entries)) "convert failed" else "")
  }
  out <- if (length(rows)) do.call(rbind, rows) else empty
  rownames(out) <- NULL
  out
}
