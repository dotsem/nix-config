{
  boot.loader.limine = {
    enable = true;

    # keep the menu short, old generations stay reachable via rollback
    maxGenerations = 3;

    style = {
      wallpapers = [ ./assets/boot-bg.png ];
      wallpaperStyle = "stretched";
      interface.helpHidden = true;
    };
  };
}
