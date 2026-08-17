classdef viz_plot_pareto_test < matlab.unittest.TestCase
    %VIZ_PLOT_PARETO_TEST

    methods (Test)
        function test_scatter_3d(testCase)
            pf = [0.2, 1.5, 10; 0.4, 1.2, 11; 0.5, 1.0, 20];
            labels = {'MRT (s)', 'ART (s)', 'N_s'};
            f = figure('Visible', 'off');
            testCase.addTeardown(@() close(f));
            viz.plot_pareto(pf, [], labels, ...
                struct('mode', 'scatter', 'highlight_best', true, 'theme', 'paper'));
            testCase.verifyTrue(isgraphics(gcf));
        end

        function test_parallel_fallback(testCase)
            pf = rand(5, 2);
            labels = {'f1', 'f2'};
            f = figure('Visible', 'off');
            testCase.addTeardown(@() close(f));
            viz.plot_pareto(pf, [], labels, struct('mode', 'scatter', 'theme', 'screen'));
            testCase.verifyTrue(isgraphics(gcf) && ~isempty(get(gcf, 'Children')));
        end
    end

end
