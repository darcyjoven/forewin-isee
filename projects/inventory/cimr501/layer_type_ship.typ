#import "/lib.typ": company-header, decimal, financial, num, page-count, report-init, set-group, table-count, table-mark

// ============ 页面 ============
#show: report-init
#set page(
  header: company-header(), // 固定公司抬头
  //   footer: page-count(), // 固定页脚页码
  flipped: true, // 固定横向
  margin: (top: 2cm, left: 1.2cm, right: 1.2cm, bottom: 1.2cm),
)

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
  [#decimal(value * 100, digits: 2)%]
})



// ============ 列宽 ============
// 有几列写几列；单独调某列宽度只改这里对应的一项
// 增删列时，同步修改 title / subtotal / total / detail-row 中对应的单元格；
// 表单用独立 grid 排版，不受这里的 fr 值影响，无需同步
#let widths = (
  0.8fr,
  1fr,
  1fr,
  1fr,
  1fr,
  1fr,
  1fr,
  1fr,
  1fr,
  1fr,
  1.2fr,
  1fr,
  1fr,
  1.2fr,
)

// ============ 垂直对齐 ============
// 各处单元格统一用 horizon（基线对齐）：同一行的内容落在同一条基线上，
// 某列换成多行时，其余单元格自动处在行的垂直中部，不会全挤在行顶、行底留一大块空白。
// 想改成贴顶 / 贴底，把下面所有 + horizon 换成 + top / + bottom 即可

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

  table.cell(text("单层板"), colspan: 3, align: center + horizon),
  table.cell(text("双层板"), colspan: 3, align: center + horizon),
  table.cell(text("多层板"), colspan: 3, align: center + horizon),

  table.cell(text("光板"), align: center + horizon),
  table.cell(text("组装"), align: center + horizon),
  table.cell(text("器件"), align: center + horizon),
  table.cell(text("光板"), align: center + horizon),
  table.cell(text("组装"), align: center + horizon),
  table.cell(text("器件"), align: center + horizon),
  table.cell(text("光板"), align: center + horizon),
  table.cell(text("组装"), align: center + horizon),
  table.cell(text("器件"), align: center + horizon),
)

// ============ 小计 ============
// 首列“名称 小计”，其余逐列写出；对齐方式由 gen_table.py 按 JSON 值类型决定
// 不画任何竖线；横线为 1pt
#let subtotal(rows) = {
  let cells = rows
    .map(row => (
      table.cell(
        [#row.period 小计],
        align: left + horizon,
        inset: (bottom: 5pt + 0.2em),
        stroke: (top: 1pt, bottom: 1pt, left: none, right: none),
      ),
      table.cell(
        [#num(row.single_fpc)],
        align: right + horizon,
        inset: (bottom: 5pt + 0.2em),
        stroke: (top: 1pt, bottom: 1pt, left: none, right: none),
      ),
      table.cell(
        [#num(row.single_smt)],
        align: right + horizon,
        inset: (bottom: 5pt + 0.2em),
        stroke: (top: 1pt, bottom: 1pt, left: none, right: none),
      ),
      table.cell(
        [#num(row.single_comp)],
        align: right + horizon,
        inset: (bottom: 5pt + 0.2em),
        stroke: (top: 1pt, bottom: 1pt, left: none, right: none),
      ),
      table.cell(
        [#num(row.double_fpc)],
        align: right + horizon,
        inset: (bottom: 5pt + 0.2em),
        stroke: (top: 1pt, bottom: 1pt, left: none, right: none),
      ),
      table.cell(
        [#num(row.double_smt)],
        align: right + horizon,
        inset: (bottom: 5pt + 0.2em),
        stroke: (top: 1pt, bottom: 1pt, left: none, right: none),
      ),
      table.cell(
        [#num(row.double_comp)],
        align: right + horizon,
        inset: (bottom: 5pt + 0.2em),
        stroke: (top: 1pt, bottom: 1pt, left: none, right: none),
      ),
      table.cell(
        [#num(row.multi_fpc)],
        align: right + horizon,
        inset: (bottom: 5pt + 0.2em),
        stroke: (top: 1pt, bottom: 1pt, left: none, right: none),
      ),
      table.cell(
        [#num(row.multi_smt)],
        align: right + horizon,
        inset: (bottom: 5pt + 0.2em),
        stroke: (top: 1pt, bottom: 1pt, left: none, right: none),
      ),
      table.cell(
        [#num(row.multi_comp)],
        align: right + horizon,
        inset: (bottom: 5pt + 0.2em),
        stroke: (top: 1pt, bottom: 1pt, left: none, right: none),
      ),
      if "discount" in row {
        table.cell(
          [#num(row.discount)],
          align: right + horizon,
          inset: (bottom: 5pt + 0.2em),
          stroke: (top: 1pt, bottom: 1pt, left: none, right: none),
        )
      } else {
        table.cell("", stroke: (top: 1pt, bottom: 1pt, left: none, right: none))
      },
      if "resale" in row {
        table.cell(
          [#num(row.resale)],
          align: right + horizon,
          inset: (bottom: 5pt + 0.2em),
          stroke: (top: 1pt, bottom: 1pt, left: none, right: none),
        )
      } else { table.cell("", stroke: (top: 1pt, bottom: 1pt, left: none, right: none)) },
      if "mold" in row {
        table.cell(
          [#num(row.mold)],
          align: right + horizon,
          inset: (bottom: 5pt + 0.2em),
          stroke: (top: 1pt, bottom: 1pt, left: none, right: none),
        )
      } else { table.cell("", stroke: (top: 1pt, bottom: 1pt, left: none, right: none)) },
      if "actual_ar" in row {
        table.cell(
          [#num(row.actual_ar)],
          align: right + horizon,
          inset: (bottom: 5pt + 0.2em),
          stroke: (top: 1pt, bottom: 1pt, left: none, right: none),
        )
      } else { table.cell("", stroke: (top: 1pt, bottom: 1pt, left: none, right: none)) },

      table.cell(
        [#row.period 小计],
        align: left + horizon,
        inset: (bottom: 5pt + 0.2em),
        stroke: (top: 1pt, bottom: 1pt, left: none, right: none),
      ),
      table.cell(
        [光板],
        align: left + horizon,
        inset: (bottom: 5pt + 0.2em),
        stroke: (top: 1pt, bottom: 1pt, left: none, right: none),
      ),
      table.cell(
        [#decimal(row.single_fpc + row.double_fpc + row.multi_fpc, digits: 2)],
        align: right + horizon,
        inset: (bottom: 5pt + 0.2em),
        stroke: (top: 1pt, bottom: 1pt, left: none, right: none),
      ),
      table.cell(
        [#percent(
          (row.single_fpc + row.double_fpc + row.multi_fpc)
            / (
              row.single_fpc
                + row.double_fpc
                + row.multi_fpc
                + row.single_smt
                + row.double_smt
                + row.multi_smt
                + row.single_comp
                + row.double_comp
                + row.multi_comp
            ),
        )],
        align: right + horizon,
        inset: (bottom: 5pt + 0.2em),
        stroke: (top: 1pt, bottom: 1pt, left: none, right: none),
      ),
      table.cell(
        [组装],
        align: left + horizon,
        inset: (bottom: 5pt + 0.2em),
        stroke: (top: 1pt, bottom: 1pt, left: none, right: none),
      ),
      table.cell(
        [#decimal(row.single_smt + row.double_smt + row.multi_smt, digits: 2)],
        align: right + horizon,
        inset: (bottom: 5pt + 0.2em),
        stroke: (top: 1pt, bottom: 1pt, left: none, right: none),
      ),
      table.cell(
        [#percent(
          (row.single_smt + row.double_smt + row.multi_smt)
            / (
              row.single_fpc
                + row.double_fpc
                + row.multi_fpc
                + row.single_smt
                + row.double_smt
                + row.multi_smt
                + row.single_comp
                + row.double_comp
                + row.multi_comp
            ),
        )],
        align: right + horizon,
        inset: (bottom: 5pt + 0.2em),
        stroke: (top: 1pt, bottom: 1pt, left: none, right: none),
      ),
      table.cell(
        [器件],
        align: left + horizon,
        inset: (bottom: 5pt + 0.2em),
        stroke: (top: 1pt, bottom: 1pt, left: none, right: none),
      ),
      table.cell(
        [#decimal(row.single_comp + row.double_comp + row.multi_comp, digits: 2)],
        align: right + horizon,
        inset: (bottom: 5pt + 0.2em),
        stroke: (top: 1pt, bottom: 1pt, left: none, right: none),
      ),
      table.cell(
        [#percent(
          (row.single_comp + row.double_comp + row.multi_comp)
            / (
              row.single_fpc
                + row.double_fpc
                + row.multi_fpc
                + row.single_smt
                + row.double_smt
                + row.multi_smt
                + row.single_comp
                + row.double_comp
                + row.multi_comp
            ),
        )],
        align: right + horizon,
        inset: (bottom: 5pt + 0.2em),
        stroke: (top: 1pt, bottom: 1pt, left: none, right: none),
      ),
      table.cell("", stroke: (top: 1pt, bottom: 1pt, left: none, right: none), colspan: 4),
    ))
    .flatten()
  cells
}

// ============ 明细 ============
// 单行明细：逐列写出，单独改某列样式直接改对应行
#let detail-row(row) = (
  table.cell([#row.period], align: left + horizon),
  table.cell([#num(row.single_fpc)], align: right + horizon),
  table.cell([#num(row.single_smt)], align: right + horizon),
  table.cell([#num(row.single_comp)], align: right + horizon),
  table.cell([#num(row.double_fpc)], align: right + horizon),
  table.cell([#num(row.double_smt)], align: right + horizon),
  table.cell([#num(row.double_comp)], align: right + horizon),
  table.cell([#num(row.multi_fpc)], align: right + horizon),
  table.cell([#num(row.multi_smt)], align: right + horizon),
  table.cell([#num(row.multi_comp)], align: right + horizon),
  table.cell([#num(row.discount)], align: right + horizon),
  table.cell([#num(row.resale)], align: right + horizon),
  table.cell([#num(row.mold)], align: right + horizon),
  table.cell([#num(row.actual_ar)], align: right + horizon),
)

// 按组输出：data 行之后紧跟该组小计
// 每组的最后一行明细与该组小计包进同一个不可拆分块，
// 页尾放不下小计时，最后一行会跟着一起移到下一页，避免小计单独出现在页首
#let detail(groups) = {
  let cells = ()
  for group in groups {
    let rows = group.data
    // 除最后一行外的明细，正常参与分页
    if rows.len() > 1 {
      for row in rows.slice(0, rows.len() - 1) {
        cells += detail-row(row)
      }
    }
    if rows.len() == 0 {
      // 没有明细时小计照常输出
      cells += subtotal(group.subtotal)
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
              ..subtotal(group.subtotal),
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
  set text(font: financial, 7pt)
  table(
    columns: widths,
    // 所有边框统一为 1pt 黑色
    stroke: 1pt + black,
    inset: (right: 2pt, left: 2pt, bottom: 5pt, top: 5pt),
    // 表头
    title(),
    // 明细 + 小计
    ..detail(data.detail),
  )
}

// ============ 数据源 ============
#let data_source = sys.inputs.at("data", default: "/json/cimr501.layer_type_ship.json")
#let data = json(data_source)
#data.enumerate().map(((i, doc)) => main(doc, i)).join(pagebreak())
