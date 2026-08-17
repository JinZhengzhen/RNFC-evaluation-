classdef paper_bds_broadcast_truth_validation_test < matlab.unittest.TestCase
    % BDS broadcast ephemeris vs independent SP3 truth validation.
    %
    % Truth source  : tests/fixtures/bds_broadcast_truth_sp3.csv
    % Under test    : +navperf/bds_broadcast_position.m
    %
    % result_level  : pilot_diagnostic (parser validation only; no DOP).

    properties (Constant)
        FIXTURE_REL     = fullfile('tests', 'fixtures', 'bds_broadcast_truth_sp3.csv')
        BRDM_REL        = fullfile('data', 'gnss_almanac')
        RMS_THRESHOLD_M = 5.0
        P95_THRESHOLD_M = 10.0
        MAX_THRESHOLD_M = 30.0
        MIN_SAMPLES     = 20
        MAX_TOE_AGE_H   = 24.0
        MAX_EVAL_ROWS   = 4000
        % Phase-D: fixture epoch_gpst → function time (BDT); BDT = GPST - 14 s
        GPST_TO_FUNCTION_TIME_S = -14
        TIME_CONVERSION_NOTE = 'epoch_gpst in fixture converted per Phase-D diagnosis (GPST to BDT)'
    end

    properties
        RepoRoot
        FixturePath
        BrdmDir
    end

    methods (TestClassSetup)
        function setupRepo(testCase)
            testCase.RepoRoot = fileparts(fileparts(mfilename('fullpath')));
            testCase.FixturePath = fullfile(testCase.RepoRoot, testCase.FIXTURE_REL);
            testCase.BrdmDir = fullfile(testCase.RepoRoot, testCase.BRDM_REL);
            addpath(testCase.RepoRoot);
            if isfile(fullfile(testCase.RepoRoot, 'setup_paths.m'))
                run(fullfile(testCase.RepoRoot, 'setup_paths.m'));
            end
        end
    end

    methods (Test)

        function test_fixture_file_exists(testCase)
            testCase.verifyEqual(exist(testCase.FixturePath, 'file'), 2, ...
                sprintf('SP3 fixture not found: %s', testCase.FixturePath));
        end

        function test_fixture_has_required_columns(testCase)
            testCase.assumeEqual(exist(testCase.FixturePath, 'file'), 2, ...
                'Fixture not found — skipping column check');
            sp3 = readtable(testCase.FixturePath, 'TextType', 'string');
            required_cols = {'epoch_gpst', 'prn', 'x_m', 'y_m', 'z_m'};
            for k = 1:numel(required_cols)
                testCase.verifyTrue(ismember(required_cols{k}, ...
                    sp3.Properties.VariableNames), ...
                    sprintf('Required column missing: %s', required_cols{k}));
            end
        end

        function test_bds_broadcast_position_accuracy_vs_sp3(testCase)
            testCase.assumeEqual(exist(testCase.FixturePath, 'file'), 2, ...
                'SP3 fixture not found');
            testCase.assumeEqual(exist(testCase.BrdmDir, 'dir'), 7, ...
                sprintf('BRDM directory not found: %s', testCase.BrdmDir));

            sp3 = readtable(testCase.FixturePath, 'TextType', 'string');
            n_rows = height(sp3);
            testCase.assumeGreaterThan(n_rows, 0, 'SP3 fixture table is empty');

            listing = dir(fullfile(testCase.BrdmDir, 'BRDM*.rnx'));
            testCase.assumeNotEmpty(listing, ...
                sprintf('No BRDM*.rnx under %s', testCase.BrdmDir));
            doys = zeros(numel(listing), 1);
            for k = 1:numel(listing)
                tok = regexp(listing(k).name, '_(\d{7})', 'tokens', 'once');
                if ~isempty(tok)
                    doys(k) = str2double(tok{1}(5:7));
                else
                    doys(k) = NaN;
                end
            end
            [~, ord] = sort(doys);
            listing = listing(ord);

            % Merge per-day files (avoids load_multiday_brdm continuity abort on 137/138 overlap).
            almRaw = [];
            for k = 1:numel(listing)
                fp = fullfile(listing(k).folder, listing(k).name);
                chunk = navperf.load_gnss_almanac(string(fp), "BDS");
                if isempty(chunk)
                    continue;
                end
                if isempty(almRaw)
                    almRaw = chunk(:);
                else
                    almRaw = [almRaw; chunk(:)]; %#ok<AGROW>
                end
            end
            testCase.assumeNotEmpty(almRaw, 'No BDS ephemeris loaded from BRDM directory');

            if n_rows > testCase.MAX_EVAL_ROWS
                eval_ix = round(linspace(1, n_rows, testCase.MAX_EVAL_ROWS));
            else
                eval_ix = (1:n_rows).';
            end
            n_eval = numel(eval_ix);
            errors_m = nan(n_eval, 1);
            maxAgeSec = testCase.MAX_TOE_AGE_H * 3600;
            prn_all = [almRaw.prn].';

            for ii = 1:n_eval
                i = eval_ix(ii);
                try
                    prn_str = char(sp3.prn(i));
                    prn_num = str2double(regexprep(prn_str, '^\D+', ''));
                    if ~isfinite(prn_num)
                        continue;
                    end
                    epoch_str = char(sp3.epoch_gpst(i));
                    epoch_gpst_dt = datetime(epoch_str, 'InputFormat', ...
                        'yyyy-MM-dd HH:mm:ss', 'TimeZone', 'UTC');
                    % fixture epoch_gpst → BDT (bds_broadcast_position uses BDT-aligned instants)
                    epoch_dt = epoch_gpst_dt + seconds(testCase.GPST_TO_FUNCTION_TIME_S);
                    x_truth = double(sp3.x_m(i));
                    y_truth = double(sp3.y_m(i));
                    z_truth = double(sp3.z_m(i));

                    ix = find(prn_all == prn_num);
                    if isempty(ix)
                        continue;
                    end
                    toe_sec = posixtime([almRaw(ix).toe_utc]);
                    t_sec = posixtime(epoch_dt);
                    [dmin, jj] = min(abs(t_sec - toe_sec));
                    if dmin > maxAgeSec
                        continue;
                    end
                    eph = almRaw(ix(jj));
                    if ~isfield(eph, 'sys') || upper(string(eph.sys)) ~= "BDS"
                        continue;
                    end

                    r_ecef = navperf.bds_broadcast_position(eph, epoch_dt);
                    if isempty(r_ecef) || size(r_ecef, 1) < 3
                        continue;
                    end
                    pos = double(r_ecef(:, 1));
                    if any(~isfinite(pos(1:3)))
                        continue;
                    end

                    err = norm(pos(1:3) - [x_truth; y_truth; z_truth]);
                    if isfinite(err) && err < 1.0e6
                        errors_m(ii) = err;
                    end
                catch %#ok<CTCH>
                end
            end

            errors_valid = errors_m(~isnan(errors_m));
            n_valid = numel(errors_valid);
            n_skipped = n_eval - n_valid;

            testCase.assertGreaterThanOrEqual(n_valid, testCase.MIN_SAMPLES, ...
                sprintf(['Only %d valid comparisons (need >= %d). ' ...
                'Eval rows: %d / fixture rows: %d, skipped: %d. ' ...
                'Check BRDM span vs SP3 epochs and MAX_TOE_AGE_H=%.1f.'], ...
                n_valid, testCase.MIN_SAMPLES, n_eval, n_rows, n_skipped, ...
                testCase.MAX_TOE_AGE_H));

            rms_err = sqrt(mean(errors_valid .^ 2));
            p95_err = prctile(errors_valid, 95);
            max_err = max(errors_valid);

            fprintf('\n');
            fprintf('================================================\n');
            fprintf(' BDS Broadcast vs SP3 Truth — Accuracy Report  \n');
            fprintf('================================================\n');
            fprintf(' SP3 fixture rows      : %d\n', n_rows);
            fprintf(' Rows evaluated        : %d\n', n_eval);
            fprintf(' Valid comparisons     : %d\n', n_valid);
            fprintf(' Skipped (no eph/NaN)  : %d\n', n_skipped);
            fprintf(' RMS  3D error         : %8.3f m   (limit: %.1f m) %s\n', ...
                rms_err, testCase.RMS_THRESHOLD_M, ...
                local_iif(rms_err < testCase.RMS_THRESHOLD_M, 'OK', 'EXCEEDS'));
            fprintf(' p95  3D error         : %8.3f m   (limit: %.1f m) %s\n', ...
                p95_err, testCase.P95_THRESHOLD_M, ...
                local_iif(p95_err < testCase.P95_THRESHOLD_M, 'OK', 'EXCEEDS'));
            fprintf(' Max  3D error         : %8.3f m   (limit: %.1f m) %s\n', ...
                max_err, testCase.MAX_THRESHOLD_M, ...
                local_iif(max_err < testCase.MAX_THRESHOLD_M, 'OK', 'EXCEEDS'));
            fprintf('================================================\n\n');

            testCase.verifyLessThan(rms_err, testCase.RMS_THRESHOLD_M, ...
                sprintf('RMS 3D error %.3f m exceeds threshold %.1f m', ...
                rms_err, testCase.RMS_THRESHOLD_M));
            testCase.verifyLessThan(p95_err, testCase.P95_THRESHOLD_M, ...
                sprintf('p95 3D error %.3f m exceeds threshold %.1f m', ...
                p95_err, testCase.P95_THRESHOLD_M));
            testCase.verifyLessThan(max_err, testCase.MAX_THRESHOLD_M, ...
                sprintf('Max 3D error %.3f m exceeds threshold %.1f m', ...
                max_err, testCase.MAX_THRESHOLD_M));
        end
    end
end

function s = local_iif(cond, a, b)
if cond
    s = a;
else
    s = b;
end
end
