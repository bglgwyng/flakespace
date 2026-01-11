flake-lock: nodeName:
let
  lock = flake-lock.nodes.${nodeName}.locked;
  sourcePath =
    if lock.type == "github" then
      fetchTarball {
        url = "https://github.com/${lock.owner}/${lock.repo}/archive/${lock.rev}.tar.gz";
        sha256 = lock.narHash;
      }
    else if lock.type == "gitlab" then
      fetchTarball {
        url = "https://gitlab.com/${lock.owner}/${lock.repo}/-/archive/${lock.rev}/${lock.repo}-${lock.rev}.tar.gz";
        sha256 = lock.narHash;
      }
    else if lock.type == "sourcehut" then
      fetchTarball {
        url = "https://git.sr.ht/~${lock.owner}/${lock.repo}/archive/${lock.rev}.tar.gz";
        sha256 = lock.narHash;
      }
    else if lock.type == "tarball" then
      fetchTarball {
        url = lock.url;
        sha256 = lock.narHash;
      }
    else if lock.type == "git" then
      fetchGit {
        url = lock.url;
        rev = lock.rev;
        inherit (lock) narHash;
        submodules = lock.submodules or false;
        shallow = lock.shallow or true;
      }
    else if lock.type == "path" then
      /. + lock.path
    else
      throw "Unsupported locked type: ${lock.type}";
  dir = lock.original.dir or null;
in
if dir != null then sourcePath + "/${dir}" else sourcePath
