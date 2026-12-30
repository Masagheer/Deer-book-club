import 'package:flutter/widgets.dart';

/// Where the share sheet points to. An iPad refuses to open it without this.
Rect? shareOrigin(BuildContext context) {
  final box = context.findRenderObject() as RenderBox?;
  return box == null || !box.hasSize
      ? null
      : box.localToGlobal(Offset.zero) & box.size;
}
