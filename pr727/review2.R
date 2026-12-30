library(ggtree)
library(ggplot2)
library(grid)
stage <- commandArgs(TRUE)[1]
set.seed(0)
trs <- structure(list(A=ape::rtree(5), B=ape::rtree(3)), class="treedataList")
ann <- data.frame(node=c(7L,999L),clade=c("good","junk"))
a <- fortify(ape::rtree(4))
b <- fortify(ape::rtree(4))
a$cohort <- "C1"
b$cohort <- NA_character_
render <- function(expr) tryCatch(ggplotGrob(expr + scale_x_continuous(expand=expansion(mult=c(.04,.35))) +
    theme(strip.text=element_text(size=11))), error=function(e) {
        msg <- conditionMessage(e)
        message(msg)
        textGrob(paste(strwrap(msg,40),collapse="\n"),gp=gpar(col="#943421",fontsize=12))
    })
plots <- list(
    render(ggtree(trs) + facet_wrap(~.id,scales="free") +
           geom_cladelab(data=ann,mapping=aes(node=node,label=clade,subset=node!=999L),
                         barcolour="#007970",textcolour="#007970",offset.text=.05)),
    render(ggtree(rbind(a,b)) + geom_cladelab(node=6,label="x",barcolour="#007970",
           textcolour="#007970",offset.text=.05) + facet_wrap(~cohort,scales="free"))
)
saveRDS(plots,paste0(stage,"-review2.rds"))
if(stage=="After") {
    png("review2.png",width=11,height=6,res=300,units="in",bg="white")
    grid.newpage()
    for(i in 1:2) {
        name <- c("Before","After")[i]
        x <- (i-.5)/2
        grid.text(name,x,.96,gp=gpar(fontface="bold",fontsize=15))
        plots <- readRDS(paste0(name,"-review2.rds"))
        for(j in 1:2) {
            y <- c(.68,.23)[j]
            grid.text(c("A   Filter out node 999","B   Missing cohort")[j],x,y+.175,
                      gp=gpar(fontface="bold",fontsize=11))
            pushViewport(viewport(x=x,y=y-.03,width=.46,height=.33))
            grid.draw(plots[[j]])
            popViewport()
        }
    }
    dev.off()
}
