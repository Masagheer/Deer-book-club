import 'package:flutter/material.dart';

/// Single source of truth for "hold to edit/delete" mode on the home page.
///
/// One controller, many subscribers: the book thumbnails, the checkboxes,
/// the plus/trash button, and the wiggle animation all listen to this and
/// react to the same underlying gesture without needing to talk to each
/// other directly.
class LibraryEditController extends ChangeNotifier {
  bool _isEditMode = false;
  final Set<String> _selectedPaths = {};
  String? _draggingPath;

  // 0 = far from the bin, 1 = right on top of it. Drives glow/scale/rotate.
  double _dragProximity = 0.0;
  Offset _dragGlobalPosition = Offset.zero;

  void Function(Set<String> paths)? _deleteHandler;

  // use get because _isEditMode is private
  bool get isEditMode => _isEditMode;
  // use get because _selectedPaths is private and we are not letting it be modified
  Set<String> get selectedPaths => Set.unmodifiable(_selectedPaths);
  int get selectionCount => _selectedPaths.length;
  String? get draggingPath => _draggingPath;
  bool get isDragging => _draggingPath != null;
  double get dragProximity => _dragProximity;
  Offset get dragGlobalPosition => _dragGlobalPosition;

  bool isSelected(String path) => _selectedPaths.contains(path);

  /// Fired the moment a LongPressDraggable actually starts moving.
  /// Enters edit mode (if not already in it) and marks that book as
  /// both "being dragged" and "selected".
  void beginHoldAndDrag(String path) {
    _isEditMode = true;
    _draggingPath = path;
    _selectedPaths.add(path);
    notifyListeners();
  }

  // same as begingHoldAndDrag 
  void enterEditMode(String path) {
    _isEditMode = true;
    _selectedPaths.add(path);
    notifyListeners();
  }

  void toggleSelected(String path) {
    if (!_isEditMode) return;
    if (_selectedPaths.contains(path)) {
      _selectedPaths.remove(path);
    } else {
      _selectedPaths.add(path);
    }
    notifyListeners();
  }

  void updateDragProximity(double proximity, Offset globalPosition) {
    _dragProximity = proximity.clamp(0.0, 1.0);
    _dragGlobalPosition = globalPosition;
    notifyListeners();
  }

  void endDrag() {
    _draggingPath = null;
    _dragProximity = 0;
    notifyListeners();
  }

  void exitEditMode() {
    _isEditMode = false;
    _selectedPaths.clear();
    _draggingPath = null;
    _dragProximity = 0;
    notifyListeners();
  }

  /// The list that owns the AnimatedList registers itself here so the
  /// trash button / drop target can trigger a real removal animation
  /// without holding a direct reference to that widget's state.
  void registerDeleteHandler(void Function(Set<String> paths) handler) {
    _deleteHandler = handler;
  }

  void unregisterDeleteHandler() {
    _deleteHandler = null;
  }

  void requestDelete(Set<String> paths) {
    if (paths.isEmpty) return;
    _deleteHandler?.call(paths);
  }
}

/// Makes the controller available to the whole subtree via
/// `LibraryEditScope.of(context)`, and rebuilds dependents automatically
/// whenever it calls notifyListeners().
class LibraryEditScope extends InheritedNotifier<LibraryEditController> {
  const LibraryEditScope({
    super.key,
    required LibraryEditController controller,
    required Widget child,
  }) : super(notifier: controller, child: child);

  static LibraryEditController of(BuildContext context) {
    final scope =
        context.dependOnInheritedWidgetOfExactType<LibraryEditScope>();
    assert(scope != null, 'LibraryEditScope not found above this context');
    return scope!.notifier!;
  }
}