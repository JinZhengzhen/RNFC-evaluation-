function root = project_root()
%PROJECT_ROOT  Repository root (parent of +io).

arguments
end

p = fileparts(mfilename('fullpath')); % .../+io/private
ioDir = fileparts(p);
root = fileparts(ioDir);

end
