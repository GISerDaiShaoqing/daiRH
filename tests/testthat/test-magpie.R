# 0.12 magpie local gateway: provider wiring, address auto-discovery and the
# Agent plugin generator.
#
# The resolver must never touch the network and never throw. Tests point it at
# a temp config dir so they do not depend on a magpie running on the machine.
# ASCII-only; Chinese via \uXXXX escapes

tmp_dir <- function(prefix) {
  d <- file.path(tempdir(), paste0(prefix, as.integer(Sys.time()), "-",
    Sys.getpid(), "-", sample.int(1e6, 1)))
  dir.create(d, recursive = TRUE, showWarnings = FALSE)
  d
}

# isolate the resolver from the machine it runs on
local_magpie <- function(d, env = parent.frame()) {
  withr::local_options(daiRH.magpie_dir = d, daiRH.magpie_base_url = NULL,
    .local_envir = env)
  withr::local_envvar(MAGPIE_ADDR = NA, .local_envir = env)
}

test_that("magpie provider is a first-class value", {
  expect_identical(daiRH:::.dairh_norm_provider("magpie"), "magpie")
  expect_identical(daiRH:::.dairh_norm_provider("Magpie"), "magpie")
  expect_identical(daiRH:::.dairh_norm_provider(" magpie "), "magpie")
  ch <- daiRH:::.dairh_provider_choices()
  expect_true("magpie" %in% ch)
  expect_match(names(ch)[ch == "magpie"], "magpie", fixed = TRUE)
  expect_error(daiRH:::.dairh_norm_provider("nonsense"), "provider")

  tmp <- tmp_dir("daiRH-magpie-cfg-")
  withr::local_options(daiRH.config_path = file.path(tmp, "config.json"))
  dairh_config_set(provider = "magpie", base_url = "", model = "auto/glm-5.3")
  got <- dairh_config_get()
  expect_identical(got$provider, "magpie")
  expect_identical(got$base_url, "")
  expect_identical(got$model, "auto/glm-5.3")
})

test_that("magpie root: the default address when nothing is configured", {
  d <- tmp_dir("daiRH-magpie-empty-")
  withr::defer(unlink(d, recursive = TRUE, force = TRUE))
  local_magpie(d)
  expect_identical(daiRH:::.dairh_magpie_root(), "127.0.0.1:3425")
  expect_identical(daiRH:::.dairh_magpie_base_url(), "http://127.0.0.1:3425/v1")
  # a config dir that does not exist at all
  withr::local_options(daiRH.magpie_dir = file.path(d, "nope"))
  expect_identical(daiRH:::.dairh_magpie_base_url(), "http://127.0.0.1:3425/v1")
})

test_that("magpie root: settings.json port, else the gateway.json runtime record", {
  d <- tmp_dir("daiRH-magpie-files-")
  withr::defer(unlink(d, recursive = TRUE, force = TRUE))
  local_magpie(d)
  writeLines('{"theme":"dark","port":18425}', file.path(d, "settings.json"))
  expect_identical(daiRH:::.dairh_magpie_root(), "127.0.0.1:18425")
  expect_identical(daiRH:::.dairh_magpie_base_url(), "http://127.0.0.1:18425/v1")

  # no port key: older magpie releases only leave the start-up record behind
  d2 <- tmp_dir("daiRH-magpie-files-")
  withr::defer(unlink(d2, recursive = TRUE, force = TRUE))
  withr::local_options(daiRH.magpie_dir = d2)
  writeLines('{"addr":"127.0.0.1:28425","pid":4242}', file.path(d2, "gateway.json"))
  expect_identical(daiRH:::.dairh_magpie_root(), "127.0.0.1:28425")

  # the configured port is the truth when both are there
  writeLines('{"port":18425}', file.path(d2, "settings.json"))
  expect_identical(daiRH:::.dairh_magpie_root(), "127.0.0.1:18425")
})

test_that("magpie root: MAGPIE_ADDR and the R option win over the files", {
  d <- tmp_dir("daiRH-magpie-override-")
  withr::defer(unlink(d, recursive = TRUE, force = TRUE))
  local_magpie(d)
  writeLines('{"port":18425}', file.path(d, "settings.json"))
  withr::local_envvar(MAGPIE_ADDR = "127.0.0.1:38425")
  expect_identical(daiRH:::.dairh_magpie_root(), "127.0.0.1:38425")
  expect_identical(daiRH:::.dairh_magpie_base_url(), "http://127.0.0.1:38425/v1")

  withr::local_options(daiRH.magpie_base_url = "http://10.0.0.2:48425/v1/")
  expect_identical(daiRH:::.dairh_magpie_base_url(), "http://10.0.0.2:48425/v1")
  # given without the /v1 suffix it is completed (magpie's routes live under /v1)
  withr::local_options(daiRH.magpie_base_url = "http://10.0.0.2:48425")
  expect_identical(daiRH:::.dairh_magpie_base_url(), "http://10.0.0.2:48425/v1")
})

test_that("magpie root: garbage never throws and falls back to the default", {
  d <- tmp_dir("daiRH-magpie-garbage-")
  withr::defer(unlink(d, recursive = TRUE, force = TRUE))
  local_magpie(d)
  writeLines("{not json", file.path(d, "settings.json"))
  writeLines("[1,2,3]", file.path(d, "gateway.json"))
  expect_identical(daiRH:::.dairh_magpie_root(), "127.0.0.1:3425")

  for (bad in c('{"port":0}', '{"port":65536}', '{"port":-1}', '{"port":"abc"}',
                '{"port":1.5}', '{"port":null}', '{"port":[18425]}',
                '{"port":true}', '"scalar"', "truncated{")) {
    writeLines(bad, file.path(d, "settings.json"))
    expect_identical(daiRH:::.dairh_magpie_root(), "127.0.0.1:3425", info = bad)
  }
  unlink(file.path(d, "settings.json"))
  for (bad in c('{"pid":1}', '{"addr":null}', '{"addr":"no-port"}',
                '{"addr":"127.0.0.1:0"}', '{"addr":""}', "[1]")) {
    writeLines(bad, file.path(d, "gateway.json"))
    expect_identical(daiRH:::.dairh_magpie_root(), "127.0.0.1:3425", info = bad)
  }
})

test_that("magpie address parsing accepts the shapes magpie writes", {
  sp <- daiRH:::.dairh_magpie_split_addr
  expect_identical(sp("127.0.0.1:18425"), c("127.0.0.1", "18425"))
  expect_identical(sp(" 127.0.0.1:18425 "), c("127.0.0.1", "18425"))
  expect_identical(sp("http://127.0.0.1:28425/v1"), c("127.0.0.1", "28425"))
  expect_identical(sp("https://gw.local:3425/"), c("gw.local", "3425"))
  # a bare port is taken as the loopback host
  expect_identical(sp("18425"), c("127.0.0.1", "18425"))
  expect_identical(sp("65535"), c("127.0.0.1", "65535"))
  # and refuses everything else
  expect_null(sp(NULL))
  expect_null(sp(character(0)))
  expect_null(sp(NA_character_))
  expect_null(sp(""))
  expect_null(sp("host"))
  expect_null(sp("host:"))
  expect_null(sp(":18425"))
  expect_null(sp("127.0.0.1:abc"))
  expect_null(sp("127.0.0.1:0"))
  expect_null(sp("127.0.0.1:65536"))
  expect_null(sp("http://127.0.0.1"))
})

test_that("magpie dir on Windows hangs off USERPROFILE, not R's ~ (Documents)", {
  withr::local_options(daiRH.magpie_dir = NULL)
  if (.Platform$OS.type != "windows") skip("Windows-only path resolution")
  d <- normalizePath(daiRH:::.dairh_magpie_dir(), winslash = "/")
  expect_true(startsWith(d,
    normalizePath(Sys.getenv("USERPROFILE"), winslash = "/")))
  expect_identical(basename(d), "magpie")
  # an explicit option still wins
  withr::local_options(daiRH.magpie_dir = "X:/custom/dir")
  expect_identical(daiRH:::.dairh_magpie_dir(), "X:/custom/dir")
})

test_that("provider magpie builds an OpenAI-compatible client on the resolved address", {
  withr::local_options(daiRH.magpie_base_url = "http://127.0.0.1:18425/v1")
  cl <- daiRH::dairh_client(list(provider = "magpie", base_url = "",
    model = "opencode-go/glm-5.3", api_key = "", api_key_env = "",
    temperature = NA_real_))
  expect_s3_class(cl, "Chat")
  pr <- cl$get_provider()
  # base_url blank = auto-discovered; key blank = the public placeholder
  expect_identical(pr@base_url, "http://127.0.0.1:18425/v1")
  expect_identical(pr@credentials(), "magpie")
  # a provider/model id with a slash goes through untouched
  expect_true(is.environment(attr(cl, ".dairh_rate")))

  # a base_url of the user's own overrides discovery
  cl2 <- daiRH::dairh_client(list(provider = "magpie",
    base_url = "http://10.0.0.5:3425/v1/", model = "m",
    api_key = "", api_key_env = "", temperature = NA_real_))
  expect_identical(cl2$get_provider()@base_url, "http://10.0.0.5:3425/v1")

  # the placeholder the Agent plugin writes means the same as blank: discover.
  # A real switch from a direct provider leaves the old base_url behind in
  # config.json, and that address must not keep receiving the requests.
  cl_auto <- daiRH::dairh_client(list(provider = "magpie",
    base_url = "auto", model = "m", api_key = "", api_key_env = "",
    temperature = NA_real_))
  expect_identical(cl_auto$get_provider()@base_url, "http://127.0.0.1:18425/v1")
  expect_identical(daiRH:::.dairh_magpie_base_url_cfg(list(base_url = " Auto ")),
    "http://127.0.0.1:18425/v1")
  # only the exact placeholder: "auto" as part of an address is still an address
  expect_identical(daiRH:::.dairh_magpie_base_url_cfg(
    list(base_url = "http://auto.internal:3425/v1")), "http://auto.internal:3425/v1")

  # a key of the user's own wins over the placeholder (literal and env forms)
  cl3 <- daiRH::dairh_client(list(provider = "magpie", base_url = "",
    model = "m", api_key = "my-gateway-key", api_key_env = "",
    temperature = NA_real_))
  expect_identical(cl3$get_provider()@credentials(), "my-gateway-key")
  withr::local_envvar(DAIRH_MAGPIE_TEST_KEY = "env-gateway-key")
  cl4 <- daiRH::dairh_client(list(provider = "magpie", base_url = "",
    model = "m", api_key = "", api_key_env = "DAIRH_MAGPIE_TEST_KEY",
    temperature = NA_real_))
  expect_identical(cl4$get_provider()@credentials(), "env-gateway-key")

  # the aux (delegate/title) config inherits the provider like any other; an
  # explicit cross-gateway base_url there still overrides discovery
  base <- list(provider = "magpie", base_url = "", model = "m",
    api_key = "", api_key_env = "", delegate_model = "auto/x",
    delegate_provider = "", delegate_base_url = "", delegate_api_key_env = "")
  aux <- daiRH:::.dairh_aux_cfg(base, "delegate")
  expect_identical(aux$provider, "magpie")
  expect_identical(aux$base_url, "")
  aux2 <- daiRH:::.dairh_aux_cfg(utils::modifyList(base,
    list(delegate_base_url = "http://10.0.0.7:3425/v1")), "delegate")
  expect_identical(aux2$base_url, "http://10.0.0.7:3425/v1")
})

# A REAL loopback gateway (httpuv in a callr child, as test-swarm.R does it):
# provider magpie must ask GET <root>/v1/models and authenticate with the
# placeholder when no key is configured.
test_that("provider magpie lists models from the gateway's /v1/models", {
  skip_if_not(requireNamespace("callr", quietly = TRUE))
  tag <- paste0(as.integer(Sys.time()), "-", Sys.getpid())
  url_file <- file.path(tempdir(), paste0("daiRH-magpie-url-", tag))
  seen_file <- file.path(tempdir(), paste0("daiRH-magpie-seen-", tag))
  on.exit(unlink(c(url_file, seen_file), force = TRUE), add = TRUE)
  mock_px <- callr::r_bg(
    func = function(uf, sf) {
      srv <- NULL
      pt <- 0L
      for (cand in sample.int(20000, 50L) + 20000L) {
        srv <- tryCatch(httpuv::startServer("127.0.0.1", cand, list(
          call = function(req) {
            ids <- switch(req$PATH_INFO,
              "/v1/models" = c("codex/gpt-6-luna", "auto/glm-5.3", "auto/glm-5.3"),
              "/models" = "plain/model",
              NULL)
            if (identical(req$REQUEST_METHOD, "GET") && !is.null(ids)) {
              auth <- req$HTTP_AUTHORIZATION
              if (is.null(auth)) auth <- ""
              cat(jsonlite::toJSON(list(path = req$PATH_INFO, auth = auth),
                auto_unbox = TRUE), "\n", file = sf, append = TRUE)
              list(status = 200L,
                headers = list("Content-Type" = "application/json"),
                body = jsonlite::toJSON(list(object = "list",
                  data = lapply(ids, function(id) list(id = id))),
                  auto_unbox = TRUE))
            } else {
              list(status = 404L, body = "no such route")
            }
          }
        )), error = function(e) NULL)
        if (!is.null(srv)) {
          pt <- cand
          break
        }
      }
      if (is.null(srv)) {
        writeLines("no-port", uf)
        return("no-port")
      }
      con <- file(uf, open = "wb")
      writeBin(charToRaw(sprintf("127.0.0.1:%d", pt)), con)
      close(con)
      end <- Sys.time() + 60
      while (Sys.time() < end) {
        tryCatch(later::run_now(0.1), error = function(e) NULL)
        Sys.sleep(0.02)
      }
      srv$stopServer()
      "done"
    },
    args = list(uf = url_file, sf = seen_file)
  )
  on.exit(tryCatch(mock_px$kill(), error = function(e) NULL), add = TRUE)

  root <- ""
  for (i in 1:60) { # 30s for the mock to pick a port and publish
    if (file.exists(url_file)) {
      root <- trimws(readLines(url_file, warn = FALSE)[[1]])
      break
    }
    if (!mock_px$is_alive()) break
    Sys.sleep(0.5)
  }
  skip_if(!grepl(":", root, fixed = TRUE), "mock gateway did not come up")

  local_magpie(file.path(tempdir(), "no-magpie-here"))
  withr::local_envvar(MAGPIE_ADDR = root)
  last_seen <- function() {
    l <- readLines(seen_file, warn = FALSE)
    jsonlite::fromJSON(l[[length(l)]], simplifyVector = FALSE)
  }

  ms <- suppressWarnings(dairh_list_models(list(provider = "magpie",
    base_url = "", api_key = "", api_key_env = ""), timeout_s = 5))
  expect_identical(ms, c("auto/glm-5.3", "codex/gpt-6-luna")) # sorted, de-duplicated
  seen <- last_seen()
  expect_identical(seen$path, "/v1/models")
  expect_identical(seen$auth, "Bearer magpie")

  # a configured key replaces the placeholder
  dairh_list_models(list(provider = "magpie", base_url = "", api_key = "k2",
    api_key_env = ""), timeout_s = 5)
  expect_identical(last_seen()$auth, "Bearer k2")

  # 0.12 regression, found by this test: httr2::req_url_path() REPLACES the
  # path, so a base ending in /v1 used to be asked at {host}/models (404 on
  # OpenAI, Kimi, qwen, the Ollama /v1 fallback and Anthropic since 0.6).
  base_http <- paste0("http://", root)
  expect_identical(suppressWarnings(dairh_list_models(list(
    provider = "openai_compatible", base_url = paste0(base_http, "/v1"),
    api_key = "k", api_key_env = ""), timeout_s = 5)),
    c("auto/glm-5.3", "codex/gpt-6-luna"))
  expect_identical(last_seen()$path, "/v1/models")
  # ... while a base without /v1 keeps asking at {host}/models (DeepSeek)
  expect_identical(suppressWarnings(dairh_list_models(list(
    provider = "openai_compatible", base_url = base_http,
    api_key = "k", api_key_env = ""), timeout_s = 5)), "plain/model")
  expect_identical(last_seen()$path, "/models")
})

test_that("preset lookup knows the neutral keep entry", {
  expect_null(daiRH:::.dairh_preset_get(daiRH:::.dairh_preset_keep))
  expect_null(daiRH:::.dairh_preset_get(NULL))
  expect_null(daiRH:::.dairh_preset_get(character(0)))
  expect_null(daiRH:::.dairh_preset_get(NA_character_))
  expect_identical(daiRH:::.dairh_preset_get("deepseek.chat"),
    daiRH:::DAI_LLM_PRESETS[["deepseek.chat"]])
  # the preset table itself is untouched by 0.12 (magpie is a provider, not a preset)
  expect_false(any(grepl("magpie", names(daiRH:::DAI_LLM_PRESETS))))

  html <- as.character(daiRH:::.dairh_settings_fields(list()))
  expect_match(html, '<option value="__keep__" selected', fixed = TRUE)
  expect_false(grepl('<option value="ollama.local" selected', html, fixed = TRUE))
  expect_match(html, 'value="magpie"', fixed = TRUE)
})

test_that("dairh_magpie_plugin writes an agent file aimed at this machine's config", {
  d <- tmp_dir("daiRH-magpie-plugin-")
  withr::defer(unlink(d, recursive = TRUE, force = TRUE))
  # not yet normalisable (does not exist) and with a space: must land in the
  # file as a proper JSON string literal
  cfg_path <- file.path(tempdir(), "daiRH cfg with spaces", "config.json")
  withr::local_options(daiRH.config_path = cfg_path)

  p <- dairh_magpie_plugin(d)
  expect_true(file.exists(p))
  expect_identical(basename(p), "dairh.agent.js")
  cmd <- attr(p, "command")
  expect_match(cmd, '^magpie plugin add "')
  expect_match(cmd, 'dairh.agent.js"$')
  expect_true(file.exists(gsub('^magpie plugin add "|"$', "", cmd)))

  src <- paste(readLines(p, warn = FALSE), collapse = "\n")
  expect_false(grepl("__DAIRH_CONFIG__", src, fixed = TRUE))
  # the path is embedded as ONE JSON string literal (forward slashes, escaped)
  lit <- as.character(jsonlite::toJSON(
    normalizePath(cfg_path, winslash = "/", mustWork = FALSE), auto_unbox = TRUE))
  expect_match(src, paste0("config: ", lit, ","), fixed = TRUE)
  expect_false(grepl('config: ""', src, fixed = TRUE))
  # dir = the package directory: magpie's docs name it as what says the agent
  # is installed (without it daiRH would sit under "more in plugins")
  pkg_lit <- as.character(jsonlite::toJSON(
    normalizePath(find.package("daiRH"), winslash = "/"), auto_unbox = TRUE))
  expect_match(src, paste0("dir: ", pkg_lit, ","), fixed = TRUE)
  # the package root under load_all() too (system.file(package = ) gives inst/)
  expect_false(grepl("/inst\"$", pkg_lit))
  expect_true(file.exists(file.path(gsub('^"|"$', "", pkg_lit), "DESCRIPTION")))
  expect_false(grepl("__DAIRH_DIR__", src, fixed = TRUE))
  expect_true(dir.exists(gsub('^"|"$', "", pkg_lit)))
  expect_match(src, 'id: "dairh"', fixed = TRUE)
  expect_match(src, 'model: "model"', fixed = TRUE)
  expect_match(src, 'provider: "magpie"', fixed = TRUE)
  # base_url is written as the placeholder (never a stale address, never the
  # gateway address: daiRH discovers it, so a changed port stays harmless)
  expect_match(src, 'base_url: "auto"', fixed = TRUE)
  expect_match(src, 'api_key: gateway && gateway.key ? gateway.key : "magpie"',
    fixed = TRUE)
  # the host engine is not known to support ES2020 syntax
  expect_false(grepl("?.", src, fixed = TRUE))
  expect_false(grepl("??", src, fixed = TRUE))

  # regenerating is idempotent
  p2 <- dairh_magpie_plugin(d)
  expect_identical(p2, p)
  expect_identical(readLines(p2, warn = FALSE), readLines(p, warn = FALSE))
})
