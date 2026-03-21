import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import '../../materials/domain/material.dart' as mat;
import '../../materials/presentation/materials_provider.dart';
import '../../projects/domain/project.dart';
import '../data/aisc_shape_catalog.dart';
import '../domain/section.dart';
import 'sections_provider.dart';

class SectionsPanel extends ConsumerWidget {
  final String projectId;

  const SectionsPanel({super.key, required this.projectId});

  void _showMessage(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> _addSection(BuildContext context, WidgetRef ref) async {
    final nameController = TextEditingController();
    final widthController = TextEditingController();
    final depthController = TextEditingController();
    final diameterController = TextEditingController();
    String sectionSource = 'rc';
    String category = 'beam';
    String shape = 'rectangular';
    String? materialId;
    AiscShape? selectedSteelShape;

    final project = await ref.read(projectRepositoryProvider).getById(projectId);
    final materials = await ref.read(materialsProvider(projectId).future);
    final concreteMaterials = materials.where(_isConcrete).toList(growable: false);
    final steelMaterials = materials.where(_isSteel).toList(growable: false);

    if (concreteMaterials.isNotEmpty) {
      materialId = concreteMaterials.first.id;
    }

    if (!context.mounted) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            final candidateMaterials = sectionSource == 'rc' ? concreteMaterials : steelMaterials;
            if (!candidateMaterials.any((material) => material.id == materialId)) {
              materialId = candidateMaterials.isEmpty ? null : candidateMaterials.first.id;
            }

            final isCircular = shape == 'circular';
            final projectUnits = project?.units ?? 'Metric';

            return AlertDialog(
              title: const Text('Add Section'),
              content: SizedBox(
                width: 440,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      DropdownButtonFormField<String>(
                        initialValue: sectionSource,
                        decoration: const InputDecoration(labelText: 'Section Source'),
                        items: const [
                          DropdownMenuItem(value: 'rc', child: Text('Reinforced Concrete')),
                          DropdownMenuItem(value: 'steel', child: Text('Steel AISC')),
                        ],
                        onChanged: (value) {
                          if (value == null) return;
                          setState(() => sectionSource = value);
                        },
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        initialValue: category,
                        decoration: const InputDecoration(labelText: 'Category'),
                        items: const [
                          DropdownMenuItem(value: 'beam', child: Text('Beam')),
                          DropdownMenuItem(value: 'column', child: Text('Column')),
                          DropdownMenuItem(value: 'brace', child: Text('Brace')),
                          DropdownMenuItem(value: 'wall', child: Text('Wall')),
                          DropdownMenuItem(value: 'slab', child: Text('Slab')),
                          DropdownMenuItem(value: 'footing', child: Text('Footing')),
                        ],
                        onChanged: (value) {
                          if (value == null) return;
                          setState(() => category = value);
                        },
                      ),
                      const SizedBox(height: 12),
                      if (sectionSource == 'rc') ...[
                        TextField(
                          controller: nameController,
                          decoration: const InputDecoration(
                            labelText: 'Name',
                            helperText: 'Leave blank to auto-generate a user-defined RC section name.',
                          ),
                        ),
                        const SizedBox(height: 12),
                        DropdownButtonFormField<String>(
                          initialValue: shape,
                          decoration: const InputDecoration(labelText: 'Shape'),
                          items: const [
                            DropdownMenuItem(value: 'rectangular', child: Text('Rectangular')),
                            DropdownMenuItem(value: 'circular', child: Text('Circular')),
                          ],
                          onChanged: (value) {
                            if (value == null) return;
                            setState(() => shape = value);
                          },
                        ),
                        const SizedBox(height: 12),
                        DropdownButtonFormField<String>(
                          initialValue: materialId,
                          decoration: const InputDecoration(labelText: 'Concrete Material'),
                          items: [
                            for (final material in concreteMaterials)
                              DropdownMenuItem(value: material.id, child: Text(material.name)),
                          ],
                          onChanged: (value) => setState(() => materialId = value),
                        ),
                        const SizedBox(height: 12),
                        if (isCircular)
                          TextField(
                            controller: diameterController,
                            decoration: const InputDecoration(labelText: 'Diameter'),
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          )
                        else ...[
                          TextField(
                            controller: widthController,
                            decoration: InputDecoration(labelText: category == 'wall' ? 'Thickness' : 'Width'),
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: depthController,
                            decoration: InputDecoration(labelText: category == 'slab' ? 'Thickness / Depth' : 'Depth'),
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          ),
                        ],
                      ],
                      if (sectionSource == 'steel') ...[
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: Theme.of(context).colorScheme.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: const Color(0xFFD9E1DE)),
                          ),
                          child: Text(
                            'Using bundled ${projectUnits.toLowerCase()} AISC v16 database. Width/depth is derived from the selected steel shape.',
                          ),
                        ),
                        const SizedBox(height: 12),
                        DropdownButtonFormField<String>(
                          initialValue: materialId,
                          decoration: const InputDecoration(labelText: 'Steel Material'),
                          items: [
                            for (final material in steelMaterials)
                              DropdownMenuItem(value: material.id, child: Text(material.name)),
                          ],
                          onChanged: (value) => setState(() => materialId = value),
                        ),
                        const SizedBox(height: 12),
                        OutlinedButton.icon(
                          onPressed: () async {
                            final picked = await _showAiscShapePicker(context, project);
                            if (picked == null) return;
                            setState(() => selectedSteelShape = picked);
                          },
                          icon: const Icon(Icons.view_list_outlined),
                          label: Text(selectedSteelShape == null ? 'Select AISC Shape' : selectedSteelShape!.label),
                        ),
                        if (selectedSteelShape != null) ...[
                          const SizedBox(height: 12),
                          Text(selectedSteelShape!.subtitle, style: Theme.of(context).textTheme.bodyMedium),
                        ],
                      ],
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
                FilledButton(
                  onPressed: () {
                    if (sectionSource == 'steel' && selectedSteelShape == null) return;
                    Navigator.pop(context, true);
                  },
                  child: const Text('Add'),
                ),
              ],
            );
          },
        );
      },
    );

    if (confirmed != true) return;
    if (!context.mounted) return;
    if (materialId == null) {
      _showMessage(context, 'Select a material before adding a section.');
      return;
    }

    late final Section section;
    if (sectionSource == 'steel') {
      final steelShape = selectedSteelShape;
      if (steelShape == null) {
        _showMessage(context, 'Select an AISC shape before adding a steel section.');
        return;
      }
      section = Section(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        name: steelShape.label,
        category: category,
        materialId: materialId!,
        width: steelShape.flangeWidth,
        depth: steelShape.depth,
        sectionSource: 'aisc_v16',
        shapeType: steelShape.type,
        metadata: {
          'standard_label': steelShape.standardLabel,
          'units': steelShape.units,
          'area': steelShape.area,
          'weight': steelShape.weight,
          'dims': {
            'd': steelShape.depth,
            'bf': steelShape.flangeWidth,
            'tf': steelShape.flangeThickness,
            'tw': steelShape.webThickness,
          },
        },
      );
    } else {
      final isCircular = shape == 'circular';
      final width =
          isCircular ? double.tryParse(diameterController.text.trim()) : double.tryParse(widthController.text.trim());
      final depth = isCircular ? width : double.tryParse(depthController.text.trim());
      if (isCircular) {
        if (width == null || width <= 0) {
          _showMessage(context, 'Circular RC sections require a positive diameter.');
          return;
        }
      } else {
        if (width == null || width <= 0) {
          _showMessage(context, '${category == 'wall' ? 'Thickness' : 'Width'} must be greater than 0.');
          return;
        }
        if (depth == null || depth <= 0) {
          _showMessage(context, '${category == 'slab' ? 'Thickness / Depth' : 'Depth'} must be greater than 0.');
          return;
        }
      }
      final generatedName = _buildRcSectionName(
        category: category,
        shape: shape,
        width: width,
        depth: depth,
      );
      section = Section(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        name: nameController.text.trim().isEmpty ? generatedName : nameController.text.trim(),
        category: category,
        materialId: materialId!,
        width: width,
        depth: depth,
        sectionSource: 'user_defined',
        shapeType: shape,
        metadata: {
          'units': project?.units,
          'shape': shape,
          'dims': shape == 'circular'
              ? {
                  'diameter': width,
                }
              : {
                  'width': width,
                  'depth': depth,
                },
        },
      );
    }

    await ref.read(sectionRepositoryProvider).create(section, projectId);
    if (!context.mounted) return;
    _showMessage(context, 'Section added.');
  }

  Future<AiscShape?> _showAiscShapePicker(BuildContext context, Project? project) async {
    final catalog = await AiscShapeCatalog.loadForUnits(project?.units ?? 'Metric');
    if (!context.mounted) return null;

    return showDialog<AiscShape>(
      context: context,
      builder: (context) => _AiscShapePickerDialog(catalog: catalog),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sectionsAsync = ref.watch(sectionsProvider(projectId));

    return ExpansionTile(
      title: const Text('Section Library'),
      subtitle: const Text('RC user-defined, steel from AISC v16'),
      children: [
        sectionsAsync.when(
          data: (sections) {
            if (sections.isEmpty) {
              return const ListTile(title: Text('No sections yet'));
            }
            return Column(
              children: [
                for (final section in sections)
                  ListTile(
                    dense: true,
                    title: Text(section.name),
                    subtitle: Text(_sectionSubtitle(section)),
                  ),
              ],
            );
          },
          loading: () => const Padding(
            padding: EdgeInsets.all(12),
            child: CircularProgressIndicator(),
          ),
          error: (err, stack) => ListTile(title: Text('Error: $err')),
        ),
        TextButton.icon(
          onPressed: () => _addSection(context, ref),
          icon: const Icon(Icons.add),
          label: const Text('Add Section'),
        ),
      ],
    );
  }

  static bool _isConcrete(mat.Material material) {
    final type = material.type.toLowerCase();
    return type.contains('concrete') || type == 'rc';
  }

  static bool _isSteel(mat.Material material) {
    return material.type.toLowerCase().contains('steel');
  }

  static String _buildRcSectionName({
    required String category,
    required String shape,
    required double? width,
    required double? depth,
  }) {
    final categoryLabel = category[0].toUpperCase() + category.substring(1);
    if (shape == 'circular') {
      final diameter = width == null ? '?' : _numberLabel(width);
      return 'RC $categoryLabel Circular D$diameter';
    }
    final widthLabel = width == null ? '?' : _numberLabel(width);
    final depthLabel = depth == null ? '?' : _numberLabel(depth);
    return 'RC $categoryLabel Rect $widthLabel x $depthLabel';
  }

  static String _sectionDimensions(Section section) {
    final width = section.width;
    final depth = section.depth;
    if (width == null && depth == null) return 'Dimensions not set';
    if (width != null && depth != null && (width - depth).abs() < 0.0001 && section.name.toLowerCase().contains('circular')) {
      return 'D ${_numberLabel(width)}';
    }
    if (width != null && depth != null) {
      return '${_numberLabel(width)} x ${_numberLabel(depth)}';
    }
    return _numberLabel(width ?? depth!);
  }

  static String _numberLabel(double value) {
    return value.truncateToDouble() == value ? value.toStringAsFixed(0) : value.toStringAsFixed(2);
  }

  static String _sectionSubtitle(Section section) {
    final parts = <String>[
      section.category,
      section.sectionSource == 'aisc_v16' ? 'AISC ${section.shapeType}' : 'RC ${section.shapeType}',
      _sectionDimensions(section),
    ];
    if (section.area != null) {
      parts.add('A ${_numberLabel(section.area!)}');
    }
    if (section.weight != null) {
      parts.add('W ${_numberLabel(section.weight!)}');
    }
    return parts.join(' | ');
  }
}

class _AiscShapePickerDialog extends StatefulWidget {
  const _AiscShapePickerDialog({required this.catalog});

  final AiscShapeCatalog catalog;

  @override
  State<_AiscShapePickerDialog> createState() => _AiscShapePickerDialogState();
}

class _AiscShapePickerDialogState extends State<_AiscShapePickerDialog> {
  final _searchController = TextEditingController();
  String _typeFilter = 'All';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final typeOptions = <String>{'All', ...widget.catalog.shapes.map((shape) => shape.type)}.toList()..sort();
    final query = _searchController.text.trim().toLowerCase();
    final shapes = widget.catalog.shapes.where((shape) {
      final matchesType = _typeFilter == 'All' || shape.type == _typeFilter;
      final matchesQuery = query.isEmpty ||
          shape.label.toLowerCase().contains(query) ||
          shape.standardLabel.toLowerCase().contains(query);
      return matchesType && matchesQuery;
    }).take(250).toList(growable: false);

    return AlertDialog(
      title: Text('${widget.catalog.source} ${widget.catalog.units}'),
      content: SizedBox(
        width: 640,
        height: 520,
        child: Column(
          children: [
            TextField(
              controller: _searchController,
              decoration: const InputDecoration(
                labelText: 'Search shape',
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _typeFilter,
              decoration: const InputDecoration(labelText: 'Shape Type'),
              items: [
                for (final option in typeOptions)
                  DropdownMenuItem(value: option, child: Text(option)),
              ],
              onChanged: (value) {
                if (value == null) return;
                setState(() => _typeFilter = value);
              },
            ),
            const SizedBox(height: 12),
            Expanded(
              child: ListView.separated(
                itemCount: shapes.length,
                separatorBuilder: (_, index) => const Divider(height: 1),
                itemBuilder: (context, index) {
                  final shape = shapes[index];
                  return ListTile(
                    title: Text(shape.label),
                    subtitle: Text(shape.subtitle),
                    trailing: Text(shape.type),
                    onTap: () => Navigator.pop(context, shape),
                  );
                },
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close')),
      ],
    );
  }
}
