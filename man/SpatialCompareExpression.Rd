\name{SpatialCompareExpression}
\alias{SpatialCompareExpression}
\title{比较空间转录组分区中的基因表达并进行可视化}
\usage{
SpatialCompareExpression(
  seurat_obj,
  feature,
  group.by,
  split.by = NULL,
  min.spots = 20,
  in.tissue.only = TRUE,
  test.method = "wilcox.test",
  p.adjust.method = "BH",
  label.type = "signif",
  colors = c("blue", "red"),
  ...
)
}
\arguments{
\item{seurat_obj}{一个包含空间图像的 Seurat 对象。}

\item{feature}{要绘制的特征，例如基因名。}

\item{group.by}{用于定义空间分区或区域的 metadata 列名。}

\item{split.by}{可选，用于在每个空间分区内进行比较的 metadata 列名。该变量必须只包含两个水平。}

\item{min.spots}{每个分组保留的最小 spot 数。默认为 20。}

\item{in.tissue.only}{是否仅保留 \code{in_tissue} 为 TRUE/1 的 spot。默认为 TRUE。}

\item{test.method}{统计检验方法，\code{"wilcox.test"} 或 \code{"t.test"}。}

\item{p.adjust.method}{p 值校正方法。如果为 NULL，则不进行校正。默认为 \code{"BH"}。}

\item{label.type}{标签显示类型，\code{"signif"} 或 \code{"p.value"}。}

\item{colors}{当提供 \code{split.by} 时用于条件着色的颜色向量，默认为 \code{c("blue", "red")}。}

\item{...}{其他传递给 \code{ggpubr::ggboxplot} 或 \code{ggpubr::ggviolin} 的参数。}
}
\value{
返回一个 ggplot 对象。
}
\description{
该函数面向带有空间图像的 Seurat 对象，比较某个特征在不同空间分区中的表达。
如果提供 \code{split.by}，则会在每个空间分区内比较两个条件并返回分面箱线图；
如果不提供 \code{split.by}，则会执行 "one-vs-rest" 检验并返回带显著性标注的小提琴图。
}
