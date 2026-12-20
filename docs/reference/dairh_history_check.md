# 历史会话体检：哪些会话的哪几行打不开

只读地扫描会话历史目录（[`dairh_config_get()`](https://gisersqdai.top/daiRH/reference/dairh_config_get.md)
的 `history_dir`，留空 = 默认用户数据 目录），对每个会话的 `turns.jsonl`
逐行用 ellmer 自己的重放校验器试放一遍——这正是
面板打开历史会话时做的事；任何一行放不过，整卷会话就打不开。

## Usage

``` r
dairh_history_check(cfg = dairh_config_get(), repair = FALSE)
```

## Arguments

- cfg:

  配置列表（[`dairh_config_get()`](https://gisersqdai.top/daiRH/reference/dairh_config_get.md)
  的结果或同构字段）。

- repair:

  是否修复只差 version 归一的行；默认 FALSE = 只读。

## Value

结果列表（类 `dairh_history_check`）：`dir` 扫描目录、`conversations`
会话数、 `lines` 校验过的存档行数、`bad` 问题行
data.frame（`conversation` / `path` / `line` / `problem` /
`fixable`）、`repaired` 修复过的文件数（只读时恒为
0）。打印方法给出摘要。

## Details

默认 `repair = FALSE`：只报告，不动任何文件。`repair = TRUE`
也只修一类问题—— recorded 的 `version`
被存成了整数或字符串（打印出来与正常的 1 一模一样，ellmer 却 判
"Unsupported version 1."）。修复前先在会话目录里留
`turns.jsonl.pre-repair.bak`
备份，修完的行再过一遍校验器才落盘；会话里还有其他问题的，整卷原样跳过、只报告。
面板启动时不做任何自动改写。

## Examples

``` r
if (FALSE) { # \dontrun{
dairh_history_check() # 只读体检
dairh_history_check(repair = TRUE) # 备份后修复只差 version 归一的行
} # }
```
