# 0.11 text-only endpoints: image_results=off keeps show_plot text-only. The
# history strip is a MANUAL tool (.dairh_history_strip_images) -- nothing is
# stripped at panel start. Real repro: a strata text-only model hit show_plot,
# errored, and the session could not resume after restart (image content
# replays into the client + drawer).
# 0.12: fixtures are recorded by ellmer itself (contents_record()) and
# rewritten lines are checked with ellmer's own replay validator.
# ASCII-only; Chinese via \uXXXX escapes

# A real archived line, the way shinychat stores it: ellmer's own recorder
# (contents_record()) + jsonlite::serializeJSON, wrapped as {seq, data}.
.dairh_test_image_line <- function() {
  live <- ellmer::Turn(role = "user", contents = list(
    ellmer::ContentToolResult(
      request = ellmer::ContentToolRequest(id = "c1", name = "show_plot",
        arguments = list(path = "x.png")),
      value = list(
        ellmer::ContentText("OK: kept text"),
        ellmer::ContentImageInline(data = "iVBORw0KGgo", type = "image/png")
      )
    )
  ))
  jsonlite::toJSON(list(seq = 1, data = jsonlite::serializeJSON(
    ellmer::contents_record(live))), auto_unbox = TRUE, null = "null")
}

# TRUE when every recorded object (version/class/props) in the tree carries a
# scalar double 1 as its version -- what ellmer's check_recorded() demands.
.dairh_all_versions_double <- function(x) {
  ok <- TRUE
  walk <- function(z) {
    if (!is.list(z)) return(invisible(NULL))
    nms <- names(z)
    if (!is.null(nms) && all(c("version", "class", "props") %in% nms)) {
      if (!(is.double(z$version) && length(z$version) == 1L && z$version == 1)) {
        ok <<- FALSE
      }
    }
    for (i in seq_along(z)) if (is.list(z[[i]])) walk(z[[i]])
    invisible(NULL)
  }
  walk(x)
  ok
}

test_that("config default keeps image_results on", {
  expect_true(isTRUE(dairh_config_default()$image_results))
})

test_that("show_plot returns text-only when image_results is off", {
  # show_plot \u7684\u8DEF\u5F84\u5B88\u536B\u53EA\u653E\u884C\u9879\u76EE\u76EE\u5F55\u5185\u2014\u2014\u5939\u5177\u5FC5\u987B\u5EFA\u5728 base \u4E0B
  tmpd <- file.path(dairh_base_dir(), paste0("dairh-vision-",
    as.integer(Sys.time()), "-", Sys.getpid()))
  dir.create(tmpd, recursive = TRUE, showWarnings = FALSE)
  on.exit(unlink(tmpd, recursive = TRUE, force = TRUE), add = TRUE)
  png_path <- file.path(tmpd, "p.png")
  grDevices::png(png_path, width = 240, height = 180)
  graphics::barplot(1:3)
  grDevices::dev.off()
  expect_true(file.exists(png_path))

  cfg <- dairh_config_default()
  cfg$image_results <- FALSE
  st <- .dairh_new_state(cfg)
  tools <- dairh_agent_tools(cfg, state = st)
  out <- .dairh_tool_invoke("show_plot", tools$show_plot,
    list(path = png_path), st)
  # text-only: a single ContentText in the result value, no image content
  expect_length(out@value, 1L)
  expect_true(grepl("ContentText",
    paste(class(out@value[[1]]), collapse = " ")))
  expect_true(grepl("image_results=off", out@value[[1]]@text, fixed = TRUE))

  # knob on keeps the rich content (text + image), existing 0.5 behavior
  cfg2 <- dairh_config_default()
  cfg2$image_results <- TRUE
  st2 <- .dairh_new_state(cfg2)
  tools2 <- dairh_agent_tools(cfg2, state = st2)
  out2 <- .dairh_tool_invoke("show_plot", tools2$show_plot,
    list(path = png_path), st2)
  expect_length(out2@value, 2L)
})

test_that("history strip removes image contents in place, keeps text and ui", {
  base <- file.path(tempdir(), paste0("daiRH-strip-",
    as.integer(Sys.time()), "-", Sys.getpid()))
  # shinychat layout: conversations/<origin>/<scope>/c_*/ -- recursion required
  d <- file.path(base, "chat-x", "scope", "c_img")
  dir.create(d, recursive = TRUE, showWarnings = FALSE)
  # record.json anchors the recursive scan (same lookup the auto-resume uses)
  writeLines("{}", file.path(d, "record.json"))
  on.exit(unlink(base, recursive = TRUE, force = TRUE), add = TRUE)
  # A REAL recorded turn from ellmer, not a hand-written lookalike. The 0.11
  # fixture used class "ellmer::Turn" with version = 1L and asserted the
  # output against the same wrong shape, while ellmer itself refuses such a
  # line ("Unsupported version 1.": integer 1L is not identical to double 1).
  line <- .dairh_test_image_line()
  writeLines(line, file.path(d, "turns.jsonl"))
  writeLines("{\"note\":\"image/png marker\"}", file.path(d, "ui.jsonl"))

  cfg <- dairh_config_default()
  cfg$history_dir <- base
  cfg$image_results <- FALSE
  expect_identical(.dairh_history_strip_images(cfg), 1L)
  ln <- readLines(file.path(d, "turns.jsonl"), warn = FALSE)
  expect_length(ln, 1L)
  t2 <- jsonlite::unserializeJSON(
    jsonlite::fromJSON(ln, simplifyVector = FALSE)$data)
  s <- paste(deparse(t2), collapse = "")
  expect_false(grepl("ContentImageInline", s))
  expect_false(grepl("iVBORw0KGgo", s))
  expect_true(grepl("kept text", s, fixed = TRUE))
  # The rewritten line must pass ellmer's OWN replay validator -- the one
  # shinychat runs when a conversation is opened.
  expect_true(.dairh_turn_replays(t2))
  expect_identical(t2$version, 1)
  expect_type(t2$version, "double")
  # ui.jsonl untouched: drawer keeps showing the image
  expect_true(grepl("image/png",
    readLines(file.path(d, "ui.jsonl"), warn = FALSE), fixed = TRUE))

  cfg2 <- dairh_config_default()
  cfg2$history_dir <- base
  cfg2$image_results <- TRUE
  expect_identical(.dairh_history_strip_images(cfg2), 0L)
})

# 0.12: a stored recorded version that is not double 1 is normalized before the
# rewritten line goes back. Real incident: a manual restore wrote integer 1L
# into two archived conversations and ellmer refused to open either.
test_that("strip normalizes integer recorded versions before writing back", {
  base <- file.path(tempdir(), paste0("daiRH-strip-fix-",
    as.integer(Sys.time()), "-", Sys.getpid()))
  d <- file.path(base, "chat-x", "scope", "c_img")
  dir.create(d, recursive = TRUE, showWarnings = FALSE)
  writeLines("{}", file.path(d, "record.json"))
  on.exit(unlink(base, recursive = TRUE, force = TRUE), add = TRUE)

  turn <- jsonlite::unserializeJSON(jsonlite::fromJSON(.dairh_test_image_line(),
    simplifyVector = FALSE)$data)
  turn$version <- 1L
  turn$props$contents[[1]]$version <- 1L
  turn$props$contents[[1]]$props$value[[1]]$version <- "1"
  # reproduces the incident: ellmer's validator rejects what looks like "1"
  expect_false(.dairh_turn_replays(turn))
  writeLines(jsonlite::toJSON(list(seq = 1, data = jsonlite::serializeJSON(turn)),
    auto_unbox = TRUE, null = "null"), file.path(d, "turns.jsonl"))
  writeLines("{\"note\":\"image/png marker\"}", file.path(d, "ui.jsonl"))

  cfg <- dairh_config_default()
  cfg$history_dir <- base
  cfg$image_results <- FALSE
  expect_identical(.dairh_history_strip_images(cfg), 1L)
  t2 <- jsonlite::unserializeJSON(jsonlite::fromJSON(
    readLines(file.path(d, "turns.jsonl"), warn = FALSE),
    simplifyVector = FALSE)$data)
  expect_true(.dairh_turn_replays(t2))
  expect_true(.dairh_all_versions_double(t2))
})

# 0.12: the version fixer touches only the version field -- everything else,
# including a version that is not 1 at all, is left exactly as it was.
test_that("version fixer rewrites only non-double 1 versions", {
  x <- list(version = 1L, class = "a::B", props = list(v = 2, n = NULL, l = list(
    list(version = "1", class = "c::D", props = list()),
    list(version = 2, class = "e::F", props = list()),
    list(version = 1, class = "g::H", props = list()))))
  y <- .dairh_recorded_version_fix(x)
  expect_identical(y$version, 1)
  expect_identical(y$props$l[[1]]$version, 1)
  expect_identical(y$props$l[[2]]$version, 2)
  expect_identical(y$props$l[[3]]$version, 1)
  expect_null(y$props$n)
  expect_identical(names(y$props), c("v", "n", "l"))
  expect_identical(.dairh_recorded_version_fix("scalar"), "scalar")
  expect_identical(.dairh_recorded_version_fix(NULL), NULL)
})

# 0.12: a rewrite that would not replay is never written. Before the guard the
# strip replaced the file with a line ellmer would refuse on the next open.
test_that("strip leaves a conversation untouched when the rewrite cannot replay", {
  base <- file.path(tempdir(), paste0("daiRH-strip-skip-",
    as.integer(Sys.time()), "-", Sys.getpid()))
  d <- file.path(base, "chat-x", "scope", "c_img")
  dir.create(d, recursive = TRUE, showWarnings = FALSE)
  writeLines("{}", file.path(d, "record.json"))
  on.exit(unlink(base, recursive = TRUE, force = TRUE), add = TRUE)

  turn <- jsonlite::unserializeJSON(jsonlite::fromJSON(.dairh_test_image_line(),
    simplifyVector = FALSE)$data)
  # a sibling recorded object no class can replay: stripping the image cannot
  # make this line openable, so the whole file must be left alone
  turn$props$contents[[1]]$props$request <- list(
    version = 1, class = "ellmer::NoSuchContent", props = list())
  original <- as.character(jsonlite::toJSON(list(seq = 1,
    data = jsonlite::serializeJSON(turn)), auto_unbox = TRUE, null = "null"))
  writeLines(original, file.path(d, "turns.jsonl"))
  writeLines("{\"note\":\"image/png marker\"}", file.path(d, "ui.jsonl"))

  cfg <- dairh_config_default()
  cfg$history_dir <- base
  cfg$image_results <- FALSE
  warned <- NULL
  n <- withCallingHandlers(.dairh_history_strip_images(cfg),
    warning = function(w) {
      warned <<- c(warned, conditionMessage(w))
      invokeRestart("muffleWarning")
    })
  expect_identical(n, 0L)
  expect_length(warned, 1L)
  expect_false(file.exists(file.path(d, "turns.jsonl.pre-strip.bak")))
  expect_identical(readLines(file.path(d, "turns.jsonl"), warn = FALSE),
    original)
})

# 0.11 graphics prelude: nested callr children on Windows default png() to the
# GDI device, which cannot start without a display context (real repro: the
# background panel -> run_r_code chain failed with "unable to start png()
# device" while the main session plotted fine). The prelude masks
# png/jpeg/bmp/tiff in the eval env: directory pre-check + units=px on all
# platforms; the cairo type override is WINDOWS-ONLY (0.11 follow-up: the
# macOS CI runner opened the forced-cairo device with no error and no file,
# while the platform default in the same process rendered fine -- don't
# perturb platforms the bug never touched).
test_that("graphics prelude masks raster devices with platform-aware defaults", {
  e <- new.env(parent = .GlobalEnv)
  expect_true(isTRUE(.dairh_graphics_prelude(e)))
  expect_true(is.function(e$png))
  # type policy: forced cairo on Windows (the GDI rescue); elsewhere the
  # formal is absent so the platform default (quartz on macOS) stays intact
  if (identical(.Platform$OS.type, "windows")) {
    expect_identical(formals(e$png)$type, "cairo")
  } else {
    expect_null(formals(e$png)$type)
  }
  # masked device actually works on this platform's own default
  f <- file.path(tempdir(), paste0("daiRH-prelude-", Sys.getpid(), ".png"))
  on.exit(unlink(f, force = TRUE), add = TRUE)
  e$f <- f # the local expr evaluates in e: lookups do NOT see the test frame
  local({
    png(f)
    graphics::barplot(1:3)
    dev.off()
  }, envir = e)
  # on failure, ship the environment facts so the next CI log is conclusive
  if (!file.exists(f) || identical(file.info(f)$size > 0, FALSE)) {
    fail(paste0("masked png produced no file; bitmapType=",
      getOption("bitmapType") %||% "<unset>",
      " cairo=", isTRUE(capabilities("cairo")),
      " aqua=", isTRUE(capabilities("aqua")),
      " devs=", paste(names(dev.list()), collapse = ",")))
  }
  expect_true(file.exists(f) && identical(file.info(f)$size > 0, TRUE))
  # units defaults to px (the res-given inches trap) and callers may override
  expect_identical(formals(e$png)$units, "px")
  # missing target directory -> actionable message, not a bare device error
  err <- tryCatch({
    e$png(file.path(tempdir(), "daiRH-no-such-dir", "x.png"))
    "no-error"
  }, error = function(e) conditionMessage(e))
  expect_true(grepl("\u76EE\u6807\u76EE\u5F55\u4E0D\u5B58\u5728", err))
})

test_that("run_r_code draws a png via the prelude (end-to-end)", {
  skip_if_not_installed("callr")
  dir <- file.path(tempdir(), paste0("daiRH-runr-plot-",
    as.integer(Sys.time()), "-", Sys.getpid()))
  dir.create(dir, recursive = TRUE, showWarnings = FALSE)
  on.exit(unlink(dir, recursive = TRUE, force = TRUE), add = TRUE)
  f <- normalizePath(file.path(dir, "p.png"), winslash = "/",
    mustWork = FALSE) # tempdir() \u5E26 backslash\uFF0C\u5D4C\u8FDB\u4EE3\u7801\u4E32\u4F1A\u649E \U \u8F6C\u4E49
  out <- .dai_run_r_code(sprintf(
    "png(\"%s\"); plot(1:3); dev.off()", f), 60)
  expect_true(startsWith(out, "OK"))
  expect_true(file.exists(f) && file.info(f)$size > 0)
  # 0.11.1: prove the mask actually runs INSIDE this child. The bare callr
  # closure cannot see the daiRH namespace (serialization severs the link;
  # the old bare call was silently swallowed by tryCatch, so the mask never
  # ran in this process and dev/CI kept passing only because the
  # platform-default png also happens to write the file). The masked png
  # defaults units="px"; the base device defaults "in" -- printing the
  # formal inside the child pins the prelude to the only process it was
  # built for.
  out <- .dai_run_r_code(paste0(
    "png(tempfile(fileext=\".png\")); ",
    "cat(formals(png)$units); dev.off()"), 60)
  expect_match(out, "px", fixed = TRUE)
})
