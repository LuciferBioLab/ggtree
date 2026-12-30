@GuangchuangYu Thank you for checking the first four fixes and catching these regressions. I reproduced both errors on c9fb0f1 and fixed them in [f6cfe2d](https://github.com/YuLab-SMU/ggtree/pull/727/commits/f6cfe2d70616e2675c761fc786fdb29ecec23849).

**A. Subset before validation.** The annotation join retains unmatched rows until the subset has been evaluated. This keeps joined tree columns and caller variables available. The clade and highlight tests check that filtering out node 999 succeeds, that only tree A receives the annotation, and that retaining node 999 still raises an error. They also cover an empty subset.

**B. Missing facet values.** Single and composite keys now encode each value with its length, keeping missing values distinct from the literal string `"NA"`. The regression compares both panels with their standalone trees and checks that missing and literal values receive the correct labels in a two-dimensional facet.

[300 DPI comparison with the original errors](https://raw.githubusercontent.com/LuciferBioLab/ggtree/dc1c678c519970662d785cedb2532332d0bca375/pr727/review2.png) · [Reproduction script](https://github.com/LuciferBioLab/ggtree/blob/dc1c678c519970662d785cedb2532332d0bca375/pr727/review2.R)

The targeted run passed 168 assertions with tidytree 0.5.0. The full testthat suite passed 759 assertions with tidytree 0.5.0.003. Both runs had zero failures, errors or skips and the same existing `label.size` warning from test-tiplab-direction.R:106.
