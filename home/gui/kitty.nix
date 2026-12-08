{pkgs, ...}: {
  programs.kitty = {
    enable = true;
    font = {
      name = "IosevkaTerm Nerd Font";
      size = 14;
    };
    settings = {
      background_opacity = "0.85";
      initial_window_width = "125c";
      initial_window_height = "35c";
      remember_window_size = false;
      window_padding_width = 0;

      scrollback_lines = 100000;
      wheel_scroll_multiplier = 3;

      cursor_blink_interval = 0;
      enable_audio_bell = false;
      confirm_os_window_close = 0;

      foreground = "#abb2bf";
      background = "#000000";
      cursor = "#ffffff";
      cursor_text_color = "#000000";
      selection_foreground = "#eaeaea";
      selection_background = "#404040";

      color0 = "#282c34";
      color1 = "#be5046";
      color2 = "#98c379";
      color3 = "#e5c07b";
      color4 = "#61afef";
      color5 = "#c678dd";
      color6 = "#56b6c2";
      color7 = "#abb2bf";

      color8 = "#4b5263";
      color9 = "#bf2e21";
      color10 = "#80c251";
      color11 = "#e6b04e";
      color12 = "#329af0";
      color13 = "#bc4bde";
      color14 = "#56b6c2";
      color15 = "#ccd0d8";
    };
    keybindings = {
      "shift+insert" = "paste_from_clipboard";
    };
  };

  # kitty has no config option to pin the window title, only a launch flag
  xdg.desktopEntries.kitty = {
    name = "kitty";
    genericName = "Terminal emulator";
    exec = "${pkgs.kitty}/bin/kitty --title Terminal";
    icon = "kitty";
    categories = ["System" "TerminalEmulator"];
  };
}
