# SAFE_PATH_ALLOWLIST

Scope: static MATLAB path allowlist for any future core run or short demo. This is not an execution authorization.

## What setup_paths.m actually adds

`setup_paths.m` contains only:

```matlab
root = fileparts(mfilename('fullpath'));
addpath(root);
```

It adds the repo root only. MATLAB resolves package functions such as `+orbit`, `+navperf`, `+coverage`, `+rnfc`, `+validate`, `+constellation` from that root.

## Path additions performed by the current formal entry

S09C executes:

```matlab
cd(repo_root);
run(fullfile(repo_root,'setup_paths.m'));
addpath(fullfile(repo_root,'scripts_paper'));
```

Therefore a normal S09C session adds:
1. repo root
2. scripts_paper

If `paper_utils` helpers are used (S09A2, S09C0), the path additionally contains:
3. scripts_paper/paper_utils

No core script adds `_AI_REVIEW_EXPORT`, `REVIEW_REPO`, `scripts_legacy`, `data/paper_results`, or `data/results` to the MATLAB path.

## Allowlist

| Entry | Allowed | Reason |
|---|---|---|
| repo root | YES | required for package resolution |
| +orbit | YES | core |
| +rnfc | YES | core |
| +coverage | YES | core |
| +navperf | YES | core |
| +tempwin | YES | core |
| +focus | YES | core |
| +commute | YES | core |
| +cost | YES | core |
| +opt | YES | core |
| +io | YES | core |
| +validate | YES | core |
| +viz | YES | core |
| +constellation | YES | core |
| scripts_paper | YES | formal candidate entry |
| scripts_paper/paper_utils | YES | manifest/gate helpers |
| tests | ONLY for test runs | test harness |

## Forbidden

| Entry | Forbidden | Reason |
|---|---|---|
| _AI_REVIEW_EXPORT | YES | review/export mirror |
| _AI_REVIEW_EXPORT/REVIEW_REPO | YES | 260 basenames shared with core; duplicate shadowing |
| scripts_legacy | YES | legacy synthetic chain; not paper entry |
| Users/lyx/Desktop/LEO-RNFC-新版代码 | YES | stale path vestige |
| data/paper_results | YES as MATLAB path | results are data, not code |
| data/results | YES as MATLAB path | legacy data, not code |
| runs / ops/runs / project_control | YES as MATLAB path | evidence archives, not code |

## Static verification result

- Core package .m files: 87
- Mirror package .m files under `_AI_REVIEW_EXPORT/REVIEW_REPO`: 87
- No core script adds the mirror to MATLAB path.
- A `which -all` check is still required before any future MATLAB run, but it is not authorised in this session.

## Recommendation

Before any future MATLAB run, start from `restoredefaultpath`, then add only:
1. repo root
2. scripts_paper
3. scripts_paper/paper_utils if manifest helpers are used

Do not add `genpath(repo_root)` unless every excluded directory is explicitly removed first.
