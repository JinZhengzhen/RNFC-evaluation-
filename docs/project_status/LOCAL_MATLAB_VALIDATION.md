# LOCAL_MATLAB_VALIDATION

**Round**: 07B-Local-Validation-Support  
**Status**: Round **07B NOT authorized** — local checks only.

---

## Important

| Fact | Value |
|------|--------|
| `S00_validate_paper_contracts` | **MATLAB** script — **not** a PowerShell command |
| `S00 PASS` | ≠ paper-ready |
| `S01 dry-run` | ≠ scientific / paper result |
| `tests/paper_*` pass | ≠ Round 07B authorized |
| `official publication-grade result count` | **0** |

---

## Option A — MATLAB desktop (recommended)

```matlab
cd('<LEGACY_PROJECT_ROOT>')
setup_paths
cd scripts_paper
RUN_LOCAL_VALIDATION
```

Or step by step:

```matlab
cd('<LEGACY_PROJECT_ROOT>')
setup_paths
cd scripts_paper
S00_validate_paper_contracts

setenv('PAPER_RESULT_LEVEL','dry_run');
setenv('PAPER_SHORT_TAG','precheck');
S01_paper_dry_run

cd('<LEGACY_PROJECT_ROOT>')
results = run_paper_tests;   % use this if runtests('paper_*') fails on your MATLAB version
disp(results)
```

If `setup_paths` fails, skip it and `cd` directly to `scripts_paper` (S00/S01 do not need `+navperf`).

---

## Option B — PowerShell + `matlab -batch`

Check MATLAB:

```powershell
where.exe matlab
```

One-shot (from repo):

```powershell
cd "<LEGACY_PROJECT_ROOT>"
.\run_local_validation.ps1
```

Manual `-batch` lines:

```powershell
cd "<LEGACY_PROJECT_ROOT>"
matlab -batch "cd('scripts_paper'); S00_validate_paper_contracts"
matlab -batch "cd('scripts_paper'); setenv('PAPER_RESULT_LEVEL','dry_run'); setenv('PAPER_SHORT_TAG','precheck'); S01_paper_dry_run"
matlab -batch "cd('tests'); results = run_paper_tests; disp(results)"
```

If `where.exe matlab` returns nothing → use **Option A** (MATLAB desktop).

---

## Pass criteria (after real local run)

| Check | Expected |
|-------|----------|
| S00 | `FAIL=0`, ends with `PASS` or `PASS WITH WARNINGS` |
| S01 | `data/paper_results/<run_id>/` created |
| `result_manifest.json` | exists |
| `result_level` | `dry_run` |
| `official` | `false` |
| `publication_grade` | `false` |
| `authorization_status` | `Round07B_NOT_AUTHORIZED` |
| `tests/paper_*` | all passed (or explained WARNING only) |

---

## What to paste back for review

1. Full **S00** command window output  
2. **S01** `fprintf` lines (run_root path)  
3. `type` / `fileread` of `result_manifest.json`  
4. `disp(results)` summary from `runtests('paper_*')`  

Agent will **not** mark validation complete until real logs are provided.

---

## Minimum MATLAB

- **R2016b+** recommended (`string`, `jsonencode`, `runtests`)  
- `setup_paths` works on **R2016b+** (no `arguments` block)

---

## Files

| File | Role |
|------|------|
| `scripts_paper/RUN_LOCAL_VALIDATION.m` | One-shot S00 + S01 + tests |
| `scripts_paper/run_local_validation.ps1` | PowerShell launcher |
| `docs/ROUND_07B_AUTHORIZATION_CANDIDATE_CHECKLIST.md` | Gate checklist |
