import 'k_entity.dart';

/// 一根 K 线，以及这根 K 线上算出的指标值。
class KLineEntity extends KEntity {
  /// 成交额。图表布局不读取该字段。
  late double? amount;

  /// K 线开始时间，毫秒时间戳。
  int? time;

  /// 从包含 `open`、`high`、`low`、`close`、`vol`、`time` 的 JSON 创建。
  KLineEntity.fromJson(Map<String, dynamic> json) {
    open = json['open']?.toDouble() ?? 0;
    high = json['high']?.toDouble() ?? 0;
    low = json['low']?.toDouble() ?? 0;
    close = json['close']?.toDouble() ?? 0;
    vol = json['vol']?.toDouble() ?? 0;

    time = json['time']?.toInt();
  }

  /// 序列化这根 K 线。
  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['time'] = time;
    data['open'] = open;
    data['close'] = close;
    data['high'] = high;
    data['low'] = low;
    data['vol'] = vol;
    data['amount'] = amount;
    return data;
  }

  /// 开高低收、成交量和时间。
  @override
  String toString() {
    return 'MarketModel{open: $open, high: $high, low: $low, close: $close, vol: $vol, time: $time, amount: $amount}';
  }

  /// 空 K 线。显示前需要设置开高低收和成交量。
  KLineEntity();
}
