# Global git settings, shared by NixOS (programs.git) and darwin (~/.gitconfig).
custom: {
  user.name = custom.gitName;
  user.email = custom.gitEmail;
  pull.rebase = false;
  init.defaultBranch = "main";
}
