
<!-- README.md is generated from README.Rmd. Please edit that file -->

# seuratTools

<!-- badges: start -->

<!-- badges: end -->

`seuratTools` 是一个面向 Seurat 对象的轻量级统计可视化扩展包，重点放在：

- 单个分组与其余分组的 pooled expression comparison
- 两个条件在多个细胞群之间的表达差异比较
- 空间转录组 spot / region 的表达比较

## Installation

You can install the development version of seuratTools from
[GitHub](https://github.com/) with:

``` r
# install.packages("devtools")
devtools::install_github("hjames1/seuratTools")
```

## Core functions

- `VlnPlot_pooled_test()`: 对每个分组执行 one-vs-rest 检验，并将显著性直接标在 Seurat 小提琴图上。
- `PlotCompareExpression()`: 在多个细胞群中比较两个条件下的表达差异，返回带统计标注的分面箱线图。
- `SpatialCompareExpression()`: 面向带空间图像的 Seurat 对象，比较空间分区或 spot group 的表达差异。

## Example

This is a basic example which shows you how to solve a common problem:

``` r
# 载入你的包和数据
library(Seurat)
#> Loading required package: SeuratObject
#> Loading required package: sp
#> 
#> Attaching package: 'SeuratObject'
#> The following objects are masked from 'package:base':
#> 
#>     intersect, t
```

``` r
library(seuratTools)
data(pbmc1k) 
pbmc1k <- SCTransform(pbmc1k, verbose = FALSE)
#> Warning: The `slot` argument of `GetAssayData()` is deprecated as of SeuratObject 5.0.0.
#> ℹ Please use the `layer` argument instead.
#> ℹ The deprecated feature was likely used in the Seurat package.
#>   Please report the issue at <https://github.com/satijalab/seurat/issues>.
#> This warning is displayed once every 8 hours.
#> Call `lifecycle::last_lifecycle_warnings()` to see where this warning was
#> generated.
#> Warning: The `slot` argument of `SetAssayData()` is deprecated as of SeuratObject 5.0.0.
#> ℹ Please use the `layer` argument instead.
#> ℹ The deprecated feature was likely used in the Seurat package.
#>   Please report the issue at <https://github.com/satijalab/seurat/issues>.
#> This warning is displayed once every 8 hours.
#> Call `lifecycle::last_lifecycle_warnings()` to see where this warning was
#> generated.
```

``` r
# 场景1 (默认行为): 校正P值，显示星号
VlnPlot_pooled_test(pbmc1k, "MS4A1", "seurat_annotations", p.adjust.method = "fdr", label.type = "signif")
#> Warning: The `slot` argument of `FetchData()` is deprecated as of SeuratObject 5.0.0.
#> ℹ Please use the `layer` argument instead.
#> ℹ The deprecated feature was likely used in the Seurat package.
#>   Please report the issue at <https://github.com/satijalab/seurat/issues>.
#> This warning is displayed once every 8 hours.
#> Call `lifecycle::last_lifecycle_warnings()` to see where this warning was
#> generated.
#> Warning: `PackageCheck()` was deprecated in SeuratObject 5.0.0.
#> ℹ Please use `rlang::check_installed()` instead.
#> ℹ The deprecated feature was likely used in the Seurat package.
#>   Please report the issue at <https://github.com/satijalab/seurat/issues>.
#> This warning is displayed once every 8 hours.
#> Call `lifecycle::last_lifecycle_warnings()` to see where this warning was
#> generated.
```

<img src="man/figures/README-example-1.png" width="100%" />

``` r

# 场景2: 校正P值，显示数值
VlnPlot_pooled_test(pbmc1k, "MS4A1", "seurat_annotations", p.adjust.method = "fdr", label.type = "p.value")
```

<img src="man/figures/README-example-2.png" width="100%" />

``` r

# 场景3: 不校正，直接用原始P值显示星号
VlnPlot_pooled_test(pbmc1k, "MS4A1", "seurat_annotations", p.adjust.method = NULL, label.type = "signif")
```

<img src="man/figures/README-example-3.png" width="100%" />

``` r

# 场景4: 不校正，直接用原始P值显示数值
VlnPlot_pooled_test(pbmc1k, "MS4A1", "seurat_annotations", p.adjust.method = NULL, label.type = "p.value")
```

<img src="man/figures/README-example-4.png" width="100%" />

``` r

# 加载IFNB数据
data("ifnb1k")
ifnb1k <- SCTransform(ifnb1k, verbose = FALSE)

# 场景1: 默认行为（BH校正，显示星号）
PlotCompareExpression(
  seurat_obj = ifnb1k,
  feature = "CXCR4",
  group.by = "seurat_annotations",
  p.adjust.method = "BH",
  split.by = "stim"
)
```

<img src="man/figures/README-unnamed-chunk-2-1.png" width="100%" />

``` r

# 场景2: BH校正，显示P值数值
PlotCompareExpression(
  seurat_obj = ifnb1k,
  feature = "CXCR4",
  group.by = "seurat_annotations",
  split.by = "stim",
  p.adjust.method = "BH",
  label.type = "p.value"
  
)
```

<img src="man/figures/README-unnamed-chunk-2-2.png" width="100%" />

``` r

# 场景3: 不进行校正，直接显示原始P值的星号
PlotCompareExpression(
  seurat_obj = ifnb1k,
  feature = "CXCR4",
  group.by = "seurat_annotations",
  split.by = "stim",
  p.adjust.method = NULL # 传入 NULL 来跳过校正
)
```

<img src="man/figures/README-unnamed-chunk-2-3.png" width="100%" />

``` r

# 场景4: 不进行校正，直接显示原始P值的数值
PlotCompareExpression(
  seurat_obj = ifnb1k,
  feature = "CXCR4",
  group.by = "seurat_annotations",
  split.by = "stim",
  label.type = "p.value",
  p.adjust.method = NULL # 传入 NULL 来跳过校正
)
```

<img src="man/figures/README-unnamed-chunk-2-4.png" width="100%" />

## Spatial transcriptomics

`SpatialCompareExpression()` 适用于带有空间图像的 Seurat 对象。它支持两类常见用法：

``` r
# 1. 比较不同空间分区 / 区域的表达（one-vs-rest）
SpatialCompareExpression(
  seurat_obj = spatial_obj,
  feature = "CXCL13",
  group.by = "region_label"
)

# 2. 在每个空间分区中比较两个条件
SpatialCompareExpression(
  seurat_obj = spatial_obj,
  feature = "CXCL13",
  group.by = "region_label",
  split.by = "condition",
  p.adjust.method = "BH"
)
```

建议空间对象至少在 metadata 中包含：

- 一个区域或 spot 分组列，例如 `region_label`
- 一个条件列，例如 `condition`（仅在提供 `split.by` 时需要）
- 可选的 `in_tissue` 列；如果存在，函数默认只保留组织内 spot
