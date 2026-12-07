/// 蜡烛图价格和均线、布林带。
mixin CandleEntity {
  /// 开盘价。
  late double open;

  /// 最高价。
  late double high;

  /// 最低价。
  late double low;

  /// 收盘价。
  late double close;

  ///均线
  double? ma1;
  double? ma2;
  double? ma3;

  ///  上轨线
  double? up;

  ///  中轨线
  double? mb;

  ///  下轨线
  double? dn;

  /// 布林带中轨均线。
  double? bollMa;
}
