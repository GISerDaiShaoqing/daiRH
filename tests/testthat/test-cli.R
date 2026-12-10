# CLI command dispatcher tests (ASCII-only; Chinese via \uXXXX escapes)
# 0.11: /model and /effort switch the session snapshot and return "reset"
# with the new cfg attached as an attribute (the caller swaps it in before
# rebuilding -- avoids the list copy-semantics trap).

test_that("/model returns reset with swapped model in attr cfg", {
  cfg <- list(model = "model-a", reasoning_effort = "")
  act <- .dai_cli_command("/model model-b", agent = NULL, cfg = cfg)
  # as.character strips the cfg attribute (identical compares attributes too)
  expect_identical(as.character(act), "reset")
  expect_identical(attr(act, "cfg")$model, "model-b")
  # entry snapshot untouched (no copy-semantics bleed)
  expect_identical(cfg$model, "model-a")
})

test_that("/model with no argument only reports, keeps session", {
  cfg <- list(model = "model-a")
  out <- capture.output({
    act <- .dai_cli_command("/model", agent = NULL, cfg = cfg)
  })
  expect_identical(act, "ok")
  expect_true(any(grepl("model-a", out, fixed = TRUE)))
})

test_that("/effort switches known levels and off", {
  cfg <- list(model = "m", reasoning_effort = "")
  act <- .dai_cli_command("/effort high", agent = NULL, cfg = cfg)
  expect_identical(as.character(act), "reset")
  expect_identical(attr(act, "cfg")$reasoning_effort, "high")
  act2 <- .dai_cli_command("/effort minimal", agent = NULL,
    cfg = attr(act, "cfg"))
  expect_identical(attr(act2, "cfg")$reasoning_effort, "minimal")
  # off / Chinese label both map to the empty-string level
  act3 <- .dai_cli_command("/effort off", agent = NULL,
    cfg = attr(act2, "cfg"))
  expect_identical(attr(act3, "cfg")$reasoning_effort, "")
  act4 <- .dai_cli_command("/effort \u5173", agent = NULL,
    cfg = attr(act3, "cfg"))
  expect_identical(attr(act4, "cfg")$reasoning_effort, "")
})

test_that("/effort unknown level reports and keeps session", {
  cfg <- list(model = "m", reasoning_effort = "low")
  out <- capture.output({
    act <- .dai_cli_command("/effort turbo", agent = NULL, cfg = cfg)
  })
  expect_identical(act, "ok")
  expect_null(attr(act, "cfg"))
  expect_true(any(grepl("turbo", out, fixed = TRUE)))
})

test_that("/effort with no argument reports current level", {
  cfg <- list(model = "m", reasoning_effort = "high")
  out <- capture.output({
    act <- .dai_cli_command("/effort", agent = NULL, cfg = cfg)
  })
  expect_identical(act, "ok")
  expect_null(attr(act, "cfg"))
  expect_true(any(grepl("high", out, fixed = TRUE)))
})
