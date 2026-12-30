Run the scripts from a checkout of LuciferBioLab/ggtree at 5170976 with the same version of ggtree installed. Keep the asset checkout alongside it as ggtree-728-assets. The render script reads the baseline via git show at 17eb356. The heatmap script reads the pre-PR implementation at 5c2dc73.

```sh
mkdir -p ../pr728-results
Rscript ../ggtree-728-assets/pr728/render.R
Rscript ../ggtree-728-assets/pr728/layouts.R
Rscript ../ggtree-728-assets/pr728/benchmark.R
Rscript ../ggtree-728-assets/pr728/heatmap.R
```

The join benchmark compares against base merge after checking equality with ties sorted. The heatmap benchmark checks tile geometry and fill before timing plot construction. Memory profiling was unavailable for this heatmap run. The ten heatmap iterations include garbage collection. Timings depend on machine load and other tests ran concurrently.
