# 0.11 text-only endpoints: image_results=off keeps show_plot text-only and
# quarantines image-carrying history sessions at panel start. Real repro:
# a strata text-only model hit show_plot, errored, and the session could not
# resume after restart (image content replays into the client + drawer).
# ASCII-only; Chinese via \uXXXX escapes

test_that("config default keeps image_results on", {
  expect_true(isTRUE(dairh_config_default()$image_results))
})

test_that("show_plot returns text-only when image_results is off", {
  # show_plot 的路径守卫只放行项目目录内——夹具必须建在 base 下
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
  # shinychat layout: conversations/<origin>/<scope>/c_*/ — recursion required
  d <- file.path(base, "chat-x", "scope", "c_img")
  dir.create(d, recursive = TRUE, showWarnings = FALSE)
  # record.json 是递归扫描的锚点（与自动续接同款定位）
  writeLines("{}", file.path(d, "record.json"))
  on.exit(unlink(base, recursive = TRUE, force = TRUE), add = TRUE)
  turn <- list(version = 1L, class = "ellmer::Turn", props = list(contents = list(
    list(version = 1L, class = "ellmer::ContentToolResult", props = list(value = list(
      list(version = 1L, class = "ellmer::ContentText",
        props = list(text = "OK: kept text")),
      list(version = 1L, class = "ellmer::ContentImageInline",
        props = list(type = "image/png", data = "iVBORw0KGgo"))
    )))
  )))
  line <- jsonlite::toJSON(list(seq = 1,
    data = jsonlite::serializeJSON(turn)), auto_unbox = TRUE, null = "null")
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
  # 结构校验与 ellmer 的重放校验器同款（套娃损坏的回归靶：
  # version 必须是标量 1、class 必须是单字符串，否则会话打不开）
  expect_identical(t2$version, 1L)
  expect_true(is.character(t2$class) && length(t2$class) == 1L)
  expect_true(is.list(t2$props))
  # ui.jsonl untouched: drawer keeps showing the image
  expect_true(grepl("image/png",
    readLines(file.path(d, "ui.jsonl"), warn = FALSE), fixed = TRUE))

  cfg2 <- dairh_config_default()
  cfg2$history_dir <- base
  cfg2$image_results <- TRUE
  expect_identical(.dairh_history_strip_images(cfg2), 0L)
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
    mustWork = FALSE) # tempdir() 带 backslash，嵌进代码串会撞 \U 转义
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
