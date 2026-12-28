function show_figures(folder)
% SHOW_FIGURES  Display existing PNG files without rerunning the experiment.
if nargin == 0
    folder = uigetdir(fileparts(mfilename('fullpath')), 'EEG_Ciktilar');
    if isequal(folder,0), return; end
end
items = dir(fullfile(folder,'0*.png'));
assert(~isempty(items),'No PNG files found. Choose the extracted output folder.');
for k = 1:numel(items)
    rgb = imread(fullfile(folder,items(k).name));
    f = figure('Name',items(k).name,'NumberTitle','off','Color','white','Visible','on');
    ax = axes('Parent',f,'Position',[0.02 0.02 0.96 0.96]);
    image(ax,rgb);
    axis(ax,'image'); axis(ax,'off');
end
end
