Fixes #603.

## Multi-tree annotations

Trees in a faceted plot can reuse node IDs. This PR scopes clade bounds, highlights and strip labels to their tree and looks up tip parents within each panel. It supports `.id`, custom facet keys, and adding the facet after the annotation layer. It also preserves caller-scoped subset expressions.

## Review follow-up

- Inferred keys must keep parents with their nodes and retain enough roots for repeated node IDs. The four-tree regression compares each panel with its standalone tree.
- A shared expansion helper tracks matches by input row across user-data joins, clade preparation and strip labels. A valid row in another cohort cannot hide an invalid row with the same node ID.
- `geom_strip()` now reports a pair split across trees before creating a segment layer.
- Removed the unused `sp_nodes` arguments and an unreachable extension branch. Tests cover asymmetric extensions and partial keys matching multiple treatments.

## Reproduction

In the [review example](https://github.com/YuLab-SMU/ggtree/pull/727#issuecomment-8190766142), all four panels previously had a zero-height bar at y = 2.75. Each now spans y = 2 to 4 with the label centered at y = 3.

![Four trees before and after the grouping fix, 300 DPI](https://raw.githubusercontent.com/LuciferBioLab/ggtree/16d66af28fbd0861949de62367abf98b4265428e/pr727/comparison.png)

[Rendering script, coordinates and benchmark](https://github.com/LuciferBioLab/ggtree/tree/16d66af28fbd0861949de62367abf98b4265428e/pr727)

The benchmark checks equal bounds for 60 internal nodes on a seeded 3,000-tip tree. Across five iterations the median was 886 ms for individual offspring queries and 192 ms for the bulk helper. These measure the two bounds algorithms only. Both versions in the image already use bulk queries.

## Second review (f6cfe2d)

The annotation join now keeps unmatched rows through subset evaluation. Retained invalid nodes still raise an error. Missing facet values and the literal string `"NA"` get distinct keys in both single and composite groups.

![Subset and missing facet fixes, 300 DPI](https://raw.githubusercontent.com/LuciferBioLab/ggtree/dc1c678c519970662d785cedb2532332d0bca375/pr727/review2.png)

[Reproduction script](https://github.com/LuciferBioLab/ggtree/blob/dc1c678c519970662d785cedb2532332d0bca375/pr727/review2.R)

The targeted tests passed 168 assertions with tidytree 0.5.0. The full suite passed 759 assertions with tidytree 0.5.0.003. Both runs had zero failures, errors or skips and the existing `label.size` warning.

## Earlier tests (c9fb0f1)

R 4.5.2, ggplot2 4.0.5, tidytree 0.5.0 and treeio 1.34.0 on Ubuntu 24.04.

- Targeted clade, highlight, strip, tip-label and facet tests passed 152 assertions with no failures or skips.
- The full testthat suite passed 659 assertions with no failures or errors. It skipped 11 network tests requiring development APIs.
- With tidytree 0.5.0.003, the network and multi-tree files passed all 137 assertions (84 network and 53 multi-tree), with no warnings or skips.
- Both the targeted and full runs emitted one warning about `label.size` in `test-tiplab-direction.R:106`.
  The same warning and 11 skips occurred on ec7b360 (623 assertions passed, no failures or errors).
