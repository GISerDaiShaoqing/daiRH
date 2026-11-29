# opencode session header injection (ASCII-only test file)

test_that("opencode gateway gets a stable x-opencode-session header", {
  h <- daiRH:::.dai_session_headers("https://opencode.ai/inference/go/openai/v1")
  expect_type(h, "character")
  expect_true(!is.null(h[["x-opencode-session"]]))
  expect_match(h[["x-opencode-session"]], "^daiRH-")

  h2 <- daiRH:::.dai_session_headers("https://opencode.ai/inference/go/openai/v1")
  # header type/value regenerates per client, always well-formed
  expect_match(h2[["x-opencode-session"]], "^daiRH-")
})

test_that("non-opencode endpoints get no session header", {
  expect_null(daiRH:::.dai_session_headers("https://api.deepseek.com"))
  expect_null(daiRH:::.dai_session_headers("http://192.0.2.55:11434/v1"))
})

test_that("openai_compatible client constructs without session headers (deepseek-like)", {
  cfg <- list(
    provider = "openai_compatible",
    base_url = "https://api.deepseek.com",
    model = "deepseek-chat",
    api_key = "sk-test",
    api_key_env = "",
    temperature = 0.2
  )
  cl <- daiRH::dairh_client(cfg)
  expect_s3_class(cl, "Chat")
})

test_that("opencode-style client constructs with session headers", {
  cfg <- list(
    provider = "openai_compatible",
    base_url = "https://opencode.ai/inference/go/openai/v1",
    model = "glm-5.3-flash",
    api_key = "oc_test",
    api_key_env = "",
    temperature = 0.7
  )
  cl <- daiRH::dairh_client(cfg)
  expect_s3_class(cl, "Chat")
})

# 0.7: rate env attached to every client; reasoning_effort accepted at construction
test_that("dairh_client attaches the rate env and accepts reasoning_effort", {
  cfg <- list(
    provider = "openai_compatible",
    base_url = "https://api.deepseek.com",
    model = "deepseek-chat",
    api_key = "sk-test",
    api_key_env = "",
    temperature = 0.2
  )
  cl <- daiRH::dairh_client(cfg)
  expect_true(is.environment(attr(cl, ".dairh_rate")))

  cfg2 <- cfg
  cfg2$base_url <- "http://127.0.0.1:9/v1" # never contacted at construction
  cfg2$reasoning_effort <- "high"
  cl2 <- daiRH::dairh_client(cfg2)
  expect_s3_class(cl2, "Chat")
  expect_true(is.environment(attr(cl2, ".dairh_rate")))
})

# 0.9: three gateway protocol modes - Responses (openai) and Messages (anthropic)
test_that("dairh_client builds Responses and Messages providers offline", {
  cfg <- list(
    provider = "openai",
    base_url = "http://127.0.0.1:9/v1", # never contacted at construction
    model = "m1",
    api_key = "sk-test",
    api_key_env = "",
    temperature = 0.2
  )
  cl <- daiRH::dairh_client(cfg)
  expect_s3_class(cl, "Chat")
  expect_true(is.environment(attr(cl, ".dairh_rate")))

  cfg$provider <- "anthropic"
  cl2 <- daiRH::dairh_client(cfg)
  expect_s3_class(cl2, "Chat")
  expect_true(is.environment(attr(cl2, ".dairh_rate")))
})

test_that("provider norm maps gateway template ids and rejects unknowns", {
  expect_identical(daiRH:::.dairh_norm_provider("opencode-go-chat"),
    "openai_compatible")
  expect_identical(daiRH:::.dairh_norm_provider("opencode-go-messages"),
    "anthropic")
  expect_identical(daiRH:::.dairh_norm_provider("opencode-go-responses"),
    "openai")
  expect_error(daiRH:::.dairh_norm_provider("nonsense-provider"), "provider")
})

# 0.9: gateway presets ship builtin model lists for all three protocol modes
test_that("gateway presets ship builtin model lists for all three modes", {
  p <- daiRH:::DAI_LLM_PRESETS
  expect_identical(p$`opencode.go.chat`$provider, "openai_compatible")
  expect_identical(p$`opencode.go.responses`$provider, "openai")
  expect_identical(p$`opencode.go.messages`$provider, "anthropic")
  expect_true("gpt-6-luna" %in% p$`opencode.go.responses`$models)
  expect_true("minimax-m3" %in% p$`opencode.go.messages`$models)
  expect_true(length(p$`opencode.go.chat`$models) >= 15)
})

# 0.9: temperature = NA omits the param (some models reject it with HTTP 400)
test_that("temperature NA omits the param; finite value keeps it", {
  p1 <- daiRH:::.dai_build_params(NA_real_, "")
  expect_false("temperature" %in% names(p1))
  p2 <- daiRH:::.dai_build_params(0.5, "")
  expect_equal(p2$temperature, 0.5)
  p3 <- daiRH:::.dai_build_params(NA_real_, "high")
  expect_false("temperature" %in% names(p3))
  expect_true("reasoning_effort" %in% names(p3))
})

# 0.9 regression: default 0.7 applies only when the field is MISSING;
# an explicitly-set NA must survive coalescing (it means "do not send")
test_that("temperature resolution: default only when missing; NA stays NA", {
  expect_equal(daiRH:::.dai_resolve_temperature(list()), 0.7)
  expect_true(is.na(daiRH:::.dai_resolve_temperature(list(temperature = NA_real_))))
  expect_equal(daiRH:::.dai_resolve_temperature(list(temperature = 0.5)), 0.5)
})

# 0.10: cross-gateway auxiliary endpoint resolution (delegate/title six flat fields)
test_that("aux field reader treats blanks and NA sentinel as empty", {
  f <- daiRH:::.dairh_aux_field
  expect_identical(f(list(), "delegate_base_url"), "")
  expect_identical(f(list(delegate_base_url = "  "), "delegate_base_url"), "")
  expect_identical(f(list(delegate_base_url = "NA"), "delegate_base_url"), "")
  expect_identical(f(list(delegate_base_url = NA), "delegate_base_url"), "")
  expect_identical(f(list(delegate_base_url = " https://x/v1 "),
    "delegate_base_url"), "https://x/v1")
})

test_that("aux cfg inherits main config when all six fields are empty", {
  cfg <- dairh_config_default()
  cfg2 <- daiRH:::.dairh_aux_cfg(cfg, "delegate")
  expect_identical(cfg2$provider, cfg$provider)
  expect_identical(cfg2$base_url, cfg$base_url)
  expect_identical(cfg2$api_key_env, cfg$api_key_env)
  expect_equal(cfg2$temperature, cfg$temperature)
})

test_that("aux cfg applies overrides and strips temperature/effort cross-gateway", {
  cfg <- dairh_config_default()
  cfg$temperature <- 0.2
  cfg$reasoning_effort <- "high"
  cfg$delegate_provider <- "anthropic"
  cfg$delegate_base_url <- " https://example.invalid/anthropic/v1 "
  cfg$delegate_api_key_env <- "AUX_KEY"
  out <- daiRH:::.dairh_aux_cfg(cfg, "delegate")
  expect_identical(out$provider, "anthropic")
  expect_identical(out$base_url, "https://example.invalid/anthropic/v1")
  expect_identical(out$api_key_env, "AUX_KEY")
  expect_identical(out$api_key, "")
  expect_true(is.na(out$temperature))
  expect_identical(out$reasoning_effort, "")
})

test_that("partial aux overrides still strip temperature/effort", {
  cfg <- dairh_config_default()
  cfg$title_base_url <- "https://example.invalid/v1"
  out <- daiRH:::.dairh_aux_cfg(cfg, "title")
  expect_identical(out$base_url, "https://example.invalid/v1")
  expect_identical(out$provider, cfg$provider)
  expect_true(is.na(out$temperature))
})

# 0.10: usage ledger carries base_url so same-model cross-gateway stays separable
test_that("usage jsonl rows include base_url when provided", {
  tmp <- file.path(tempdir(), paste0("daiRH-test-usage-url-",
    as.integer(Sys.time()), "-", Sys.getpid()))
  dir.create(tmp, recursive = TRUE)
  options(daiRH.usage_dir = tmp)
  on.exit(options(daiRH.usage_dir = NULL), add = TRUE)

  daiRH:::.dairh_usage_log("m1", list(input = 10, output = 5,
    base_url = "https://example.invalid/v1"), ok = TRUE)
  p <- file.path(tmp, "usage.jsonl")
  expect_true(file.exists(p))
  line <- jsonlite::fromJSON(p, simplifyVector = TRUE)
  expect_identical(as.character(line$base_url[[1]]), "https://example.invalid/v1")

  # rows without base_url stay lean (backward compatible)
  daiRH:::.dairh_usage_log("m1", list(input = 1, output = 1), ok = TRUE)
  lines <- readLines(p, warn = FALSE)
  expect_false(grepl("base_url", lines[[length(lines)]], fixed = TRUE))
})

# 0.10: auxiliary endpoints construct offline for all four providers
test_that("aux endpoint client constructs offline for all providers", {
  for (pv in c("ollama", "openai_compatible", "openai", "anthropic")) {
    cfg <- dairh_config_default()
    cfg$provider <- pv
    cfg$model <- "dummy-model"
    cfg$base_url <- "https://example.invalid/v1"
    cfg$api_key_env <- "DAI_AUX_TEST_KEY"
    cl <- daiRH:::.dairh_aux_cfg(cfg, "delegate")
    out <- tryCatch(dairh_client(cl, system_prompt = "x"),
      error = function(e) NULL)
    expect_false(is.null(out), info = pv)
  }
})
