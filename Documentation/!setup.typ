#let setup(doc) = {
  set page(
    paper: "a4",
    margin: (x: 2.5cm, y: 2.5cm),
    footer: context {
      set text(size: 9pt, fill: luma(110))
      if counter(page).get().first() > 1 {
        grid(
          columns: (1fr, auto),
          align(left)[Oskar Bujak s30586 | Adam Kalinowski s31250 | Juliusz Kamiński s29352],
          align(right)[Strona #counter(page).get().first() z #counter(page).final().first()],
        )
      }
    },
  )

  set text(
    font: "New Computer Modern",
    size: 12pt,
    lang: "pl",
  )

  set par(justify: true)
  set heading(numbering: "1.1.")
  show heading: set block(above: 1.4em, below: 0.8em)

  doc
}
