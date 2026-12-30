#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
gen_table.py —— 【table 报表模块】根据 JSON 结构生成 Typst 表格报表模板（仅用标准库）

模块定位:
    本脚本只负责 table（表格）类报表模板的生成。后续若有其它报表模块
    （例如不含表格的文本/卡片式报表），可各自新建 gen_xxx.py 与本脚本
    并列放在 templates/ 目录，彼此独立、互不干扰。

用法:
    python3 templates/table/gen_table.py <输入.json> <输出.typ>
    或 cd 到 templates/table/ 后：python3 gen_table.py <输入.json> <输出.typ>

生成规则:
    * 只读取第一层数组的第一个对象来推断结构，其余数据不读取。
    * 表格列名取 detail[0].data[0] 的 key（无 detail 时取 total[0] 的 key）；
      表单字段取 form 的 key。列数在生成时固定，表头、明细、小计、合计、表单
      均按列/按字段逐条写出，便于对单列单独调整样式。
    * form / detail / total / subtotal 缺失时，不生成对应区块。
    * 小计 / 合计对缺字段是容错的：JSON 里 key 不存在、或值为 null 时，
      单元格留空（不报错）；名称列缺值时只显示“小计”/“合计”后缀。
      Typst 没有 try/catch，缺 key 会直接编译失败，所以取值一律先判断再取。
    * 单元格垂直对齐统一为 horizon（基线对齐）：同一行内容落在同一条基线上，
      某列换成多行时其余单元格处在行的垂直中部，不会全挤在行顶、行底留空。
      需要贴顶 / 贴底时，把生成结果里的 + horizon 换成 + top / + bottom。
    * 数值列（JSON 首行值为数字）在模板里统一用 num() 包裹，套用 report-init
      里 set-num / set-round / set-group 的默认数字样式（千分位、舍入等）。
      取值用 cell() 只拿原始值，显示交给 vcell()，两者分离，方便二次加工。
    * 生成物在运行时通过 sys.inputs（--input data=xxx.json）读取真实数据；
      data 默认值是输入 JSON 相对于项目根目录的路径，用 Typst 根相对写法
      （以 / 开头，与模板里的 /lib.typ 一致），因此与 .typ 文件放在哪里无关。
    * 公司抬头、页眉页脚、接下页等固定部分全部包含，并用醒目注释标记，
      方便整块注释掉。
"""

import json
import os
import sys


# 表单标签默认取 JSON key；个别 key 用更可读的显示名时在这里覆盖
FORM_LABELS = {"dat": "data"}


def fail(message):
    print("错误: " + message, file=sys.stderr)
    sys.exit(1)


def tq(value):
    """生成 Typst 字符串字面量（正确转义引号、反斜杠等）。"""
    return json.dumps(value, ensure_ascii=False)


def find_project_root(start):
    """从起始目录逐级向上找项目根目录：含 .git 或 CODEBUDDY.md 的第一层。"""
    current = os.path.abspath(start)
    while True:
        if (os.path.exists(os.path.join(current, ".git"))
                or os.path.exists(os.path.join(current, "CODEBUDDY.md"))):
            return current
        parent = os.path.dirname(current)
        if parent == current:
            return None
        current = parent


def load_schema(path):
    try:
        with open(path, "r", encoding="utf-8") as handle:
            raw = json.load(handle)
    except OSError as exc:
        fail("无法读取 JSON 文件: %s" % exc)
    except ValueError as exc:
        fail("JSON 格式错误: %s" % exc)

    if isinstance(raw, list):
        if not raw:
            fail("JSON 顶层数组为空，无法推断结构")
        doc = raw[0]
    elif isinstance(raw, dict):
        doc = raw
    else:
        fail("JSON 顶层必须是数组或对象")

    if not isinstance(doc, dict):
        fail("第一层数组的第一个元素必须是对象")

    form = doc.get("form")
    has_form = isinstance(form, dict) and len(form) > 0

    detail = doc.get("detail")
    has_detail = isinstance(detail, list) and len(detail) > 0
    group = detail[0] if has_detail and isinstance(detail[0], dict) else None
    has_subtotal = bool(
        group
        and isinstance(group.get("subtotal"), list)
        and len(group["subtotal"]) > 0
    )

    total = doc.get("total")
    has_total = isinstance(total, list) and len(total) > 0

    # 列名来源：明细首行优先，其次合计首行
    first_row = None
    if has_detail and group and isinstance(group.get("data"), list) and group["data"]:
        first_row = group["data"][0]
    elif has_total:
        first_row = total[0]
    if not isinstance(first_row, dict) or not first_row:
        fail("无法确定表格列：detail[0].data[0] 与 total[0] 均不可用")
    columns = list(first_row.keys())
    # 由脚本按首行值的类型决定该列对齐方式，模板里不再做运行时类型判断
    numeric = [
        isinstance(first_row[col], (int, float)) and not isinstance(first_row[col], bool)
        for col in columns
    ]

    return {
        "columns": columns,
        "numeric": numeric,
        "form_fields": list(form.keys()) if has_form else [],
        "has_form": has_form,
        "has_detail": has_detail,
        "has_subtotal": has_subtotal,
        "has_total": has_total,
    }


def generate(schema, default_data):
    L = []
    a = L.append
    columns = schema["columns"]
    numeric = schema["numeric"]

    def emit_cell(indent, value_expr, is_num, style_lines, bold=False):
        """生成一个 vcell(...) 单元格；数值列自动加 format: v => num(v)。"""
        a(indent + "vcell(\n")
        a(indent + "  " + value_expr + ",\n")
        if is_num:
            a(indent + "  format: v => num(v),\n")
        if bold:
            a(indent + "  bold: true,\n")
        for line in style_lines:
            a(indent + "  " + line + "\n")
        a(indent + "),\n")

    # --- 导入 ---
    imports = ["company-header", "page-count", "report-init", "table-count", "table-mark"]
    # 数值列会用 num() 套用默认数字样式，需要导入 num
    if any(numeric):
        imports.append("num")
    a('#import "/lib.typ": %s\n\n' % ", ".join(imports))

    # --- 页面 ---
    a("// ============ 页面 ============\n")
    a("#show: report-init\n")
    a("#set page(\n")
    a("  header: company-header(), // 固定公司抬头\n")
    a("  footer: page-count(), // 固定页脚页码\n")
    a("  flipped: true, // 固定横向\n")
    a(")\n\n")

    # --- 列宽 ---
    a("// ============ 列宽 ============\n")
    a("// 有几列写几列；单独调某列宽度只改这里对应的一项\n")
    a("// 增删列时，同步修改 title / subtotal / total / detail-row 中对应的单元格；\n")
    a("// 表单用独立 grid 排版，不受这里的 fr 值影响，无需同步\n")
    a("#let widths = (")
    a(", ".join("1fr" for _ in columns))
    a(")\n\n")

    # --- 垂直对齐 ---
    a("// ============ 垂直对齐 ============\n")
    a("// 各处单元格统一用 horizon（基线对齐）：同一行的内容落在同一条基线上，\n")
    a("// 某列换成多行时，其余单元格自动处在行的垂直中部，不会全挤在行顶、行底留一大块空白。\n")
    a("// 想改成贴顶 / 贴底，把下面所有 + horizon 换成 + top / + bottom 即可\n\n")

    # --- 取值容错 ---
    a("// ============ 取值容错 ============\n")
    a("// JSON 里 key 不存在、或值为 null 时一律留空，不让整份报表编译失败。\n")
    a("// Typst 没有 try/catch，直接写 row.key 缺字段会直接报错（dictionary does not\n")
    a("// contain key），所以取字段前先用 keys() 判断是否存在。\n")
    a("#let field(row, key) = {\n")
    a("  if type(row) != dictionary { return none }\n")
    a("  if not row.keys().contains(key) { return none }\n")
    a("  row.at(key)\n")
    a("}\n\n")
    a("// 取值：只取原始值，不做任何包装，便于二次加工（如 * 100、num() 等）。\n")
    a("// 缺 key / null / 空串统一为 none，由下面的 vcell 负责显示为空白。\n")
    a("#let cell(row, key) = {\n")
    a("  let v = field(row, key)\n")
    a("  if v == none or v == \"\" { none } else { v }\n")
    a("}\n\n")
    a("// 包装 table.cell：值为 none 时输出空单元格；否则把原始值交给 format 加工后显示。\n")
    a("// format 默认 auto 直接显示；bold 为 true 时整格加粗（合计行用）。\n")
    a("#let vcell(value, format: auto, bold: false, ..args) = {\n")
    a("  if value == none {\n")
    a("    table.cell([], ..args)\n")
    a("  } else {\n")
    a("    let shown = if format == auto { value } else { format(value) }\n")
    a("    let body = [#shown]\n")
    a("    table.cell(if bold { strong(body) } else { body }, ..args)\n")
    a("  }\n")
    a("}\n\n")
    a("// 名称 + 后缀：返回纯字符串，同样交给 vcell 显示\n")
    a("#let cell-label(row, key, suffix) = {\n")
    a("  let v = cell(row, key)\n")
    a("  if v == none { suffix } else { str(v) + \" \" + suffix }\n")
    a("}\n\n")
    a("// 行集合：不是数组时按空数组处理\n")
    a("#let rows-of(value) = if type(value) == array { value } else { () }\n\n")

    # --- 表单 ---
    if schema["has_form"]:
        ncols = len(columns)
        # 每组占一个 (auto, 1fr) 列对；每行最多 3 组，列少时自动减少组数
        groups_per_row = min(3, max(1, ncols // 2))
        fields = schema["form_fields"]
        form_cols = ", ".join(["auto", "1fr"] * groups_per_row)

        a("// ============ 表单（key: value） ============\n")
        a("// 所有字段放在一个整行单元格的 grid 里：colspan 只用于占满表格宽度，\n")
        a("// grid 的 auto / 1fr 列负责标签右对齐、值左对齐，与表格 widths 的 fr 值无关。\n")
        a("// columns 里每对 (auto, 1fr) 是一组，字段多时自动换行。\n")
        a("// 标签末尾用 #h() 显式留白——markup 中行尾的空格会被 Typst 吞掉。\n")
        a("// 增删字段：按“标签 + 值”两行增删即可，列数无需改动。\n\n")
        a("#let form(data) = table.header(\n  level: 1,\n")
        a("  table.cell(\n")
        a("    grid(\n")
        a("      columns: (%s),\n" % form_cols)
        a("      inset: (x: 0em, y: 0.5em),\n")
        for key in fields:
            a("      grid.cell([%s :#h(0.25em)], align: right),\n" % FORM_LABELS.get(key, key))
            a("      cell(data, %s),\n" % tq(key))
        a("    ),\n")
        a("    colspan: widths.len(),\n")
        a("    stroke: none,\n")
        a("  ),\n")
        a(")\n\n")

    # --- 表头 ---
    a("// ============ 表头 ============\n")
    a("// 逐列写出；改表头文字或单独加样式，直接改对应单元格\n")
    a("#let title() = table.header(\n  level: 2,\n")
    for col in schema["columns"]:
        a("  table.cell(text(%s), align: left + horizon),\n" % tq(col))
    a(")\n\n")

    # --- 小计 ---
    if schema["has_subtotal"]:
        first = columns[0]
        a("// ============ 小计 ============\n")
        a("// 首列“名称 小计”，其余逐列写出；对齐方式由 gen_table.py 按 JSON 值类型决定\n")
        a("// 不画任何竖线；横线为 1pt\n")
        a("// 字段缺失或为 null 时留空（见上面的“取值容错”）\n")
        a("#let subtotal(rows) = {\n")
        a("  rows-of(rows)\n    .map(row => (\n")
        emit_cell(
            "      ",
            "cell-label(row, %s, \"小计\")" % tq(first),
            False,
            [
                "align: left + horizon,",
                "inset: (bottom: 5pt + 0.2em),",
                "stroke: (top: 1pt, bottom: 1pt, left: none, right: none),",
            ],
        )
        for col, is_num in zip(columns[1:], numeric[1:]):
            emit_cell(
                "      ",
                "cell(row, %s)" % tq(col),
                is_num,
                [
                    "align: %s + horizon," % ("right" if is_num else "left"),
                    "inset: (bottom: 5pt + 0.2em),",
                    "stroke: (top: 1pt, bottom: 1pt, left: none, right: none),",
                ],
            )
        a("    ))\n    .flatten()\n}\n\n")

    # --- 合计 ---
    if schema["has_total"]:
        first = columns[0]
        a("// ============ 合计 ============\n")
        a("// 首列“合计”，其余逐列写出，整行加粗；竖线同小计，不画\n")
        a("// 字段缺失或为 null 时留空（见上面的“取值容错”）\n")
        a("#let total(rows) = {\n")
        a("  rows-of(rows)\n    .map(row => (\n")
        emit_cell(
            "      ",
            "cell-label(row, %s, \"合计\")" % tq(first),
            False,
            [
                "align: left + horizon,",
                "stroke: (top: 1pt, bottom: 1pt, left: none, right: none),",
            ],
            bold=True,
        )
        for col, is_num in zip(columns[1:], numeric[1:]):
            emit_cell(
                "      ",
                "cell(row, %s)" % tq(col),
                is_num,
                [
                    "align: %s + horizon," % ("right" if is_num else "left"),
                    "stroke: (top: 1pt, bottom: 1pt, left: none, right: none),",
                ],
            )
        a("    ))\n    .flatten()\n}\n\n")

    # --- 明细 ---
    if schema["has_detail"]:
        a("// ============ 明细 ============\n")
        a("// 单行明细：和小计一样逐列写成多行 cell 块，单独改某列样式直接改对应块\n")
        a("#let detail-row(row) = (\n")
        for col, is_num in zip(columns, numeric):
            emit_cell(
                "  ",
                "cell(row, %s)" % tq(col),
                is_num,
                ["align: %s + horizon," % ("right" if is_num else "left")],
            )
        a(")\n\n")
        if schema["has_subtotal"]:
            a("""// 按组输出：data 行之后紧跟该组小计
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

""")
        else:
            a("""// 按组输出全部 data 行
#let detail(groups) = {
  let cells = ()
  for group in rows-of(groups) {
    for row in rows-of(field(group, "data")) {
      cells += detail-row(row)
    }
  }
  cells
}

""")

    # --- 表格页脚 ---
    a("""// ============ 表格页脚 ============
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

""")

    # --- 入口 ---
    # 表单整体是一个整行单元格（单行表头），不再按字段折成多个表格行
    # 合计行号 = 表单行数 + 表头 1 行 + 明细行数（每组最后一行与小计合并为 1 行）
    form_rows = 1 if schema["has_form"] else 0
    detail_expr = (
        'rows-of(field(data, "detail")).map(g => rows-of(field(g, "data")).len()).sum()'
        if schema["has_detail"]
        else "0"
    )

    a("// ============ 入口 ============\n")
    a("#let main(data, i) = {\n")
    a("  // 本表起始页标记：供 footer 计算本表（而非整份文档）的页数\n")
    a("  table-mark(index: i)\n\n")
    if schema["has_total"]:
        a("  // 合计行号 = 表单 %d 行 + 表头 1 行 + 明细行数（每组最后一行与小计合并为 1 行）\n" % form_rows)
        a("  // 对合计整行加粗\n")
        a("  let total-y = %d + 1 + %s\n" % (form_rows, detail_expr))
        a("  show table.cell: it => {\n")
        a("    if it.y == total-y and it.body.func() != strong {\n")
        a("      table.cell(strong(it.body), align: it.align, x: it.x, y: it.y, inset: it.inset, stroke: it.stroke)\n")
        a("    } else { it }\n")
        a("  }\n\n")
    a("  table(\n    columns: widths,\n")
    a("    // 所有边框统一为 1pt 黑色\n    stroke: 1pt + black,\n")
    if schema["has_form"]:
        a("    // 表单（无字段时整段省略，避免出现空表头行）\n    form(field(data, \"form\")),\n")
    a("    // 表头\n    title(),\n")
    if schema["has_detail"]:
        a("    // 明细 + 小计\n    ..detail(field(data, \"detail\")),\n")
    if schema["has_total"]:
        a("    // 合计\n    ..total(field(data, \"total\")),\n")
    a("    // 页脚：本表页次 / 接下页\n    footer(i),\n")
    a("  )\n}\n\n")

    # --- 数据源 ---
    a("// ============ 数据源 ============\n")
    a('#let data_source = sys.inputs.at("data", default: %s)\n' % tq(default_data))
    a("#let data = json(data_source)\n")
    a("#data.enumerate().map(((i, doc)) => main(doc, i)).join(pagebreak())\n")

    return "".join(L)


def main(argv):
    if len(argv) == 2 and argv[1] in ("-h", "--help"):
        print("用法: python3 %s <输入.json> <输出.typ>" % os.path.basename(argv[0]))
        return 0
    if len(argv) != 3:
        print("用法: python3 %s <输入.json> <输出.typ>" % os.path.basename(argv[0]), file=sys.stderr)
        return 2

    json_path, out_path = argv[1], argv[2]
    schema = load_schema(json_path)

    # 默认数据路径相对项目根目录，并用 Typst 的根相对写法（/ 开头）
    root = find_project_root(os.path.dirname(os.path.abspath(__file__)))
    if root is None:
        fail("无法识别项目根目录（向上未找到 .git 或 CODEBUDDY.md）")
    json_abs = os.path.abspath(json_path)
    data_rel = os.path.relpath(json_abs, root).replace(os.sep, "/")
    if data_rel.startswith(".."):
        # 数据不在项目内时退回相对 .typ 的路径，避免 /../ 越出 root
        data_rel = os.path.relpath(json_abs, os.path.dirname(os.path.abspath(out_path))).replace(os.sep, "/")
        default_data = data_rel
    else:
        default_data = "/" + data_rel
    content = generate(schema, default_data)

    parent = os.path.dirname(os.path.abspath(out_path))
    if parent and not os.path.isdir(parent):
        os.makedirs(parent, exist_ok=True)
    try:
        with open(out_path, "w", encoding="utf-8") as handle:
            handle.write(content)
    except OSError as exc:
        fail("无法写入输出文件: %s" % exc)

    parts = []
    if schema["has_form"]:
        parts.append("form")
    if schema["has_detail"]:
        parts.append("detail")
    if schema["has_subtotal"]:
        parts.append("subtotal")
    if schema["has_total"]:
        parts.append("total")
    print("已生成: %s" % out_path)
    print("列(%d): %s" % (len(schema["columns"]), ", ".join(schema["columns"])))
    print("表单字段: %s" % (", ".join(schema["form_fields"]) or "无"))
    print("生成区块: %s" % ("、".join(parts) or "无"))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
