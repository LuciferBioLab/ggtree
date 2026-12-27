#!/usr/bin/env Rscript
args <- commandArgs(trailingOnly = TRUE)
if (length(args) < 3) {
  stop("Usage: ggtree_capture_snapshot.R <phase: before|after> <out_rds> <img_prefix>")
}
phase      <- args[1]
out_rds    <- args[2]
img_prefix <- args[3]

suppressPackageStartupMessages({
  library(ggplot2)
  library(ape)
  library(grid)
  library(bench)
  pkgload::load_all("/home/antigravity/ggtree", quiet = TRUE)
})

## ---------------------------------------------------------------------------
## 1. Performance & Memory Benchmarks FIRST (before ggsave loads systemfonts threads!)
## ---------------------------------------------------------------------------
bench_one <- function(fn, iters = 3L) {
  gc(FALSE)
  bm <- tryCatch(
    bench::mark(fn(), iterations = iters, check = FALSE, memory = TRUE),
    error = function(e) bench::mark(fn(), iterations = iters, check = FALSE, memory = FALSE)
  )
  data.frame(
    median_ms = as.numeric(bm$median) * 1000,
    mem_bytes = if ("mem_alloc" %in% names(bm)) as.numeric(bm$mem_alloc) else NA_real_,
    stringsAsFactors = FALSE
  )
}

set.seed(2026)
make_facet_bench <- function(n_tips, k_traits = 40L) {
  tr <- rtree(n_tips)
  p <- ggtree(tr)
  p <- ggtree:::add_panel(p, "Trait", align = "y")
  ann <- data.frame(
    id = rep(tr$tip.label, each = k_traits),
    trait = rep(paste0("T", seq_len(k_traits)), times = n_tips),
    val = rnorm(n_tips * k_traits),
    stringsAsFactors = FALSE
  )
  list(p = p, ann = ann, tr = tr)
}

fb_500  <- make_facet_bench(500,  40L)
fb_2000 <- make_facet_bench(2000, 40L)
fb_5000 <- make_facet_bench(5000, 40L)

bm_join <- rbind(
  cbind(bench = "facet_join_op", tips = 500L,  rows = 20000L,  bench_one(function() fb_500$p  %+>% fb_500$ann,  4L)),
  cbind(bench = "facet_join_op", tips = 2000L, rows = 80000L,  bench_one(function() fb_2000$p %+>% fb_2000$ann, 3L)),
  cbind(bench = "facet_join_op", tips = 5000L, rows = 200000L, bench_one(function() fb_5000$p %+>% fb_5000$ann, 2L))
)

make_hm_mat <- function(tr, m_cols = 40L) {
  m <- matrix(rnorm(length(tr$tip.label) * m_cols), nrow = length(tr$tip.label), ncol = m_cols)
  rownames(m) <- tr$tip.label
  colnames(m) <- paste0("C", seq_len(m_cols))
  m
}
hm_500  <- list(p = ggtree(fb_500$tr),  m = make_hm_mat(fb_500$tr,  40L))
hm_2000 <- list(p = ggtree(fb_2000$tr), m = make_hm_mat(fb_2000$tr, 40L))
hm_5000 <- list(p = ggtree(fb_5000$tr), m = make_hm_mat(fb_5000$tr, 40L))

bm_gheatmap <- rbind(
  cbind(bench = "gheatmap_build", tips = 500L,  cells = 20000L,  bench_one(function() suppressMessages(gheatmap(hm_500$p,  hm_500$m)),  3L)),
  cbind(bench = "gheatmap_build", tips = 2000L, cells = 80000L,  bench_one(function() suppressMessages(gheatmap(hm_2000$p, hm_2000$m)), 2L)),
  cbind(bench = "gheatmap_build", tips = 5000L, cells = 200000L, bench_one(function() suppressMessages(gheatmap(hm_5000$p, hm_5000$m)), 2L))
)

## Helper: measure actual physical panel column widths (mm) inside a rendered PDF device
measure_panel_widths_mm <- function(p, w_in = 9, h_in = 5) {
  tf <- tempfile(fileext = ".pdf")
  grDevices::pdf(tf, width = w_in, height = h_in)
  on.exit({ grDevices::dev.off(); unlink(tf) }, add = TRUE)
  grid.newpage()
  grid.draw(ggplotGrob(p))
  grid.force()
  vp <- grid.ls(viewports = TRUE, grobs = FALSE, print = FALSE)
  p_idx <- which(grepl("^panel-[0-9]+-[0-9]+\\.", vp$name))
  res <- lapply(p_idx, function(k) {
    downViewport(vpPath(sub("^ROOT::", "", vp$vpPath[k]), vp$name[k]))
    w <- convertWidth(unit(1, "npc"), "mm", valueOnly = TRUE)
    h <- convertHeight(unit(1, "npc"), "mm", valueOnly = TRUE)
    upViewport(0)
    data.frame(name = vp$name[k], w_mm = w, h_mm = h, stringsAsFactors = FALSE)
  })
  out <- do.call(rbind, res)
  out <- out[!duplicated(out$name), , drop = FALSE]
  ## Order left-to-right by panel column index
  col_num <- as.integer(sub("^panel-([0-9]+)-.*$", "\\1", out$name))
  out[order(col_num), , drop = FALSE]
}

## ---------------------------------------------------------------------------
## 2. Scenario G1: Exact Issue #685 Reprex (3-panel facet_widths named & unnamed)
## ---------------------------------------------------------------------------
set.seed(123)
tr30 <- rtree(24)
p_base <- ggtree(tr30, branch.length = "none") +
  geom_tiplab(size = 2.8) +
  theme(legend.position = "bottom")

a <- runif(24, 0.15, 0.85)
df_bar <- rbind(
  data.frame(id = tr30$tip.label, group = "Clade_Prop_A", value = a),
  data.frame(id = tr30$tip.label, group = "Clade_Prop_B", value = 1 - a)
)
df_dot <- data.frame(
  id = tr30$tip.label,
  log2FC = rnorm(24, mean = 0, sd = 1.4)
)

p_multi <- p_base +
  geom_facet(panel = "Composition", data = df_bar, geom = geom_col,
             mapping = aes(x = value, fill = group), orientation = "y", width = 0.78) +
  geom_facet(panel = "Log2FC", data = df_dot, geom = geom_point,
             mapping = aes(x = log2FC), colour = "#0F766E", size = 2.1) +
  scale_fill_manual(values = c("Clade_Prop_A" = "#2563EB", "Clade_Prop_B" = "#F59E0B")) +
  xlim_tree(9.5) +
  theme_bw(base_size = 9.5) +
  theme(legend.position = "bottom", panel.grid.minor = element_blank())

w_warns <- character()
p_g1 <- withCallingHandlers(
  facet_widths(p_multi, widths = c(Tree = 1.0, Composition = 2.4, Log2FC = 0.9)),
  warning = function(w) {
    msg <- conditionMessage(w)
    if (grepl("multiple of replacement length", msg)) {
      w_warns <<- c(w_warns, msg)
    }
    invokeRestart("muffleWarning")
  }
)
g1_path <- paste0(img_prefix, "_g1_issue685.png")
suppressWarnings(ggsave(g1_path, p_g1, width = 9.5, height = 5.4, dpi = 240, bg = "white"))

g1_phys <- suppressWarnings(measure_panel_widths_mm(p_g1, w_in = 9.5, h_in = 5.4))
g1_ratios <- g1_phys$w_mm / g1_phys$w_mm[1]

## ---------------------------------------------------------------------------
## 3. Scenario G2: %+>% NA Tip-ID Cartesian Internal-Node Explosion Bug
## ---------------------------------------------------------------------------
set.seed(7)
tr16 <- rtree(16)
p16 <- ggtree(tr16) + geom_tiplab(size = 3.0) + xlim_tree(3.3)
df_na_meta <- rbind(
  data.frame(sample_id = tr16$tip.label, score = seq(1.5, 4.5, length.out = 16)),
  data.frame(sample_id = c(NA_character_, NA_character_), score = c(6.5, 7.2))
)
joined_g2 <- ggtree:::add_panel(ggtree(tr16) + xlim_tree(3.3), "Trait_Score") %+>% df_na_meta
n_phantom_internal <- sum(!joined_g2$isTip)

p_g2 <- p16 +
  geom_facet(panel = "Trait_Score", data = df_na_meta, geom = geom_col,
             mapping = aes(x = score), orientation = "y",
             fill = "#0D9488", width = 0.55, alpha = 0.85) +
  theme_bw(base_size = 9.5) +
  theme(panel.grid.minor = element_blank())
g2_path <- paste0(img_prefix, "_g2_na_internal_explosion.png")
suppressWarnings(ggsave(g2_path, p_g2, width = 8.4, height = 4.5, dpi = 240, bg = "white"))

standalone_ok <- tryCatch({
  r <- ggtree(tr16) %+>% data.frame(id = tr16$tip.label[1:5], v = 1:5)
  nrow(r) == 5L
}, error = function(e) FALSE)

## ---------------------------------------------------------------------------
## 4. Scenario G3: align = "x" + facet_labeller() + facet_data()
## ---------------------------------------------------------------------------
set.seed(19)
tr_time <- rtree(18)
p_time <- ggtree(tr_time) + theme_tree2()
max_x <- max(p_time$data$x, na.rm = TRUE)
df_rate <- data.frame(
  time_x = seq(0, max_x, length.out = 40),
  rate = 0.8 + 0.5 * sin(seq(0, 3 * pi, length.out = 40))
)
p_alignx <- p_time +
  geom_facet(panel = "Rate", data = df_rate, geom = geom_line,
             mapping = aes(x = time_x, y = rate), align = "x",
             colour = "#2563EB", linewidth = 0.9)
p_g3 <- facet_labeller(p_alignx, c(Tree = "Phylogeny (Shared Time Axis)", Rate = "Diversification Rate"))
g3_path <- paste0(img_prefix, "_g3_alignx_labeller.png")
suppressWarnings(ggsave(g3_path, p_g3, width = 8.4, height = 4.6, dpi = 240, bg = "white"))

b_g3 <- suppressWarnings(ggplot_build(p_g3))
g3_kept_rows <- identical(as.integer(b_g3$layout$layout$ROW), c(1L, 2L)) &&
                identical(as.integer(b_g3$layout$layout$COL), c(1L, 1L))

fdata_ok <- tryCatch({
  fd <- facet_data(p_alignx, "Rate")
  is.data.frame(fd) && nrow(fd) == 40L
}, error = function(e) FALSE)

snap <- list(
  phase = phase,
  renders = list(g1 = g1_path, g2 = g2_path, g3 = g3_path),
  geometry = list(
    g1_warns = w_warns,
    g1_ratios = g1_ratios,
    n_phantom_internal = n_phantom_internal,
    standalone_ok = standalone_ok,
    g3_kept_rows = g3_kept_rows,
    fdata_ok = fdata_ok
  ),
  benchmarks = list(
    join = bm_join,
    gheatmap = bm_gheatmap
  )
)
saveRDS(snap, out_rds)

cat(sprintf("=== [ggtree %s] Snapshot saved to %s ===\n", phase, out_rds))
cat("G1 (#685) panel width ratios (target 1.00, 2.40, 0.90):", paste(round(g1_ratios, 3), collapse = ", "),
    "| replacement warnings:", length(w_warns), "\n")
cat("G2 (%+>% NA IDs) phantom internal-node rows (target 0):", n_phantom_internal,
    "| standalone %+>% ok:", standalone_ok, "\n")
cat("G3 (align='x' + facet_labeller) kept vertical rows?:", g3_kept_rows,
    "| facet_data() single-col ok?:", fdata_ok, "\n")
print(bm_join)
print(bm_gheatmap)
