import 'dart:io';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

/// Keeps app-owned photo copies. The database stores only the file name.
class ImageStore {
  ImageStore([this._root = getApplicationDocumentsDirectory]);
  final Future<Directory> Function() _root;

  Future<File> file(String name) async =>
      File(p.join((await _root()).path, 'images', name));

  Future<String> save(String source) async {
    final name = '${const Uuid().v4()}${p.extension(source)}';
    final target = await file(name);
    await target.parent.create(recursive: true);
    await File(source).copy(target.path);
    return name;
  }

  Future<void> clear() async {
    final dir = Directory(p.join((await _root()).path, 'images'));
    if (await dir.exists()) await dir.delete(recursive: true);
  }

  Future<void> delete(String name) async {
    final f = await file(name);
    if (await f.exists()) await f.delete();
  }
}
