# 生成 magpie Agent 插件：把 daiRH 登记到 magpie 的 Agent 页

magpie（本机 LLM 网关）的 Agent 页除了内置适配器认识的工具，还能列出通过
“Agent 插件”登记的第三方工具。本函数按本机的配置文件路径与包目录生成
daiRH 的 插件文件 `dairh.agent.js`，并把待执行的安装命令放在返回值的
`command` 属性里： 在终端（magpie 命令可用处）执行一次
`magpie plugin add` 加插件文件路径即登记完成。

## Usage

``` r
dairh_magpie_plugin(dir = NULL)
```

## Arguments

- dir:

  插件文件的存放目录；留空 = 用户缓存目录下的 `daiRH/magpie`。

## Value

插件文件路径，带属性 `command`（待执行的安装命令文本）。

## Details

登记后，在 magpie 里给 daiRH 选模型，magpie 会把
`provider = "magpie"`、`model`、 这个 agent 专属的网关 key 与占位值
`base_url = "auto"` 写进 daiRH 的 config.json （`auto` 与留空同义 =
自动发现地址）；在 magpie 里把 daiRH 切回自己的模型或断开时，
这几个键原样还原。网关地址 daiRH 每次都自己发现——magpie 换端口也不脱节。
改动在重新打开面板后生效。

插件的 `dir` 字段指向 daiRH 的包目录：magpie 文档用它判断该 agent
已安装。

本函数只写插件文件：不执行任何外部命令，不读写 magpie 的配置。 magpie
按路径就地加载插件，生成后请勿删除该目录。

## Examples

``` r
if (FALSE) { # \dontrun{
p <- dairh_magpie_plugin()
cat(attr(p, "command"), "\n") # 复制到终端执行
} # }
```
