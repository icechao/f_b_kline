import 'dart:async';
import 'dart:isolate';

import 'package:f_b_kline/src/export_k_chart.dart';
// ignore: deprecated_member_use
import 'package:flutter/cupertino.dart';

///数据适配器
class DataAdapter {
  /// 当前 K 线数据。
  List<KLineEntity> data = [];

  /// 数据条数。
  int dataLength = 0;

  /// 主图绘制用的点。
  List<double> mainDisplayPoints = [];

  /// 成交量绘制用的点。
  List<double> volDisplayPoints = [];

  /// 附图绘制用的点。
  List<double> senDisplayPoints = [];

  /// 指标计算所在的 isolate。
  Isolate? isolate;

  /// 数据变化通知。
  StreamController dataController = StreamController.broadcast();

  /// 图表类型变化通知。
  StreamController<dynamic> typeController =
      StreamController<dynamic>.broadcast();

  /// 平移变化通知。
  StreamController<double> translateController =
      StreamController<double>.broadcast();

  ///注册数据变化监听
  StreamSubscription bindDataListener(void Function(dynamic) function) {
    return dataController.stream.listen(function);
  }

  ///注册K线布局变化监听
  StreamSubscription bindChartTypeListener(void Function(dynamic) function) {
    return typeController.stream.listen(function);
  }

  ///注册改变k线位置监听
  StreamSubscription bindTranslateListener(void Function(double) function) {
    return translateController.stream.listen(function);
  }

  ///重置数据 当数据发生变化时调用
  ///[KLineEntity]数据模型
  void resetData(List<KLineEntity>? data, {bool resetTranslate = false}) {
    dataLength = data?.length ?? 0;
    this.data
      ..clear()
      ..addAll(data ?? []);
    if (resetTranslate) {
      /// 是否使用动画重置
      changeTranslate(double.maxFinite);
    }
    sendPort.send(data);
  }

  ///chart显示组合类型 会自动根据类型切换对应的类型
  /// [ChartGroupType]  主图成交量指标视图显示
  /// [ChartSenType]    附图类型显示
  /// [ChartDisplayType]  K线还是折线图
  /// [MainDisplayType]  主图指标显示
  /// [CrossType]  十字线显示模式
  /// [XAxisType]  X轴滑动模式
  /// [TapType]  选中手势点击模式
  void changeType(dynamic type) {
    typeController.add(type);
  }

  ///X轴平移变化
  void changeTranslate(double translate) {
    translateController.add(translate);
  }

  /// 发往指标计算 isolate 的端口。
  late SendPort sendPort;

  /// 创建适配器，并在后台 isolate 中计算指标。
  DataAdapter() {
    _initReceive();
  }

  /// init listeners
  void _initReceive() async {
    ReceivePort receivePort = ReceivePort();
    receivePort.listen((message) {
      if (message is SendPort) {
        sendPort = message;
      } else if (message is List<KLineEntity>) {
        data
          ..clear()
          ..addAll(message);
        debugPrint(runtimeType.toString());
        dataController.add(1);
      }
    });
    isolate ??= await Isolate.spawn(
      _isolateFuture,
      receivePort.sendPort,
    );
  }

  /// 停止指标计算 isolate。
  void dispose() {
    isolate?.kill();
  }
}

/// new thread
/// [sendPort]  sendPort [SendPort]
void _isolateFuture(SendPort sendPort) {
  ReceivePort receivePort = ReceivePort();

  receivePort.listen((message) {
    if (message is List<KLineEntity>) {
      DataUtil.calculate(message);
      sendPort.send(message);
    }
  });

  sendPort.send(receivePort.sendPort);
}
