# f_b_kline

给 Flutter 用的 K 线。主图、成交量、附图一次画完，缩放、拖动、惯性滑动和十字线都已经接好。指标在后台 isolate 里算，主线程只负责绘制。

[![pub package](https://img.shields.io/pub/v/f_b_kline.svg)](https://pub.dev/packages/f_b_kline)
[![license](https://img.shields.io/badge/license-BSD--3--Clause-blue.svg)](https://pub.dev/packages/f_b_kline/license)

<p align="center">
  <img src="image.jpg" width="760" alt="f_b_kline 蜡烛图、成交量和附图">
</p>

| | |
| --- | --- |
| 主图 | 蜡烛图或分时线，均线或布林带，最高最低价，最新价线 |
| 成交量 | 成交量柱，两条成交量均线 |
| 附图 | MACD、KDJ、RSI、WR、CCI，一次显示一个 |
| 手势 | 单指平移，双指缩放，松手惯性，点击或长按出十字线 |
| 数据 | 一个 `DataAdapter` 管一整段行情，更新时不用重建图表 |

## 安装

```yaml
dependencies:
  f_b_kline: ^0.0.9
```

```dart
import 'package:f_b_kline/f_b_kline.dart';
```

`KChartWidget` 必须放在有高度的容器里。图表不会自己撑开父级。

## 快速开始

一个页面持有一个 `DataAdapter`。数据来了调用 `resetData`，页面销毁时调用 `dispose`。不要为每次刷新重新 `new` 适配器，计算 isolate 跟适配器走。

```dart
import 'package:f_b_kline/f_b_kline.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class MarketPage extends StatefulWidget {
  const MarketPage({super.key});

  @override
  State<MarketPage> createState() => _MarketPageState();
}

class _MarketPageState extends State<MarketPage> {
  final DataAdapter _adapter = DataAdapter();

  late final KRunConfig _config = KRunConfig(
    dateFormatter: (millis) {
      final time = DateTime.fromMillisecondsSinceEpoch(millis ?? 0);
      return DateFormat('MM-dd HH:mm').format(time);
    },
    mainValueFormatter: (number) => number?.toStringAsFixed(2) ?? '--',
    volValueFormatter: (number) => number?.toStringAsFixed(2) ?? '--',
    selectedPriceBuilder: (price) => TextSpan(
      text: price?.toStringAsFixed(2) ?? '--',
      style: const TextStyle(color: Colors.white, fontSize: 10),
    ),
    infoBuilder: (bar) => {
      const TextSpan(text: '时间'): TextSpan(
        text: DateFormat('MM-dd HH:mm').format(
          DateTime.fromMillisecondsSinceEpoch(bar.time ?? 0),
        ),
      ),
      const TextSpan(text: '开'): TextSpan(text: bar.open.toStringAsFixed(2)),
      const TextSpan(text: '高'): TextSpan(text: bar.high.toStringAsFixed(2)),
      const TextSpan(text: '低'): TextSpan(text: bar.low.toStringAsFixed(2)),
      const TextSpan(text: '收'): TextSpan(text: bar.close.toStringAsFixed(2)),
      const TextSpan(text: '量'): TextSpan(text: bar.vol.toStringAsFixed(2)),
    },
  );

  @override
  void dispose() {
    _adapter.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 460,
      width: double.infinity,
      child: KChartWidget(_adapter, config: _config),
    );
  }
}
```

`KRunConfig` 的五个回调都必填：

| 回调 | 作用 |
| --- | --- |
| `dateFormatter` | 把毫秒时间戳格式化成 X 轴和十字线上的时间 |
| `mainValueFormatter` | 主图价格刻度 |
| `volValueFormatter` | 成交量刻度 |
| `selectedPriceBuilder` | 十字线或最新价旁边的价格标签 |
| `infoBuilder` | 选中某根 K 线时弹出的信息窗。键是标题，值是内容，按插入顺序排列 |

日期不一定要用 `intl`。任何 `String Function(int?)` 都可以。

## 数据

调用方只填原始行情。均线、布林带、MACD 等由适配器在 isolate 里写回，不要自己填。

| 字段 | 含义 |
| --- | --- |
| `time` | K 线开始时间，毫秒时间戳 |
| `open` `high` `low` `close` | 开高低收 |
| `vol` | 成交量 |
| `amount` | 成交额，可选。图表不读取 |

```dart
final bars = <KLineEntity>[
  KLineEntity()
    ..time = 1733529600000
    ..open = 100
    ..high = 108
    ..low = 99
    ..close = 106
    ..vol = 15230,
];

adapter.resetData(bars);
```

行情还在跳动时，把最新的整表再交一次。`resetTranslate: true` 会把视野拉回最右侧，适合「始终看最新一根」。不传则保留用户当前的滚动位置。

```dart
adapter.resetData(bars);                       // 保持当前位置
adapter.resetData(bars, resetTranslate: true); // 回到最新
```

左右平移也可以直接下指令。`0` 是最新一根所在的右侧，负值向左看更早的数据，超出范围会被夹住。

```dart
adapter.changeTranslate(0);                 // 最新
adapter.changeTranslate(-500);              // 向左 500 像素
adapter.changeTranslate(-double.maxFinite); // 最早
```

## 手势

默认已经接在 `KChartWidget` 上，不需要再包一层手势。

| 手势 | 效果 |
| --- | --- |
| 单指拖动 | 左右平移 |
| 双指捏合 | 缩放。倍数限制在 0.2 到 5，以两指中心为锚点 |
| 松手 | 按离开速度惯性滑动，碰到两端停下 |
| 点击 | 由 `TapType` 决定是切换选中，还是一直保持选中 |
| 长按后移动 | 十字线跟着手指走 |
| 按下 | 打断正在进行的惯性滑动 |

选中之后，信息窗用 `infoBuilder` 的内容，价格标签用 `selectedPriceBuilder`。

## 切换显示

`changeType` 接受下面任意一种枚举，图表会换布局并重绘。默认是主图加成交量、蜡烛图、布林带、KDJ 附图、十字线同时吸附收盘价和手指、时间轴固定、点击后保持选中。

### 区域

| 值 | 画面 |
| --- | --- |
| `ChartGroupType.withNone` | 只有主图 |
| `ChartGroupType.withVol` | 主图 + 成交量 |
| `ChartGroupType.withSen` | 主图 + 附图 |
| `ChartGroupType.withVolSen` | 主图 + 成交量 + 附图 |

### 主图

| 值 | 画面 |
| --- | --- |
| `ChartDisplayType.kline` | 蜡烛图 |
| `ChartDisplayType.timeLine` | 分时线 |
| `MainDisplayType.ma` | 三条均线 |
| `MainDisplayType.boll` | 布林带 |
| `MainDisplayType.none` | 不画主图指标 |

### 附图

| 值 | 指标 |
| --- | --- |
| `ChartSenType.macd` | MACD |
| `ChartSenType.kdj` | KDJ |
| `ChartSenType.rsi` | RSI |
| `ChartSenType.wr` | WR |
| `ChartSenType.cci` | CCI |

### 十字线和坐标

| 值 | 行为 |
| --- | --- |
| `CrossType.followClose` | 横线吸附收盘价 |
| `CrossType.followFinger` | 十字线跟着手指 |
| `CrossType.followAll` | 横线吸附收盘价，竖线跟着手指 |
| `XAxisType.flow` | 时间标签跟着 K 线滚动 |
| `XAxisType.pin` | 时间标签固定在坐标轴上 |
| `TapType.single` | 再点一次取消选中 |
| `TapType.continuous` | 点到新位置就换选中，不自动取消 |

```dart
adapter.changeType(ChartGroupType.withVolSen);
adapter.changeType(MainDisplayType.ma);
adapter.changeType(ChartSenType.macd);
adapter.changeType(ChartDisplayType.timeLine);
adapter.changeType(CrossType.followClose);
```

## 指标参数

`KIndexParams` 是进程内单例。同一个进程里的图表共用这一份参数。改完后的下一次 `resetData` 会按新周期重算。

| 字段 | 默认 | 含义 |
| --- | --- | --- |
| `mainMa1` `mainMa2` `mainMa3` | 5 / 10 / 20 | 主图三条均线 |
| `bollN` `bollK` | 20 / 2 | 布林带周期和倍数 |
| `volMa1` `volMa2` | 5 / 10 | 成交量均线 |
| `macdS` `macdL` `macdM` | 12 / 26 / 9 | MACD 短周期、长周期、信号线 |
| `kdjN` `kdjM1` `kdjM2` | 9 / 3 / 3 | KDJ |
| `rsiOne` | 10 | RSI |
| `wrOne` | 10 | WR |
| `cciCount` | 14 | CCI |

```dart
KIndexParams()
  ..mainMa1 = 7
  ..mainMa2 = 25
  ..mainMa3 = 99
  ..bollN = 20
  ..bollK = 2
  ..macdS = 12
  ..macdL = 26
  ..macdM = 9;

adapter.resetData(bars);
```

## 外观

`KStaticConfig` 也是进程内单例，控制尺寸和颜色。建议在第一帧绘制前改完。

### 尺寸

| 字段 | 默认 | 含义 |
| --- | --- | --- |
| `candleItemWidth` | 12 | 单根 K 线宽度，缩放在这个宽度上乘倍数 |
| `candleItemSpace` | 1 | K 线之间的空隙 |
| `lineWidth` | 0.6 | 指标线和网格线宽 |
| `kRightSpace` | 100 | 最新一根右侧留白 |
| `topPadding` | 30 | 主图顶部留白，留给最高价文字 |
| `xAxisHeight` | 20 | 时间轴高度 |
| `gridRowCount` | 4 | 横向网格数 |
| `gridColumnCount` | 4 | 纵向网格数 |
| `xAxisCount` | 3 | 时间标签个数 |
| `mainAxisTextSize` | 10 | 主图价格字号 |
| `mainXAxisTextSize` | 10 | 时间字号 |
| `volAxisTextSize` | 10 | 成交量字号 |
| `senAxisTextSize` | 10 | 附图字号 |
| `maxMinTextSize` | 10 | 最高最低价字号 |
| `infoWindowWidth` | 120 | 信息窗宽度 |
| `infoWindowItemHeight` | 20 | 信息窗每行高度 |
| `infoWindowRadius` | 2 | 信息窗圆角 |

```dart
KStaticConfig()
  ..candleItemWidth = 8
  ..candleItemSpace = 2
  ..lineWidth = 1
  ..kRightSpace = 64
  ..topPadding = 24;
```

### 颜色

写进 `chartColors`。键是固定字符串。

| 键 | 用在 |
| --- | --- |
| `background` | 背景 |
| `increase` `decrease` | 涨、跌。蜡烛和成交量柱共用 |
| `timeLine` | 分时线 |
| `text` | 默认文字 |
| `grid` | 网格 |
| `maxMinColor` | 最高价、最低价 |
| `priceLineColor` | 最新价横线 |
| `priceLineRectBackground` `priceLineText` | 最新价标签的底色和文字 |
| `selectedPriceBackground` | 十字线价格标签的底色 |
| `maFir` `maSen` `maThr` | 三条均线 |
| `boll` `ub` `lb` | 布林带中轨、上轨、下轨 |
| `volMaFir` `volMaSen` | 两条成交量均线 |
| `dif` `dea` | MACD 的 DIF、DEA |
| `k` `d` `j` | KDJ |
| `rsi` `wr` `cci` | RSI、WR、CCI |
| `axisDate` `selectedAxisDate` | 时间轴普通文字、选中文字 |
| `selectedDateBackground` | 选中时间的底色 |
| `crossHorizontal` `crossVertical` | 十字线横线、竖线 |
| `infoWindowBackground` `infoWindowBorder` | 信息窗底色和边框 |

```dart
final colors = KStaticConfig().chartColors;
colors['background'] = const Color(0xFF0E1116);
colors['increase'] = const Color(0xFF26A69A);
colors['decrease'] = const Color(0xFFEF5350);
colors['grid'] = const Color(0xFF1E2430);
colors['maFir'] = const Color(0xFFF5C451);
colors['maSen'] = const Color(0xFF5B8FF9);
colors['maThr'] = const Color(0xFFE8684A);
```

涨跌色改的是同一套 `increase` / `decrease`。主图蜡烛和成交量柱会一起变。

## 示例

可运行页面在 [example/lib/main.dart](https://github.com/icechao/f_b_kline/blob/master/example/lib/main.dart)。里面有主图、附图、十字线、时间轴和跳转到最早或最新的按钮。

```bash
cd example
flutter run
```

安卓原生版本：[KlineChart](https://github.com/icechao/KlineChart)

## 交流

<p align="center">
  <img src="wxGroup.png" width="280" alt="技术吹牛 Kline">
</p>
