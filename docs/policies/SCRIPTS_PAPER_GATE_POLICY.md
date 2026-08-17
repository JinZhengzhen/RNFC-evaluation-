# SCRIPTS_PAPER_GATE_POLICY

Purpose
-------
Describe the gate hierarchy and the role of `scripts_paper` gates.

Gate hierarchy
--------------
- `S00`: non-numerical contract gate — checks required governance files, JSON parseability of schema files, and forbidden-pattern text risks inside `scripts_paper` files.
- `S01`: no-op / empty run-dir / draft manifest template only.

Interpretation
--------------
- A passing `S00` means only that the repository passed these limited non-numerical checks. It does NOT imply any numerical validation, evaluator correctness, or publication-grade results.

S00 pass does NOT mean:
- `paper_candidate`;
- `official_publication_grade`;
- evaluator correctness;
- BDS filter correctness;
- fair RNFC / Walker comparison;
- any real paper result exists;
- the official publication-grade result count has changed.

Future requirements for paper-grade results (not implemented in Round 07A)
--------------------------------------------------------------------
At minimum a future paper-grade result requires:
- valid `result_manifest.json`;
- valid `data_asset_manifest.json`;
- frozen `result_level`;
- frozen `clock_model`;
- frozen evaluator contract;
- qualified data assets;
- fair baseline definition;
- conclusion gate;
- audit trail.

Round 07A does NOT implement these requirements.

Scope and limitations
---------------------
- `S00` is intentionally conservative and non-numerical.
- `S00` must not read `.mat` payloads or execute core algorithm packages.
