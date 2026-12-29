# Figures and numbers for the paper and the slides. Run from the package root:
#   RSTUDIO_PANDOC=/Applications/quarto/bin/tools Rscript paper/make_figures.R
#
# Writes four figures to paper/figures/, copies them to paper/rj_submit/figures/,
# and writes every number quoted in the text to paper/rj_submit/tables/numbers.csv.

suppressPackageStartupMessages({
  devtools::load_all(".", quiet = TRUE)
  library(ggplot2)
  library(showtext)
})

font_add("HelveticaNeue",
         regular = "/System/Library/Fonts/Helvetica.ttc",
         bold = "/System/Library/Fonts/Helvetica.ttc",
         italic = "/System/Library/Fonts/Helvetica.ttc")
showtext_auto()
showtext_opts(dpi = 300)

fig_dir <- "paper/figures"
paper_figs <- "paper/rj_submit/figures"
for (d in c(fig_dir, paper_figs)) dir.create(d, recursive = TRUE, showWarnings = FALSE)

# Numbers quoted in the paper and the slides, by name
numbers <- c()
note <- function(...) numbers <<- c(numbers, c(...))

ok_blue   <- "#0072B2"
ok_orange <- "#E69F00"
ok_green  <- "#009E73"
ok_red    <- "#D55E00"
ok_purple <- "#CC79A7"
ok_yellow <- "#F0E442"
ok_sky    <- "#56B4E9"

fam <- "HelveticaNeue"

theme_wp <- function(base_size = 10) {
  theme_bw(base_size = base_size, base_family = fam) +
    theme(
      plot.title = element_blank(),
      plot.subtitle = element_blank(),
      plot.caption = element_blank(),
      panel.border = element_blank(),
      panel.grid.minor = element_blank(),
      panel.grid.major.x = element_blank(),
      panel.grid.major.y = element_line(linewidth = 0.25, colour = "grey85"),
      axis.line = element_line(linewidth = 0.35, colour = "grey25"),
      axis.ticks = element_line(linewidth = 0.35, colour = "grey25"),
      axis.ticks.length = unit(2.5, "pt"),
      axis.text = element_text(size = base_size, colour = "grey20"),
      axis.title = element_text(size = base_size, colour = "grey20"),
      legend.position = "bottom",
      legend.title = element_blank(),
      legend.text = element_text(size = base_size - 1, family = fam),
      legend.key.height = unit(10, "pt"),
      legend.key.width = unit(22, "pt"),
      legend.spacing.x = unit(10, "pt"),
      legend.margin = margin(4, 0, 0, 0),
      plot.margin = margin(6, 10, 6, 6)
    )
}

# -----------------------------------------------------------------------------
# Figure 1: Lorenz curves for three income distributions.
# -----------------------------------------------------------------------------
set.seed(20260418)
n <- 2000
# Three distributions with deliberately different Gini coefficients.
inc_low <- rlnorm(n, meanlog = 10.5, sdlog = 0.35)
inc_mid <- rlnorm(n, meanlog = 10.5, sdlog = 0.80)
inc_hi  <- rlnorm(n, meanlog = 10.5, sdlog = 1.40)

L_low <- iq_lorenz(inc_low)
L_mid <- iq_lorenz(inc_mid)
L_hi  <- iq_lorenz(inc_hi)

df_lor <- rbind(
  data.frame(pop = L_low$curve$cum_pop, inc = L_low$curve$cum_income,
             series = sprintf("Low inequality (Gini = %.2f)", L_low$gini)),
  data.frame(pop = L_mid$curve$cum_pop, inc = L_mid$curve$cum_income,
             series = sprintf("Medium inequality (Gini = %.2f)", L_mid$gini)),
  data.frame(pop = L_hi$curve$cum_pop,  inc = L_hi$curve$cum_income,
             series = sprintf("High inequality (Gini = %.2f)", L_hi$gini))
)
df_lor$series <- factor(df_lor$series,
                        levels = c(sprintf("Low inequality (Gini = %.2f)", L_low$gini),
                                   sprintf("Medium inequality (Gini = %.2f)", L_mid$gini),
                                   sprintf("High inequality (Gini = %.2f)", L_hi$gini)))

p1 <- ggplot(df_lor, aes(x = pop, y = inc,
                         colour = series, linetype = series)) +
  geom_abline(slope = 1, intercept = 0,
              colour = "grey60", linewidth = 0.35, linetype = "dashed") +
  geom_line(linewidth = 0.7) +
  scale_colour_manual(values = c(ok_green, ok_blue, ok_red)) +
  scale_linetype_manual(values = c("solid", "longdash", "dotted")) +
  scale_x_continuous(limits = c(0, 1), expand = c(0, 0),
                     labels = scales::percent_format(accuracy = 1)) +
  scale_y_continuous(limits = c(0, 1), expand = c(0, 0),
                     labels = scales::percent_format(accuracy = 1)) +
  labs(x = "Cumulative population share",
       y = "Cumulative income share") +
  guides(colour = guide_legend(nrow = 3),
         linetype = guide_legend(nrow = 3)) +
  coord_fixed() +
  theme_wp(base_size = 10)

ggsave(file.path(fig_dir, "fig1_lorenz.pdf"),
       p1, width = 5.0, height = 4.2, device = cairo_pdf)

note(gini_low = L_low$gini, gini_mid = L_mid$gini, gini_high = L_hi$gini)

# -----------------------------------------------------------------------------
# Figure 2: width of the 95% interval for the Gini by sample size.
# -----------------------------------------------------------------------------
set.seed(20260418)
ns <- c(100, 250, 500, 1000, 2500, 5000)
reps <- 40  # independent draws at each n
fig2_rows <- list()
for (nn in ns) {
  for (r in seq_len(reps)) {
    x <- rlnorm(nn, meanlog = 10.5, sdlog = 0.8)
    g <- iq_gini(x, ci = TRUE, R = 399)
    fig2_rows[[length(fig2_rows) + 1L]] <- data.frame(
      n = nn, rep = r,
      gini = g$gini, lower = g$ci_lower, upper = g$ci_upper
    )
  }
}
df2 <- do.call(rbind, fig2_rows)
df2$width <- df2$upper - df2$lower
df_sum2 <- aggregate(cbind(gini, width) ~ n, data = df2, FUN = mean)

p2 <- ggplot(df_sum2, aes(x = n, y = width)) +
  geom_line(colour = ok_blue, linewidth = 0.7) +
  geom_point(colour = ok_blue, size = 2) +
  scale_x_log10() +
  scale_y_continuous(limits = c(0, max(df_sum2$width) * 1.15),
                     expand = c(0, 0)) +
  labs(x = "Sample size (log scale)",
       y = "Mean width of the 95% interval") +
  theme_wp(base_size = 10)

ggsave(file.path(fig_dir, "fig2_gini_ci.pdf"),
       p2, width = 5.5, height = 3.2, device = cairo_pdf)

note(width_100 = df_sum2$width[df_sum2$n == 100],
     width_5000 = df_sum2$width[df_sum2$n == 5000])

# -----------------------------------------------------------------------------
# Figure 3: Bourguignon between-within decomposition.
# -----------------------------------------------------------------------------
set.seed(20260418)
# Three grouping scenarios with the same dispersion within groups but a
# different spread of group means.
n_grp <- 1500
# Scenario A: small between-group difference.
meanA <- rep(c(30000, 32000, 34000), length.out = n_grp)
inc_A <- meanA * exp(rnorm(n_grp, sd = 0.6))
grp_A <- rep(c("G1", "G2", "G3"), length.out = n_grp)
# Scenario B: moderate between-group difference.
meanB <- rep(c(25000, 35000, 55000), length.out = n_grp)
inc_B <- meanB * exp(rnorm(n_grp, sd = 0.6))
grp_B <- rep(c("G1", "G2", "G3"), length.out = n_grp)
# Scenario C: large between-group difference.
meanC <- rep(c(18000, 40000, 80000), length.out = n_grp)
inc_C <- meanC * exp(rnorm(n_grp, sd = 0.6))
grp_C <- rep(c("G1", "G2", "G3"), length.out = n_grp)

decA <- iq_decompose(inc_A, grp_A, index = "T")
decB <- iq_decompose(inc_B, grp_B, index = "T")
decC <- iq_decompose(inc_C, grp_C, index = "T")

df3 <- rbind(
  data.frame(scenario = "Small group gap",    component = "Between", value = decA$between),
  data.frame(scenario = "Small group gap",    component = "Within",  value = decA$within),
  data.frame(scenario = "Moderate group gap", component = "Between", value = decB$between),
  data.frame(scenario = "Moderate group gap", component = "Within",  value = decB$within),
  data.frame(scenario = "Large group gap",    component = "Between", value = decC$between),
  data.frame(scenario = "Large group gap",    component = "Within",  value = decC$within)
)
df3$scenario <- factor(df3$scenario,
                       levels = c("Small group gap",
                                  "Moderate group gap",
                                  "Large group gap"))
df3$component <- factor(df3$component, levels = c("Within", "Between"))

p3 <- ggplot(df3, aes(x = scenario, y = value, fill = component)) +
  geom_col(width = 0.55) +
  scale_fill_manual(values = c("Within" = ok_sky, "Between" = ok_red)) +
  scale_y_continuous(expand = expansion(mult = c(0, 0.08))) +
  labs(x = NULL, y = "Theil T (GE(1)) index") +
  guides(fill = guide_legend(nrow = 1)) +
  theme_wp(base_size = 10)

ggsave(file.path(fig_dir, "fig3_decompose.pdf"),
       p3, width = 5.5, height = 3.2, device = cairo_pdf)

note(between_small = decA$between / decA$total,
     between_moderate = decB$between / decB$total,
     between_large = decC$between / decC$total,
     theil_small = decA$total, theil_moderate = decB$total, theil_large = decC$total)

# -----------------------------------------------------------------------------
# Figure 4: the case study, the Atkinson index over inequality aversion.
# -----------------------------------------------------------------------------
set.seed(20260418)
# Two distributions with different tail shapes: one lognormal, one mixture
# with a heavy right tail.
n4 <- 3000
inc_ln  <- rlnorm(n4, meanlog = 10.5, sdlog = 0.75)
# Mixture: 85% moderate lognormal + 15% very heavy top tail.
inc_mx  <- c(rlnorm(0.85 * n4, 10.3, 0.55),
             rlnorm(0.15 * n4, 11.8, 1.10))

epsilons <- seq(0.1, 2.5, by = 0.1)
df4 <- do.call(rbind, lapply(epsilons, function(e) {
  rbind(
    data.frame(epsilon = e, series = "Lognormal",
               atkinson = iq_atkinson(inc_ln, epsilon = e)$value),
    data.frame(epsilon = e, series = "Heavy-tailed mixture",
               atkinson = iq_atkinson(inc_mx, epsilon = e)$value)
  )
}))
df4$series <- factor(df4$series,
                     levels = c("Lognormal", "Heavy-tailed mixture"))

p4 <- ggplot(df4, aes(x = epsilon, y = atkinson,
                      colour = series, linetype = series)) +
  geom_line(linewidth = 0.7) +
  scale_colour_manual(values = c(ok_blue, ok_red)) +
  scale_linetype_manual(values = c("solid", "longdash")) +
  scale_x_continuous(limits = c(0, 2.6), expand = c(0, 0),
                     breaks = seq(0, 2.5, 0.5)) +
  scale_y_continuous(limits = c(0, 1), expand = c(0, 0)) +
  labs(x = expression("Inequality aversion " * epsilon),
       y = "Atkinson index") +
  guides(colour = guide_legend(nrow = 1),
         linetype = guide_legend(nrow = 1)) +
  theme_wp(base_size = 10)

ggsave(file.path(fig_dir, "fig4_atkinson.pdf"),
       p4, width = 5.5, height = 3.2, device = cairo_pdf)

# The case study in numbers
atk <- function(x, e) iq_atkinson(x, epsilon = e)$value
ratio <- function(e) atk(inc_mx, e) / atk(inc_ln, e)
gap <- df4$atkinson[df4$series == "Heavy-tailed mixture"] - df4$atkinson[df4$series == "Lognormal"]
stopifnot(gap > 0)
shares <- function(x) iq_shares(x)$shares$income_share
note(gini_ln = iq_gini(inc_ln)$gini, gini_mx = iq_gini(inc_mx)$gini,
     ratio_05 = ratio(0.5), ratio_2 = ratio(2), widest_gap = epsilons[which.max(gap)],
     bottom_ln = shares(inc_ln)[1], bottom_mx = shares(inc_mx)[1],
     top1_ln = shares(inc_ln)[4], top1_mx = shares(inc_mx)[4],
     max_ln = atk(inc_ln, 2.5), max_mx = atk(inc_mx, 2.5))

# The true values, from the moments of the two distributions:
# E(x^k) = exp(k m + k^2 s^2 / 2) for a lognormal, and an average of two for the mixture
true_atk <- function(e, share, m, s) {
  moment <- function(k) sum(share * exp(k * m + k^2 * s^2 / 2))
  if (e == 1) return(1 - exp(sum(share * m)) / moment(1))
  1 - moment(1 - e)^(1 / (1 - e)) / moment(1)
}
true_ln <- function(e) true_atk(e, 1, 10.5, 0.75)
true_mx <- function(e) true_atk(e, c(0.85, 0.15), c(10.3, 11.8), c(0.55, 1.10))
stopifnot(abs(true_ln(2) - (1 - exp(-0.75^2))) < 1e-12)
# The mixture is the more unequal one at every aversion
every <- seq(0.05, 40, 0.05)
stopifnot(vapply(every, true_mx, 0) > vapply(every, true_ln, 0))

# The samples put the two in the wrong order when aversion is high, because the index
# then rests on a few very low incomes. How often does that happen in new samples?
note(reversal = uniroot(function(e) atk(inc_mx, e) - atk(inc_ln, e), c(2.5, 6))$root,
     ln_6 = atk(inc_ln, 6), mx_6 = atk(inc_mx, 6),
     true_ln_2 = true_ln(2), true_mx_2 = true_mx(2),
     true_ln_6 = true_ln(6), true_mx_6 = true_mx(6))
set.seed(20261228)
reversed <- replicate(1000, {
  a <- rlnorm(n4, meanlog = 10.5, sdlog = 0.75)
  b <- c(rlnorm(0.85 * n4, 10.3, 0.55), rlnorm(0.15 * n4, 11.8, 1.10))
  atk(b, 6) < atk(a, 6)
})
note(reversed_share = mean(reversed))

write.csv(data.frame(name = names(numbers), value = unname(numbers)),
          "paper/rj_submit/tables/numbers.csv", row.names = FALSE)
figures <- c("fig1_lorenz.pdf", "fig2_gini_ci.pdf", "fig3_decompose.pdf", "fig4_atkinson.pdf")
stopifnot(file.copy(file.path(fig_dir, figures), paper_figs, overwrite = TRUE))
print(round(numbers, 4))
