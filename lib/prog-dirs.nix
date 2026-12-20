# Project folders under ~/prog on every workstation, as quoted shell arguments for mkdir -p;
# both dotfiles-setup units create them.
lib: lib.concatMapStringsSep " " (d: ''"$HOME/prog/${d}"'') [
  "c" "c++" "csharp" "di" "flutter" "go" "web" "java" "linux-web-services" "php" "python" "rust" "shell" "sin"
]
