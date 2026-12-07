# f_b_kline

Flutter K 线。主图、成交量、附图指标一次画完，捏合缩放、拖动、十字线都已经接好。

[![pub package](https://img.shields.io/pub/v/f_b_kline.svg)](https://pub.dev/packages/f_b_kline)
[![license](https://img.shields.io/badge/license-BSD--3--Clause-blue.svg)](https://pub.dev/packages/f_b_kline/license)

<p align="center">
  <img src="https://raw.githubusercontent.com/icechao/f_b_kline/master/image.jpg" width="720" alt="f_b_kline 蜡烛图">
</p>

指标在后台 isolate 里计算，主线程只负责绘制。整个页面只需要持有一个 `DataAdapter`。

## 安装

```yaml
dependencies:
  f_b_kline: ^0.0.7
```

```dart
import 'package:f_b_kline/f_b_kline.dart';
```

## 接上图表

三件事：创建一个 `DataAdapter`，把它交给固定高度的 `KChartWidget`，数据到了调用 `resetData`。适配器不要反复创建，页面销毁时调用 `dispose`。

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
    dateFormatter: (value) {
      final time = DateTime.fromMillisecondsSinceEpoch(value ?? 0);
      return DateFormat('MM-dd HH:mm').format(time);
    },
    mainValueFormatter: (number) => number?.toStringAsFixed(2) ?? '--',
    volValueFormatter: (number) => number?.toStringAsFixed(2) ?? '--',
    selectedPriceBuilder: (value) => TextSpan(
      text: value?.toStringAsFixed(2) ?? '--',
      style: const TextStyle(color: Colors.white, fontSize: 10),
    ),
    infoBuilder: (bar) => {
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

  void load(List<KLineEntity> bars) {
    _adapter.resetData(bars);
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 420,
      width: double.infinity,
      child: KChartWidget(_adapter, config: _config),
    );
  }
}
```

一根 K 线至少要有时间、开高低收和成交量。时间用毫秒时间戳。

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

最新一根还在跳动时，继续把整表交回去即可。`resetTranslate: true` 会把视野拉回最右侧。

```dart
adapter.resetData(bars, resetTranslate: true);
```

## 切换显示

`changeType` 接受下面任意一种枚举，图表会自己换布局。

| 想改什么 | 调用 |
| --- | --- |
| 只看主图 | `adapter.changeType(ChartGroupType.withNone)` |
| 主图 + 成交量 | `adapter.changeType(ChartGroupType.withVol)` |
| 主图 + 附图 | `adapter.changeType(ChartGroupType.withSen)` |
| 主图 + 成交量 + 附图 | `adapter.changeType(ChartGroupType.withVolSen)` |
| 蜡烛图 / 分时线 | `ChartDisplayType.kline` / `timeLine` |
| 主图指标 | `MainDisplayType.ma` / `boll` / `none` |
| 附图指标 | `ChartSenType.macd` / `kdj` / `rsi` / `wr` / `cci` |
| 十字线 | `CrossType.followClose` / `followFinger` / `followAll` |
| 时间轴 | `XAxisType.flow` 跟随滚动，`XAxisType.pin` 固定 |
| 点击选中 | `TapType.single` 再点取消，`TapType.continuous` 保持选中 |

```dart
adapter.changeType(MainDisplayType.boll);
adapter.changeType(ChartSenType.macd);
adapter.changeType(ChartDisplayType.timeLine);
```

## 指标参数

周期在灌入数据之前改。`KIndexParams` 是全局单例，下一次 `resetData` 会按新参数重算。

```dart
final index = KIndexParams()
  ..mainMa1 = 5
  ..mainMa2 = 10
  ..mainMa3 = 30
  ..bollN = 20
  ..bollK = 2
  ..macdS = 12
  ..macdL = 26
  ..macdM = 9;
```

同样可以改 `kdjN`、`rsiOne`、`wrOne`、`cciCount`、`volMa1`、`volMa2`。

## 外观

线宽、字号、留白和颜色在 `KStaticConfig` 上改，也是单例。颜色键和默认值写在 `chartColors` 里，例如 `increase`、`decrease`、`background`、`timeLine`、`grid`。

```dart
KStaticConfig()
  ..candleItemWidth = 8
  ..lineWidth = 1
  ..chartColors['increase'] = const Color(0xFF26A69A)
  ..chartColors['decrease'] = const Color(0xFFEF5350)
  ..chartColors['background'] = const Color(0xFF0E1116);
```

## 示例

可运行的完整页面在 [example/lib/main.dart](https://github.com/icechao/f_b_kline/blob/master/example/lib/main.dart)，里面包含主图、附图、十字线和手势切换。

```bash
cd example
flutter run
```

安卓原生版本：[KlineChart](https://github.com/icechao/KlineChart)

## 交流

<p align="center">
  <img src="https://raw.githubusercontent.com/icechao/f_b_kline/master/wxGroup.jpg" width="240" alt="交流群">
</p>
