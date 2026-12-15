#import "/lib.typ": company-header, decimal, financial, num, page-count, report-init, set-group, table-count, table-mark


#show: report-init
#set page(
  header: company-header(),
  margin: (top: 2.2cm, left: 1.2cm, right: 1.2cm, bottom: 1.2cm),
  // flipped: true,
)

// 税率
#let rate(v, is_) = {
  if is_ {
    text(fill: red)[#v↓↓↓↓]
  } else {
    text(fill: green)[#v↑↑↑↑]
  }
}

#let main(data) = table(
  columns: (1fr, 2fr),
  align: (x, y) => if x == 0 { right + horizon } else { center + horizon },

  [Date], [#data.period],
  table.cell(colspan: 2)[],
  [Exchange Rate], [#rate(data.rate, data.rateisdown)],
  table.cell(colspan: 2)[],

  // 入库
  table.cell(rowspan: 2, fill: rgb(255, 255, 0, 255))[#text(
    weight: "bold",
  )[Cumulative production]],
  table.cell(fill: rgb(
    255,
    255,
    0,
    255,
  ))[#text(weight: "bold")[#decimal(data.inbound.fpc + data.inbound.smt + data.inbound.comp, digits: 2)W]],
  table.cell(align: center, fill: rgb(255, 255, 0, 255))[#text(
    weight: "bold",
  )[
    FPC:#decimal(data.inbound.fpc)W#h(1em)SMT:#decimal(data.inbound.smt)W#h(1em)COMP:#decimal(data.inbound.comp)W]],
  table.cell(colspan: 2)[],

  // 预测
  [Forecast production(Month)], [#text(fill: red)[#decimal(data.inbound.forecast, digits: 2)W]],
  [Actual production(Month)],
  [#text(fill: green)[#decimal(data.inbound.fpc + data.inbound.smt + data.inbound.comp, digits: 2)W]],
  [Discrepancy(Month)],
  [#text(weight: "bold", fill: green)[#h(7em)#decimal(
      data.inbound.fpc + data.inbound.smt + data.inbound.comp - data.inbound.forecast,
      digits: 2,
    )W#h(2em) (Reach)]],
  table.cell(colspan: 2)[],

  // 出货
  table.cell(rowspan: 2)[Cumulative sales],
  [#decimal(data.sale.fpc + data.sale.smt + data.sale.comp - data.sale.discount, digits: 2)W],
  [FPC:#decimal(data.sale.fpc, digits: 2)W SMT:#decimal(data.sale.smt, digits: 2)W COMP:#decimal(data.sale.comp, digits: 2)W DCT:#decimal(data.sale.discount, digits: 2)],
  table.cell(colspan: 2)[],

  // 材料转卖
  [Material resell], [#decimal(data.resale, digits: 2)W],
  table.cell(colspan: 2)[],

  // 样品出货
  table.cell(rowspan: 2)[Sample sales],
  [#decimal(data.sample.fpc + data.sample.smt + data.sample.comp - data.sample.discount, digits: 2)W],
  [FPC:#decimal(data.sample.fpc, digits: 2)W SMT:#decimal(data.sample.smt, digits: 2)W COMP:#decimal(data.sample.comp, digits: 2)W DCT:#decimal(data.sample.discount, digits: 2)],
  table.cell(colspan: 2)[],

  // 未签收
  table.cell(rowspan: 2)[Unreceipted（#data.unreceipted_first.period）],
  [#decimal(data.unreceipted_first.fpc + data.unreceipted_first.smt + data.unreceipted_first.comp, digits: 2)W],
  [FPC:#decimal(data.unreceipted_first.fpc, digits: 2)W SMT:#decimal(data.unreceipted_first.smt, digits: 2)W COMP:#decimal(data.unreceipted_first.comp, digits: 2)W (Samples:#decimal(data.unreceipted_first.sample, digits: 2)W)],
  table.cell(colspan: 2)[],

  table.cell(rowspan: 2)[Unreceipted（#data.unreceipted_second.period）],
  [#decimal(data.unreceipted_second.fpc + data.unreceipted_second.smt + data.unreceipted_second.comp, digits: 2)W],
  [FPC:#decimal(data.unreceipted_second.fpc, digits: 2)W SMT:#decimal(data.unreceipted_second.smt, digits: 2)W COMP:#decimal(data.unreceipted_second.comp, digits: 2)W (Samples:#decimal(data.unreceipted_second.sample, digits: 2)W)],
  table.cell(colspan: 2)[],

  // 应收账款
  table.cell(rowspan: 2, fill: rgb(255, 255, 0, 255))[#text(
    weight: "bold",
  )[Accounts due]],
  table.cell(fill: rgb(
    255,
    255,
    0,
    255,
  ))[#text(
    weight: "bold",
  )[#decimal(data.account_due.fpc + data.account_due.smt + data.account_due.comp - data.account_due.discount + data.account_due.other, digits: 2)W]],
  table.cell(align: center, fill: rgb(255, 255, 0, 255))[#text(
    weight: "bold",
  )[
    FPC:#decimal(data.account_due.fpc, digits: 2)W SMT:#decimal(data.account_due.smt)W COMP:#decimal(data.account_due.comp)W DCT:#decimal(data.account_due.discount, digits: 2)W Other:#decimal(data.account_due.other, digits: 2)]],
  table.cell(colspan: 2)[],

  // 销售预测
  table.cell(fill: rgb(182, 221, 232, 255))[Forecast revenues(Month)],
  table.cell(fill: rgb(182, 221, 232, 255))[#text(fill: red)[#decimal(data.account_due.forecast, digits: 2)W]],

  table.cell(fill: rgb(182, 221, 232, 255))[Actual revenues(Month)],
  table.cell(fill: rgb(182, 221, 232, 255))[#text(
    fill: green,
  )[#decimal(data.account_due.fpc + data.account_due.smt + data.account_due.comp - data.account_due.discount + data.account_due.other, digits: 2)W]],

  table.cell(fill: rgb(182, 221, 232, 255))[Discrepancy(Month)],
  [#text(
    fill: green,
  )[#h(4em)
    #decimal(
      data.account_due.fpc
        + data.account_due.smt
        + data.account_due.comp
        - data.account_due.discount
        + data.account_due.other
        - data.account_due.forecast,
      digits: 2,
    )
    W (Reach)]],
  table.cell(colspan: 2)[],

  // 库存
  table.cell(fill: rgb(219, 237, 244, 255))[Normal Stock articles],
  [#text(fill: red)[#decimal(data.stock.normal, digits: 2)W]],

  table.cell(fill: rgb(219, 237, 244, 255))[Sample Stock articles],
  [#decimal(data.stock.sample, digits: 2)W],
  table.cell(fill: rgb(219, 237, 244, 255))[Inaction stock articles],
  [#decimal(data.stock.inaction, digits: 2)W],
  table.cell(inset: (left: 1pt), fill: rgb(219, 237, 244, 255))[Customer Return Stock articles],
  [#decimal(data.stock.return, digits: 2)W],
)


#let data_source = sys.inputs.at("data", default: "/json/cimr501.monthly_summary.json")
#let data = json(data_source)
#main(data)
