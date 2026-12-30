library(ggtree)
library(ggplot2)
stage <- commandArgs(TRUE)[1]
trees <- lapply(1:4, function(i) {
    set.seed(i)
    tr <- ape::rtree(4)
    tr$tip.label <- paste0(letters[i], tr$tip.label)
    d <- tidytree::full_join(by="node",fortify(tr),data.frame(node=6L,clade=paste0("Clade_",letters[i])))
    d$cohort <- if (i<=2) "A" else "B"
    d$treat <- if (i%%2) "T1" else "T2"
    d
})
p <- ggtree(do.call(rbind,trees)) +
    geom_cladelab(node=6L,label="X",barcolour="#007970",textcolour="#007970",barsize=1.3,offset.text=.04) +
    facet_grid(cohort ~ treat,scales="free") + scale_x_continuous(expand=expansion(mult=c(.04,.22))) +
    ggtitle(stage) + theme(plot.title=element_text(face="bold"),strip.text=element_text(size=11))
b <- ggplot_build(p)
print(b$data[[3]][,c("PANEL","x","y")])
print(b$data[[4]][,c("PANEL","y","yend")])
saveRDS(ggplotGrob(p),paste0(stage,".rds"))
if (stage=="After") {
    png("comparison.png",width=12,height=5,units="in",res=300,bg="white")
    grid::grid.newpage()
    for (i in 1:2) {
        grid::pushViewport(grid::viewport(x=(i-.5)/2,width=.49,height=.96))
        grid::grid.draw(readRDS(c("Before.rds","After.rds")[i]))
        grid::popViewport()
    }
    dev.off()
}
