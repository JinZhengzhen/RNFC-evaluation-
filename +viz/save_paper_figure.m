function paths = save_paper_figure(fig, experimentRoot, figureId, sourceData, outputBase, captionNote, opts)
%SAVE_PAPER_FIGURE  Style, export, and record one official paper figure.
%
%   outputBase is the path without extension. Both PDF and PNG are written.

arguments
    fig {mustBeValidGraphics}
    experimentRoot (1, 1) string
    figureId (1, 1) string
    sourceData (1, 1) string
    outputBase (1, 1) string
    captionNote (1, 1) string = ""
    opts (1, 1) struct = struct()
end

viz.apply_paper_style(fig, opts);

pdfPath = outputBase + ".pdf";
pngPath = outputBase + ".png";
pdfOpts = opts;
pdfOpts.format = 'pdf';
pngOpts = opts;
pngOpts.format = 'png';

viz.export_figure(fig, pdfPath, pdfOpts);
viz.export_figure(fig, pngPath, pngOpts);
io.record_figure(experimentRoot, figureId, sourceData, pdfPath, pngPath, captionNote);

paths = struct('pdf', pdfPath, 'png', pngPath, 'source_data', sourceData, 'figure_id', figureId);

end

function mustBeValidGraphics(h)
if ~(isgraphics(h) && isscalar(h) && isvalid(h))
    throwAsCaller(MException('TWRNFC:viz:InvalidInput', 'fig must be a scalar valid graphics object.'));
end
end
