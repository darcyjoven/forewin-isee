// 本文件由 gen_table.py 根据 JSON 结构自动生成，可直接手工修改。
// 固定部分已用【固定·可注释】标出；不需要抬头/页眉页脚/接下页时，
// 按各处说明把对应的行改成行注释（Typst 注释为 //）即可。

// 【固定·可注释】按需删去不用的导入（接下页要 table-count / table-mark）
#import "/lib.typ": company-header, negative, page-count, report-init, table-count, table-mark

// 【固定·可注释】页面：公司抬头 + 页眉页脚 + 横向
// 不需要抬头/页码时，注释掉下面 #show 与 #set page 两行
#show: report-init
#set page(
  margin: 1cm,
  flipped: true,
)

// ===== 【可配置】表格列：title 取 JSON 的 key，可直接改成中文 =====
#let fields = (
  (key: "ecb02", title: "工序", width: 1fr),
  (key: "ecb03", title: "作业编号", width: 2fr),
  (key: "ecb17", title: "说明", width: 2fr),
  (key: "ecb40", title: "IPQC", width: 1fr),
  (key: "ecbud04", title: "物料代码", width: 4fr),
  (key: "ecbud05", title: "使用工具", width: 4fr),
  (key: "ecbud02", title: "生产说明", width: 4fr),
  (key: "remark", title: "备注", width: 2fr),
)
#let widths = fields.map(field => field.width)
#let row-values(row) = fields.map(field => row.at(field.key, default: none))

// ===== 【可配置】表单字段：(JSON 的 key, 标签)，标签默认同为 key =====
#let form-fields = (
  ("item", "厂内料号"),
  ("report_name", "report_name"),
  ("design", "设计"),
  ("confirm", "审核"),
  ("RoHS", "RoHS"),
  ("ul", "ul"),
  ("customer_item", "客户料号"),
  ("layout", "排版"),
  ("version", "版本"),
  ("remark", "备注"),
)


// ===== 表单：每行 3 组（按列数自适应），标签右对齐、值左对齐并紧靠，整块无边框 =====
#let form(data) = {
  table.cell(colspan: 8, stroke: none)[#company-header()]
}

// ===== 表头：列名取 fields.title =====
#let title() = {
  table.header(level: 2, ..fields.map(field => [#field.title]))
}


// ===== 单行明细单元格：数值右对齐、负数加括号 =====
#let detail-row(row) = {
  row-values(row).map(value => {
    let numeric = type(value) == int or type(value) == float
    table.cell(
      if numeric { negative(value) } else { [#value] },
      align: if numeric { right } else { left },
    )
  })
}


// ===== 明细：仅 data 行（无小计） =====
#let detail(groups) = {
  if type(groups) != array { groups = () }
  let cells = ()
  for group in groups {
    let rows = if type(group.data) == array { group.data } else { () }
    for row in rows {
      cells += detail-row(row)
    }
  }
  cells
}


// ===== 【固定·可注释】接下页提示（本表页次，跨页时显示“接下页”） =====
// 不需要时：注释掉本 footer 函数，以及 main 里的 table-mark(index: i) 与 footer(i)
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

// ===== 入口：按存在区块组装表格 =====
#let main(data, i) = {
  // 【接下页·可注释】本表起始页标记
  table-mark(index: i)

  table(
    columns: widths,
    // 表单
    ..(if data.form.len() > 0 { (form(data.form),) } else { () }),
    // 表头
    title(),
    // 明细 + 小计
    ..detail(data.detail),
    // 【接下页·可注释】跨页提示
    footer(i),
  )
}

// ===== 数据源：编译时用 --input data=xxx.json 传入真实数据 =====
#let data_source = sys.inputs.at("data", default: "cecr001.1234.json")
#let data_source = "/json/" + data_source
#let data = json(data_source)
#data.enumerate().map(((i, doc)) => main(doc, i)).join(pagebreak())
