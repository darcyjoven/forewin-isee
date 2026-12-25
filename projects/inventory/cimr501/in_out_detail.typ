#import "/lib.typ": company-header, decimal, num, page-count, report-init, table-count, table-mark

// ============ 页面 ============
#show: report-init
#set page(
  header: company-header(), // 固定公司抬头
  footer: page-count(), // 固定页脚页码
  flipped: true, // 固定横向
  margin: (top: 2cm, left: 1.2cm, right: 1.2cm, bottom: 1.2cm),
)

// ============ 列宽 ============
// 有几列写几列；单独调某列宽度只改这里对应的一项
// 增删列时，同步修改 title / subtotal / total / detail-row 中对应的单元格；
// 表单用独立 grid 排版，不受这里的 fr 值影响，无需同步
#let widths = (0.8fr, 1fr, 1fr, 1fr, 1fr, 1fr, 1fr, 1fr, 1fr, 1fr, 1fr)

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

#let color_num(row, field) = {
  let amt = cell(row, field)
  vcell(
    text(fill: if amt >= 0 { green } else { red })[#decimal(amt, digits: 2)],
  )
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
  table.cell(colspan: 11, align: center + horizon)[#text(size: 16pt)[销售数据（Forewin）]],

  table.cell(text("月份"), align: center + horizon),
  table.cell(text("成品入库金额"), align: center + horizon),
  table.cell(text("成品销售"), align: center + horizon),
  table.cell(stroke: (top: 2pt + black, left: 2pt + black), text("折让金额"), align: center + horizon),
  table.cell(stroke: (top: 2pt + black, right: 2pt + black), text("客退金额"), align: center + horizon),
  table.cell(text("材料转售"), align: center + horizon),
  table.cell(text("样品销售"), align: center + horizon),
  table.cell(text("总销售"), align: center + horizon),
  table.cell(text("本月未签收"), align: center + horizon),
  table.cell(text("汇兑损益"), align: center + horizon),
  table.cell(text("实际应收"), align: center + horizon),
)

// ============ 小计 ============
// 首列“名称 小计”，其余逐列写出；对齐方式由 gen_table.py 按 JSON 值类型决定
// 不画任何竖线；横线为 1pt
// 字段缺失或为 null 时留空（见上面的“取值容错”）
#let subtotal(rows) = {
  rows-of(rows)
    .map(row => (
      vcell(
        cell-label(row, "period", "合计"),
        align: left + horizon,
        inset: (bottom: 5pt + 0.2em),
      ),
      vcell(
        cell(row, "fg_inbound_amt"),
        format: v => num(v),
        align: right + horizon,
      ),
      vcell(
        cell(row, "fg_sales"),
        format: v => num(v),
        align: right + horizon,
      ),
      vcell(
        color_num(row, "discount_amt"),
        stroke: (bottom: 2pt + black, left: 2pt + black),
        align: right + horizon,
      ),
      vcell(
        color_num(row, "customer_return_amt"),
        stroke: (bottom: 2pt + black, right: 2pt + black),
        align: right + horizon,
      ),
      vcell(
        cell(row, "material_resale"),
        format: v => num(v),
        align: right + horizon,
      ),
      vcell(
        cell(row, "sample_sales"),
        format: v => num(v),
        align: right + horizon,
      ),
      vcell(
        cell(row, "total_sales"),
        format: v => num(v),
        align: right + horizon,
      ),
      vcell(
        cell(row, "mth_unsigned"),
        format: v => num(v),
        align: right + horizon,
      ),
      vcell(
        cell(row, "fx_gain_loss"),
        format: v => num(v),
        align: right + horizon,
      ),
      vcell(
        cell(row, "actual_ar"),
        format: v => num(v),
        align: right + horizon,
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
    cell(row, "fg_inbound_amt"),
    format: v => num(v),
    align: right + horizon,
  ),
  vcell(
    cell(row, "fg_sales"),
    format: v => num(v),
    align: right + horizon,
  ),
  vcell(
    color_num(row, "discount_amt"),
    stroke: (left: 2pt + black),
    align: right + horizon,
  ),
  vcell(
    color_num(row, "customer_return_amt"),
    stroke: (right: 2pt + black),
    align: right + horizon,
  ),
  vcell(
    cell(row, "material_resale"),
    format: v => num(v),
    align: right + horizon,
  ),
  vcell(
    cell(row, "sample_sales"),
    format: v => num(v),
    align: right + horizon,
  ),
  vcell(
    cell(row, "total_sales"),
    format: v => num(v),
    align: right + horizon,
  ),
  vcell(
    cell(row, "mth_unsigned"),
    format: v => num(v),
    align: right + horizon,
  ),
  vcell(
    color_num(row, "fx_gain_loss"),
    align: right + horizon,
  ),
  vcell(
    cell(row, "actual_ar"),
    format: v => num(v),
    align: right + horizon,
  ),
)

// 按组输出：data 行之后紧跟该组小计
// 每组的最后一行明细与该组小计包进同一个不可拆分块，
// 页尾放不下小计时，最后一行会跟着一起移到下一页，避免小计单独出现在页首
#let detail(groups) = {
  let cells = ()
  let group-list = rows-of(groups)
  for (i, group) in group-list.enumerate() {
    let is-last = i == group-list.len() - 1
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
    // 非最后一组的小计之后，加一个无边框空白行
    if not is-last {
      cells += (
        table.cell(colspan: 11)[],
        table.cell(text("月份"), align: center + horizon),
        table.cell(text("成品入库金额"), align: center + horizon),
        table.cell(text("成品销售"), align: center + horizon),
        table.cell(stroke: (top: 2pt + black, left: 2pt + black), text("折让金额"), align: center + horizon),
        table.cell(stroke: (top: 2pt + black, right: 2pt + black), text("客退金额"), align: center + horizon),
        table.cell(text("材料转售"), align: center + horizon),
        table.cell(text("样品销售"), align: center + horizon),
        table.cell(text("总销售"), align: center + horizon),
        table.cell(text("本月未签收"), align: center + horizon),
        table.cell(text("汇兑损益"), align: center + horizon),
        table.cell(text("实际应收"), align: center + horizon),
      )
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
  set text(size: 7pt)
  table(
    columns: widths,
    // 所有边框统一为 1pt 黑色
    stroke: 1pt + black,
    inset: (top: 5pt, bottom: 5pt, left: 2pt, right: 2pt),
    // 表头
    title(),
    // 明细 + 小计
    ..detail(field(data, "detail")),
    // 页脚：本表页次 / 接下页
    footer(i),
  )
}

// ============ 数据源 ============
#let data_source = sys.inputs.at("data", default: "/json/cimr501.in_out_detail.json")
#let data = json(data_source)
#data.enumerate().map(((i, doc)) => main(doc, i)).join(pagebreak())
