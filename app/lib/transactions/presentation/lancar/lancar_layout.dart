import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

const _minMiddleHeight = 96.0;

class LancarLayout extends StatelessWidget {
  const LancarLayout({
    required this.header,
    required this.value,
    required this.middle,
    required this.footer,
    super.key,
  });

  final Widget header;
  final Widget value;
  final Widget middle;
  final Widget footer;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => SingleChildScrollView(
      key: const Key('lancar-scroll'),
      child: _FillOrGrow(
        viewportHeight: constraints.maxHeight,
        children: [header, value, middle, footer],
      ),
    ),
  );
}

class _FillOrGrow extends MultiChildRenderObjectWidget {
  const _FillOrGrow({required this.viewportHeight, required super.children});

  final double viewportHeight;

  @override
  _RenderFillOrGrow createRenderObject(BuildContext context) =>
      _RenderFillOrGrow(viewportHeight);

  @override
  void updateRenderObject(BuildContext context, _RenderFillOrGrow object) =>
      object.viewportHeight = viewportHeight;
}

class _SlotData extends ContainerBoxParentData<RenderBox> {}

class _RenderFillOrGrow extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _SlotData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _SlotData> {
  _RenderFillOrGrow(this._viewportHeight);

  double _viewportHeight;

  set viewportHeight(double value) {
    if (value == _viewportHeight) return;
    _viewportHeight = value;
    markNeedsLayout();
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _SlotData) child.parentData = _SlotData();
  }

  @override
  void performLayout() {
    final [header, value, middle, footer] = getChildrenAsList();
    final width = BoxConstraints.tightFor(width: constraints.maxWidth);
    var fixedHeight = 0.0;
    for (final child in [header, value, footer]) {
      child.layout(width, parentUsesSize: true);
      fixedHeight += child.size.height;
    }
    final room = math.max(0.0, _viewportHeight - fixedHeight);
    middle.layout(
      room < _minMiddleHeight ? width : width.tighten(height: room),
      parentUsesSize: true,
    );
    var top = 0.0;
    for (final child in [header, value, middle, footer]) {
      (child.parentData! as _SlotData).offset = Offset(0, top);
      top += child.size.height;
    }
    size = constraints.constrain(Size(constraints.maxWidth, top));
  }

  @override
  void paint(PaintingContext context, Offset offset) =>
      defaultPaint(context, offset);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);
}
