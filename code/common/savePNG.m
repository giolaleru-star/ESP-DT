function savePNG(fig,folder,name)
% SAVEPNG  Saves a figure as a 300-dpi PNG and closes it.
if ~exist(folder,'dir'), mkdir(folder); end
set(fig,'Color','w');
exportgraphics(fig,fullfile(folder,[name '.png']),'Resolution',300);
close(fig);
end
