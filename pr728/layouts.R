library(ggplot2)
library(ggtree)
set.seed(728)
tr <- ape::rtree(12)
d <- data.frame(id=tr$tip.label,score=seq_len(12))
for (layout in c("rectangular","slanted","circular","fan","unrooted","spiral")) {
    tryCatch({
        p <- ggtree(tr, layout=layout) + geom_tippoint() +
            geom_facet(panel="Score",data=d,geom=geom_point,mapping=aes(x=score))
        q <- facet_labeller(p,c(Tree="Phylogeny",Score="Value"))
        stopifnot(identical(ggplot_build(p)$layout$layout,ggplot_build(q)$layout$layout))
        invisible(ggplotGrob(q))
        invisible(ggplotGrob(facet_widths(q,c(Score=2))))
        cat(layout, "OK\n")
    },error=function(e)cat(layout,conditionMessage(e),"\n"))
}
