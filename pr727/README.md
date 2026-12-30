# PR 727 review checks

Run the commands from this directory using R 4.5.2 with dependencies in a shared library. Install ggtree at ec7b360 and at the reviewed fix in separate libraries. In a shell with BEFORE_LIB and AFTER_LIB set to those directories, run

```sh
R_LIBS="$BEFORE_LIB:$R_LIBS" Rscript compare.R Before
R_LIBS="$AFTER_LIB:$R_LIBS" Rscript compare.R After
R_LIBS="$AFTER_LIB:$R_LIBS" Rscript benchmark.R
```

The first two commands render the same four seeded trees with a sparse clade annotation and a late two-dimensional facet. The second combines both plots into comparison.png at 300 DPI. The coordinates in plots.log come from ggplot_build().

The benchmark checks equality of x, y and branch bounds before timing five iterations. It compares individual tidytree::offspring() calls with the PR's bulk helper on one 3,000-tip tree and 60 internal nodes. It measures the bounds calculation only. Both review revisions already include the bulk helper. Absolute times depend on machine load and tree shape. See bench.log for the measured medians and package versions.

## Second review

For the subset and missing-facet regressions, use c9fb0f1 as BEFORE_LIB and the subsequent correction as AFTER_LIB. The left column displays the actual errors caught while building the plots. The right column renders the corrected plots.

```sh
R_LIBS="$BEFORE_LIB:$R_LIBS" Rscript review2.R Before
R_LIBS="$AFTER_LIB:$R_LIBS" Rscript review2.R After
```
