# 0.12 regression for the settings form. Shiny fires an observeEvent when an
# input goes from absent to its initial value -- which is exactly what happens
# when the settings modal opens. The preset dropdown therefore starts on a
# neutral sentinel (.dairh_preset_keep): before, it started on the first preset
# and the fill-in handler stamped "Ollama" over the saved configuration.
# ASCII-only; Chinese via \uXXXX escapes

# runs the real settings observers under testServer and records every update
# shiny is asked to send back to the browser
run_settings <- function(cfg, on_saved = NULL) {
  msgs <- list()
  srv <- function(input, output, session) {
    # shiny's updaters call sendInputMessage(inputId, message): the input id
    # arrives as the first argument, the message carries the changed fields
    session$sendInputMessage <- function(type, msg) {
      msgs[[length(msgs) + 1L]] <<- list(id = type, value = msg$value)
    }
    dairh_settings_observers(input, output, session, cfg, standalone = FALSE,
      on_saved = on_saved)
  }
  list(
    server = srv,
    updates = function(id = NULL) {
      out <- msgs
      if (!is.null(id)) out <- out[vapply(out, function(m) identical(m$id, id), TRUE)]
      out
    }
  )
}

test_that("settings: the initial preset value leaves the saved configuration alone", {
  cfg <- list(provider = "openai_compatible", base_url = "https://api.deepseek.com",
    model = "deepseek-chat", api_key = "sk-user", api_key_env = "")
  rs <- run_settings(cfg)
  shiny::testServer(rs$server, {
    # what the browser sends when the modal opens: every input at its initial
    # (saved) value
    session$setInputs(
      dai_preset = daiRH:::.dairh_preset_keep,
      dai_provider = "openai_compatible",
      dai_base_url = "https://api.deepseek.com",
      dai_model = "deepseek-chat",
      dai_key = "sk-user",
      dai_key_env = ""
    )
  })
  expect_length(rs$updates(), 0L)
})

test_that("settings: picking a preset still fills the form in", {
  cfg <- list(provider = "ollama", base_url = "http://localhost:11434",
    model = "gemma4:12b", api_key = "", api_key_env = "")
  rs <- run_settings(cfg)
  shiny::testServer(rs$server, {
    session$setInputs(dai_preset = daiRH:::.dairh_preset_keep,
      dai_provider = "ollama", dai_base_url = "http://localhost:11434",
      dai_model = "gemma4:12b", dai_key = "", dai_key_env = "")
    session$setInputs(dai_preset = "deepseek.reasoner")
  })
  ids <- vapply(rs$updates(), function(m) m$id, "")
  expect_true("dai_provider" %in% ids)
  expect_true("dai_base_url" %in% ids)
  expect_true("dai_model" %in% ids)
  expect_identical(rs$updates("dai_provider")[[1]]$value, "openai_compatible")
  expect_identical(rs$updates("dai_base_url")[[1]]$value, "https://api.deepseek.com")
  expect_identical(rs$updates("dai_model")[[1]]$value, "deepseek-reasoner")
})

test_that("settings: switching to magpie clears base_url and shows the discovered address", {
  withr::local_options(daiRH.magpie_base_url = "http://127.0.0.1:18425/v1")
  cfg <- list(provider = "ollama", base_url = "http://localhost:11434",
    model = "gemma4:12b", api_key = "", api_key_env = "")
  rs <- run_settings(cfg)
  shiny::testServer(rs$server, {
    session$setInputs(dai_preset = daiRH:::.dairh_preset_keep,
      dai_provider = "ollama", dai_base_url = "http://localhost:11434",
      dai_model = "gemma4:12b", dai_key = "", dai_key_env = "")
    # opening the form is not a switch
    expect_length(rs$updates("dai_base_url"), 0L)
    expect_null(session$getOutput("dai_provider_hint"))

    session$setInputs(dai_provider = "magpie")
    # the old endpoint would otherwise keep receiving the requests
    expect_identical(rs$updates("dai_base_url")[[1]]$value, "")
    # the browser applies that update: the hint then names the found address
    session$setInputs(dai_base_url = "")
    html <- paste(as.character(session$getOutput("dai_provider_hint")), collapse = "")
    expect_match(html, "127.0.0.1:18425", fixed = TRUE)
  })
})

test_that("settings: a saved magpie override survives reopening the form", {
  withr::local_options(daiRH.magpie_base_url = "http://127.0.0.1:18425/v1")
  cfg <- list(provider = "magpie", base_url = "http://10.0.0.5:3425/v1",
    model = "auto/glm-5.3", api_key = "", api_key_env = "")
  rs <- run_settings(cfg)
  shiny::testServer(rs$server, {
    session$setInputs(dai_preset = daiRH:::.dairh_preset_keep,
      dai_provider = "magpie", dai_base_url = "http://10.0.0.5:3425/v1",
      dai_model = "auto/glm-5.3", dai_key = "", dai_key_env = "")
    expect_length(rs$updates(), 0L)
    # the hint names the address actually in use
    html <- paste(as.character(session$getOutput("dai_provider_hint")), collapse = "")
    expect_match(html, "10.0.0.5:3425", fixed = TRUE)
    expect_false(grepl("18425", html, fixed = TRUE))
  })
})

test_that("settings: a base_url of auto resolves like a blank one", {
  # what magpie's Agents page leaves in config.json after connecting daiRH
  withr::local_options(daiRH.magpie_base_url = "http://127.0.0.1:18425/v1")
  cfg <- list(provider = "magpie", base_url = "auto", model = "auto/glm-5.3",
    api_key = "", api_key_env = "")
  rs <- run_settings(cfg)
  shiny::testServer(rs$server, {
    session$setInputs(dai_preset = daiRH:::.dairh_preset_keep,
      dai_provider = "magpie", dai_base_url = "auto",
      dai_model = "auto/glm-5.3", dai_key = "", dai_key_env = "")
    expect_length(rs$updates(), 0L)
    # the hint names the discovered address, not the placeholder
    html <- paste(as.character(session$getOutput("dai_provider_hint")), collapse = "")
    expect_match(html, "127.0.0.1:18425", fixed = TRUE)
    expect_match(html, "auto", fixed = TRUE)
  })
})

test_that("settings: a directly typed key gets a plaintext notice, env forms do not", {
  withr::local_options(daiRH.config_path = "C:/tmp/daiRH/config/config.json")
  rs <- run_settings(list(provider = "openai_compatible", base_url = "",
    model = "", api_key = "", api_key_env = ""))
  shiny::testServer(rs$server, {
    session$setInputs(dai_key = "")
    expect_null(session$getOutput("dai_key_hint"))
    session$setInputs(dai_key = "sk-plain")
    html <- paste(as.character(session$getOutput("dai_key_hint")), collapse = "")
    expect_match(html, "config.json", fixed = TRUE)
    # both ways of naming an environment variable are already safe
    session$setInputs(dai_key = "env:MY_KEY")
    expect_null(session$getOutput("dai_key_hint"))
    session$setInputs(dai_key = "MY_KEY")
    expect_null(session$getOutput("dai_key_hint"))
  })
})

test_that("settings: saving in the panel hands the new config to on_saved", {
  cfg_path <- file.path(tempdir(), paste0("daiRH-settings-save-", Sys.getpid(), ".json"))
  withr::defer(unlink(cfg_path, force = TRUE))
  withr::local_options(daiRH.config_path = cfg_path)
  got <- NULL
  rs <- run_settings(list(provider = "ollama", base_url = "http://localhost:11434",
    model = "m", api_key = "", api_key_env = ""),
    on_saved = function(new_cfg) {
      got <<- new_cfg
      TRUE
    })
  shiny::testServer(rs$server, {
    session$setInputs(
      dai_preset = daiRH:::.dairh_preset_keep,
      dai_provider = "ollama", dai_base_url = "http://localhost:11434", dai_model = "m",
      dai_key = "", dai_key_env = "", dai_temp = 0.7, dai_effort = "", dai_max_steps = 12,
      dai_run_mode = "bg", dai_mode = "build", dai_allow_edit = TRUE, dai_allow_run = TRUE,
      dai_restrict = TRUE, dai_confirm = "off", dai_confirm_timeout = 120,
      dai_confirm_tools = "", dai_context_window = NA, dai_compact_hint = 0.7,
      dai_trace = TRUE, dai_trace_dir = "", dai_tools_profile = "", dai_history = TRUE,
      dai_history_dir = "", dai_history_title = TRUE, dai_allow_subagent = TRUE,
      dai_subagent_steps = 8, dai_delegate_conc = 2, dai_delegate_wall = 600,
      dai_delegate_model = "", dai_title_model = "", dai_delegate_provider = "",
      dai_delegate_base_url = "", dai_delegate_key_env = "", dai_title_provider = "",
      dai_title_base_url = "", dai_title_key_env = "", dai_compact_model = "small",
      dai_compact_provider = "", dai_compact_base_url = "", dai_compact_key_env = "",
      dai_show_thinking = TRUE, dai_image_results = TRUE, dai_extra = "",
      dai_project_brief = TRUE, dai_bg = "", dai_bg_file = NULL, dai_mascot = "",
      dai_mascot_file = NULL, dai_review = TRUE, dai_review_model = "small",
      dai_review_tools = "rv_a,rv_b"
    )
    expect_null(got) # nothing is applied before the save button
    session$setInputs(dai_save = 1)
  })
  expect_true(is.list(got))
  expect_true(isTRUE(got$review))
  expect_identical(got$review_model, "small")
  expect_identical(got$review_tools, "rv_a,rv_b")
  expect_identical(got$compact_model, "small")
  saved <- jsonlite::fromJSON(cfg_path, simplifyVector = FALSE)
  expect_true(isTRUE(saved$review))
  expect_identical(saved$review_tools, "rv_a,rv_b")
})

test_that("settings: leaving magpie for another provider does not touch base_url", {
  cfg <- list(provider = "magpie", base_url = "", model = "auto/glm-5.3",
    api_key = "", api_key_env = "")
  rs <- run_settings(cfg)
  shiny::testServer(rs$server, {
    session$setInputs(dai_provider = "magpie", dai_base_url = "http://10.0.0.9:3425/v1",
      dai_preset = daiRH:::.dairh_preset_keep, dai_model = "m", dai_key = "", dai_key_env = "")
    session$setInputs(dai_provider = "openai_compatible")
    expect_length(rs$updates("dai_base_url"), 0L)
    expect_null(session$getOutput("dai_provider_hint"))
  })
})
