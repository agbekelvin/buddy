import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'tool_ui.dart';

const _phone = MethodChannel('buddy/overlay');

/// Saves a file to Downloads. Folders are saved as a zip.
Future<String> saveToDownloads(String path) async =>
    await _phone.invokeMethod<String>('save_download', {'path': path}) ?? 'Could not save.';

class FilesScreen extends StatelessWidget {
  const FilesScreen({super.key});

  Future<List<FileSystemEntity>> load() async {
    final root = Directory('${await _phone.invokeMethod<String>('files_dir')}/projects');
    if (!await root.exists()) return [];
    final all = await root.list(recursive: true, followLinks: false).toList();
    return all..sort((a, b) => a.path.compareTo(b.path));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Files')),
        body: FutureBuilder<List<FileSystemEntity>>(
          future: load(),
          builder: (context, snap) {
            final items = snap.data ?? [];
            if (items.isEmpty) return const Center(child: Text('No files yet. Ask Buddy to create some.'));
            return ListView(children: [
              for (final item in items)
                ListTile(
                  dense: true,
                  leading: Icon(item is Directory ? Icons.folder : Icons.description_outlined),
                  title: Text(item.path.split('/projects/').last),
                  onTap: item is! File
                      ? null
                      : () async {
                          String text;
                          try {
                            text = await item.readAsString();
                          } catch (_) {
                            text = 'This file is not text.';
                          }
                          if (context.mounted) showFull(context, item.path.split('/').last, text);
                        },
                  trailing: IconButton(
                    tooltip: item is Directory ? 'Download as zip' : 'Download',
                    icon: Icon(item is Directory ? Icons.folder_zip_outlined : Icons.download),
                    onPressed: () async {
                      final messenger = ScaffoldMessenger.of(context);
                      final result = await saveToDownloads(item.path);
                      messenger.showSnackBar(SnackBar(content: Text(result)));
                    },
                  ),
                ),
            ]);
          },
        ),
      );
}
