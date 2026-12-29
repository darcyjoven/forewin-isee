#import "/lib.typ": company-header, decimal, financial, num, page-count, report-init, table-count, table-mark

// ============ 页面 ============
#show: report-init
#set page(
  header: company-header(), // 固定公司抬头
  // footer: page-count(), // 固定页脚页码
  flipped: true, // 固定横向
  margin: (top: 2cm, left: 1cm, right: 1cm, bottom: 1cm),
)

// ============ 列宽 ============
// 有几列写几列；单独调某列宽度只改这里对应的一项
// 增删列时，同步修改 title / subtotal / total / detail-row 中对应的单元格；
// 表单用独立 grid 排版，不受这里的 fr 值影响，无需同步
#let widths = (
  0.8fr,
  2fr, // ar
  1fr,
  1.8fr, // discount
  1fr,
  1.6fr, // sample
  1fr,
  1.6fr, // resale
  1fr,
  2fr, // ar
  1fr,
  0.8fr,
  2fr, // ship
  1fr,
  1fr,
  0.6fr,
  2fr, // ship
  1fr,
  1fr,
)

// ============ 垂直对齐 ============
// 各处单元格统一用 horizon（基线对齐）：同一行的内容落在同一条基线上，
// 某列换成多行时，其余单元格自动处在行的垂直中部，不会全挤在行顶、行底留一大块空白。
// 想改成贴顶 / 贴底，把下面所有 + horizon 换成 + top / + bottom 即可

// ============ 取值容错 ============
// JSON 里 key 不存在、或值为 null 时一律留空，不让整份报表编译失败。
// Typst 没有 try/catch，直接写 row.key 缺字段会直接报错（dictionary does not
// contain key），所以取字段前先用 keys() 判断是否存在。
#let field(row, key) = {
  if type(row) != dictionary { return none }
  if not row.keys().contains(key) { return none }
  row.at(key)
}

// 取值：只取原始值，不做任何包装，便于二次加工（如 * 100、num() 等）。
// 缺 key / null / 空串统一为 none，由下面的 vcell 负责显示为空白。
#let cell(row, key) = {
  let v = field(row, key)
  if v == none or v == "" { none } else { v }
}

// 包装 table.cell：值为 none 时输出空单元格；否则把原始值交给 format 加工后显示。
// format 默认 auto 直接显示；bold 为 true 时整格加粗（合计行用）。
#let vcell(value, format: auto, bold: false, ..args) = {
  if value == none {
    table.cell([], ..args)
  } else {
    let shown = if format == auto { value } else { format(value) }
    let body = [#shown]
    table.cell(if bold { strong(body) } else { body }, ..args)
  }
}

// 名称 + 后缀：返回纯字符串，同样交给 vcell 显示
#let cell-label(row, key, suffix) = {
  let v = cell(row, key)
  if v == none { suffix } else { str(v) + " " + suffix }
}

// 行集合：不是数组时按空数组处理
#let rows-of(value) = if type(value) == array { value } else { () }

// 禁止内部换行：按单行实际宽度固定 box 宽度
#let nowrap(body) = context box(width: measure(body).width, body)

#let to-number(v) = {
  if type(v) == int or type(v) == float {
    v
  } else if type(v) == str {
    float(v) // 字符串转浮点数
  } else {
    0
  }
}

// 百分比
#let percent(value) = nowrap({
  set text(size: 6pt)
  value = to-number(value)
  if value >= 0 {
    text(fill: green)[#decimal(value * 100, digits: 2)%]
  } else {
    text(fill: red)[#decimal(value * 100, digits: 2)%]
  }
})
#let percent-noc(value) = nowrap({
  set text(size: 6pt)
  value = to-number(value)
  [#decimal(value * 100, digits: 2)%]
})

// ============ 表头 ============
// 逐列写出；改表头文字或单独加样式，直接改对应单元格
#let title(yy) = table.header(
  // level: 2,
  table.cell(text(size: 14pt)[出库分类（#yy）], colspan: 19, align: center + horizon),
  table.cell(text("月份"), rowspan: 2, align: center + horizon),
  table.cell(text("实际应收账款"), colspan: 2, align: center + horizon),
  table.cell(text("销售折让"), colspan: 2, align: center + horizon),
  table.cell(text("样品销售"), colspan: 2, align: center + horizon),
  table.cell(text("材料转售"), colspan: 2, align: center + horizon),
  table.cell(text("成品出库（客户已签收）"), colspan: 2, align: center + horizon),
  table.cell(text("类别"), colspan: 4, align: center + horizon),
  table.cell(text("层别"), colspan: 4, align: center + horizon),

  table.cell(text("金额"), align: center + horizon),
  table.cell(text("环比"), align: center + horizon),
  table.cell(text("金额"), align: center + horizon),
  table.cell(text("环比"), align: center + horizon),
  table.cell(text("金额"), align: center + horizon),
  table.cell(text("环比"), align: center + horizon),
  table.cell(text("金额"), align: center + horizon),
  table.cell(text("环比"), align: center + horizon),
  table.cell(text("金额"), align: center + horizon),
  table.cell(text("环比"), align: center + horizon),
  table.cell(text("出货签收金额"), colspan: 2, align: center + horizon),
  table.cell(text("占比"), align: center + horizon),
  table.cell(text("环比"), align: center + horizon),
  table.cell(text("出货签收金额"), colspan: 2, align: center + horizon),
  table.cell(text("占比比"), align: center + horizon),
  table.cell(text("环比"), align: center + horizon),
)

// ============ 合计 ============
// 首列“合计”，其余逐列写出，整行加粗；竖线同小计，不画
// 字段缺失或为 null 时留空（见上面的“取值容错”）
#let total(rows) = {
  rows-of(rows)
    .map(row => (
      table.cell(colspan: 4, stroke: none)[],
      table.cell(stroke: none)[#text(fill: red)[占比]],
      table.cell(stroke: none)[],
      table.cell(stroke: none)[#text(fill: red)[占比]],
      table.cell(stroke: none)[],
      table.cell(stroke: none)[#text(fill: red)[占比]],
      table.cell(stroke: none)[],
      table.cell(stroke: none)[占比],
      table.cell(colspan: 8, stroke: none)[],

      table.cell(stroke: none)[Total:],
      table.cell(stroke: none)[#row.actual_ar],
      table.cell(stroke: none)[100%],

      table.cell(stroke: none)[#row.sales_allowance],
      table.cell(stroke: none)[#percent-noc(row.sales_allowance_mom)],

      table.cell(stroke: none)[#row.sample_sales],
      table.cell(stroke: none)[#percent-noc(row.sample_sales_mom)],

      table.cell(stroke: none)[#row.material_resale],
      table.cell(stroke: none)[#percent-noc(row.material_resale_mom)],

      table.cell(stroke: (left: 1pt + black, top: 1pt + black, right: none, bottom: none))[#row.fg_outbound_signed],
      table.cell(stroke: (left: none, top: 1pt + black, right: none, bottom: none))[#percent-noc(
        (row.fpc_amt + row.smt_amt + row.comp_amt) / row.actual_ar,
      )],

      table.cell(stroke: (left: none, top: 1pt + black, right: none, bottom: none))[FPC],
      table.cell(stroke: (left: none, top: 1pt + black, right: none, bottom: none))[#row.fpc_amt],
      table.cell(stroke: (left: none, top: 1pt + black, right: none, bottom: none))[#percent-noc(row.fpc_share)],
      table.cell(stroke: (left: none, top: 1pt + black, right: none, bottom: none))[],

      table.cell(stroke: (left: none, top: 1pt + black, right: none, bottom: none))[单层],
      table.cell(stroke: (left: none, top: 1pt + black, right: none, bottom: none))[#row.single_amt],
      table.cell(stroke: (left: none, top: 1pt + black, right: none, bottom: none))[#percent-noc(row.single_share)],
      table.cell(stroke: (left: none, top: 1pt + black, right: 1pt + black, bottom: none))[],

      table.cell(colspan: 9, stroke: none)[],
      table.cell(colspan: 2, stroke: (left: 1pt + black, top: none, right: none, bottom: none))[],
      table.cell(stroke: none)[SMT],
      table.cell(stroke: none)[#row.smt_amt],
      table.cell(stroke: none)[#percent-noc(row.smt_share)],
      table.cell(stroke: none)[],

      table.cell(stroke: none)[双层],
      table.cell(stroke: none)[#row.double_amt],
      table.cell(stroke: none)[#percent-noc(row.double_share)],
      table.cell(stroke: (left: none, top: none, right: 1pt + black, bottom: none))[],

      table.cell(colspan: 9, stroke: none)[],
      table.cell(colspan: 2, stroke: (left: 1pt + black, top: none, right: none, bottom: none))[],
      table.cell(stroke: none)[COMP],
      table.cell(stroke: none)[#row.comp_amt],
      table.cell(stroke: none)[#percent-noc(row.comp_share)],
      table.cell(stroke: none)[],

      table.cell(stroke: none)[多层],
      table.cell(stroke: none)[#row.multi_amt],
      table.cell(stroke: none)[#percent-noc(row.multi_share)],
      table.cell(stroke: (left: none, top: none, right: 1pt + black, bottom: none))[],

      table.cell(colspan: 9, stroke: none)[],
      table.cell(colspan: 3, stroke: (left: 1pt + black, top: none, right: none, bottom: 1pt + black))[],
      table.cell(stroke: (left: none, top: none, right: none, bottom: 1pt + black))[#decimal(
        row.fpc_amt + row.smt_amt + row.comp_amt,
        digits: 2,
      )],
      table.cell(stroke: (left: none, top: none, right: none, bottom: 1pt + black))[#percent-noc(
        (row.fpc_amt + row.smt_amt + row.comp_amt) / row.actual_ar,
      )],
      table.cell(colspan: 2, stroke: (left: none, top: none, right: none, bottom: 1pt + black))[],
      table.cell(stroke: (left: none, top: none, right: none, bottom: 1pt + black))[#decimal(
        row.single_amt + row.double_amt + row.multi_amt,
        digits: 2,
      )],
      table.cell(stroke: (left: none, top: none, right: none, bottom: 1pt + black))[#percent-noc(
        (row.fpc_amt + row.smt_amt + row.comp_amt) / row.actual_ar,
      )],
      table.cell(stroke: (left: none, top: none, right: 1pt + black, bottom: 1pt + black))[],
    ))
    .flatten()
}

// ============ 明细 ============
// 单行明细：和小计一样逐列写成多行 cell 块，单独改某列样式直接改对应块
#let detail-row(row, islast) = (
  vcell(
    cell(row, "month"),
    rowspan: 3,
    align: center + horizon,
  ),
  vcell(
    cell(row, "actual_ar"),
    rowspan: 3,
    format: v => num(v),
    align: right + horizon,
  ),
  vcell(
    percent(cell(row, "actual_ar_mom")),
    rowspan: 3,
    align: right + horizon,
  ),
  vcell(
    cell(row, "sales_allowance"),
    rowspan: 3,
    format: v => num(v),
    align: right + horizon,
  ),
  vcell(
    percent(cell(row, "sales_allowance_mom")),
    rowspan: 3,
    align: right + horizon,
  ),
  vcell(
    cell(row, "sample_sales"),
    rowspan: 3,
    format: v => num(v),
    align: right + horizon,
  ),
  vcell(
    percent(cell(row, "sample_sales_mom")),
    rowspan: 3,
    align: right + horizon,
  ),
  vcell(
    cell(row, "material_resale"),
    rowspan: 3,
    format: v => num(v),
    align: right + horizon,
  ),
  vcell(
    percent(cell(row, "material_resale_mom")),
    rowspan: 3,
    align: right + horizon,
  ),
  vcell(
    cell(row, "fg_outbound_signed"),
    rowspan: 3,
    format: v => num(v),
    align: right + horizon,
  ),
  vcell(
    percent(cell(row, "fg_outbound_signed_mom")),
    rowspan: 3,
    align: right + horizon,
  ),
  table.cell("FPC", align: right),
  vcell(
    cell(row, "fpc_amt"),
    format: v => num(v),
    align: right + horizon,
  ),
  vcell(
    percent-noc(cell(row, "fpc_share")),
    align: right + horizon,
  ),
  vcell(
    percent(cell(row, "fpc_mom")),
    align: right + horizon,
  ),
  table.cell("单层", align: right),
  vcell(
    cell(row, "single_amt"),
    format: v => num(v),
    align: right + horizon,
  ),
  vcell(
    percent-noc(cell(row, "single_share")),
    align: right + horizon,
  ),
  vcell(
    percent(cell(row, "single_mom")),
    align: right + horizon,
  ),
  table.cell("SMT", align: right),
  vcell(
    cell(row, "smt_amt"),
    format: v => num(v),
    align: right + horizon,
  ),
  vcell(
    percent-noc(cell(row, "smt_share")),
    align: right + horizon,
  ),
  vcell(
    percent(cell(row, "smt_mom")),
    align: right + horizon,
  ),
  table.cell("双层", align: right),
  vcell(
    cell(row, "double_amt"),
    format: v => num(v),
    align: right + horizon,
  ),
  vcell(
    percent-noc(cell(row, "double_share")),
    align: right + horizon,
  ),
  vcell(
    percent(cell(row, "double_mom")),
    align: right + horizon,
  ),
  table.cell("COMP", align: right),
  vcell(
    cell(row, "comp_amt"),
    format: v => num(v),
    align: right + horizon,
  ),
  vcell(
    percent-noc(cell(row, "comp_share")),
    align: right + horizon,
  ),
  vcell(
    percent(cell(row, "comp_mom")),
    align: right + horizon,
  ),
  table.cell("多层", align: right),
  vcell(
    cell(row, "multi_amt"),
    format: v => num(v),
    align: right + horizon,
  ),
  vcell(
    percent-noc(cell(row, "multi_share")),
    align: right + horizon,
  ),
  vcell(
    percent(cell(row, "multi_mom")),
    align: right + horizon,
  ),
  // if islast { table.cell(stroke: none)[] } else {
  //   table.cell(colspan: 19)[]
  // },
)

// 按组输出全部 data 行
#let detail(groups) = {
  let cells = ()

  for group in rows-of(groups) {
    for (i, row) in field(group, "data").enumerate() {
      cells += detail-row(row, field(group, "data").len() == i + 1)
    }
  }
  cells
}

// ============ 表格页脚 ============
// 跨页时右下角提示“接下页（n/m）”，末页为空；不画边框
#let footer(i) = {
  table.footer(
    repeat: true,
    table.cell(
      table-count(index: i),
      colspan: widths.len(),
      align: right,
      inset: (x: 0pt, y: 0.4em),
      stroke: none,
    ),
  )
}

// ============ 入口 ============
#let main(data, i) = {
  // 本表起始页标记：供 footer 计算本表（而非整份文档）的页数
  table-mark(index: i)

  // 合计行号 = 表单 0 行 + 表头 1 行 + 明细行数（每组最后一行与小计合并为 1 行）
  // 对合计整行加粗
  // let total-y = 0 + 3 + rows-of(field(data, "detail")).map(g => rows-of(field(g, "data")).len()).sum()
  // show table.cell: it => {
  //   if it.y == total-y and it.body.func() != strong {
  //     table.cell(strong(it.body), align: it.align, x: it.x, y: it.y, inset: it.inset, stroke: it.stroke)
  //   } else { it }
  // }
  set text(font: financial, 7pt)
  table(
    columns: widths,
    // 所有边框统一为 1pt 黑色
    stroke: 1pt + black,
    align: left,
    inset: (top: 3pt, bottom: 3pt, left: 2pt, right: 2pt),
    // 表头
    title(data.year),
    // 明细 + 小计
    ..detail(field(data, "detail")),
    // 合计
    ..total(field(data, "total")),
    // 页脚：本表页次 / 接下页
    footer(i),
  )
}

// ============ 数据源 ============
#let data_source = sys.inputs.at("data", default: "/json/cimr501.ship_mom_share.json")
#let data = json(data_source)
#data.enumerate().map(((i, doc)) => main(doc, i)).join(pagebreak())
