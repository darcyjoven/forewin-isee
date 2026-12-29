#import "/lib.typ": company-header, decimal, financial, num, page-count, report-init, table-count, table-mark

// ============ 页面 ============
#show: report-init
#set page(
  header: company-header(), // 固定公司抬头
  // footer: page-count(), // 固定页脚页码
  flipped: true, // 固定横向
  margin: (top: 2cm, left: 1.2cm, right: 1.2cm, bottom: 1.2cm),
)

// ============ 列宽 ============
// 有几列写几列；单独调某列宽度只改这里对应的一项
// 增删列时，同步修改 title / subtotal / total / detail-row 中对应的单元格；
// 表单用独立 grid 排版，不受这里的 fr 值影响，无需同步
#let widths = (
  1fr,
  1.8fr,
  1fr,
  1fr,
  1.8fr,
  1fr,
  1fr,
  1.8fr,
  1fr,
  1fr,
  1.6fr,
  1.6fr,
  1.6fr,
  1.8fr,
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
  set text(font: financial, 7pt)
  value = to-number(value)
  if value >= 0 {
    text(fill: green)[#decimal(value * 100, digits: 2)%]
  } else {
    text(fill: red)[#decimal(value * 100, digits: 2)%]
  }
})

#let percent-noc(value) = nowrap({
  set text(font: financial, 7pt)
  value = to-number(value)
  [#decimal(value * 100, digits: 2)%]
})

// 包装 table.cell：值为 none 时输出空单元格；否则把原始值交给 format 加工后显示。
// format 收到的是原始值（不是 content），可以在里面做任意运算；默认 auto 直接显示。
#let vcell(value, format: auto, ..args) = {
  if value == none {
    table.cell([], ..args)
  } else {
    let shown = if format == auto { value } else { format(value) }
    table.cell([#shown], ..args)
  }
}

// 名称 + 后缀：返回纯字符串，同样交给 vcell 显示
#let cell-label(row, key, suffix) = {
  let v = cell(row, key)
  if v == none { suffix } else { str(v) + " " + suffix }
}

// 行集合：不是数组时按空数组处理
#let rows-of(value) = if type(value) == array { value } else { () }

// ============ 表头 ============
// 逐列写出；改表头文字或单独加样式，直接改对应单元格
#let title() = table.header(
  level: 2,
  table.cell(text("期间"), rowspan: 3, align: center + horizon),
  table.cell(text("成品&样品销售（已签收）"), colspan: 9, align: center + horizon),
  table.cell(text("折让"), rowspan: 3, align: center + horizon),
  table.cell(text("材料转售"), rowspan: 3, align: center + horizon),
  table.cell(text("模具费"), rowspan: 3, align: center + horizon),
  table.cell(text("实际应收账款"), rowspan: 3, align: center + horizon),

  table.cell(text("光板"), colspan: 3, align: center + horizon),
  table.cell(text("组装"), colspan: 3, align: center + horizon),
  table.cell(text("器件"), colspan: 3, align: center + horizon),

  table.cell(text("金额"), align: center + horizon),
  table.cell(text("占比"), align: center + horizon),
  table.cell(text("环比"), align: center + horizon),
  table.cell(text("金额"), align: center + horizon),
  table.cell(text("占比"), align: center + horizon),
  table.cell(text("环比"), align: center + horizon),
  table.cell(text("金额"), align: center + horizon),
  table.cell(text("占比"), align: center + horizon),
  table.cell(text("环比"), align: center + horizon),
)

// ============ 小计 ============
// 首列“名称 小计”，其余逐列写出；对齐方式由 gen_table.py 按 JSON 值类型决定
// 不画任何竖线；横线为 1pt
// 字段缺失或为 null 时留空（见上面的“取值容错”）
#let subtotal(rows) = {
  rows-of(rows)
    .map(row => (
      vcell(
        "total",
        align: center + horizon,
        inset: (bottom: 5pt + 0.2em),
        stroke: (top: 1pt, bottom: 1pt, left: none, right: none),
      ),
      vcell(
        num(
          cell(row, "fpc_amt"),
        ),
        align: right + horizon,
        inset: (bottom: 5pt + 0.2em),
        stroke: (top: 1pt, bottom: 1pt, left: none, right: none),
      ),
      vcell(
        percent-noc(cell(row, "fpc_share")),
        align: right + horizon,
        inset: (bottom: 5pt + 0.2em),
        stroke: (top: 1pt, bottom: 1pt, left: none, right: none),
      ),
      vcell(
        "",
        align: right + horizon,
        inset: (bottom: 5pt + 0.2em),
        stroke: (top: 1pt, bottom: 1pt, left: none, right: none),
      ),
      vcell(
        num(
          cell(row, "smt_amt"),
        ),
        align: right + horizon,
        inset: (bottom: 5pt + 0.2em),
        stroke: (top: 1pt, bottom: 1pt, left: none, right: none),
      ),
      vcell(
        percent-noc(cell(row, "smt_share")),
        align: right + horizon,
        inset: (bottom: 5pt + 0.2em),
        stroke: (top: 1pt, bottom: 1pt, left: none, right: none),
      ),
      vcell(
        "",
        align: right + horizon,
        inset: (bottom: 5pt + 0.2em),
        stroke: (top: 1pt, bottom: 1pt, left: none, right: none),
      ),
      vcell(
        num(
          cell(row, "comp_amt"),
        ),
        align: right + horizon,
        inset: (bottom: 5pt + 0.2em),
        stroke: (top: 1pt, bottom: 1pt, left: none, right: none),
      ),
      vcell(
        percent-noc(cell(row, "comp_share")),
        align: right + horizon,
        inset: (bottom: 5pt + 0.2em),
        stroke: (top: 1pt, bottom: 1pt, left: none, right: none),
      ),
      vcell(
        "",
        align: right + horizon,
        inset: (bottom: 5pt + 0.2em),
        stroke: (top: 1pt, bottom: 1pt, left: none, right: none),
      ),
      vcell(
        num(
          cell(row, "discount"),
        ),
        align: right + horizon,
        inset: (bottom: 5pt + 0.2em),
        stroke: (top: 1pt, bottom: 1pt, left: none, right: none),
      ),
      vcell(
        num(
          cell(row, "resale"),
        ),
        align: right + horizon,
        inset: (bottom: 5pt + 0.2em),
        stroke: (top: 1pt, bottom: 1pt, left: none, right: none),
      ),
      vcell(
        num(
          cell(row, "mold"),
        ),
        align: right + horizon,
        inset: (bottom: 5pt + 0.2em),
        stroke: (top: 1pt, bottom: 1pt, left: none, right: none),
      ),
      vcell(
        num(
          cell(row, "actual_ar"),
        ),
        align: right + horizon,
        inset: (bottom: 5pt + 0.2em),
        stroke: (top: 1pt, bottom: 1pt, left: none, right: none),
      ),
    ))
    .flatten()
}

// ============ 明细 ============
// 单行明细：和小计一样逐列写成多行 cell 块，单独改某列样式直接改对应块
#let detail-row(row) = (
  vcell(
    cell(row, "period"),
    align: center + horizon,
  ),
  vcell(
    num(cell(row, "fpc_amt")),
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
  vcell(
    num(cell(row, "smt_amt")),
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
  vcell(
    num(cell(row, "comp_amt")),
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
  vcell(
    nowrap(num(cell(row, "discount"))),
    align: right + horizon,
  ),
  vcell(
    num(cell(row, "resale")),
    align: right + horizon,
  ),
  vcell(
    num(cell(row, "mold")),
    align: right + horizon,
  ),
  vcell(
    num(cell(row, "actual_ar")),
    align: right + horizon,
  ),
)

// 按组输出：data 行之后紧跟该组小计
// 每组的最后一行明细与该组小计包进同一个不可拆分块，
// 页尾放不下小计时，最后一行会跟着一起移到下一页，避免小计单独出现在页首
#let detail(groups) = {
  let cells = ()
  for group in rows-of(groups) {
    let rows = rows-of(field(group, "data"))
    // 除最后一行外的明细，正常参与分页
    if rows.len() > 1 {
      for row in rows.slice(0, rows.len() - 1) {
        cells += detail-row(row)
      }
    }
    if rows.len() == 0 {
      // 没有明细时小计照常输出
      cells += subtotal(field(group, "subtotal"))
    } else {
      // 最后一行 + 小计：整块不可拆分；外层只画横线，竖线交给内层各行自己决定
      cells += (
        table.cell(
          block(
            breakable: false,
            table(
              columns: widths,
              stroke: 1pt + black,
              inset: (right: 2pt, left: 2pt, bottom: 5pt, top: 5pt),
              ..detail-row(rows.last()),
              ..subtotal(field(group, "subtotal")),
            ),
          ),
          colspan: widths.len(),
          inset: 0pt,
          stroke: (top: 1pt, bottom: 1pt, left: none, right: none),
        ),
      )
    }
  }
  cells
}


// ============ 入口 ============
#let main(data, i) = {
  // 本表起始页标记：供 footer 计算本表（而非整份文档）的页数
  table-mark(index: i)
  set text(font: financial, 8pt)
  table(
    columns: widths,
    // 所有边框统一为 1pt 黑色
    stroke: 1pt + black,
    inset: (left: 2pt, right: 2pt, bottom: 5pt, top: 5pt),
    // 表头
    title(),
    // 明细 + 小计
    ..detail(field(data, "detail")),
  )
}

// ============ 数据源 ============
#let data_source = sys.inputs.at("data", default: "/json/cimr501.type_share_mom.json")
#let data = json(data_source)
#data.enumerate().map(((i, doc)) => main(doc, i)).join(pagebreak())
