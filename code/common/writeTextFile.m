function writeTextFile(file,lines)
% WRITETEXTFILE  Writes a cell array of text lines to a UTF-8 .txt file.
fid = fopen(file,'w','n','UTF-8'); c = onCleanup(@() fclose(fid));
for i = 1:numel(lines), fprintf(fid,'%s\n',lines{i}); end
end
