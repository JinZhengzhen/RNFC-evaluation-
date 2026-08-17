function manifestPath = result_manifest_writer(manifestIn, repoRoot)
%RESULT_MANIFEST_WRITER  Alias for write_result_manifest (audit checklist name).
%
%   manifestPath = result_manifest_writer(manifestIn, repoRoot)
%
%   Thin wrapper — implementation remains in write_result_manifest.m.

manifestPath = write_result_manifest(manifestIn, repoRoot);
end
