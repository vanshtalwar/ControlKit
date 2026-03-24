import 'rect.dart';
import 'offset.dart';

class AccessibilityNodeInfo {
  final String? packageName;
  final String? className;
  final String? text;
  final String? contentDescription;
  final String? viewIdResourceName;
  final Rect bounds;
  final bool isClickable;
  final bool isEnabled;
  final bool isFocusable;
  final bool isFocused;
  final bool isScrollable;
  final bool isChecked;
  final int childCount;
  final List<AccessibilityNodeInfo> children;

  const AccessibilityNodeInfo({
    this.packageName,
    this.className,
    this.text,
    this.contentDescription,
    this.viewIdResourceName,
    required this.bounds,
    this.isClickable = false,
    this.isEnabled = false,
    this.isFocusable = false,
    this.isFocused = false,
    this.isScrollable = false,
    this.isChecked = false,
    this.childCount = 0,
    this.children = const [],
  });

  factory AccessibilityNodeInfo.fromMap(Map<String, dynamic> map) {
    final boundsMap = map['bounds'] as Map<String, dynamic>? ?? {};
    final childrenList = map['children'] as List<dynamic>? ?? [];

    return AccessibilityNodeInfo(
      packageName: map['packageName'] as String?,
      className: map['className'] as String?,
      text: map['text'] as String?,
      contentDescription: map['contentDescription'] as String?,
      viewIdResourceName: map['viewIdResourceName'] as String?,
      bounds: Rect.fromMap(boundsMap),
      isClickable: map['isClickable'] as bool? ?? false,
      isEnabled: map['isEnabled'] as bool? ?? false,
      isFocusable: map['isFocusable'] as bool? ?? false,
      isFocused: map['isFocused'] as bool? ?? false,
      isScrollable: map['isScrollable'] as bool? ?? false,
      isChecked: map['isChecked'] as bool? ?? false,
      childCount: map['childCount'] as int? ?? 0,
      children: childrenList
          .map((e) => AccessibilityNodeInfo.fromMap(e as Map<String, dynamic>))
          .toList(),
    );
  }

  Offset get center => bounds.center;

  Map<String, dynamic> toMap() {
    return {
      'packageName': packageName,
      'className': className,
      'text': text,
      'contentDescription': contentDescription,
      'viewIdResourceName': viewIdResourceName,
      'bounds': bounds.toMap(),
      'isClickable': isClickable,
      'isEnabled': isEnabled,
      'isFocusable': isFocusable,
      'isFocused': isFocused,
      'isScrollable': isScrollable,
      'isChecked': isChecked,
      'childCount': childCount,
      'children': children.map((e) => e.toMap()).toList(),
    };
  }

  @override
  String toString() =>
      'AccessibilityNodeInfo(text: $text, className: $className, bounds: $bounds)';
}
