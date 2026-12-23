// The template of lssdoc.
//
// It lays out a document it receives as data: data.json, written next to
// it by typst_write() (R/typst_write.R). The text of the document reaches
// Typst as strings and is never read as markup. What the document looks
// like is decided on the R side: this file only draws.
//
// Lengths are in points. A line is as tall as Word makes it: the share of
// the font size above and below the baseline is given for each font, and
// lines follow each other without any other space. Between two blocks
// Typst keeps the larger of the space below the first and the space above
// the second, as Word does between two paragraphs.

#let d = json("data.json")
#let pt(x) = x * 1pt
#let body-font = d.fonts.body
#let code-font = d.fonts.code

#set document(
  title: d.meta.title,
  author: d.meta.at("author", default: ()),
  description: d.meta.at("subject", default: none),
  date: none,
)
#set text(
  font: body-font.family,
  size: pt(d.size),
  fill: rgb(d.color),
  lang: d.meta.lang,
  region: d.meta.at("region", default: none),
  top-edge: body-font.top * 1em,
  bottom-edge: -body-font.bottom * 1em,
  hyphenate: d.hyphenate,
  kerning: false,
  ligatures: false,
  overhang: false,
)
#set par(leading: 0pt, spacing: 0pt, linebreaks: "simple")
#set block(spacing: 0pt)
// A heading is drawn like the paragraph it is: it only gives the PDF its
// outline and its tags.
#show heading: it => it.body

// ---- runs ----------------------------------------------------------------

// The arguments of text() for the look of a run.
#let look(r) = {
  let a = (:)
  if r.at("bold", default: false) { a.insert("weight", "bold") }
  if r.at("italic", default: false) { a.insert("style", "italic") }
  if "color" in r { a.insert("fill", rgb(r.color)) }
  if "size" in r { a.insert("size", pt(r.size)) }
  if r.at("font", default: "body") == "code" {
    a.insert("font", code-font.family)
    a.insert("top-edge", code-font.top * 1em)
    a.insert("bottom-edge", -code-font.bottom * 1em)
  }
  if "lang" in r {
    a.insert("lang", r.lang)
    a.insert("region", r.at("region", default: none))
  }
  a
}

// A string or some content, with the look of the run r.
#let dress(r, body) = {
  let c = text(..look(r), body)
  if r.at("underline", default: false) { c = underline(c) }
  if "vert" in r {
    c = if r.vert == "super" {
      super(typographic: false, c)
    } else {
      sub(typographic: false, c)
    }
  }
  c
}

// A field: a number or a text Typst knows once the pages are laid out.
#let field(r) = {
  let t = r.type
  if t == "page" {
    context dress(r, str(counter(page).get().first()))
  } else if t == "pages" {
    context dress(r, str(counter(page).final().first()))
  } else if t == "pageref" {
    context {
      let at = locate(label(r.target))
      link(at, dress(r, str(counter(page).at(at).first())))
    }
  } else if t == "running" {
    // The first marked paragraph of the page, or else the last one before
    // the page: what STYLEREF gives in Word.
    context {
      let marks = query(label("lssdoc-running-" + r.style))
      let here-page = here().page()
      let on = marks.filter(m => m.location().page() == here-page)
      let hit = if on.len() > 0 {
        on.first()
      } else {
        let before = marks.filter(m => m.location().page() < here-page)
        if before.len() > 0 { before.last() }
      }
      if hit != none { dress(r, hit.value) }
    }
  }
}

#let inline(r) = {
  let k = r.kind
  if k == "text" {
    dress(r, r.text)
  } else if k == "break" {
    linebreak()
  } else if k == "field" {
    field(r)
  } else if k == "link" {
    link(r.url, r.runs.map(inline).join())
  } else if k == "ref" {
    link(label(r.target), r.runs.map(inline).join())
  } else if k == "image" {
    let img = image(
      r.path,
      width: pt(r.width),
      height: pt(r.height),
      fit: "stretch",
      alt: if r.alt != "" { r.alt },
    )
    // An image without an alternative text carries no information.
    box(if r.alt == "" { pdf.artifact(img) } else { img })
  }
}

// ---- blocks --------------------------------------------------------------

// The runs of a paragraph: its segments, each followed by the stop its tab
// runs to. A segment before a left stop sits in a box that ends at the
// stop. Before the stop at the right edge comes a gap that takes the room
// left, filled with dots when the stop has a leader.
#let segments(p) = {
  let last = p.segs.len() - 1
  for (i, seg) in p.segs.enumerate() {
    let c = seg.map(inline).join()
    if i == last {
      c
    } else {
      let stop = p.stops.at(i)
      if stop.at("end", default: false) {
        c
        if stop.at("dots", default: false) {
          box(width: 1fr, dress(stop, repeat(".", gap: 0pt)))
        } else {
          h(1fr)
        }
      } else {
        context {
          let room = pt(stop.width)
          if measure(c).width <= room {
            box(width: room, c)
          } else {
            // The text runs past its stop: it is followed by a space.
            c
            h(0.5em)
          }
        }
      }
    }
  }
}

// The text block of a page.
#let text-width = pt(d.page.width - d.page.left - d.page.right)
#let text-height = pt(d.page.height - d.page.top - d.page.bottom)

// A word wider than the line: Word cuts it where the line is full, Typst
// would let it run off the page. Such a word is given places to break: where
// Typst breaks anyway or after a no-break space when there is one on the
// line, where the line is full otherwise. A word starts at a space a line
// can break at. Scripts that Typst breaks between any two characters or by
// a dictionary are left to it.
//
// Only a word that could be wider than its line is measured: one with as
// many characters as a line holds at one em and a half each. There is a
// pattern for each of a few lengths, and a paragraph takes the longest
// that is short enough for it.
#let word-lengths = (4, 6, 8, 12, 16, 24, 32, 48)
#let long-words = word-lengths.map(n => regex(
  "[^\u{9}-\u{D} \u{85}\u{1680}\u{2000}-\u{2006}\u{2008}-\u{200B}"
    + "\u{2028}\u{2029}\u{205F}\u{3000}\p{Han}\p{Hiragana}\p{Katakana}"
    + "\p{Hangul}\p{Thai}\p{Lao}\p{Khmer}\p{Myanmar}]{"
    + str(n)
    + ",}",
))
#let long-word(room, size) = {
  let most = room / (1.5 * size)
  let at = word-lengths.rev().position(n => n <= most)
  long-words.at(if at == none { 0 } else { word-lengths.len() - 1 - at })
}
#let fit(it, room) = context {
  if measure(it).width <= room {
    it
  } else {
    let cl = it.text.clusters()
    let ws = cl.map(c => measure(c).width)
    let parts = ()
    let from = 0
    let w = 0pt
    let soft = none
    for i in range(cl.len()) {
      while i > from and w + ws.at(i) > room {
        let to = if soft == none { i } else { soft }
        parts.push(cl.slice(from, to).join())
        from = to
        w = ws.slice(from, i).sum(default: 0pt)
        soft = none
      }
      w += ws.at(i)
      if cl.at(i) in ("/", "-", "\u{A0}", "\u{202F}") { soft = i + 1 }
    }
    parts.push(cl.slice(from).join())
    parts.join("\u{200B}")
  }
}

// What decides how tall a paragraph can be: its characters, its forced
// breaks, its largest font size and the height of its images.
#let weigh(runs) = {
  let w = (chars: 0, breaks: 0, size: d.size, images: 0)
  for r in runs {
    if "runs" in r {
      let v = weigh(r.runs)
      w.chars += v.chars
      w.breaks += v.breaks
      w.images += v.images
      w.size = calc.max(w.size, v.size)
    } else if r.kind == "text" {
      w.chars += r.text.len()
      w.size = calc.max(w.size, r.at("size", default: d.size))
    } else if r.kind == "break" {
      w.breaks += 1
    } else if r.kind == "image" {
      w.images += r.height
    } else {
      w.chars += 40
    }
  }
  w
}

// Whether a paragraph could be taller than a page: with one em for each
// byte of its text, which no font goes past, it would be.
#let may-be-tall(w, room) = {
  let lines = w.breaks + 1 + w.chars * pt(w.size) / calc.max(room, 1pt)
  lines * 1.3 * pt(w.size) + pt(w.images) > text-height
}

// A paragraph of the page when paged is true, of a header or a footer
// otherwise.
#let paragraph(p, paged: true) = {
  let empty = p.segs.len() == 1 and p.segs.first().len() == 0
  let align-to = p.at("align", default: "left")
  let room = (
    text-width - pt(p.at("start", default: 0)) - pt(p.at("hang", default: 0))
  )
  let weight = weigh(p.segs.flatten())
  let body = {
    show long-word(room, pt(weight.size)): it => fit(it, room)
    set text(hyphenate: p.at("hyphenate", default: d.hyphenate))
    set text(dir: rtl) if p.at("rtl", default: false)
    set align(if align-to == "center" { center } else if align-to == "right" {
      right
    } else { left })
    // Stated as a paragraph: text alone in a block is not one for Typst,
    // and would take no hanging indent. An empty paragraph is as tall as
    // a line of the default text.
    let runs = par(
      justify: align-to == "justify",
      hanging-indent: pt(p.at("hang", default: 0)),
      if empty { "\u{200B}" } else { segments(p) },
    )
    if "start" in p { pad(left: pt(p.start), runs) } else { runs }
  }
  let args = (
    above: pt(p.at("above", default: 0)),
    below: pt(p.at("below", default: 0)),
    width: 100%,
  )
  if p.at("sticky", default: false) { args.insert("sticky", true) }
  let inner = {
    if "mark" in p {
      [#metadata(p.mark_text)#label("lssdoc-running-" + p.mark)]
    }
    if "level" in p { heading(level: p.level, body) } else { body }
    if "rule" in p {
      block(width: 100%, height: pt(p.rule.width), fill: rgb(p.rule.color))
    }
  }
  let boxed(breakable) = {
    let it = block(..args, breakable: breakable, inner)
    if "id" in p { [#it#label(p.id)] } else { it }
  }
  let whole = p.at("whole", default: false) or "rule" in p
  if whole and paged and may-be-tall(weight, room) {
    // A paragraph that must stay whole and is taller than a page starts a
    // page and breaks like any other, as in Word. Left whole, Typst would
    // let it run off the page.
    context {
      let height = measure(width: text-width, block(width: 100%, inner)).height
      let tall = height > text-height
      if tall { pagebreak(weak: true) }
      boxed(tall)
    }
  } else {
    boxed(not whole)
  }
}

#let flow(blocks, paged: true, close: false) = {
  // Typst drops the space above a block that starts a page. Word drops it
  // too, except before the first paragraph of the document: that one is
  // stated here.
  let first = blocks.at(0, default: (:))
  if first.at("kind", default: "") == "par" and "above" in first {
    v(pt(first.above))
  }
  for b in blocks {
    let k = b.kind
    if k == "par" {
      paragraph(b, paged: paged)
    } else if k == "space" {
      block(
        height: pt(b.height),
        above: 0pt,
        below: 0pt,
        sticky: b.at("sticky", default: false),
      )
    } else if k == "page_break" and paged {
      pagebreak(weak: true)
    }
  }
  // A footer ends at a fixed place, and the space below its last paragraph
  // lifts it, as in Word. Typst drops that space: it is stated here.
  let last = blocks.at(-1, default: (:))
  if close and last.at("kind", default: "") == "par" and "below" in last {
    v(pt(last.below))
  }
}

// ---- the page ------------------------------------------------------------

// The header starts at its distance from the top of the page, the footer
// ends at its distance from the bottom, as in Word. The first page has its
// own when the document says so.
#let running-part(name) = {
  let own = d.first_page and here().page() == 1
  d.at(if own { name + "_first" } else { name }, default: ())
}

#set page(
  width: pt(d.page.width),
  height: pt(d.page.height),
  margin: (
    top: pt(d.page.top),
    right: pt(d.page.right),
    bottom: pt(d.page.bottom),
    left: pt(d.page.left),
  ),
  header-ascent: 0pt,
  footer-descent: 0pt,
  header: context {
    let blocks = running-part("header")
    if blocks.len() > 0 {
      align(top, {
        v(pt(d.page.header))
        flow(blocks, paged: false)
      })
    }
  },
  footer: context {
    let blocks = running-part("footer")
    if blocks.len() > 0 {
      align(bottom, {
        flow(blocks, paged: false, close: true)
        v(pt(d.page.footer))
      })
    }
  },
)

#flow(d.blocks)
