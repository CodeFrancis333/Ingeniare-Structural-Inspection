# Software Requirements Specification (SRS)

## 1. Overview
**Product**: Tablet-first structural modelling and site inspection app (offline-first)
**Version**: V1
**Primary Purpose**: Field modelling, as-built capture, inspection documentation, and structured data storage for future export.
**Non-Goals**: Full structural analysis, FEM solver, live collaboration, or direct ETABS/MIDAS/STAAD export.

## 2. Scope
### Included (V1)
- Project creation and management (create, open, rename, duplicate, archive, delete)
- Grid and level setup
- Section and material library (project-level)
- Structural modelling (plan-based 2D)
- Property assignment to elements
- Inspection data capture (notes, defects, dimensions, severity, photos)
- Autosave and manual save
- Import/export of portable `.smod` files

### Excluded (V1)
- Cloud sync
- Live collaboration
- Web platform
- FEM analysis
- Code checks and design
- Direct export to ETABS/MIDAS/STAAD

## 3. Target Users
- Structural engineers
- Inspectors
- LGU engineers
- Drafters supporting field teams
- Consultants for site evaluation/retrofit

## 4. Primary Goals
- Fully offline on tablet
- Fast modelling during inspection
- Easy property assignment
- Structured project save/open
- Future-ready data model for export

## 5. Secondary Goals
- Clean engineering workflow
- Practical touch UI
- Reusable section library
- Compatibility with future web backend

## 6. User Workflows
### A. Project Creation
1. Open app
2. Tap **New Project**
3. Enter: name, location, client, structure type, units, default materials
4. App creates local project and opens workspace

### B. Grid Setup
1. Open **Grid Tool**
2. Add horizontal and vertical lines
3. Label axes (A, B, C / 1, 2, 3)
4. Input spacing numerically or by drag
5. App generates snap intersections

### C. Levels
1. Open **Levels Panel**
2. Add/edit levels and elevations
3. Set active level
4. View updates to active level

### D. Section Properties
1. Open **Section Library**
2. Create RC/steel sections
3. Input dimensions/material
4. Save to project library

### E. Modelling
1. Select tool (beam/column/wall/slab/footing/brace)
2. Place elements with grid snapping
3. Edit geometry as needed

### F. Assignment
1. Select elements
2. Assign section/material/level/tags
3. Visual updates reflect assignment

### G. Inspection
1. Select element
2. Open **Inspection Panel**
3. Add condition, notes, dimensions, defect type, severity, recommendation, photos

### H. Save
1. Autosave locally
2. Manual **Save as File** to `.smod`
3. File is portable for upload later

## 7. Screens
1. Startup: recent projects, new project, open/import file
2. Project dashboard
3. Modelling workspace
4. Grid manager
5. Levels manager
6. Section library
7. Properties panel
8. Inspection panel
9. Project browser
10. Export/save screen

## 8. UI Layout (Tablet Landscape)
- Left: project tree, levels, layers, sections
- Center: drawing canvas
- Right: properties/inspection details
- Bottom: tool ribbon

## 9. Functional Requirements
### Project Management
- Create/open/rename/duplicate/archive/delete projects
- Autosave and manual save
- Import/export `.smod`

### Modelling
- Grid lines and snapping
- Levels and active floor
- Nodes and elements (beam/column/wall/slab/footing/brace)
- Basic edit tools (move/copy/offset/trim/split/join)
- Undo/redo

### Section/Material
- Project-level section library
- Template RC/steel sections
- Assign to multiple elements

### Inspection
- Per-element notes and tags
- Defect type and severity
- Dimensions observed
- Photos with metadata
- Timestamp and inspector name

### View/Controls
- Zoom/pan
- Layer/level filtering
- Labels on/off
- Selection filters

### File Management
- Portable `.smod` package
- Version-aware format
- Import validation

## 10. Non-Functional Requirements
- Offline operation
- Tablet-optimized performance
- Data integrity with autosave and recovery
- Extensible data model for future export

## 11. Validation Rules
- Beam requires start and end nodes
- Slab polygons must be closed
- Columns must have placement point
- Section assignment must match element type
- Level must exist before assigning elements

## 12. Risks
- Canvas precision for touch input
- Snapping accuracy
- Undo/redo complexity
- Schema migration risk

## 13. MVP Definition
- Project browser
- Grid and levels
- Core element tools
- Section library + assignment
- Inspection notes/photos
- `.smod` import/export
- Undo/redo
