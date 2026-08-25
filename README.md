# path-guard

`path_guard.sh` removes duplicate entries from a PATH string, reports directories that no longer exist, and prints a clean value suitable for `.profile`.

## Quick start

```bash
chmod +x path_guard.sh
./path_guard.sh --path "$PATH"
```

Use it from a profile snippet:

```bash
PATH="$(./path_guard.sh --path "$PATH")"
export PATH
```

## Options

| Flag | Default | Purpose |
| --- | --- | --- |
| `-c, --config FILE` | `config/path_guard.json` | JSON settings file |
| `-p, --path VALUE` | `$PATH` | PATH string to inspect |
| `--no-warn` | off | Skip missing-directory warnings |
| `--keep-duplicates` | off | Preserve repeated entries |
| `-h, --help` | | Print usage |

Environment:

| Variable | Purpose |
| --- | --- |
| `PATH_GUARD_CONFIG` | Default config path when `--config` is absent |

Configuration:

```json
{
  "dedupe": true,
  "warn_missing": true,
  "max_report": 5
}
```

`max_report` caps the number of missing-directory warnings. Deduplication always keeps the first occurrence of an entry.

## Sample

Input:

```text
/usr/local/bin:/usr/bin:/usr/local/bin:/opt/gone
```

Command:

```bash
./path_guard.sh --path '/usr/local/bin:/usr/bin:/usr/local/bin:/opt/gone'
```

Output:

```text
/usr/local/bin:/usr/bin:/opt/gone
```

Stderr:

```text
path_guard: missing directory: /opt/gone
```

Exit status is `1` when missing directories are reported, `0` when the result is clean, and `2` for invalid arguments or configuration.

## Tests

```bash
bash tests/test_path_guard.sh
```

The tests create temporary directories and do not modify the current shell PATH.
