library(ggplot2)
check_installed <- rlang::check_installed
old <- new.env()
source(textConnection(system("git show 17eb356:R/facet-utilities.R", intern=TRUE)),local=old)
source("R/facet-utilities.R")
p <- ggplot(mtcars, aes(wt, mpg)) + geom_point(colour="#087e83",size=2) +
    facet_grid(~factor(cyl, levels=c(8,4,6))) + theme_bw(base_size=12)
q <- ggplot(mtcars, aes(wt, mpg)) + geom_point(colour="#345682",size=2) +
    facet_wrap(~cyl, nrow=1, strip.position="bottom", dir="tr") + theme_bw(base_size=12)
png("../pr728-results/comparison.png",width=10,height=10,units="in",res=300)
grid::grid.newpage()
grid::pushViewport(grid::viewport(layout=grid::grid.layout(4,1)))
plots <- list(old$facet_widths(p,c("8"=3)),facet_widths(p,c("8"=3)),
              old$facet_labeller(q,c("8"="Eight")),facet_labeller(q,c("8"="Eight")))
for(i in 1:4) print(plots[[i]] + ggtitle(c("Before  |  Width multiplier for 8 = 3","After  |  Width multiplier for 8 = 3","Before  |  Rename 8, preserve bottom strips and reverse order","After  |  Rename 8, preserve bottom strips and reverse order")[i]),vp=grid::viewport(layout.pos.row=i))
dev.off()
