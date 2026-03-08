#' @title 比较空间转录组分区中的基因表达并进行可视化
#'
#' @description
#' 该函数面向带有空间图像的 Seurat 对象，比较某个特征在不同空间分区中的表达。
#' 如果提供 `split.by`，则会在每个空间分区内比较两个条件并返回分面箱线图；
#' 如果不提供 `split.by`，则会执行 "one-vs-rest" 检验并返回带显著性标注的小提琴图。
#'
#' @param seurat_obj 一个包含空间图像的 Seurat 对象。
#' @param feature 要绘制的特征，例如基因名。
#' @param group.by 用于定义空间分区或区域的 metadata 列名。
#' @param split.by 可选，用于在每个空间分区内进行比较的 metadata 列名。该变量必须只包含两个水平。
#' @param min.spots 每个分组保留的最小 spot 数。默认为 20。
#' @param in.tissue.only 是否仅保留 `in_tissue` 为 TRUE/1 的 spot。默认为 TRUE。
#' @param test.method 统计检验方法，`"wilcox.test"` 或 `"t.test"`。
#' @param p.adjust.method p 值校正方法。如果为 NULL，则不进行校正。默认为 `"BH"`。
#' @param label.type 标签显示类型，`"signif"` 或 `"p.value"`。
#' @param colors 当提供 `split.by` 时用于条件着色的颜色向量，默认为 `c("blue", "red")`。
#' @param ... 其他传递给 `ggpubr::ggboxplot` 或 `ggpubr::ggviolin` 的参数。
#'
#' @return 返回一个 ggplot 对象。
#'
#' @import Seurat
#' @import ggplot2
#' @import ggpubr
#' @importFrom dplyr group_by summarise filter
#' @importFrom purrr map_dfr
#' @importFrom rstatix wilcox_test t_test adjust_pvalue add_significance add_y_position p_format
#' @importFrom rlang sym
#' @importFrom scales pvalue
#' @importFrom stats p.adjust
#'
#' @export
SpatialCompareExpression <- function(seurat_obj,
                                     feature,
                                     group.by,
                                     split.by = NULL,
                                     min.spots = 20,
                                     in.tissue.only = TRUE,
                                     test.method = "wilcox.test",
                                     p.adjust.method = "BH",
                                     label.type = "signif",
                                     colors = c("blue", "red"),
                                     ...) {

  if (length(Seurat::Images(seurat_obj)) == 0) {
    stop("输入对象不包含空间图像，SpatialCompareExpression 仅适用于空间转录组 Seurat 对象。")
  }

  meta_cols <- colnames(seurat_obj@meta.data)
  if (!group.by %in% meta_cols) {
    stop("group.by 不存在于 Seurat 对象的 metadata 中: ", group.by)
  }
  if (!is.null(split.by) && !split.by %in% meta_cols) {
    stop("split.by 不存在于 Seurat 对象的 metadata 中: ", split.by)
  }

  vars_to_fetch <- c(feature, group.by)
  if (!is.null(split.by)) {
    vars_to_fetch <- c(vars_to_fetch, split.by)
  }
  if (in.tissue.only && "in_tissue" %in% meta_cols) {
    vars_to_fetch <- c(vars_to_fetch, "in_tissue")
  }

  plot_df <- Seurat::FetchData(seurat_obj, vars = unique(vars_to_fetch))

  if (in.tissue.only && "in_tissue" %in% colnames(plot_df)) {
    plot_df <- dplyr::filter(plot_df, in_tissue %in% c(TRUE, 1, "1", "TRUE"))
  }

  colnames(plot_df)[colnames(plot_df) == feature] <- "expression"
  colnames(plot_df)[colnames(plot_df) == group.by] <- "group"
  if (!is.null(split.by)) {
    colnames(plot_df)[colnames(plot_df) == split.by] <- "split"
  }

  cell_counts <- table(plot_df$group)
  groups_to_keep <- names(cell_counts[cell_counts >= min.spots])
  if (length(groups_to_keep) == 0) {
    stop("所有空间分组的 spot 数都少于指定的 min.spots (", min.spots, ")。")
  }
  plot_df <- dplyr::filter(plot_df, group %in% groups_to_keep)

  if (label.type != "signif" && label.type != "p.value") {
    stop("无效的 label.type 参数: '", label.type, "'. 请选择 'signif' 或 'p.value'。")
  }

  if (is.null(split.by)) {
    groups <- unique(plot_df$group)
    pooled_results <- purrr::map_dfr(groups, function(current_group) {
      temp_data <- plot_df
      temp_data$comparison_group <- ifelse(temp_data$group == current_group, "Group1", "Rest")

      if (test.method == "t.test") {
        stat_res <- rstatix::t_test(data = temp_data, formula = expression ~ comparison_group)
      } else if (test.method == "wilcox.test") {
        stat_res <- rstatix::wilcox_test(data = temp_data, formula = expression ~ comparison_group)
      } else {
        stop("无效的 test.method。请选择 'wilcox.test' 或 't.test'。")
      }

      data.frame(group = current_group, p = stat_res$p)
    })

    if (!is.null(p.adjust.method)) {
      pooled_results$p.adj <- stats::p.adjust(pooled_results$p, method = p.adjust.method)
      pooled_results <- rstatix::add_significance(pooled_results, p.col = "p.adj", output.col = "p.adj.signif")

      if (label.type == "p.value") {
        pooled_results$plot_label <- scales::pvalue(pooled_results$p.adj, accuracy = 0.001, add_p = TRUE)
      } else {
        pooled_results$plot_label <- pooled_results$p.adj.signif
      }
    } else {
      pooled_results <- rstatix::add_significance(pooled_results, p.col = "p", output.col = "p.signif")

      if (label.type == "p.value") {
        pooled_results$plot_label <- scales::pvalue(pooled_results$p, accuracy = 0.001, add_p = TRUE)
      } else {
        pooled_results$plot_label <- pooled_results$p.signif
      }
    }

    label_positions <- plot_df |>
      dplyr::group_by(group) |>
      dplyr::summarise(y.position = max(expression, na.rm = TRUE), .groups = "drop")

    final_labels <- merge(pooled_results, label_positions, by = "group")

    p <- ggpubr::ggviolin(
      plot_df,
      x = "group",
      y = "expression",
      fill = "group",
      add = "boxplot",
      ...
    ) +
      ggplot2::geom_text(
        data = final_labels,
        aes(x = group, y = y.position, label = plot_label),
        vjust = -0.5,
        fontface = "bold",
        size = 4
      ) +
      ggplot2::labs(x = NULL, y = paste(feature, "Expression")) +
      ggplot2::coord_cartesian(ylim = c(NA, max(final_labels$y.position) * 1.15), clip = "off")

    return(p)
  }

  split_levels <- unique(plot_df$split)
  if (length(split_levels) != 2) {
    stop("split.by 必须恰好包含两个水平，当前检测到 ", length(split_levels), " 个。")
  }
  if (length(colors) != 2) {
    stop("当提供 split.by 时，colors 必须包含两种颜色。")
  }

  stat_test_pipe <- plot_df %>%
    dplyr::group_by(group)

  if (test.method == "wilcox.test") {
    stat_test_pipe <- stat_test_pipe %>% rstatix::wilcox_test(expression ~ split)
  } else if (test.method == "t.test") {
    stat_test_pipe <- stat_test_pipe %>% rstatix::t_test(expression ~ split)
  } else {
    stop("无效的 test.method。请选择 'wilcox.test' 或 't.test'。")
  }

  if (!is.null(p.adjust.method)) {
    stat_test <- stat_test_pipe %>% rstatix::adjust_pvalue(method = p.adjust.method)
    stat_test <- stat_test %>% rstatix::add_significance(p.col = "p.adj", output.col = "p.adj.signif")

    if (label.type == "p.value") {
      stat_test$plot_label <- rstatix::p_format(stat_test$p.adj, accuracy = 0.001, leading.zero = FALSE)
    } else {
      stat_test$plot_label <- stat_test$p.adj.signif
    }
  } else {
    stat_test <- stat_test_pipe %>% rstatix::add_significance(p.col = "p", output.col = "p.signif")

    if (label.type == "p.value") {
      stat_test$plot_label <- rstatix::p_format(stat_test$p, accuracy = 0.001, leading.zero = FALSE)
    } else {
      stat_test$plot_label <- stat_test$p.signif
    }
  }

  stat_test <- stat_test %>% rstatix::add_y_position(data = plot_df, scales = "free")

  p <- ggpubr::ggboxplot(
    plot_df,
    x = "split",
    y = "expression",
    color = "split",
    palette = colors,
    add = "jitter",
    ...
  )

  p_final <- ggpubr::facet(
    p,
    facet.by = "group",
    nrow = 1,
    panel.labs.background = list(color = NA, fill = NA)
  ) +
    ggpubr::stat_pvalue_manual(stat_test, label = "plot_label", y.position = "y.position") +
    ggplot2::labs(x = NULL, y = paste(feature, "Expression")) +
    ggplot2::theme(strip.text.x = element_text(size = 10))

  return(p_final)
}
