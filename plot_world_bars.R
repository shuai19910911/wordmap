#!/usr/bin/env Rscript
################################################################################
# 脚本名称：plot_world_bars.R
# 功能描述：在世界地图上根据经纬度绘制分组柱状图
# 作者：AI Assistant
# 创建日期：2026-01-30
# 
# 脚本说明：
#   本脚本用于在世界地图上的指定地理位置绘制分组柱状图，适用于展示
#   不同地点、不同类别的数据对比。例如：不同城市的产品销量、不同地区
#   的物种数量等。
#
# 使用方式：
#   Rscript plot_world_bars.R [输入文件] [输出文件]
#   
#   示例：
#     Rscript plot_world_bars.R example_data.csv world_bars.png
#     Rscript plot_world_bars.R my_data.csv output.pdf
#
# 输入文件格式（CSV格式）：
#   必须包含以下三列：
#     - name: 地点名称（字符串）
#     - lon:  经度（数值，-180 到 180）
#     - lat:  纬度（数值，-90 到 90）
#   其余列将被视为数据系列（如：产品一、产品二、产品三等）
#
# 依赖包安装：
#   如果缺少依赖包，请运行以下命令安装：
#   install.packages(c("ggplot2", "sf", "rnaturalearth", 
#                      "rnaturalearthdata", "tidyr", "dplyr"))
################################################################################

# ==============================================================================
# 1. 加载所需的 R 包
# ==============================================================================
suppressPackageStartupMessages({
  library(ggplot2)         # 数据可视化核心包
  library(sf)              # 处理地理空间数据
  library(rnaturalearth)   # 获取世界地图数据
  library(tidyr)           # 数据整理（宽表转长表）
  library(dplyr)           # 数据处理
})

# ==============================================================================
# 2. 可调参数配置区（用户可根据需要修改此区域）
# ==============================================================================

# 2.1 图形尺度参数
TARGET_MAX_HEIGHT_DEG <- 20    # 柱子最大高度（纬度单位），控制柱子整体大小
BAR_WIDTH_DEG <- 2             # 单个柱子的宽度（经度单位）
BAR_GAP_DEG <- 0.5             # 相邻柱子之间的间距（经度单位）

# 2.2 标签参数
LABEL_SIZE <- 3                # 地点名称标签的字体大小
LABEL_NUDGE_Y <- 1            # 标签相对于柱子底部的垂直偏移量（纬度单位）
                              # 正值向上偏移，负值向下偏移

# 2.3 配色方案
# 可以根据数据系列数量自定义颜色，支持十六进制色值或 R 内置颜色名
BAR_COLORS <- c("#C0392B",     # 深红色（产品一）
                "#2C3E50",     # 深蓝灰（产品二）
                "#4FA3A3")     # 青绿色（产品三）
# 如果数据系列超过此处定义的颜色数量，ggplot2 会自动补充颜色

# 2.4 地图样式
MAP_FILL_COLOR <- "grey95"     # 陆地填充颜色
MAP_BORDER_COLOR <- "grey60"   # 国界线颜色
MAP_BORDER_SIZE <- 0.2         # 国界线粗细

# 2.5 输出参数
OUTPUT_WIDTH <- 14             # 输出图片宽度（英寸）
OUTPUT_HEIGHT <- 7             # 输出图片高度（英寸）
OUTPUT_DPI <- 150              # 输出图片分辨率（DPI）

# ==============================================================================
# 3. 读取命令行参数
# ==============================================================================
args <- commandArgs(trailingOnly = TRUE)

# 如果未提供参数，使用默认值
input_path <- if (length(args) >= 1) args[[1]] else "example_data.csv"
output_path <- if (length(args) >= 2) args[[2]] else "world_bars.png"

message("========================================")
message("开始处理数据...")
message("输入文件: ", input_path)
message("输出文件: ", output_path)
message("========================================")

# ==============================================================================
# 4. 读取并验证输入数据
# ==============================================================================

# 读取 CSV 文件
# check.names = FALSE: 保持列名不变（不自动转换特殊字符）
# stringsAsFactors = FALSE: 字符串不自动转为因子类型
df <- read.csv(input_path, check.names = FALSE, stringsAsFactors = FALSE)

message("数据维度: ", nrow(df), " 行 × ", ncol(df), " 列")

# 检查必需列是否存在
required_cols <- c("name", "lon", "lat")
missing_cols <- setdiff(required_cols, names(df))

if (length(missing_cols) > 0) {
  stop("❌ 错误：输入文件缺少必要列 -> ", paste(missing_cols, collapse = ", "),
       "\n   请确保 CSV 文件包含 'name', 'lon', 'lat' 三列。")
}

# 提取数据系列列（除去 name, lon, lat 的其他列）
series_cols <- setdiff(names(df), required_cols)

if (length(series_cols) == 0) {
  stop("❌ 错误：未检测到数据列。\n",
       "   请在 'name', 'lon', 'lat' 之外提供至少一列数值数据。")
}

message("检测到数据系列: ", paste(series_cols, collapse = ", "))

# 验证经纬度范围
if (any(df$lon < -180 | df$lon > 180, na.rm = TRUE)) {
  warning("⚠️  警告：部分经度值超出有效范围 [-180, 180]")
}
if (any(df$lat < -90 | df$lat > 90, na.rm = TRUE)) {
  warning("⚠️  警告：部分纬度值超出有效范围 [-90, 90]")
}

# ==============================================================================
# 5. 数据转换：宽表转长表
# ==============================================================================
# 将多列数据系列转换为长表格式，便于 ggplot2 绘图
# 转换前：name | lon | lat | 产品一 | 产品二 | 产品三
# 转换后：name | lon | lat | series | value

df_long <- df |>
  pivot_longer(
    cols = all_of(series_cols),    # 选择要转换的列
    names_to = "series",            # 列名转为 "series" 列
    values_to = "value"             # 数值转为 "value" 列
  ) |>
  mutate(
    # 将 series 转为因子类型，保持原始列的顺序
    series = factor(series, levels = series_cols)
  )

# 检查数据有效性
max_value <- max(df_long$value, na.rm = TRUE)

if (!is.finite(max_value)) {
  stop("❌ 错误：数据列包含无效值（全部为 NA 或无穷大）。")
}

if (max_value <= 0) {
  stop("❌ 错误：数据列的最大值必须大于 0。")
}

message("数据值范围: [", 
        round(min(df_long$value, na.rm = TRUE), 2), ", ",
        round(max_value, 2), "]")

# ==============================================================================
# 6. 计算柱状图的几何参数
# ==============================================================================

# 6.1 计算柱子高度的缩放比例
# 使最大值对应到 TARGET_MAX_HEIGHT_DEG 纬度单位的高度
bar_scale <- TARGET_MAX_HEIGHT_DEG / max_value

# 6.2 计算每个数据系列的水平偏移量
# 目标：让多个柱子围绕地点的经度中心对称分布
n_series <- length(series_cols)

# 生成对称的偏移序列
# 例如：3 个系列 -> offsets = c(-1, 0, 1) * (bar_width + gap)
offsets <- (seq_len(n_series) - (n_series + 1) / 2) * (BAR_WIDTH_DEG + BAR_GAP_DEG)

message("柱子水平偏移量: [", paste(round(offsets, 2), collapse = ", "), "]")

# 6.3 为每个柱子计算矩形的四个边界坐标
df_long <- df_long |>
  mutate(
    # 根据系列编号分配偏移量
    offset = offsets[as.integer(series)],
    
    # 矩形左边界：经度 + 偏移 - 半个柱宽
    xmin = lon + offset - BAR_WIDTH_DEG / 2,
    
    # 矩形右边界：经度 + 偏移 + 半个柱宽
    xmax = lon + offset + BAR_WIDTH_DEG / 2,
    
    # 矩形下边界：纬度（柱子从地点纬度开始）
    ymin = lat,
    
    # 矩形上边界：纬度 + 缩放后的高度
    ymax = lat + value * bar_scale
  )

# ==============================================================================
# 7. 获取世界地图数据
# ==============================================================================
message("正在加载世界地图数据...")

# 从 rnaturalearth 包获取世界国家边界数据
# scale = "medium": 中等精度（可选 "small", "medium", "large"）
# returnclass = "sf": 返回 sf 对象（Simple Features，现代地理数据格式）
world <- rnaturalearth::ne_countries(scale = "medium", returnclass = "sf")

# ==============================================================================
# 8. 绘制地图和柱状图
# ==============================================================================
message("正在绘制图形...")

p <- ggplot() +
  
  # 8.1 绘制世界地图底图
  geom_sf(
    data = world,
    fill = MAP_FILL_COLOR,        # 陆地颜色
    color = MAP_BORDER_COLOR,     # 边界线颜色
    size = MAP_BORDER_SIZE        # 边界线粗细
  ) +
  
  # 8.2 绘制柱状图（使用矩形）
  geom_rect(
    data = df_long,
    aes(
      xmin = xmin,                # 矩形左边界
      xmax = xmax,                # 矩形右边界
      ymin = ymin,                # 矩形下边界
      ymax = ymax,                # 矩形上边界
      fill = series               # 按数据系列填充颜色
    ),
    color = NA                    # 矩形边框颜色（NA 表示无边框）
  ) +
  
  # 8.3 添加地点名称标签
  geom_text(
    data = df,
    aes(
      x = lon,                    # 标签 x 坐标（经度）
      y = lat,                    # 标签 y 坐标（纬度）
      label = name                # 标签文本（地点名称）
    ),
    size = LABEL_SIZE,            # 字体大小
    nudge_y = LABEL_NUDGE_Y,      # 垂直偏移（避免与柱子重叠）
    fontface = "bold"             # 加粗字体
  ) +
  
  # 8.4 使用地理坐标系统
  # expand = FALSE: 图形边缘不留空白
  coord_sf(expand = FALSE) +
  
  # 8.5 手动设置填充颜色
  scale_fill_manual(
    values = BAR_COLORS,          # 使用预定义的颜色方案
    drop = FALSE                  # 保留所有因子水平（即使某些系列无数据）
  ) +
  
  # 8.6 使用极简主题（无坐标轴、网格等）
  theme_void() +
  
  # 8.7 自定义图例样式
  theme(
    legend.position = "bottom",   # 图例位置：底部
    legend.title = element_blank(), # 不显示图例标题
    legend.text = element_text(size = 10)  # 图例文字大小
  )

# ==============================================================================
# 9. 保存图形
# ==============================================================================
message("正在保存图形...")

ggsave(
  filename = output_path,         # 输出文件路径
  plot = p,                       # 要保存的图形对象
  width = OUTPUT_WIDTH,           # 图片宽度（英寸）
  height = OUTPUT_HEIGHT,         # 图片高度（英寸）
  dpi = OUTPUT_DPI,               # 分辨率
  bg = "white"                    # 背景色（白色）
)

# ==============================================================================
# 10. 完成提示
# ==============================================================================
message("========================================")
message("✓ 输出完成: ", output_path)
message("  图片尺寸: ", OUTPUT_WIDTH, " × ", OUTPUT_HEIGHT, " 英寸")
message("  分辨率: ", OUTPUT_DPI, " DPI")
message("========================================")
