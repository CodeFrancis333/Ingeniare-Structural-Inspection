# Database Schema Document (SQLite via Drift)

## 1. Overview
Relational schema for offline storage. All tables are scoped per `project_id` except `app_settings`.

## 2. Entities
### projects
- id (PK)
- name
- location
- client
- structure_type
- units
- created_at
- updated_at

### levels
- id (PK)
- project_id (FK -> projects.id)
- name
- elevation
- sort_order

### grid_lines
- id (PK)
- project_id (FK -> projects.id)
- axis_type (enum: horizontal, vertical)
- label
- position
- rotation
- start_x
- start_y
- end_x
- end_y

### materials
- id (PK)
- project_id (FK -> projects.id)
- name
- type
- grade
- unit_weight
- notes

### sections
- id (PK)
- project_id (FK -> projects.id)
- name
- category (beam/column/slab/wall/footing/brace)
- material_id (FK -> materials.id)
- shape_type
- width
- depth
- thickness
- diameter
- metadata_json

### nodes
- id (PK)
- project_id (FK -> projects.id)
- level_id (FK -> levels.id)
- x
- y
- z

### elements
- id (PK)
- project_id (FK -> projects.id)
- level_id (FK -> levels.id)
- type (beam/column/wall/slab/footing/brace)
- start_node_id (FK -> nodes.id)
- end_node_id (FK -> nodes.id)
- section_id (FK -> sections.id)
- material_id (FK -> materials.id)
- orientation
- tag
- remarks

### panels
- id (PK)
- project_id (FK -> projects.id)
- level_id (FK -> levels.id)
- type (slab/wall)
- polygon_json
- section_id (FK -> sections.id)
- material_id (FK -> materials.id)

### openings
- id (PK)
- project_id (FK -> projects.id)
- panel_id (FK -> panels.id)
- polygon_json

### inspections
- id (PK)
- project_id (FK -> projects.id)
- target_type (element/panel/node)
- target_id
- condition_rating
- defect_type
- severity
- notes
- measured_dimensions_json
- recommendation
- created_at

### attachments
- id (PK)
- project_id (FK -> projects.id)
- target_type (element/panel/node/inspection)
- target_id
- file_path
- file_type
- caption
- created_at

### app_settings
- id (PK)
- key
- value

## 3. Relationships
- One project has many levels, grid lines, materials, sections, nodes, elements, panels, openings, inspections, attachments.
- Elements reference nodes, sections, and materials.
- Panels reference sections and materials.
- Openings belong to panels.
- Inspections and attachments reference a target object by type/id.

## 4. Indexes (Recommended)
- levels.project_id
- grid_lines.project_id
- materials.project_id
- sections.project_id
- nodes.project_id
- elements.project_id
- panels.project_id
- openings.project_id
- inspections.project_id
- attachments.project_id
- elements.level_id
- panels.level_id

## 5. Notes
- Use JSON fields for variable geometry and inspection measurements.
- Prefer storing attachments as files with paths in DB, not blobs.
- Ensure cascading deletes at the application layer to avoid orphan records.
