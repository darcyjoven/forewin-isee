// core

#import "/isee-core/lib.typ": *


// 常用格式定义

// code 说明文档
#let code-init(body) = {
  set page(paper: "a4", height: auto)
  show: ctypset
  set text(font: code) // 覆盖正文拉丁文字为等宽字体
  show: fakebold // 伪粗体
  set-num(math: false)
  body
}
// 表格单元格多行截取：最多显示 lines 行，超出部分以省略号结尾
// 复用 core 的 wrap，使英文单词也能在任意字符处断行
// 注意：列宽需为绝对长度（如 6cm）；auto / 1fr 列在测量阶段拿不到稳定宽度，会失效
#let truncate-lines(
  /// 要截取的字符串
  string,
  /// 目标宽度，none 表示使用父节点（如表格单元格）的可用宽度
  width: none,
  /// 最多显示的行数
  lines: 2,
  /// 发生截取时添加的前缀
  prefix: "",
  /// 发生截取时添加的后缀
  suffix: "…",
  /// 传递给 text 的样式参数，如 font、size、fill
  ..args,
) = layout(size => {
  let w = if width == none { size.width } else { width.to-absolute() }
  let render(s) = text(..args, wrap(s))

  // 单行高度不等于行距：多行的高度 = 首行高度 + (行数-1) × 行距
  let first-line = measure(render("A"), width: auto).height
  let two-lines = measure(text(..args, "A\nA"), width: auto).height
  let leading = two-lines - first-line
  let max-height = first-line + (lines - 1) * leading + 0.5pt

  let full = render(string)
  if measure(full, width: w).height <= max-height {
    full
  } else {
    let chars = string.clusters()
    let lo = 0
    let hi = chars.len()
    let best = 0
    while lo <= hi {
      let mid = int((lo + hi) / 2)
      let candidate = render(prefix + chars.slice(0, mid).join() + suffix)
      if measure(candidate, width: w).height <= max-height {
        best = mid
        lo = mid + 1
      } else {
        hi = mid - 1
      }
    }
    render(prefix + chars.slice(0, best).join() + suffix)
  }
})

// report 报表
#let report-init(body) = {
  set page(paper: "a4")
  show: ctypset
  set text(font: financial)
  set-round(
    pad: true,
    direction: "nearest",
    ties: "away-from-zero",
    mode: "places",
  )
  set-group(
    separator: ",",
    size: 3,
    threshold: 4,
  )
  set-num(math: false)
  show: fakebold

  body
}
