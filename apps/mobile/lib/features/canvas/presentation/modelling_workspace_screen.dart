import 'package:flutter/material.dart';

import '../../grids/presentation/grids_panel.dart';
import '../../levels/presentation/levels_panel.dart';

class ModellingWorkspaceScreen extends StatelessWidget {
  final String projectId;

  const ModellingWorkspaceScreen({super.key, required this.projectId});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Modelling Workspace'),
      ),
      body: Row(
        children: [
          SizedBox(
            width: 280,
            child: ListView(
              children: [
                const ListTile(
                  title: Text('Project Tree'),
                  subtitle: Text('Project structure here'),
                ),
                LevelsPanel(projectId: projectId),
                GridsPanel(projectId: projectId),
                const ListTile(
                  title: Text('Section Library'),
                  subtitle: Text('Coming soon'),
                ),
              ],
            ),
          ),
          const VerticalDivider(width: 1),
          Expanded(
            child: Container(
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              child: const Center(
                child: Text('Canvas area'),
              ),
            ),
          ),
          const VerticalDivider(width: 1),
          SizedBox(
            width: 300,
            child: ListView(
              children: const [
                ListTile(
                  title: Text('Properties'),
                  subtitle: Text('Selection properties'),
                ),
                Divider(height: 1),
                ListTile(
                  title: Text('Inspection'),
                  subtitle: Text('Inspection details'),
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: BottomAppBar(
        child: SizedBox(
          height: 56,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: const [
              Icon(Icons.mouse),
              Icon(Icons.grid_on),
              Icon(Icons.timeline),
              Icon(Icons.crop_square),
              Icon(Icons.layers),
              Icon(Icons.note_add),
              Icon(Icons.save),
            ],
          ),
        ),
      ),
    );
  }
}
