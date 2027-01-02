# DaiRH \u914D\u7F6E ---------------------------------------------------------------
# \u914D\u7F6E\u6301\u4E45\u5316\u5728 R_user_dir("daiRH", "config")/config.json\uFF0C
# provider \u652F\u6301\u9884\u8BBE\uFF1AOllama / DeepSeek / \u667A\u8C31 GLM / Kimi / OpenAI \u517C\u5BB9\u4EFB\u610F\u7AEF\u70B9\u3002
# 0.12 \u8D77 provider \u53E6\u6709 magpie\uFF08\u672C\u673A LLM \u7F51\u5173\uFF0C\u5730\u5740\u81EA\u52A8\u53D1\u73B0\uFF0C\u89C1 R/magpie.R\uFF09\u3002

dairh_config_dir <- function() {
  dir <- tools::R_user_dir("daiRH", "config")
  dir
}

dairh_config_path <- function() {
  # \u6D4B\u8BD5\u53EF\u901A\u8FC7 option \u8986\u76D6\u4FDD\u5B58\u8DEF\u5F84
  p <- getOption("daiRH.config_path") %||%
    file.path(dairh_config_dir(), "config.json")
  # \u5305\u66FE\u53EB daillm\uFF1A\u9996\u6B21\u8BFB\u53D6\u65F6\u628A\u65E7\u5305\u7684 config.json \u6574\u76D8
  # \u642C\u5230\u65B0\u5305\u76EE\u5F55\uFF08idempotent\uFF0C\u65B0\u8DEF\u5F84\u5DF2\u6709\u6587\u4EF6\u5C31\u76F4\u63A5\u8DF3\u8FC7\uFF09
  if (is.null(getOption("daiRH.config_path"))) {
    .dairh_migrate_old_config(p)
  }
  p
}

.dairh_migrate_old_config <- function(new_path) {
  if (file.exists(new_path)) return(invisible(FALSE))
  old_path <- file.path(tools::R_user_dir("daillm", "config"), "config.json")
  if (!file.exists(old_path)) return(invisible(FALSE))
  dir.create(dirname(new_path), recursive = TRUE, showWarnings = FALSE)
  ok <- tryCatch(
    {
      file.copy(old_path, new_path, overwrite = TRUE)
      TRUE
    },
    error = function(e) FALSE
  )
  if (isTRUE(ok)) {
    message("\u5DF2\u628A\u65E7 daillm \u914D\u7F6E\u8FC1\u79FB\u5230 daiRH\uFF1A", new_path)
  }
  invisible(isTRUE(ok))
}

# \u5E38\u7528\u670D\u52A1\u5546\u9884\u8BBE\uFF1A\u4E00\u952E\u56DE\u586B base_url \u4E0E\u6A21\u578B\u540D\u3002
# models\uFF08\u53EF\u9009\uFF09\uFF1A\u9884\u8BBE\u5185\u7F6E\u7684\u6A21\u578B\u6E05\u5355\u2014\u2014\u7AEF\u70B9\u672A\u5B9E\u73B0 GET /models \u65F6\uFF0C"\u5217\u51FA\u6A21\u578B"
# \u6309\u94AE\u56DE\u9000\u5230\u8FD9\u4EFD\u6E05\u5355\uFF080.6 \u8D77\uFF09\u3002Ollama \u52A8\u6001\u53D1\u73B0\u53EF\u9760\uFF0C\u4E0D\u9700\u8981\u5185\u7F6E\u3002
#
# 0.15 \u8D77\u9884\u8BBE\u8868\u5916\u7F6E\u5230 inst/presets.json\uFF08\u5546\u4E1A\u7F51\u5173\u7684\u6A21\u578B\u5217\u8868\u6613\u8FC7\u671F\uFF0C\u5355\u72EC\u4E00\u4E2A
# UTF-8 JSON \u6587\u4EF6\u65B9\u4FBF\u7EF4\u62A4\u8005\u66F4\u65B0\uFF09\u3002\u8FD9\u91CC\u53EA\u4FDD\u7559 ollama.local \u4F5C\u4E3A\u5185\u7F6E\u515C\u5E95\uFF1A
# JSON \u7F3A\u5931/\u635F\u574F\u3001\u6216 R CMD INSTALL \u6784\u5EFA\u671F\u95F4 system.file() \u8FD8\u6307\u4E0D\u5230\u65B0\u6587\u4EF6\u65F6\uFF0C\u9884\u8BBE\u8868
# \u4F9D\u7136\u53EF\u7528\uFF08\u53EA\u662F\u53EA\u6709\u672C\u5730 Ollama\uFF09\u3002\u5305\u52A0\u8F7D\u65F6\u7531 .onLoad \u8C03 .dairh_presets_refresh()
# \u628A JSON \u91CC\u7684\u5168\u91CF\u9884\u8BBE\u539F\u5730\u8986\u76D6\u5230 DAI_LLM_PRESETS\uFF08\u540C\u4E00\u4E2A\u547D\u540D\u7A7A\u95F4\u7ED1\u5B9A\uFF0C\u65E7 Shiny \u9762\u677F\u7684
# names(DAI_LLM_PRESETS) / .dairh_preset_get() \u4E0E\u65B0 Runtime \u5171\u7528\u540C\u4E00\u8BFB\u53D6\u9762\uFF09\u3002
# \u786C\u89C4\77E9\uFF1A\u8FD9\u4E2A\u6587\u4EF6\u91CC\u4E0D\u5F97\u51FA\u73B0\u4EFB\u4F55\u771F\u5B9E\u5BC6\u94A5\u3001\u5185\u7F51/\u6821\u56ED\u5730\u5740\uFF08\u53EA\u5141\u8BB8\u516C\u5F00\u670D\u52A1\u7AEF\u70B9\uFF09\u3002
.dairh_presets_fallback <- list(
  `ollama.local` = list(
    provider = "ollama",
    base_url = "http://localhost:11434",
    model = "gemma4:12b"
  )
)

# \u547D\u540D\u7A7A\u95F4\u7ED1\u5B9A\uFF08\u6784\u5EFA\u671F\u95F4 = \u515C\u5E95\u8868\uFF1B\u52A0\u8F7D\u671F\u95F4\u7531 .onLoad \u6362\u6210 JSON \u5168\u91CF\u8868\uFF09\u3002
DAI_LLM_PRESETS <- .dairh_presets_fallback

# JSON \u8DEF\u5F84\uFF1Aoption daiRH.presets_path\uFF08\u6D4B\u8BD5\u8986\u76D6\uFF09> system.file("presets.json")
# \uFF08\u6B63\u5E38\u5B89\u88C5\u6811\uFF09> system.file("inst/presets.json")\uFF08\u517C\u5BB9\u628A inst/ \u5F53\u9876\u5C42\u6620\u5C04\u7684\u5F00\u53D1\u5E03\u5C40\uFF09> \u5E93\u8DEF\u5F84\u76F4\u63A5\u62FC\u3002
.dairh_presets_path <- function() {
  opt <- getOption("daiRH.presets_path")
  if (is.character(opt) && length(opt) == 1L && nzchar(opt)) return(opt[[1L]])
  p <- tryCatch(system.file("presets.json", package = "daiRH"), error = function(e) "")
  if (nzchar(p) && file.exists(p)) return(p)
  p <- tryCatch(system.file("inst", "presets.json", package = "daiRH"),
    error = function(e) "")
  if (nzchar(p) && file.exists(p)) return(p)
  for (lib in .libPaths()) {
    cand <- file.path(lib, "daiRH", "presets.json")
    if (file.exists(cand)) return(cand)
  }
  ""
}

# \u5355\u4E2A\u9884\u8BBE\u7684\u7ED3\u6784\u6821\u9A8C\uFF1A\u5FC5\u586B provider/base_url/model \u4E09\u4E2A\u975E\u7A7A\u5B57\u7B26\u4E32\uFF1Bmodels \u82E5\u6709\u5FC5\u987B\u662F
# \u65E0 NA \u7684\u5B57\u7B26\u5411\u91CF\u3002\u672A\u77E5\u5B57\u6BB5\u4E22\5F03\uFF08JSON \u91CC\u7684\u5176\u5B83\u952E\u4E0D\u8FDB\u5165\u9884\u8BBE\u8868\uFF09\u3002
.dairh_preset_ok <- function(p) {
  is.list(p) && !is.data.frame(p) &&
    all(c("provider", "base_url", "model") %in% names(p)) &&
    all(vapply(p[c("provider", "base_url", "model")], function(v) {
      is.character(v) && length(v) == 1L && !is.na(v)
    }, logical(1)))
}

.dairh_preset_normalize <- function(p) {
  out <- list(provider = p$provider, base_url = p$base_url, model = p$model)
  m <- p$models
  if (!is.null(m)) {
    m <- as.character(m)
    if (length(m) && !anyNA(m)) out$models <- m
  }
  out
}

# \u8BFB JSON \u9884\u8BBE\u8868\uFF1A\u4EFB\u4F55\u4E00\u6B65\u5931\u8D25\u90FD\u56DE\u843D\u5230\u5185\u7F6E\u515C\u5E95\uFF08\u5F02\u5E38\u8BB0\u8C03\u8BD5\u65E5\u5FD7\uFF0C\u4E0D\u5411\u5916\u629B\uFF09\u3002
# \u517C\u5BB9\u4E24\u79CD\u5916\u5C42\u5F62\u6001\uFF1A{"schema":1,"presets":{...}} \u6216\u76F4\u63A5\u5C31\u662F\u9884\u8BBE\u5BF9\u8C61\u3002
# \u8FD4\u56DE\u503C\u4FDD\u8BC1\uFF1A\u547D\u540D list\u3001ollama.local \u6052\u5B58\u5728\u3001\u987A\u5E8F\u4E0E JSON \u4E00\u81F4\uFF08\u6784\u5EFA\u671F\u5185\u7F6E\u8868\u5728\u524D\uFF09\u3002
.dairh_presets_load <- function(path = .dairh_presets_path()) {
  fallback <- .dairh_presets_fallback
  if (!is.character(path) || length(path) != 1L || !nzchar(path) ||
      !file.exists(path)) {
    .dairh_log("presets", "presets.json not found; builtin fallback only")
    return(fallback)
  }
  j <- tryCatch(
    jsonlite::fromJSON(path, simplifyVector = FALSE, encoding = "UTF-8"),
    error = function(e) .dairh_log_error("presets", e)
  )
  if (is.null(j)) return(fallback)
  ps <- if (is.list(j) && !is.null(j$presets) && is.list(j$presets)) j$presets else j
  if (!is.list(ps) || !length(ps) || is.null(names(ps)) || any(!nzchar(names(ps)))) {
    .dairh_log("presets", "presets.json has no named preset object; builtin fallback only")
    return(fallback)
  }
  keep <- vapply(ps, .dairh_preset_ok, logical(1))
  if (!any(keep)) {
    .dairh_log("presets", "presets.json has no valid preset; builtin fallback only")
    return(fallback)
  }
  if (!all(keep)) {
    .dairh_log("presets", paste0("dropped invalid presets: ",
      paste(names(ps)[!keep], collapse = ",")))
  }
  out <- lapply(ps[keep], .dairh_preset_normalize)
  names(out) <- names(ps)[keep]
  # \u5185\u7F6E\u515C\u5E95\u6052\u5728\uFF08JSON \u6CA1\u5199\u6216\u5199\u574F\u4E86 ollama.local \u65F6\u8865\u56DE\uFF09\uFF0C\u4E14\u6392\u5728\u6700\u524D\uFF08\u4E0E 0.14 \u524D\u7684\u4E0B\u62C9\u987A\u5E8F\u4E00\u81F4\uFF09\u3002
  missing <- setdiff(names(fallback), names(out))
  if (length(missing)) out <- c(fallback[missing], out)
  out
}

# \u5F53\u524D\u9884\u8BBE\u8868\u7684\u6301\u6709\u8005\uFF08\u53EF\u53D8\u5C0F\u73AF\u5883\uFF09\uFF1A\u547D\u540D\u7A7A\u95F4\u91CC\u7684 DAI_LLM_PRESETS \u5728 .onLoad \u91CC\u88AB\u6362\u6210\u6307\u5411
# \u8FD9\u91CC\u7684\u6D3B\u52A8\u7ED1\u5B9A\uFF0C\u8BFB\u53D6\u9762\uFF08DAI_LLM_PRESETS[[k]] / names() / .dairh_preset_get()\uFF09\u4E0D\u53D8\u3002
# \u539F\u56E0\uFF1AloadNamespace \u4E0E pkgload \u90FD\u5728 .onLoad \u4E4B\u540E\u9501\u5B9A\u547D\u540D\u7A7A\u95F4\uFF0C\u4E8B\u540E\u5BF9\u5B83 assign \u4F1A\u5931\u8D25\uFF08\u5B9E\u6D4B\u8E29\u8FC7\uFF1A
# \u5237\u65B0\u8868\u88AB\u9759\u9759\u541E\u6389\uFF09\uFF1B\u800C\u52A8\u6001\u7ED1\u5B9A\u8BA9\u201C\u5237\u65B0\u201D\u53EA\u6539\u53EF\u53D8\u73AF\u5883\u91CC\u7684\u503C\u3002
.dairh_presets_env <- new.env(parent = emptyenv())

.dairh_presets_current <- function() {
  t <- .dairh_presets_env$table
  if (is.list(t) && length(t)) t else .dairh_presets_fallback
}

# \u628A JSON \u9884\u8BBE\u8868\u6362\u6210\u5F53\u524D\u8868\uFF08.onLoad \u8C03\u7528\uFF1B\u6D4B\u8BD5\u53EF\u91CD\u590D\u8C03\u7528\uFF0C\u547D\u540D\u7A7A\u95F4\u91CC\u7684\u8BFB\u53D6\u9762\u7ACB\u5373\u8DDF\u968F\uFF09\u3002
# \u9996\u6B21\u8C03\u7528\uFF08\u547D\u540D\u7A7A\u95F4\u672A\u9501\uFF09\u65F6\u628A\u6784\u5EFA\u671F\u7684\u9759\u6001\u7ED1\u5B9A\u6362\u6210\u52A8\u6001\u7ED1\u5B9A\uFF1B\u6362\u4E0D\u6210\u529F\u5C31\u56DE\u9000\u5230 assign\u3002
.dairh_presets_refresh <- function(path = .dairh_presets_path()) {
  val <- .dairh_presets_load(path)
  .dairh_presets_env$table <- val
  ns <- tryCatch(topenv(environment()), error = function(e) NULL)
  if (is.environment(ns) && exists("DAI_LLM_PRESETS", envir = ns, inherits = FALSE) &&
      !bindingIsActive("DAI_LLM_PRESETS", ns)) {
    tryCatch({
      # makeActiveBinding \u4E0D\u66FF\u6362\u5DF2\u6709\u7684\u666E\u901A\u7ED1\u5B9A\uFF1A\u5148\u79FB\u9664\u6784\u5EFA\u671F\u7684\u9759\u6001\u7ED1\u5B9A\u518D\u5EFA\u6D3B\u7ED1\u5B9A
      rm("DAI_LLM_PRESETS", envir = ns)
      makeActiveBinding("DAI_LLM_PRESETS", function(v) {
        if (missing(v)) .dairh_presets_current() else .dairh_presets_env$table <- v
      }, env = ns)
    }, error = function(e) {
      .dairh_log_error("presets", e)
      tryCatch(assign("DAI_LLM_PRESETS", val, envir = ns),
        error = function(e2) .dairh_log_error("presets", e2))
    })
  }
  invisible(val)
}

# 0.12 \u8BBE\u7F6E\u754C\u9762\u9884\u8BBE\u4E0B\u62C9\u7684\u4E2D\u6027\u521D\u59CB\u9879\uFF1A\u9009\u4E2D\u5B83 = \u4E0D\u6539\u52A8\u3001\u6CBF\u7528\u5F53\u524D\u914D\u7F6E\u3002
# Shiny \u91CC\u8F93\u5165\u4ECE\u201C\u65E0\u503C\u201D\u53D8\u6210\u521D\u503C\u540C\u6837\u4F1A\u89E6\u53D1 observeEvent\uFF08\u5B9E\u6D4B\uFF09\u2014\u2014\u9ED8\u8BA4\u9009\u4E2D\u7B2C\u4E00\u4E2A\u9884\u8BBE\u7684
# \u8BDD\uFF0C\u8BBE\u7F6E\u5F39\u7A97\u4E00\u6253\u5F00\u56DE\u586B\u903B\u8F91\u5C31\u628A\u8868\u5355\u51B2\u6210\u8BE5\u9884\u8BBE\uFF1B\u54E8\u5175\u503C\u67E5\u4E0D\u5230\u9884\u8BBE\uFF0Cobserver \u76F4\u63A5\u8FD4\u56DE\u3002
.dairh_preset_keep <- "__keep__"
.dairh_preset_keep_label <- function() "\uFF08\u4FDD\u6301\u5F53\u524D\u914D\u7F6E\uFF09"

.dairh_preset_get <- function(key) {
  if (is.null(key) || length(key) != 1L || is.na(key)) return(NULL)
  DAI_LLM_PRESETS[[as.character(key)]]
}

dairh_config_default <- function() {
  list(
    provider = "ollama",
    base_url = "http://localhost:11434",
    model = "gemma4:12b",
    # \u6A21\u578B\u4E0A\u4E0B\u6587\u7A97\u53E3\uFF08tokens\uFF09\uFF1A\u6807\u9898\u680F"\u4E0A\u4E0B\u6587\u5BB9\u91CF"\u7684\u5206\u6BCD\u3002\u7F51\u5173\u4E00\u822C\u4E0D\u4F1A\u544A\u77E5\uFF0C
    # \u7559 NA = \u672A\u77E5\uFF08\u6807\u9898\u680F\u53EA\u663E\u793A\u5360\u7528\uFF0C\u4E0D\u663E\u793A\u767E\u5206\u6BD4\uFF09\u3002
    context_window = NA_real_,
    # 0.9 \u538B\u7F29\u63D0\u793A\u9608\u503C\uFF1A\u5360\u7528/\u7A97\u53E3 \u8FBE\u5230\u5B83\u65F6\u63A8\u4E00\u6B21\u901A\u77E5\u5E76\u9AD8\u4EAE\u8BFB\u6570\uFF1B0 = \u5173\u3002
    compact_hint = 0.7,
    api_key = "",
    api_key_env = "DAI_API_KEY",
    temperature = 0.7,
    # \u601D\u8003\u5F3A\u5EA6\uFF08\u63A8\u7406\u529B\u5EA6\uFF09\uFF1A\u900F\u4F20\u7ED9\u7F51\u5173\u30020.9 \u5730\u677F\u5347 ellmer 0.5.1 \u8D77\u5355\u901A\u9053\u2014\u2014\u7EDF\u4E00\u8D70
    # params()\uFF08\u4E0A\u6E38 0.5.1 \u5DF2\u4FEE compatible provider \u7684\u767D\u540D\u5355\uFF0C\u5047\u7F51\u5173\u5B9E\u6D4B\u8FDB\u9876\u5C42\uFF09\u3002
    # "" = \u4E0D\u53D1\u9001\u8BE5\u5B57\u6BB5\u3002\u53EF\u53D6 minimal/low/medium/high\u3002
    reasoning_effort = "",
    max_steps = 12,
    run_mode = "bg",
    # \u4F1A\u8BDD\u6A21\u5F0F\uFF1Aplan\uFF08\u8BA1\u5212\uFF09= \u53EA\u8BFB\u8C03\u7814\u5DE5\u5177\u9762\uFF1Bbuild\uFF08\u6784\u5EFA\uFF09= \u5168\u5DE5\u5177\u3002\u9762\u677F\u5934\u90E8\u6309\u94AE\u70ED\u5207\u6362\uFF0C
    # \u8FD9\u91CC\u662F\u65B0\u4F1A\u8BDD\u7684\u9ED8\u8BA4\u503C\u3002
    mode = "build",
    allow_edit = TRUE,
    allow_run = TRUE,
    # 0.10 \u6279\u51C6\u95E8\uFF1A\u53D8\u66F4\u7C7B\u5DE5\u5177\u6267\u884C\u524D\u7B49\u7528\u6237\u6279\u51C6\uFF08\u9762\u677F\u5185\u8054\u5361 / CLI y/n\uFF09\uFF1B
    # \u8D85\u65F6\u81EA\u52A8\u62D2\u7EDD\uFF08\u5411\u5B89\u5168\u4FA7\u5931\u8D25\uFF09\uFF1Boff = \u5168\u4FE1\u4EFB\uFF08\u9ED8\u8BA4\uFF0C\u884C\u4E3A\u4E0D\u53D8\uFF09\u3002
    confirm = "off",
    confirm_timeout = 120,
    # \u53D7\u95E8\u5DE5\u5177\u6E05\u5355\uFF08\u9017\u53F7\u5206\u9694\uFF0C\u53EF\u542B\u81EA\u5B9A\u4E49\u5DE5\u5177\uFF09\uFF1B\u8BA1\u5212\u6A21\u5F0F\u4E0B\u8FD9\u4E9B\u5DE5\u5177\u5DF2\u88AB\u7269\u7406\u88C1\u526A\uFF0C\u81EA\u7136\u4E0D\u751F\u6548\u3002
    confirm_tools = "create_file,edit_file,delete_file,run_r_code",
    restrict_paths = TRUE,
    system_prompt_extra = "",
    # 0.8 \u9879\u76EE\u6982\u89C8\uFF1A\u65B0\u4F1A\u8BDD\u7CFB\u7EDF\u63D0\u793A\u81EA\u52A8\u5E26 git \u5FEB\u7167 / \u76EE\u5F55\u6811 / \u5DE5\u4F5C\u533A\u6458\u8981\uFF08\u53EA\u8BFB\u4FE1\u606F\uFF09\u3002
    project_brief = TRUE,
    bg_image = "",
    # 0.8 \u9762\u677F\u5DE6\u4FA7\u5409\u7965\u7269\u56FE\uFF1A\u672C\u5730\u8DEF\u5F84\u6216 http(s) URL\uFF1B\u7559\u7A7A = \u5185\u7F6E\u5C0F\u673A\u5668\u4EBA SVG\u3002
    # \uFF08\u4F7F\u7528\u7B2C\u4E09\u65B9\u63D2\u753B\u65F6\u8BF7\u4FDD\u7559\u4F5C\u8005\u7F72\u540D\uFF0C\u5E76\u81EA\u884C\u786E\u8BA4\u6388\u6743\u3002\uFF09
    mascot = "",
    trace = TRUE,
    trace_dir = "",
    tools_profile = "",
    history = TRUE,
    history_dir = "",
    history_title = TRUE,
    allow_subagent = TRUE,
    subagent_max_steps = 8,
    # \u5B50\u4EE3\u7406\u7528\u6A21\u578B\uFF1A\u7559\u7A7A = \u6CBF\u7528\u4E3B\u6A21\u578B\uFF1B\u586B\u8F7B\u91CF\u6A21\u578B\u53EF\u7701\u989D\u5EA6\uFF08usage \u65E5\u5FD7 model \u5B57\u6BB5\u81EA\u52A8\u8DDF\u968F\uFF09\u3002
    delegate_model = "",
    # 0.9 \u8F7B\u91CF\u6A21\u578B\u8D77\u6807\u9898\uFF1A\u7559\u7A7A = \u4E3B\u6A21\u578B\uFF08\u9ED8\u8BA4\uFF09\uFF1B\u586B\u4FBF\u5B9C\u6A21\u578B\u540D\u53EF\u7701\u8D77\u6807\u9898\u7684\u8D26\u3002
    title_model = "",
    # 0.10 \u8DE8\u7F51\u5173\u8F7B\u91CF\u6A21\u578B\uFF1Adelegate_*/title_* \u516D\u5E73\u94FA\u5B57\u6BB5\uFF08\u7559\u7A7A = \u8DDF\u4E3B\u7F51\u5173\uFF0C\u884C\u4E3A\u4E0D\u53D8\uFF09\u3002
    # \u8986\u76D6 provider/base_url \u5373\u89C6\u4E3A\u8DE8\u7F51\u5173\uFF1A\u4E0D\u8F6C\u53D1 temperature \u4E0E reasoning_effort
    # \uFF08aux \u7F51\u5173\u53C2\u6570\u652F\u6301\u9762\u672A\u77E5\uFF0C\u5411\u5B89\u5168\u4FA7\u7701\u7565\uFF09\uFF1B\u5BC6\u94A5\u53EA\u8D70 *_api_key_env\uFF08\u4E0D\u5B58\u660E\u6587\u7B2C\u4E8C\u628A key\uFF09\u3002
    delegate_provider = "",
    delegate_base_url = "",
    delegate_api_key_env = "",
    # 0.11 \u5E76\u884C\u59D4\u6D3E\uFF08swarm\uFF09\uFF1A\u5E76\u53D1\u69FD\u4F4D\u4E0A\u9650\uFF08\u672C\u5730\u6A21\u578B\u541E\u5410\u4F1A\u88AB\u5E76\u53D1\u644A\u8584\uFF0C
    # 0.13 \u8D77\u9ED8\u8BA4 4\uFF1B\u77AC\u65F6\u9519\u8BEF\u81EA\u52A8\u9000\u907F\u91CD\u8BD5\u4E00\u6B21\uFF09\uFF1B\u5355\u6B21 fan-out \u7684\u5899\u949F\u4E0A\u9650\u79D2\u6570\uFF08\u8D85\u65F6\u5B50\u4EE3\u7406\u88AB\u7EC8\u6B62\u3001\u6309 failed \u6536\u8D26\uFF09\u3002
    delegate_concurrency = 4,
    delegate_wall_s = 600,
    # 0.14 /swarm \u8702\u7FA4\uFF1A\u590D\u76D8\u8F6E\u4E0A\u9650\uFF08state$swarm_rounds \u4F1A\u8BDD\u7EA7\u8BA1\u6570\uFF09\u2014\u2014
    # \u8D85\u9650\u540E\u6C47\u603B\u91CC\u7684\u590D\u76D8\u6307\u4EE4\u6539\u4E3A"\u76F4\u63A5\u603B\u7ED3\u4EA4\u4ED8"\u3002
    swarm_max_rounds = 2,
    # 0.13 \u5E38\u9A7B R \u4F1A\u8BDD\uFF1Aoff = \u6BCF\u6BB5\u4EE3\u7801\u4E00\u4E2A\u65B0\u5B50\u8FDB\u7A0B\uFF080.12 \u53CA\u4EE5\u524D\u7684\u884C\u4E3A\uFF09\uFF1Bsub = \u4EC5\u5B50\u4EE3\u7406
    # \u5E38\u9A7B\uFF08\u9ED8\u8BA4\uFF09\uFF1Bon = \u4E3B\u4EE3\u7406\u4E5F\u5E38\u9A7B\u3002worker \u968F\u5BBF\u4E3B\u8FDB\u7A0B\u6536\u8D70\uFF0C\u7A7A\u95F2 10 \u5206\u949F\u81EA\u52A8\u9000\u51FA\u3002
    run_r_session = "sub",
    title_provider = "",
    title_base_url = "",
    title_api_key_env = "",
    # 0.12 \u538B\u7F29\u6458\u8981\u6A21\u578B\uFF1A\u7559\u7A7A = \u4E3B\u6A21\u578B\uFF1B\u586B\u8F7B\u91CF\u6A21\u578B\u7701\u989D\u5EA6\uFF08\u6458\u8981\u662F\u4E00\u6B21\u771F\u5B9E\u8BF7\u6C42\uFF0C\u8D26\u672C\u6309\u6A21\u578B\u5206\u8D26\uFF09\u3002
    # compact_provider / compact_base_url / compact_api_key_env \u662F\u6458\u8981\u7684\u7B2C\u4E8C\u5957\u63A5\u5165\u9762\uFF08\u7559\u7A7A = \u8DDF\u4E3B\u7F51\u5173\uFF09\u3002
    compact_model = "",
    compact_provider = "",
    compact_base_url = "",
    compact_api_key_env = "",
    # 0.12 \u5DE5\u5177\u53C2\u6570 LLM \u5BA1\u67E5\uFF08\u9ED8\u8BA4\u5173\uFF09\uFF1A\u5F00\u4E86\u4E4B\u540E\u540D\u5355\u5185\u7684\u5DE5\u5177\u6267\u884C\u524D\u591A\u95EE\u4E00\u6B21\u6A21\u578B\uFF0C\u5224\u5371\u9669\u5C31\u62E6\u622A\u3001
    # \u7406\u7531\u56DE\u7ED9\u6A21\u578B\u3002review_model \u7559\u7A7A = \u4E3B\u6A21\u578B\uFF1Breview_tools \u7559\u7A7A = \u5199/\u6267\u884C\u56DB\u7C7B\uFF08\u9017\u53F7\u5206\u9694\u53EF\u6539\uFF09\u3002
    review = FALSE,
    review_model = "",
    review_tools = "",
    # 0.9 \u601D\u8003\u8FC7\u7A0B\u5C55\u793A\u5F00\u5173\uFF1A\u5173 = \u9762\u677F\u4E0D\u6E32\u67D3\u6298\u53E0\u601D\u8003\u5757\uFF08shinychat \u7684
    # show_thinking_after_s \u8D1F\u503C\u901A\u9053\uFF09\uFF1B\u91CD\u5F00\u9762\u677F\u751F\u6548\u3002
    show_thinking = TRUE,
    # 0.11 \u65E0\u89C6\u89C9\u6A21\u5F0F\uFF1Aimage_results=off \u65F6 show_plot \u53EA\u56DE\u6587\u672C\uFF08\u56FE\u7247\u4E0D\u8FDB
    # \u5BF9\u8BDD/\u5B58\u6863\uFF09\u2014\u2014\u7EAF\u6587\u672C\u7AEF\u70B9\uFF08\u5982 strata \u7684\u7EAF\u6587\u672C\u6A21\u578B\uFF09\u5FC5\u5173\uFF0C
    # \u5426\u5219\u4E0B\u6B21\u8BF7\u6C42\u5E8F\u5217\u5316\u56FE\u7247\u88AB\u62D2\u3001\u4F1A\u8BDD\u88AB\u6BD2\uFF08\u5B9E\u6D4B\uFF09\uFF1B\u9762\u677F
    # \u4FDD\u5B58\u540E\u91CD\u5F00\u9762\u677F\u751F\u6548\u3002\u5386\u53F2\u4F1A\u8BDD\u4E0D\u505A\u542F\u52A8\u5265\u79BB\uFF08\u591A\u6A21\u6001\u4F1A\u8BDD\u7684\u56FE\u7247\u5C5E\u4E8E\u6A21\u578B\u4E0A\u4E0B\u6587\uFF0C
    # \u8BEF\u5265\u4F1A\u4E22\u5386\u53F2\u56FE\uFF09\uFF0C\u5265\u56FE\u4EC5\u4FDD\u7559\u4E3A\u624B\u52A8\u5DE5\u5177 .dairh_history_strip_images\u3002
    image_results = TRUE
  )
}

.dai_cfg_coerce <- function(key, value, template) {
  tpl <- template[[key]]
  if (is.null(tpl)) return(value) # \u672A\u77E5\u5B57\u6BB5\u539F\u6837\u4FDD\u7559
  out <- if (is.logical(tpl)) {
    isTRUE(value) || isTRUE(as.logical(value))
  } else if (is.numeric(tpl)) {
    suppressWarnings(as.numeric(value))
  } else {
    as.character(value)
  }
  # provider / run_mode \u6536\u655B\u5230\u89C4\u8303\u503C\uFF08\u5386\u53F2\u914D\u7F6E\u53EF\u80FD\u5B58\u8FC7\u663E\u793A\u6587\u6848\uFF0C\u5982 "Ollama"\u3001"\u540E\u53F0\u8FD0\u884C\uFF08\u2026\uFF09"\uFF09
  if (identical(key, "provider")) out <- .dairh_norm_provider(out)
  if (identical(key, "run_mode")) out <- .dairh_norm_run_mode(out)
  if (identical(key, "mode")) out <- .dairh_norm_mode(out)
  if (identical(key, "reasoning_effort")) out <- .dairh_norm_effort(out)
  if (identical(key, "confirm")) out <- .dairh_norm_confirm(out)
  if (identical(key, "run_r_session")) out <- .dairh_norm_run_r_session(out)
  if (identical(key, "confirm_tools")) {
    out <- paste(.dairh_gate_tools(out), collapse = ",")
  }
  out
}

# provider \u5F52\u4E00\u5316\uFF1A\u5C0F\u5199 + \u628A\u5E38\u89C1\u663E\u793A\u6587\u6848\u6620\u5C04\u56DE\u89C4\u8303\u503C\uFF08\u8BFB/\u5199/\u5BA2\u6237\u7AEF\u5171\u7528\uFF09
.dairh_norm_provider <- function(p) {
  if (is.null(p) || !length(p) || is.na(p)) return("ollama")
  p <- tolower(trimws(as.character(p)[[1]]))
  if (p %in% c("ollama", "openai_compatible", "openai", "anthropic", "magpie")) return(p)
  # 0.12 magpie \u672C\u5730\u7F51\u5173\uFF1A\u5355\u72EC\u4E00\u4E2A\u89C4\u8303\u503C\uFF08\u5730\u5740\u81EA\u52A8\u53D1\u73B0\uFF0C\u89C1 R/magpie.R\uFF09\uFF1B
  # \u653E\u5728 chat/openai \u7684\u5BBD\u677E\u5339\u914D\u4E4B\u524D\uFF0C\u514D\u5F97\u7F51\u5173\u6A21\u677F id \u91CC\u5E26\u8FD9\u4E9B\u8BCD\u65F6\u88AB\u62A2\u8D70
  if (grepl("magpie", p, fixed = TRUE)) return("magpie")
  # \u7F51\u5173\u6A21\u677F id \u4E5F\u80FD\u76F4\u63A5\u586B\uFF1Aopencode-go-chat/messages/responses \u81EA\u52A8\u5F52\u4E00
  if (grepl("messages", p, fixed = TRUE) || grepl("anthropic", p, fixed = TRUE)) {
    return("anthropic")
  }
  if (grepl("responses", p, fixed = TRUE)) return("openai")
  if (grepl("ollama", p, fixed = TRUE)) return("ollama")
  if (grepl("chat", p, fixed = TRUE) || grepl("openai", p, fixed = TRUE)) {
    return("openai_compatible")
  }
  stop("\u672A\u77E5\u7684 provider: ", p, "\uFF08\u5E94\u4E3A ollama / openai_compatible / openai / anthropic / magpie\uFF09", call. = FALSE)
}

.dairh_norm_run_mode <- function(m) {
  # \u53EA\u8BA4\u89C4\u8303\u503C\uFF1B\u5386\u53F2\u5783\u573E\u663E\u793A\u6587\u6848\u4E00\u5F8B\u56DE\u843D\u5230\u63A8\u8350\u503C bg\uFF08
  # \u5199\u5165\u7AEF\u5DF2\u7531\u8BBE\u7F6E\u754C\u9762\u6309\u89C4\u8303\u503C\u63D0\u4EA4\u3002\u907F\u514D\u4E2D\u6587\u5B57\u9762 grepl \u7684 locale \u98CE\u9669\uFF09
  m <- tolower(trimws(as.character(m %||% "bg")[[1]]))
  if (identical(m, "gadget") || identical(m, "bg")) return(m)
  "bg"
}

# \u4F1A\u8BDD\u6A21\u5F0F\u5F52\u4E00\u5316\uFF1A\u53EA\u8BA4 plan/build\uFF1B\u4E71\u503C\u56DE\u843D build\uFF08\u5199\u5165\u7AEF\u7531\u4E0B\u62C9/\u6309\u94AE\u6309\u89C4\u8303\u503C\u63D0\u4EA4\uFF09
.dairh_norm_mode <- function(m) {
  v <- as.character(m %||% "build")
  m <- if (length(v)) tolower(trimws(v[[1]])) else "build"
  if (!length(m) || is.na(m)) m <- "build"
  if (identical(m, "plan") || identical(m, "build")) return(m)
  "build"
}

# \u601D\u8003\u5F3A\u5EA6\u5F52\u4E00\u5316\uFF1A\u53EA\u8BA4 minimal/low/medium/high\uFF1B\u7A7A/\u4E71\u503C = \u4E0D\u53D1\u9001\u8BE5\u5B57\u6BB5
.dairh_norm_effort <- function(e) {
  v <- as.character(e %||% "")
  e <- if (length(v)) tolower(trimws(v[[1]])) else ""
  if (!length(e) || is.na(e)) e <- ""
  if (identical(e, "minimal") || identical(e, "low") ||
      identical(e, "medium") || identical(e, "high")) return(e)
  ""
}

#' \u8BFB\u53D6 DaiRH \u914D\u7F6E
#'
#' \u8BFB\u53D6\u6301\u4E45\u5316\u914D\u7F6E\u5E76\u5408\u5E76\u9ED8\u8BA4\u503C\uFF1B\u914D\u7F6E\u6587\u4EF6\u7F3A\u5931\u6216\u635F\u574F\u65F6\u81EA\u52A8\u56DE\u9000\u9ED8\u8BA4\u503C\u3002
#'
#' @return \u547D\u540D\u5217\u8868\uFF0C\u5305\u542B provider/base_url/model/api_key \u7B49\u5B57\u6BB5\u3002
#' @export
dairh_config_get <- function() {
  cfg <- dairh_config_default()
  path <- dairh_config_path()
  if (file.exists(path)) {
    stored <- tryCatch(
      jsonlite::fromJSON(path, simplifyVector = FALSE),
      error = function(e) NULL
    )
    if (!is.null(stored)) {
      if (is.data.frame(stored)) {
        # fromJSON \u53EF\u80FD\u628A\u6241\u5E73\u5BF9\u8C61\u89E3\u6790\u6210 1 \u884C data.frame
        stored <- as.list(stored[1, ])
        stored <- lapply(stored, function(v) if (length(v) == 1L) v[[1]] else v)
      }
      for (nm in names(stored)) {
        val <- stored[[nm]]
        if (is.null(val)) next
        cfg[[nm]] <- .dai_cfg_coerce(nm, val, cfg)
      }
    }
  }
  cfg
}

#' \u5199\u5165 DaiRH \u914D\u7F6E
#'
#' \u5C06\u7ED9\u5B9A\u5B57\u6BB5\u5408\u5E76\u8FDB\u73B0\u6709\u914D\u7F6E\u5E76\u6301\u4E45\u5316\u5230 config.json\u3002
#'
#' @param ... \u5B57\u6BB5/\u503C\uFF0C\u6216\u4E00\u4E2A\u547D\u540D\u5217\u8868\uFF08\u7B2C\u4E00\u4E2A\u53C2\u6570\uFF09\u3002
#' @return \u9690\u5F0F\u8FD4\u56DE\u5199\u597D\u7684\u914D\u7F6E\u5217\u8868\u3002
#' @export
dairh_config_set <- function(...) {
  patch <- list(...)
  if (length(patch) == 1L && is.list(patch[[1]]) && is.null(names(patch))) {
    patch <- patch[[1]]
  }
  patch <- patch[!vapply(patch, is.null, logical(1))]
  coerced <- Map(.dai_cfg_coerce, names(patch), patch,
    MoreArgs = list(template = dairh_config_default())
  )
  names(coerced) <- names(patch)
  # NA \u6570\u503C\u843D\u76D8\u4E3A\u54E8\u5175\u4E32\u0020\u0022\u004E\u0041\u0022\uFF1AJSON null \u4F1A\u88AB defaults \u5408\u5E76\u9876\u56DE\u7F3A\u7701\u503C\uFF0C\u201Cleave empty = omit\u201D \u7684\u8BED\u4E49\uFF08temperature \u7B49\uFF09\u6D3B\u4E0D\u8FC7\u4E00\u6B21\u5F80\u56DE\uFF080.9 \u5B9E\u6D4B\uFF09\u3002
  coerced <- lapply(coerced, function(v) {
    if (is.numeric(v) && length(v) == 1L && is.na(v)) "NA" else v
  })
  new_cfg <- utils::modifyList(
    dairh_config_get(),
    coerced,
    keep.null = FALSE
  )
  dir.create(dairh_config_dir(), showWarnings = FALSE, recursive = TRUE)
  json <- jsonlite::toJSON(
    new_cfg, auto_unbox = TRUE, pretty = TRUE, null = "null"
  )
  writeLines(json, dairh_config_path(), useBytes = TRUE)
  # 0.14: config.json may carry an api_key (literal or env: name) - keep it
  # owner-only on POSIX; a fresh file under a permissive umask would otherwise
  # be group/world-readable.
  if (!identical(.Platform$OS.type, "windows")) {
    tryCatch(Sys.chmod(dairh_config_path(), "0600"), error = function(e) NULL)
  }
  invisible(new_cfg)
}

# API Key \u89E3\u6790 --------------------------------------------------------------
# \u987A\u5E8F\uFF1Aapi_key \u76F4\u63A5\u503C -> \u73AF\u5883\u53D8\u91CF\u540D\uFF08api_key_env\uFF09
# api_key \u652F\u6301\u4E09\u79CD\u5199\u6CD5\uFF1A\u5B57\u9762\u91CF / "env:VARNAME" / \u5927\u5199\u4E0B\u5212\u7EBF\u7684\u73AF\u5883\u53D8\u91CF\u540D
dairh_api_key_value <- function(cfg) {
  key <- cfg$api_key %||% ""
  key_env <- cfg$api_key_env %||% ""
  if (nzchar(key)) {
    m <- "^env:([A-Za-z_][A-Za-z0-9_]*)$"
    if (grepl(m, key)) return(Sys.getenv(sub(m, "\\1", key), ""))
    if (grepl("^[A-Z][A-Z0-9_]*$", key)) {
      from_env <- Sys.getenv(key, "")
      if (nzchar(from_env)) return(from_env)
    }
    return(key)
  }
  if (nzchar(key_env)) return(Sys.getenv(key_env, ""))
  ""
}
