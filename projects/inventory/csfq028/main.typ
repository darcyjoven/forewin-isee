// 本文件由 gen_table.py 根据 JSON 结构自动生成，可直接手工修改。
// 固定部分已用【固定·可注释】标出；不需要抬头/页眉页脚/接下页时，
// 按各处说明把对应的行改成行注释（Typst 注释为 //）即可。

// 【固定·可注释】按需删去不用的导入（接下页要 table-count / table-mark）
#import "/lib.typ": company-header, format-table, hei, page-count, report-init, table-count, table-mark, truncate-lines
#import "@preview/tiaoma:0.3.0": barcode, code128, code39, ean, qrcode

// 【固定·可注释】页面：公司抬头 + 页眉页脚 + 横向
// 不需要抬头/页码时，注释掉下面 #show 与 #set page 两行
#show: report-init
#set page(
  header: company-header(),
  footer: page-count(),
  margin: (top: 2cm, left: 1cm, right: 1cm, bottom: 1cm),
  header-ascent: 0pt,
)

// ===== 【可配置】垂直对齐：所有单元格统一 horizon（基线对齐） =====
// 某列换成多行时，其余单元格处在行的垂直中部，不会全挤在行顶；
// 想改成贴顶 / 贴底，把下面所有 + horizon 换成 + top / + bottom

// ===== 数字列小数点对齐（仅无小计时；有小计的明细为嵌套表格，不做）=====
// 纯对齐：不加千分位、不做舍入，数字按原值显示
#let num-align = (math: false, group: (threshold: 999))
#show table: format-table(
  none,
  none,
  none,
  num-align,
  none,
  none,
  none,
  none,
  none,
)

#let form(data) = table.header(
  level: 1,
  table.cell(
    grid(
      columns: (1fr, 1fr, 1.2fr, 1.2fr),
      inset: (x: 0em, y: 0.5em),
      grid.cell(text(size: 14pt)[仓库备料单], align: center + horizon, colspan: 4),
      [开始：#data.date #data.start], [结束：#data.date #data.end], [打印时间：#data.time], [打印用户：#data.user],
    ),
    colspan: 9,
    stroke: none,
  ),
)

// ===== 【可配置】表格列宽：有几列写几列，逐列调整 =====
#let widths = (2.2cm, 1fr, 1.2fr, 2cm, 1.2cm, 1.2cm, 1.2cm, 3cm, 2.2cm)



// ===== 表头：逐列写出，单独改某列表头样式直接改对应单元格 =====
#let title() = table.header(
  level: 2,
  table.cell(text("料件编号"), align: left + horizon),
  table.cell(text("品名"), align: left + horizon),
  table.cell(text("规格"), align: left + horizon),
  table.cell(text("数量"), align: left + horizon),
  table.cell(text("单位"), align: left + horizon),
  table.cell(text("仓位"), align: left + horizon),
  table.cell(text("储位"), align: left + horizon),
  table.cell(text("批号"), align: left + horizon),
  table.cell(text("二维码"), align: left + horizon),
)

// ===== 单行明细：逐列写出，单独改某列样式直接改对应单元格 =====
// i 为明细行序号（从 0 起），二维码列据此左右交错
#let detail-row(row, i) = (
  table.cell([#row.sfs04_1], align: left + horizon),
  table.cell([#truncate-lines(row.ima02_1, lines: 2)], align: left + horizon),
  table.cell([#truncate-lines(row.ima021_1, lines: 2)], align: left + horizon),
  table.cell([#row.sfs05_1], align: right + horizon),
  table.cell([#row.sfs06_1], align: left + horizon),
  table.cell([#row.sfsud01_1], align: left + horizon),
  table.cell([#row.imn05_1], align: left + horizon),
  table.cell([#row.sfs09_1], align: left + horizon),
  table.cell(
    // 二维码 1cm 高，单元格内不留边距；奇数行靠左、偶数行靠右，错开排列便于扫码
    qrcode(row.sfs04_1 + "#" + row.sfs09_1, height: 1cm),
    inset: 0pt,
    align: (if calc.even(i) { left } else { right }) + horizon,
  ),
)


// ===== 明细：仅 data 行（无小计） =====
#let detail(groups) = {
  let cells = ()
  let i = 0
  for group in groups {
    let rows = group.data
    for row in rows {
      cells += detail-row(row, i)
      i += 1
    }
  }
  cells
}

#let footer(i) = {
  table.footer(
    repeat: true,
    // 本表页次 / 接下页
    table.cell(
      table-count(index: i),
      colspan: widths.len(),
      align: right,
      inset: (x: 0pt, y: 0.4em),
      stroke: none,
    ),
  )
}

// ===== 入口：按存在区块组装表格 =====
#let main(data, i) = {
  // 【接下页·可注释】本表起始页标记
  table-mark(index: i)
  show table.cell: set text(font: hei, size: 9pt)
  table(
    columns: widths,
    stroke: 1pt + black,
    form(data),
    // 表头
    title(),
    // 明细 + 小计
    ..detail(data.detail),
    // 【接下页·可注释】跨页提示
    footer(i),
  )
  h(1fr)
  grid(
    columns: (1fr, 1fr),
    [备料：], [复核：],
  )
}

// ===== 数据源：默认值为项目根相对路径；编译时可用 --input data=xxx.json 覆盖 =====
#let data_source = sys.inputs.at("data", default: "/json/csfq028.1234.json")
#let data = json(data_source)
#data.enumerate().map(((i, doc)) => main(doc, i)).join(pagebreak())
