import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'smod_importer.dart';

class ImportButton extends ConsumerWidget {
  final String projectId;

  const ImportButton({super.key, required this.projectId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return IconButton(
      tooltip: 'Import .smod',
      icon: const Icon(Icons.upload_file),
      onPressed: () async {
        final ok = await importSmod(projectId: projectId, ref: ref);
        if (!context.mounted) return;
        if (ok) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Import complete')));
        } else {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Import cancelled')));
        }
      },
    );
  }
}
