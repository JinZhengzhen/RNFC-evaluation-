# Gate Exception Policy

Purpose
-------
Define how false positives and requests for exceptions to the `S00` forbidden-pattern gate are handled.

Definition: false positive
-------------------------
A false positive is when `S00` reports a forbidden-pattern match that exists only in documentation, comments, example text, or scanner literal, and that match does not imply executable forbidden behavior.

When an exception may be considered
---------------------------------
- Documentation examples that mention `latest.txt` or `data/results` as a warning.
- `S00` itself containing literals for detection purposes.
- Test scaffolding that does not execute forbidden behavior.

When an exception is never allowed
---------------------------------
- Any pattern that results in executable reading of legacy payloads (`.mat`), usage of `latest.txt` as machine input, copying legacy results into paper runs, or executing legacy scripts as paper entry.

An exception must never allow:
- reading `.mat` payloads;
- using `latest.txt` as paper pipeline machine input;
- copying `data/results` into `data/paper_results` as publication evidence;
- running `scripts_legacy` as a paper entry;
- calling root `s03`/`s08`/`s09`/`s10`/`s11`/`s12` as paper entry;
- bypassing `DATA_ASSET_MANIFEST`;
- bypassing `RESULT_LEVELS`;
- raising `official publication-grade result count` above 0;
- upgrading any output to `paper_candidate`;
- upgrading any output to `official_publication_grade`.

Exception record fields
-----------------------
Each approved exception must record: `exception_id`, `date`, `reviewer`, `file`, `line_or_pattern`, `matched_pattern`, `reason_for_exception`, `why_it_is_non_executing`, `why_it_does_not_read_legacy_payload`, `why_it_does_not_use_latest_as_machine_input`, `why_it_does_not_generate_result`, `approved_scope`, `expiration_or_recheck_condition`.

Review rules
------------
- Exceptions require explicit human review and recorded approval; `S00` does not auto-create exceptions.
- Exceptions must not silently convert failing gates into passing gates; approvals are recorded and subject to audit.
