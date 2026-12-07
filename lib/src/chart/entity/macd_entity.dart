import 'cci_entity.dart';
import 'kdj_entity.dart';
import 'rsi_entity.dart';
import 'rw_entity.dart';

/// MACD 指标值。
mixin MACDEntity on KDJEntity, RSIEntity, WREntity, CCIEntity {
  /// DEA。
  double? dea;

  /// DIF。
  double? dif;

  /// MACD 柱。
  double? macd;
}
