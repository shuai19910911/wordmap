# 世界地图柱状图绘制工具

## 功能简介

本工具可在世界地图上根据经纬度坐标绘制分组柱状图，适用于可视化不同地理位置的多维度数据对比。

![示例图](world_bars.png)

## 快速开始

### 1. 安装依赖

```r
install.packages(c("ggplot2", "sf", "rnaturalearth", 
                   "rnaturalearthdata", "tidyr", "dplyr"))
```

### 2. 准备数据

创建 CSV 文件，必须包含以下三列：

- `name`: 地点名称（字符串）
- `lon`: 经度（-180 到 180）
- `lat`: 纬度（-90 到 90）

其余列将作为数据系列（如产品类别、物种数量等）。

**示例数据格式** (`example_data.csv`)：

```csv
name,lon,lat,产品一,产品二,产品三
Kas-1,76.83,34.2,50,30,20
Pa-1,13.36,38.12,50,30,20
Est-1,25.3,58.3,50,30,20
```

### 3. 运行脚本

```bash
# 使用默认参数（读取 example_data.csv，输出 world_bars.png）
Rscript plot_world_bars.R

# 指定输入和输出文件
Rscript plot_world_bars.R my_data.csv output.png

# 输出 PDF 格式
Rscript plot_world_bars.R my_data.csv output.pdf
```

## 参数调整

所有可调参数都集中在脚本的**第 2 节「可调参数配置区」**，无需修改代码逻辑。

### 主要参数说明

| 参数名称 | 默认值 | 说明 |
|---------|--------|------|
| `TARGET_MAX_HEIGHT_DEG` | 20 | 柱子最大高度（纬度单位），控制柱子整体大小 |
| `BAR_WIDTH_DEG` | 2 | 单个柱子的宽度（经度单位） |
| `BAR_GAP_DEG` | 0.5 | 相邻柱子之间的间距（经度单位） |
| `LABEL_SIZE` | 3 | 地点名称标签的字体大小 |
| `LABEL_NUDGE_Y` | 1 | 标签垂直偏移量（正值向上，负值向下） |
| `BAR_COLORS` | 3 种颜色 | 柱子配色方案（十六进制或颜色名） |
| `OUTPUT_WIDTH` | 14 | 输出图片宽度（英寸） |
| `OUTPUT_HEIGHT` | 7 | 输出图片高度（英寸） |
| `OUTPUT_DPI` | 150 | 输出图片分辨率 |

### 配色方案示例

```r
# 示例 1：经典三色方案
BAR_COLORS <- c("#C0392B", "#2C3E50", "#4FA3A3")

# 示例 2：渐变蓝色系
BAR_COLORS <- c("#2E86AB", "#A23B72", "#F18F01")

# 示例 3：使用 R 内置颜色名
BAR_COLORS <- c("steelblue", "coral", "seagreen")

# 示例 4：五种颜色（适用于 5 个数据系列）
BAR_COLORS <- c("#E74C3C", "#3498DB", "#2ECC71", "#F39C12", "#9B59B6")
```

## 使用技巧

### 1. 调整柱子大小

如果柱子太高或太低：

```r
# 柱子太高 → 减小最大高度
TARGET_MAX_HEIGHT_DEG <- 15

# 柱子太低 → 增大最大高度
TARGET_MAX_HEIGHT_DEG <- 25
```

### 2. 调整柱子密度

如果柱子重叠或间距过大：

```r
# 柱子重叠 → 减小宽度或增大间距
BAR_WIDTH_DEG <- 1.5
BAR_GAP_DEG <- 0.8

# 间距过大 → 增大宽度或减小间距
BAR_WIDTH_DEG <- 2.5
BAR_GAP_DEG <- 0.3
```

### 3. 调整标签位置

如果标签与柱子重叠：

```r
# 标签下移（负值）
LABEL_NUDGE_Y <- -2

# 标签上移（正值）
LABEL_NUDGE_Y <- 3
```

### 4. 输出高分辨率图片

用于出版或打印：

```r
OUTPUT_WIDTH <- 16
OUTPUT_HEIGHT <- 9
OUTPUT_DPI <- 300  # 适合打印
```

## 常见问题

### Q1: 提示缺少包怎么办？

```r
# 安装缺失的包
install.packages("包名")

# 如果 rnaturalearth 数据包缺失
install.packages("rnaturalearthdata")
```

### Q2: 中文标签显示乱码？

在脚本中添加字体设置（在绘图代码的 `theme()` 部分）：

```r
theme(
  text = element_text(family = "SimHei"),  # Windows
  # text = element_text(family = "STHeiti"),  # macOS
  # text = element_text(family = "WenQuanYi Micro Hei"),  # Linux
  legend.position = "bottom"
)
```

### Q3: 如何只显示特定区域？

在 `coord_sf()` 中添加坐标限制：

```r
coord_sf(
  xlim = c(-20, 50),   # 经度范围
  ylim = c(30, 70),    # 纬度范围
  expand = FALSE
)
```

### Q4: 如何改变地图底色？

修改 `MAP_FILL_COLOR` 和 `MAP_BORDER_COLOR`：

```r
MAP_FILL_COLOR <- "#F5F5F5"      # 浅灰色陆地
MAP_BORDER_COLOR <- "#CCCCCC"    # 浅灰色边界

# 或使用深色主题
MAP_FILL_COLOR <- "#2C3E50"      # 深色陆地
MAP_BORDER_COLOR <- "#34495E"    # 深色边界
```

## 高级定制

### 添加柱子边框

在 `geom_rect()` 中修改：

```r
geom_rect(
  data = df_long,
  aes(xmin = xmin, xmax = xmax, ymin = ymin, ymax = ymax, fill = series),
  color = "black",      # 边框颜色
  size = 0.3           # 边框粗细
)
```

### 添加网格线

移除 `theme_void()` 并使用：

```r
theme_minimal() +
theme(
  panel.grid = element_line(color = "grey90"),
  legend.position = "bottom"
)
```

### 更改图例样式

```r
theme(
  legend.position = "right",           # 图例位置：right/left/top/bottom
  legend.direction = "vertical",       # 图例方向
  legend.title = element_text(         # 添加图例标题
    size = 12, 
    face = "bold"
  ),
  legend.text = element_text(size = 10)
) +
guides(fill = guide_legend(title = "产品类型"))  # 设置图例标题文字
```

## 文件说明

- `plot_world_bars.R` - 主绘图脚本（包含详细注释）
- `example_data.csv` - 示例数据文件
- `README.md` - 使用说明文档

## 许可证

本工具为开源项目，可自由使用和修改。

## 更新日志

- **2026-01-30**: 初始版本，支持基础柱状图绘制和参数配置
