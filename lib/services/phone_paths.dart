/// iPhones and iPads give the app's folder a new name with every update, so a
/// full path saved before an update no longer exists afterwards. The part from
/// [folder] on stays the same: this puts it behind today's [base] folder.
///
/// On Android the folder never changes, so the path comes back as it was.
String movedPath(String saved, {required String base, required String folder}) {
  final i = saved.indexOf('/$folder/');
  return i == -1 ? saved : '$base${saved.substring(i)}';
}
