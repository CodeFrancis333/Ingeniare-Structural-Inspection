# .smod File Format Specification

## 1. Overview
`.smod` is a portable project package for structural modelling and inspection data. It is a ZIP archive containing JSON files and attachments.

## 2. File Extension
- Extension: `.smod`
- Meaning: Structural Model

## 3. Package Structure
```
project.smod
├── manifest.json
├── project.json
├── levels.json
├── grids.json
├── materials.json
├── sections.json
├── nodes.json
├── elements.json
├── panels.json
├── openings.json
├── inspections.json
├── attachments.json
└── attachments/
    ├── <binary files>
```

## 4. Manifest
`manifest.json` contains format and version metadata.

Example:
```
{
  "format": "SMOD",
  "format_version": "1.0.0",
  "app_version": "0.1.0",
  "project_name": "Municipal Hall Inspection",
  "created_at": "2026-03-15T10:00:00Z",
  "updated_at": "2026-03-15T11:15:00Z",
  "units": "metric"
}
```

## 5. JSON Files
Each JSON file contains an array of objects matching DB schema.

### project.json
Single object representing project fields.

### levels.json
Array of level objects.

### grids.json
Array of grid line objects.

### materials.json
Array of materials.

### sections.json
Array of sections.

### nodes.json
Array of nodes.

### elements.json
Array of element objects.

### panels.json
Array of panel objects.

### openings.json
Array of openings.

### inspections.json
Array of inspection objects.

### attachments.json
Array of attachment objects.

## 6. Attachments
- Binary files stored under `/attachments/`
- References stored in `attachments.json` or within `inspections.json`.

## 7. Versioning Rules
- `format_version` uses semantic versioning.
- Backward-compatible changes increment minor version.
- Breaking changes increment major version.
- App must validate `format_version` before import.

## 8. Import/Export Rules
- Export always includes all JSON files (even if empty arrays).
- IDs are preserved across export/import.
- If conflicts detected on import, user can choose merge or duplicate.

## 9. Validation
- Required files: `manifest.json`, `project.json`
- Missing optional files should default to empty arrays.
- Attachments referenced must exist in `/attachments/`.

## 10. Security
- Validate file size and JSON schema before import.
- Do not execute any scripts inside `.smod`.
