import 'dart:io';
import 'package:flutter/services.dart';
import 'files.dart';
import 'store.dart';

const _phone = MethodChannel('buddy/overlay');

Future<String> _files() async => (await _phone.invokeMethod<String>('files_dir'))!;

Future<void> _copy(Directory from, Directory to) async {
  await to.create(recursive: true);
  if (!await from.exists()) return;
  await for (final item in from.list(followLinks: false)) {
    final path = '${to.path}/${item.uri.pathSegments.lastWhere((s) => s.isNotEmpty)}';
    if (item is Directory) await _copy(item, Directory(path));
    if (item is File) await item.copy(path);
  }
}

Future<void> _replace(String from, String to) async {
  final target = Directory(to);
  if (await target.exists()) await target.delete(recursive: true);
  await _copy(Directory(from), target);
}

/// Copy of the projects folder taken before Buddy changes files.
Future<void> backupProjects() async {
  final root = await _files();
  await _replace('$root/projects', '$root/undo');
}

Future<String> undoChanges() async {
  final root = await _files();
  if (!await Directory('$root/undo').exists()) return 'Nothing to undo yet.';
  await _replace('$root/undo', '$root/projects');
  return 'Files restored to before Buddy’s last change.';
}

/// One readable Markdown file per chat, zipped into Downloads.
Future<String> exportChats(Store store) async {
  final folder = Directory('${await _files()}/projects/chats');
  await folder.create(recursive: true);
  for (final chat in store.chats) {
    final body = chat.messages.map((m) => '## ${m.me ? store.name : store.botName}\n\n${m.text}').join('\n\n');
    await File('${folder.path}/${chat.id}.md').writeAsString('# ${chat.title}\n\n$body\n');
  }
  return saveToDownloads(folder.path);
}
