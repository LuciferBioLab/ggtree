# Run from each checkout with that branch installed. The baseline is
# the reviewed PR snapshot 17eb356, which requires ggplotify.
library(ggplot2)
library(ggtree)
check_installed <- rlang::check_installed
old <- new.env()
source(textConnection(system("git show 17eb356:R/facet-utilities.R", intern=TRUE)), local=old)
mode <- match.arg(commandArgs(TRUE)[1], c("728", "facets"))
d <- data.frame(g=rep(c("A","B","C"), each=3), x=1:9, y=1:9)
p <- ggplot(d,aes(x,y)) + geom_point(colour="#086e76",size=2.5) +
    theme_bw(base_size=13) + theme(panel.grid.minor=element_blank())
if (mode=="728") {
    p <- p + facet_grid(~factor(g,levels=c("C","A","B")))
    w <- c(C=3,A=1,B=2)
    plots <- list(old$facet_widths(p,w), facet_widths(p,w))
    title <- "Requested widths for C, A, B = 3 : 1 : 2"
} else {
    p <- p + facet_wrap(~g, nrow=1, dir="tr", strip.position="bottom")
    plots <- list(old$facet_labeller(p,c(A="Column A")),facet_labeller(p,c(A="Column A")))
    title <- "Rename A and retain reverse order and bottom strips"
}
file <- paste0(mode,"-comparison.png")
png(file,width=10,height=6,units="in",res=300)
grid::grid.newpage()
grid::pushViewport(grid::viewport(layout=grid::grid.layout(2,1)))
for(i in 1:2) print(plots[[i]] + ggtitle(paste(c("Before","After")[i],title,sep="  |  ")),
                     vp=grid::viewport(layout.pos.row=i))
dev.off()
info <- attr(png::readPNG(file,info=TRUE),"info")
stopifnot(all(abs(info$dpi-300)<0.01))
