# Data handling

This project uses hospital records that include patient-level information. The rule is simple: **raw and patient-level data stay private, and only aggregates are published.**

## Stays private (never committed)

- The five raw source CSV files and their zipped copy
- The database build script that holds the loaded data
- The patient-level encounter export used by Power BI
- The Power BI file (`.pbix`), because it embeds patient-level rows
- Any password or credential

These files live in a private folder outside the repository. The `.gitignore` blocks them by name, and `data/raw/` holds only a README.

## Published

- Aggregate result files in `data/processed/` (counts, totals and averages; no patient IDs)
- The SQL script, which contains no data and no passwords
- The notebook and its HTML export, which show no patient rows
- The Excel workbook, which holds aggregates only
- The memo, the dashboard PDF and screenshots

## Rules followed

1. No patient IDs, names or dates of birth appear in any published file.
2. No passwords or connection strings appear in code or notebooks.
3. The hospital organization is not named in any output.
4. Outputs report totals, shares and averages, not individual records.

## Checks before each commit

- Run `git status` and confirm that no file from the private folder is listed.
- Open each published CSV and confirm that it has no patient identifier column.
- Scroll through notebook output and confirm that no cell shows patient rows.

## Release gate

The source has no README or licence. Until who supplied the data is recorded, the repository stays private. The source and licence are then added to the main README and to `project_metadata.yml`.
