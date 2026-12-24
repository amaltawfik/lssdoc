// Spike: a fixed template renders a document received as data.
// No questionnaire text ever passes through Typst markup.
#let data = json("data.json")
#let th = data.theme
#let pt(x) = x * 1pt

#set document(title: data.meta.title, author: data.meta.author)
#set text(font: th.font, size: pt(th.size), lang: data.meta.lang)
#set par(leading: 0.5em, spacing: 0.5em)
#set page(
  paper: "a4",
  margin: (left: 2cm, right: 2cm, top: 2.2cm, bottom: 2cm),
  header: context {
    if counter(page).get().first() > 1 {
      set text(size: pt(th.size - 2), fill: rgb(th.muted))
      data.meta.title
      h(1fr)
      data.meta.header_right
    }
  },
  footer: context {
    set text(size: pt(th.size - 2), fill: rgb(th.muted))
    align(center)[#counter(page).get().first() / #counter(page).final().first()]
  },
)
#show heading: set text(fill: rgb(th.accent))

#let inline(r) = {
  let k = r.kind
  if k == "text" {
    let a = (:)
    if r.at("bold", default: false) { a.insert("weight", "bold") }
    if r.at("italic", default: false) { a.insert("style", "italic") }
    if "color" in r { a.insert("fill", rgb(r.color)) }
    if "size" in r { a.insert("size", pt(r.size)) }
    if r.at("code", default: false) { a.insert("font", th.font_code) }
    if "lang" in r { a.insert("lang", r.lang) }
    text(..a, r.text)
  } else if k == "break" {
    linebreak()
  } else if k == "link" {
    link(r.url, r.runs.map(inline).join())
  } else if k == "ref" {
    link(label(r.target), r.runs.map(inline).join())
  } else if k == "pageref" {
    context link(label(r.target), str(counter(page).at(label(r.target)).first()))
  } else if k == "leader" {
    box(width: 1fr, repeat[.])
  }
}
#let inlines(rs) = rs.map(inline).join()
#let halign(x) = if x == "center" { center } else if x == "right" { right } else { left }

#let blk(b) = {
  let k = b.kind
  if k == "heading" {
    [#heading(level: b.level, inlines(b.runs)) #label(b.id)]
  } else if k == "par" {
    let a = (:)
    if "space_before" in b { a.insert("above", pt(b.space_before)) }
    if "space_after" in b { a.insert("below", pt(b.space_after)) }
    if b.at("keep_next", default: false) { a.insert("sticky", true) }
    block(..a, {
      if "id" in b { [#metadata(none) #label(b.id)] }
      set align(halign(b.at("align", default: "left")))
      inlines(b.runs)
    })
  } else if k == "table" {
    let mk(c) = {
      let a = (:)
      if "fill" in c { a.insert("fill", rgb(c.fill)) }
      if "colspan" in c { a.insert("colspan", c.colspan) }
      if "rowspan" in c { a.insert("rowspan", c.rowspan) }
      table.cell(..a, {
        if "id" in c { [#metadata(none) #label(c.id)] }
        c.blocks.map(blk).join()
      })
    }
    let head = b.at("header", default: ()).flatten().map(mk)
    let body = b.rows.flatten().map(mk)
    let a = (:)
    if b.at("keep_next", default: false) { a.insert("sticky", true) }
    if "space_after" in b { a.insert("below", pt(b.space_after)) }
    block(..a, breakable: b.at("breakable", default: true), table(
      columns: b.widths.map(pt),
      stroke: pt(0.5) + rgb(th.border),
      inset: (x: pt(4), y: pt(3)),
      ..(if head.len() > 0 { (table.header(..head),) } else { () }),
      ..body,
    ))
  } else if k == "pagebreak" {
    pagebreak()
  } else if k == "space" {
    v(pt(b.height))
  }
}

#for b in data.blocks { blk(b) }
