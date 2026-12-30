library(ggtree)
library(ggplot2)
set.seed(727)
d <- fortify(ape::rtree(3000))
ids <- sample(3001:5999,60)
reference <- function() {
    t(vapply(ids, function(node) {
        sub <- tidytree::offspring(d, node, self_include=TRUE)
        c(range(sub$x),range(sub$y),min(sub$branch))
    },numeric(5)))
}
bulk <- function() {
    b <- ggtree:::.compute_clade_bounds_bulk(d,ids)
    cbind(b$xmin,b$xmax,b$ymin,b$ymax,b$bmin)
}
stopifnot(isTRUE(all.equal(reference(),bulk())))
res <- bench::mark(reference(),bulk(), iterations=5, memory=FALSE, filter_gc=FALSE)
print(res[,c("expression","median","n_itr")])
sessionInfo()
