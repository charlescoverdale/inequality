# Build README.md from README.Rmd. Run from the package root, after installing
# the package:
#   Rscript data-raw/readme.R
rmarkdown::render("README.Rmd", quiet = TRUE)
unlink("README.html")
