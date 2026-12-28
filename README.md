# Verification & Benchmark Suite for `YuLab-SMU/ggtree#685` & `YuLab-SMU/ggtree#603`

## 1. Issues & Root-Cause Audit

### 1.1 `ggtree#685` — `facet_widths()` broken on `ggplot2 >= 3.5 / 4.0` + multi-layer `add_panel()` duplicate factor crash

In [`R/facet-utilities.R`](../../R/facet-utilities.R), the previous `facet_widths()` implementation hardcoded `grep('panel-1-', gt$layout$name)`:

```r
## BEFORE (v4.5.2.009 — R/facet-utilities.R)
facet_widths <- function(p, widths) {
    if (!is.null(names(widths))) {
        .panel <- panel_col_levels(p)
        w <- rep(1, length=length(.panel))
        names(w) <- .panel
        w[names(widths)] <- widths
        widths <- w
    }
    gt <- ggplot_gtable(ggplot_build(p))
    j <- gt$layout$l[grep('panel-1-', gt$layout$name)]
    gt$widths[j] <- gt$widths[j] * widths
    ...
}
```

Four distinct defects affected the faceting utilities:
1. **`ggplot2 4.0+` `gtable` naming order (`panel-{col}-{row}`)**: `grep('panel-1-', ...)` only matched column 1 (`panel-1-1`), causing `Warning: number of items to replace is not a multiple of replacement length` and leaving columns `2..K` unscaled at `1.0`.
2. **Multi-row $\times$ multi-column `facet_grid` / `facet_wrap` duplication**: Without `sort(unique(...))` on `gt$layout$l`, an $R \times C$ facet grid returns $R \cdot C$ panel entries instead of $C$ column indices.
3. **Non-factor facet columns (`character` `.id`), `facet_wrap()`, and unknown panel names**: `panel_col_levels(p)` returned `NULL` on character columns and ignored `p$facet$params$facets`; `w[names(widths)] <- widths` appended out-of-bounds slots on unknown names; and `facet_labeller()` overwrote vertical `align = "x"` `facet_plot()` stacks into horizontal `free_x` columns.
4. **Duplicate factor levels on multi-layer `geom_facet()` panels (R >= 4.3)**: `add_panel()` and `.add_panel_to_data()` executed `levels(df$.panel) %<>% c(., panel)` without `unique()`, crashing with `Error in levels<-: factor level [k] is duplicated` whenever two geoms targeted the same annotation panel (e.g., `geom_segment` + `geom_point`).

### 1.2 `ggtree#603` — `geom_cladelab()` & `geom_hilight()` 100% CPU infinite loop and cross-tree Cartesian join on faceted `multiPhylo` / `treedataList`

In [`R/method-ggplot-add.R`](../../R/method-ggplot-add.R), `ggplot_add.cladelab()`, `ggplot_add.cladelabel()`, and `ggplot_add.hilight()` passed the unpartitioned `plot$data` (containing multiple trees stacked via `.id`, each numbered `1..N` with its own root `parent == node`) directly into `build_cladelabel_df()` / `build_cladeids_df2()` $\to$ `tidytree:::offspring.tbl_tree()`:
1. **100% CPU infinite loop**: Overlapping node IDs across trees created directed cycles and multiple self-loop roots (`length(rn) > 1`), trapping `offspring.tbl_tree()` in a non-terminating loop.
2. **Cross-tree Cartesian product**: `merge(textdata, object$data, by.x = "node", by.y = ...)` joined solely on integer `"node"`, creating $M \times M$ duplicate ghost labels across facets whenever two trees annotated the same integer node ID (e.g., `node = 10` in two 8-tip trees).
3. **$O(K \cdot N)$ repeated tree scans**: `build_cladelabel_df()` and `build_cladebar_df()` walked the tree $2K$ times via `.offspring.tbl_tree()` instead of sharing a single $O(N)$ `tidytree::offspring_bulk()` post-order pass.

---

## 2. Unified Fix & Algorithmic Optimization

- **`facet_widths()` & `facet_labeller()` (`R/facet-utilities.R`)**:
  - Computes `panel_cols <- sort(unique(gt$layout$l[grepl("^panel-", gt$layout$name)]))` across arbitrary `ggplot2` versions and 1D/2D `facet_grid` or `facet_wrap` layouts.
  - Resolves ordered column names from `gb$layout$layout` / `panel_col_levels()`, detects ambiguous multi-row `facet_wrap` column sharing cleanly, warns on unknown names without growing `w`, deduplicates `.panel` factor levels in `add_panel()`, and preserves both `align = "x"` vertical shared-x facets and unmapped row/column strips in 2D `facet_grid()` inside `facet_labeller()`.
- **Generalized Multi-Tree Partitioning & $O(N + K)$ Direct-LUT Vectorized Bounds (`R/ggplot-add-utilities.R`, `R/method-ggplot-add.R`)**:
  - `.detect_tree_group_cols()` generalizes multi-tree detection beyond `.id` to arbitrary custom or composite 2D facet columns (`cohort`, `gene + method`), even when annotation layers are added *before* `facet_wrap()` / `facet_grid()`.
  - Unifies `geom_cladelab()`, `geom_cladelabel()`, `geom_hilight()`, `geom_striplab()`, and `geom_strip()` with quosure-safe `aes(subset = ...)` evaluation, order-preserving `.merge_clade_userdata()`, 1-to-1 row-ID attribute binding, and single-pass `tidytree::offspring_bulk()` + direct integer lookup table (`.compute_clade_bounds_bulk()`), cutting 3,000-tip $\times$ 60-clade geometry construction from `1,881.0 ms` down to **`24.0 ms` (`78.4x` faster)**.

---

## 3. Quantitative Before vs. After Benchmark Matrix

| Scenario | Before (`v4.5.2.009`) | After Fix (`#685` + `#603` Pass-2) |
|---|---|---|
| 1. `ggtree#685` `facet_widths(p, c(Tree=1.4, Richness=2.6, Mass=0.8))` on `ggplot2 4.0+` | `WARN: replacement length mismatch`; widths remain `1.4 : 1 : 1` | `0` warnings; exact physical widths `1.4 : 2.6 : 0.8` |
| 2. `ggtree#685` `facet_widths()` on $2 \times 3$ multi-row `facet_grid(am ~ cyl)` | `WARN`; only column 1 scaled, columns 2–3 ignored | `0` warnings; exact `1 : 2 : 3` column widths across all rows |
| 3. `ggtree#685` `facet_widths()` with named character `facet_wrap(~.id)` | Broken (`panel_col_levels()` returns `NULL` on character column & `facet_wrap`) | `0` warnings; resolves character & `facet_wrap` column names & rejects ambiguous multi-row wrap names |
| 4. `ggtree#685` `facet_labeller()` on `align = "x"` & 2D `facet_grid(rows ~ cols)` | Flattens `align = "x"` rows into cols & wipes unmapped 2D row strips to `NA` | Preserves vertical `align = "x"` (`free_y`) AND keeps all unmapped 2D row/col strips intact |
| 5. Multi-layer `geom_facet()` targeting same panel (R >= 4.3) + `tiplab_add_from()` across multi-tree panels | `Error in levels<-: factor level [k] is duplicated`; tip labels flipped backwards onto branches | Deduplicates `.panel` levels cleanly; scopes `parent -> node` lookup per `(PANEL, node)` |
| 6. `ggtree#603` `geom_cladelab()` / `geom_hilight()` / `geom_striplab()` on `treedataList` & custom non-`.id` columns | **100% CPU infinite loop** (`timeout exit=124`) + 9-row Cartesian ghost labels + `subset` scoping crash | Zero hangs across `.id` and arbitrary custom/2D facet columns; quosure-safe `subset`; order-preserving join |
| 7. Clade & bar geometry runtime (`3,000` tips, $K = 60$ clades) | `1,881.0 ms` ($2K$ per-node `.offspring.tbl_tree` scans + `mapply`/`rbind`) | **`24.0 ms`** (single-pass `offspring_bulk` + direct integer LUT vectorized bounds: **78.4x faster**) |

---

## 4. Visual Before vs. After Comparisons

### Figure 1 — `ggtree#685`: `facet_widths()` on Real Avian Phylogeny (`ape::bird.orders`)
![ggtree#685 facet_widths Before vs After](ggtree685-facet-widths-before-after.png)

### Figure 2 — `ggtree#603`: Multi-Tree Faceted `geom_cladelab()` & `geom_hilight()` (`treedataList`)
![ggtree#603 multi-tree cladelab Before vs After](ggtree603-multitree-cladelab-before-after.png)

---

## 5. Reproducing from Repository Root

```bash
Rscript .dev/issue-685-603/verify-ggtree-685-603.R
```
