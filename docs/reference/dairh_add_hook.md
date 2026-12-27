# 添加 Agent 钩子（工具调用拦截/改写）

- `pre_tool`：签名 `function(name, args)`。工具调用前触发；
  返回字符串即拦截本次调用（模型收到 `FAIL: \（\钩\子\拦\截 ... \）`
  ）， 返回 NULL 放行。可用于审计、封禁某些路径、敏感操作确认提醒等。

- `post_tool`：签名 `function(name, args, result)`。工具返回后触发；
  返回字符串则替换工具结果（可做脱敏/注释），返回 NULL 保留原结果。

## Usage

``` r
dairh_add_hook(stage, fn, name = NULL)
```

## Arguments

- stage:

  "pre_tool" 或 "post_tool"

- fn:

  钩子函数（签名见上）

- name:

  可选的钩子名（移除时用；缺省自动编号）

## Value

一个无参函数，调用即移除此钩子（与 ellmer 的 add 风格一致）

## Details

钩子挂接后同样按注册顺序执行；钩子自身报错只 warning 不会炸面板。

## Examples

``` r
if (FALSE) { # \dontrun{
# 禁止 Agent 碰任何 .Renviron（防把里面的 key 写进对话）
dairh_add_hook("pre_tool", function(name, args) {
  if (name %in% c("read_file", "edit_file") &&
      grepl("Renviron|\\.env$", args$path %||% "")) "敏感文件禁止读写"
})
} # }
```
