@GuangchuangYu Thank you for the reproducible cases. I addressed the four points in [c9fb0f1](https://github.com/YuLab-SMU/ggtree/pull/727/commits/c9fb0f1d2b7d2cfc740a07ba3192b4637427e1b9).

1. **Grouping and bounds.** Candidate keys now check parent membership and root counts, including intermediate groups that still contain multiple trees. Your late-facet example selects `cohort` and `treat`. All four bars now span 2–4 and the label is at 3. The regression compares each panel against the corresponding standalone tree. [300 DPI comparison](https://raw.githubusercontent.com/LuciferBioLab/ggtree/16d66af28fbd0861949de62367abf98b4265428e/pr727/comparison.png)
2. **Unmatched rows.** The three paths share `.expand_tree_items()`. It tracks each original row, so the C2/node 8 request fails even if C1 also requests node 8 successfully. Tests cover function and data-frame input, highlights, strip labels and valid expansion to both treatments of one cohort.
3. **Disjoint taxa.** `geom_strip("a1", "b1", ...)` now raises “Requested taxa pair does not co-occur within any single tree.” before constructing a ggplot layer. The regression uses the two disjoint trees from your example.
4. **Cleanup.** Removed the unused `sp_nodes` arguments and unreachable numeric extension branch. A regression verifies both ends of an asymmetric extension after expansion.

The targeted clade, highlight, strip, facet and tip-label tests passed 152 assertions with no skips. One warning concerned `label.size` in the tip-label orientation test.

The full suite passed 659 assertions (623 on ec7b360). Both versions had the same warning and 11 network skips. I reran the network and multi-tree files with tidytree 0.5.0.003 and all 137 assertions passed without warnings or skips.

[Reproduction, benchmark and current verification results](https://github.com/LuciferBioLab/ggtree/blob/pr-assets/issue-685-603/pr727/PR-body.md)
