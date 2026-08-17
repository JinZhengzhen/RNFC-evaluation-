classdef viz_export_figure_test < matlab.unittest.TestCase
    %VIZ_EXPORT_FIGURE_TEST

    methods (Test)
        function test_export_png_smoke(testCase)
            h = figure('Visible', 'off');
            testCase.addTeardown(@() close(h));
            axes(h);
            plot(1:5, (1:5).^0.5, 'LineWidth', 1.2);
            root = fileparts(mfilename('fullpath'));
            outDir = fullfile(root, '..', 'results', 'test_exports');
            if ~isfolder(outDir)
                mkdir(outDir);
            end
            outP = fullfile(outDir, 'viz_export_smoke.png');
            testCase.addTeardown(@() delete_file_if_exists(outP));
            viz.export_figure(h, outP, struct('format', 'png', 'dpi', 150, 'width_cm', 9));
            testCase.verifyTrue(isfile(outP));
        end

        function test_invalid_format_errors(testCase)
            h = figure('Visible', 'off');
            testCase.addTeardown(@() close(h));
            axes(h);
            plot(1:3);
            root = fileparts(mfilename('fullpath'));
            outDir = fullfile(root, '..', 'results', 'test_exports');
            if ~isfolder(outDir)
                mkdir(outDir);
            end
            testCase.verifyError( ...
                @() viz.export_figure(h, fullfile(outDir, 'bad.svg'), struct('format', 'svg')), ...
                'TWRNFC:viz:InvalidInput');
        end

        function test_full_page_pdf_and_default_png_dpi(testCase)
            h = figure('Visible', 'off');
            testCase.addTeardown(@() close(h));
            axes(h);
            plot(1:4, [1 3 2 4], 'LineWidth', 1.2);
            xlabel('Ns');
            ylabel('PDOP');
            root = fileparts(mfilename('fullpath'));
            outDir = fullfile(root, '..', 'results', 'test_exports');
            if ~isfolder(outDir)
                mkdir(outDir);
            end
            outPdf = fullfile(outDir, 'viz_export_full.pdf');
            outPng = fullfile(outDir, 'viz_export_default_dpi.png');
            testCase.addTeardown(@() delete_file_if_exists(outPdf));
            testCase.addTeardown(@() delete_file_if_exists(outPng));

            viz.export_figure(h, outPdf, struct('format', 'pdf', 'page', 'full', 'height_cm', 8));
            viz.export_figure(h, outPng, struct('format', 'png', 'page', 'column'));

            testCase.verifyTrue(isfile(outPdf));
            testCase.verifyTrue(isfile(outPng));
            testCase.verifyGreaterThan(dir(outPdf).bytes, 100);
            testCase.verifyGreaterThan(dir(outPng).bytes, 100);
        end
    end

end

function delete_file_if_exists(p)
if isfile(p)
    delete(p);
end
end
