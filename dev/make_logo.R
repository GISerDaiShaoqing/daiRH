# daiRH 视觉资产生成：用人物立绘重做 logo 全家桶、面板默认吉祥物、社交预览卡。
# 在包根目录运行：Rscript dev/make_logo.R            （正式写入）
#                   Rscript dev/make_logo.R --preview（只渲染到仓库外的预览目录，不动仓库）
#
# 输入（源素材，唯一需要手工提供的文件）：
#   dev/daiRH-character.png   带透明通道的人物半身立绘（dev/ 在 .Rbuildignore 里，不进 tarball；
#                             不放 pkgdown/favicon 是因为那里的文件会被整份发布到站点根目录）
# 输出（全部由它派生，手工改这些文件会被下一次运行覆盖）：
#   man/figures/logo.svg | logo.png         源码位（devtools::load_all() 与 pkgdown 取这里）
#   inst/figures/logo.png | mascot.png      安装位（已安装的包里没有 man/；面板头部与默认吉祥物用）
#   pkgdown/favicon/favicon.svg | favicon-96x96.png | apple-touch-icon.png |
#                     web-app-manifest-192x192.png | web-app-manifest-512x512.png | favicon.ico
#   ../daiRH-outputs/social-preview/card.html（内联同一份 logo）与 social-preview.png（存在才更新）
# 之后跑 dev/build_site.R，pkgdown 会把 favicon 与 logo 同步进 docs/。
#
# 构图：六边形壳、星光、字标一律不动；只把原来手绘的 Q 版小人换成新立绘，
# 气泡缩到 0.72 挪到右上角（只压到头发外缘，不挡脸）。
# 渲染走无头 Chrome/Edge（SVG 里的字体与站点一致）；立绘经 magick 裁边、缩放并量化到 256 色
# 后以 base64 内嵌，logo.svg 保持自包含且体积可控。吉祥物的圆形裁切同样交给浏览器
# （SVG clipPath，边缘带抗锯齿）。仅开发机需要 magick 与 Chrome/Edge。

suppressPackageStartupMessages(library(magick))
if (!file.exists("DESCRIPTION")) {
  stop("请在 daiRH 包根目录运行本脚本（未找到 DESCRIPTION）", call. = FALSE)
}
args <- commandArgs(trailingOnly = TRUE)
preview <- "--preview" %in% args
preview_dir <- "../daiRH-outputs/tmp/logo-final"

src <- "dev/daiRH-character.png"
if (!file.exists(src)) stop("找不到源素材：", src, call. = FALSE)
chrome <- Filter(file.exists, c(
  "C:/Program Files/Google/Chrome/Application/chrome.exe",
  "C:/Program Files (x86)/Google/Chrome/Application/chrome.exe",
  "C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe",
  "C:/Program Files/Microsoft/Edge/Application/msedge.exe"
))
if (!length(chrome)) stop("找不到 Chrome/Edge，无法无头渲染", call. = FALSE)
chrome <- chrome[[1]]

dest <- function(rel) {
  p <- if (preview) file.path(preview_dir, rel) else rel
  dir.create(dirname(p), recursive = TRUE, showWarnings = FALSE)
  p
}
write_utf8 <- function(text, path) {
  con <- file(path, open = "wb")
  writeLines(enc2utf8(text), con, useBytes = TRUE)
  close(con)
  path
}
# jsonlite 的 base64 每 72 字符折一行——内嵌进属性里要单行（浏览器虽容忍换行，但文件会很脏）
b64 <- function(raw) gsub("[\r\n]+", "", jsonlite::base64_enc(raw))
# magick 写出的 PNG 带 tIME 块（写入时刻），同样的输入每跑一次字节都不同——git 里全是假 diff。
# 写出后把这个块整段去掉（各块自带 CRC，去掉一个可选块不用重算）：同样的输入 => 同样的字节。
png_raw <- function(img) {
  t <- tempfile(fileext = ".png")
  image_write(img, t, defines = c("png:compression-level" = "9"))
  r <- readBin(t, "raw", file.info(t)$size)
  u32 <- function(p) sum(as.numeric(r[p:(p + 3L)]) * 256^(3:0))
  starts <- lens <- types <- NULL
  pos <- 9L                                  # 跳过 8 字节文件签名
  while (pos <= length(r)) {
    starts <- c(starts, pos)
    lens <- c(lens, u32(pos))
    types <- c(types, rawToChar(r[(pos + 4L):(pos + 7L)]))
    pos <- pos + 12L + lens[length(lens)]    # 长度 4 + 类型 4 + 数据 + CRC 4
  }
  keep <- types != "tIME"
  idx <- unlist(lapply(which(keep), function(i) starts[i]:(starts[i] + 11L + lens[i])),
    use.names = FALSE)
  c(r[1:8], r[idx])
}

# ---- 1) 立绘：裁掉透明边，量化后内嵌 ---------------------------------------------
bust <- image_trim(image_read(src))
embed <- image_resize(bust, "448x")
embed <- image_quantize(embed, max = 256, colorspace = "sRGB")
embed_raw <- png_raw(embed)
ei <- image_info(embed)
char_uri <- paste0("data:image/png;base64,", b64(embed_raw))
cat(sprintf("内嵌立绘：%dx%d，%d 字节\n", ei$width, ei$height, length(embed_raw)))

# ---- 2) logo.svg（自包含）---------------------------------------------------------
hex <- paste(
  '  <g stroke="url(#hexg)" stroke-width="26" stroke-linejoin="round" fill="url(#hexg)">',
  '    <path d="M256 44 L430 141 L430 371 L256 468 L82 371 L82 141 Z"/>',
  '  </g>')
sparks <- paste(
  '  <g stroke="#FFFFFF" stroke-width="7" stroke-linecap="round" opacity="0.9">',
  '    <path d="M132 132 v26 M119 145 h26"/>',
  '    <path d="M388 118 v20 M378 128 h20" opacity="0.75"/>',
  '    <path d="M118 340 v18 M109 349 h18" opacity="0.7"/>',
  '  </g>')
bubble <- paste(
  '    <path d="M306 118 q26 -12 52 0 q22 10 22 30 q0 20 -22 30 q-26 12 -52 0 l-4 14 l-6 -16 q-16 -10 -16 -28 q0 -20 26 -30 Z"',
  '          fill="url(#bubbleg)" stroke="#FFFFFF" stroke-width="6" stroke-linejoin="round"/>',
  '    <text x="330" y="156" font-family="Consolas, \'Courier New\', monospace" font-size="34"',
  '          font-weight="700" fill="#7C3AED" text-anchor="middle">{ }</text>')
wordmark <- paste(
  '  <text x="256" y="352" font-family="\'Segoe UI\', Arial, sans-serif" font-size="86"',
  '        font-weight="800" fill="#FFFFFF" letter-spacing="2" text-anchor="middle">daiRH</text>',
  '  <text x="256" y="410" font-family="\'Segoe UI\', Arial, sans-serif" font-size="26"',
  '        font-weight="500" fill="#EDE9FE" letter-spacing="1" text-anchor="middle">R agent harness</text>')
char_w <- 200                 # 立绘在 512 画布里的宽度；下沿落在字标上方
char_x <- 146
char_y <- 280 - char_w * ei$height / ei$width
svg <- paste(c(
  '<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" viewBox="0 0 512 512" width="512" height="512">',
  '  <defs>',
  '    <linearGradient id="hexg" x1="0" y1="0" x2="1" y2="1">',
  '      <stop offset="0" stop-color="#7C3AED"/>',
  '      <stop offset="0.55" stop-color="#C026D3"/>',
  '      <stop offset="1" stop-color="#0891B2"/>',
  '    </linearGradient>',
  '    <linearGradient id="bubbleg" x1="0" y1="0" x2="1" y2="1">',
  '      <stop offset="0" stop-color="#FDE68A"/>',
  '      <stop offset="1" stop-color="#F9A8D4"/>',
  '    </linearGradient>',
  '  </defs>',
  '',
  '  <!-- rounded hexagon (ellmer-style pointy-top), thick same-color stroke softens corners -->',
  hex,
  '',
  '  <!-- sparkle stars -->',
  sparks,
  '',
  '  <!-- daiRH-chan: the designed character art (dev/daiRH-character.png), trimmed and',
  '       embedded at 448 px / 256 colours so the file stays self-contained and small -->',
  sprintf('  <image x="%d" y="%.1f" width="%d" height="%.1f" xlink:href="%s" preserveAspectRatio="xMidYMin meet"/>',
    char_x, char_y, char_w, char_w * ei$height / ei$width, char_uri),
  '',
  '  <!-- chat bubble with braces: scaled to 0.72 and tucked upper right, over the outer hair only -->',
  '  <g transform="translate(112.6,50.1) scale(0.72)">',
  bubble,
  '  </g>',
  '',
  '  <!-- package name -->',
  wordmark,
  '</svg>'
), collapse = "\n")
svg_uri <- paste0("data:image/svg+xml;base64,", b64(charToRaw(enc2utf8(svg))))

# ---- 3) 无头浏览器把 SVG 渲染成各尺寸 PNG ----------------------------------------
render <- function(html_text, width, height, png_path) {
  html <- tempfile(fileext = ".html")
  con <- file(html, open = "wb")
  writeLines(enc2utf8(html_text), con, useBytes = TRUE)
  close(con)
  unlink(png_path, force = TRUE)
  a <- c(
    "--headless=new", "--disable-gpu", "--hide-scrollbars", "--no-first-run",
    "--no-default-browser-check",
    paste0("--user-data-dir=", normalizePath(tempdir(), winslash = "/")),
    "--force-device-scale-factor=1",
    "--default-background-color=00000000",
    paste0("--window-size=", width, ",", height), "--virtual-time-budget=2000",
    paste0("--screenshot=", normalizePath(png_path, winslash = "/", mustWork = FALSE)),
    paste0("file:///", normalizePath(html, winslash = "/"))
  )
  system2(chrome, a, stdout = FALSE, stderr = FALSE)
  if (!file.exists(png_path)) stop("渲染失败：", png_path, call. = FALSE)
  # re-encode at max compression (Chrome writes fast, not small)
  writeBin(png_raw(image_read(png_path)), png_path)
  invisible(png_path)
}
img_html <- function(uri, width, height) {
  sprintf(paste0('<!DOCTYPE html><html><head><meta charset="utf-8"><style>',
    'html,body{margin:0;padding:0;background:transparent;overflow:hidden}',
    'img{display:block;width:%dpx;height:%dpx}</style></head><body><img src="%s"></body></html>'),
    width, height, uri)
}
logo_html <- function(size) img_html(svg_uri, size, size)

svg_paths <- c("man/figures/logo.svg", "pkgdown/favicon/favicon.svg")
for (p in svg_paths) write_utf8(svg, dest(p))
png512 <- render(logo_html(512), 512, 512, dest("man/figures/logo.png"))
for (p in c("inst/figures/logo.png", "pkgdown/favicon/web-app-manifest-512x512.png")) {
  file.copy(png512, dest(p), overwrite = TRUE)
}
render(logo_html(192), 192, 192, dest("pkgdown/favicon/web-app-manifest-192x192.png"))
render(logo_html(180), 180, 180, dest("pkgdown/favicon/apple-touch-icon.png"))
render(logo_html(96), 96, 96, dest("pkgdown/favicon/favicon-96x96.png"))
# favicon.ico：48 / 32 / 16 三档（与原先一致），每档都从 SVG 原生渲染而不是缩 512 的图
ico_frames <- lapply(c(48L, 32L, 16L), function(s) {
  image_read(render(logo_html(s), s, s, file.path(tempdir(), paste0("dairh-ico-", s, ".png"))))
})
image_write(do.call(c, ico_frames), dest("pkgdown/favicon/favicon.ico"), format = "ico")
cat("logo：svg + 512/192/180/96 png + ico(48/32/16) 已生成\n")

# ---- 4) 面板默认吉祥物：立绘的头部，圆形裁切，26px 下认得出脸 --------------------
# 圆心与边长按裁边立绘的宽高取比例（定位发卡与 { } 耳机都落在圆内）。
head_img <- image_resize(bust, "1024x")
hi <- image_info(head_img)
side <- round(0.62 * hi$width)
mx <- round(0.49 * hi$width)
my <- round(0.45 * hi$height)
mascot <- image_crop(head_img, sprintf("%dx%d+%d+%d", side, side,
  mx - side %/% 2, my - side %/% 2))
mascot_svg <- paste(c(
  '<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" viewBox="0 0 256 256" width="256" height="256">',
  '  <defs><clipPath id="c"><circle cx="128" cy="128" r="127.5"/></clipPath></defs>',
  sprintf('  <image width="256" height="256" clip-path="url(#c)" preserveAspectRatio="xMidYMid slice" xlink:href="data:image/png;base64,%s"/>',
    b64(png_raw(mascot))),
  '</svg>'), collapse = "\n")
mascot <- image_read(render(img_html(
  paste0("data:image/svg+xml;base64,", b64(charToRaw(enc2utf8(mascot_svg)))), 256, 256),
  256, 256, file.path(tempdir(), "dairh-mascot-256.png")))
mascot <- image_resize(mascot, "128x128!")
mascot <- image_quantize(mascot, max = 256, colorspace = "sRGB")
writeBin(png_raw(mascot), dest("inst/figures/mascot.png"))
cat(sprintf("吉祥物：inst/figures/mascot.png 128x128 圆形已生成，%d 字节\n",
  file.info(dest("inst/figures/mascot.png"))$size))

# ---- 5) 社交预览卡：内联同一份 logo，重新截 1280x640 ---------------------------------
card <- "../daiRH-outputs/social-preview/card.html"
if (file.exists(card)) {
  txt <- paste(readLines(card, warn = FALSE, encoding = "UTF-8"), collapse = "\n")
  # 连同行首缩进一起匹配，替换块自带 6 格缩进——重复运行不会让缩进越叠越深
  m <- regexpr("(?s)[ \\t]*<svg xmlns=\"http://www.w3.org/2000/svg\".*?</svg>", txt, perl = TRUE)
  if (m[[1]] < 0) stop("card.html 里找不到内联的 <svg>…</svg>（logo 块）", call. = FALSE)
  txt <- paste0(substr(txt, 1L, m[[1]] - 1L),
    paste0("      ", gsub("\n", "\n      ", svg)),
    substr(txt, m[[1]] + attr(m, "match.length"), nchar(txt)))
  if (preview) card <- dest("social-preview/card.html")
  write_utf8(txt, card)
  png <- normalizePath(file.path(dirname(card), "social-preview.png"),
    winslash = "/", mustWork = FALSE)
  unlink(png, force = TRUE)
  system2(chrome, c(
    "--headless=new", "--disable-gpu", "--hide-scrollbars", "--no-first-run",
    "--no-default-browser-check",
    paste0("--user-data-dir=", normalizePath(tempdir(), winslash = "/")),
    "--force-device-scale-factor=1", "--window-size=1280,640", "--virtual-time-budget=2000",
    paste0("--screenshot=", png), paste0("file:///", normalizePath(card, winslash = "/"))
  ), stdout = FALSE, stderr = FALSE)
  cat("社交卡：card.html 的 logo 块已替换，social-preview.png",
    if (file.exists(png)) "已重截" else "截图失败", "\n")
}
if (preview) cat("预览模式：产物在 ",
  normalizePath(preview_dir, winslash = "/", mustWork = FALSE), "（仓库未改动）\n", sep = "")
