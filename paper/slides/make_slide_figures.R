# make_slide_figures.R (inequality)
# Prepare slide-ready figures:
#  1. Copy the paper's case study as the hero figure
#  2. Copy the other three figures (Lorenz, interval width, decomposition)
#  3. Generate a QR code pointing to the paper PDF
#
# Usage:  Rscript make_slide_figures.R

suppressPackageStartupMessages({
  if (!requireNamespace("qrcode", quietly = TRUE)) {
    install.packages("qrcode", repos = "https://cloud.r-project.org")
  }
  library(qrcode)
})

fig_dir <- "figures"
if (!dir.exists(fig_dir)) dir.create(fig_dir, recursive = TRUE)

# ------------------------------------------------------------------
# 1. Hero figure: the paper's case study, Atkinson index over aversion.
# ------------------------------------------------------------------
src <- file.path("..", "figures", "fig4_atkinson.pdf")
dst <- file.path(fig_dir, "hero_figure.pdf")

if (file.exists(src)) {
  file.copy(src, dst, overwrite = TRUE)
  cat("Copied hero figure to", dst, "\n")
} else {
  stop("Source figure not found: ", src,
       ". Run the paper's make_figures.R first.")
}

# ------------------------------------------------------------------
# 2. The other figures: copy the paper PDFs into slides/figures/
# ------------------------------------------------------------------
gallery <- c(
  "fig1_lorenz.pdf",     # Lorenz curves
  "fig2_gini_ci.pdf",    # interval width by sample size
  "fig3_decompose.pdf"   # between and within groups
)

for (f in gallery) {
  s <- file.path("..", "figures", f)
  d <- file.path(fig_dir, f)
  if (file.exists(s)) {
    file.copy(s, d, overwrite = TRUE)
    cat("Copied", f, "to", d, "\n")
  } else {
    warning("Missing gallery figure: ", s)
  }
}

# ------------------------------------------------------------------
# 3. QR code to the paper PDF on the publications page
# ------------------------------------------------------------------
paper_url <- "https://charlescoverdale.github.io/files/coverdale_inequality_2026.pdf"

qr <- qr_code(paper_url, ecl = "M")
png(
  filename = file.path(fig_dir, "qrcode_paper.png"),
  width = 800, height = 800, res = 300, bg = "white"
)
par(mar = rep(0, 4))
plot(qr)
dev.off()

cat("QR code written to", file.path(fig_dir, "qrcode_paper.png"), "\n")
