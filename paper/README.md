# Paper and slides

- `rj_submit/inequality.Rmd` is the paper and `slides/slides.qmd` the slides.
- `make_figures.R` draws the figures and writes the numbers that both quote.
- `coverage.R` tests the confidence intervals, without weights and with weights of
  four kinds. It takes an hour or more, and
  saves its results in `tables/coverage-raw.csv`. Its tables go into the paper,
  the slides and the help page `?iq_intervals`.

To rebuild everything, run from the package root:

```
Rscript paper/coverage.R
Rscript paper/make_figures.R
cd paper/slides && Rscript make_slide_figures.R && quarto render slides.qmd --to beamer
```

and render `rj_submit/inequality.Rmd` with rmarkdown. It needs the rjtools
package, and the version of inequality that it describes installed.

Drafts from April 2026, before the corrections of December 2026, are in the
history of the repository.
