{ config, ... }:
{
  home.file.".config/kitty/kitty.conf".text = ''
    # ╔══════════════════════════════════════════════════════════════════════════════╗
    # ║                          GENTLEMAN DOTS - KITTY                              ║
    # ║                Local config matched to current Ghostty setup                  ║
    # ╚══════════════════════════════════════════════════════════════════════════════╝
    # vim:fileencoding=utf-8:foldmethod=marker


    # ┌──────────────────────────────────────────────────────────────────────────────┐
    # │                                   FONT                                       │
    # └──────────────────────────────────────────────────────────────────────────────┘

    font_family      IosevkaTerm Nerd Font Mono
    font_size        14.0


    # ┌──────────────────────────────────────────────────────────────────────────────┐
    # │                                  WINDOW                                      │
    # └──────────────────────────────────────────────────────────────────────────────┘

    background_opacity 0.95
    # Kitty does not expose Ghostty's background-blur-radius directly.

    window_padding_width 0
    placement_strategy center
    remember_window_size no
    initial_window_width 100c
    initial_window_height 100c

    # Match Ghostty's hidden tab UI preference.
    tab_bar_style hidden


    # ┌──────────────────────────────────────────────────────────────────────────────┐
    # │                                  SHELL                                       │
    # └──────────────────────────────────────────────────────────────────────────────┘

    # Force the same Fish shell used by the rest of this machine. Fish auto-starts
    # Herdr for fresh interactive sessions when HERDR_ENV/TMUX/ZELLIJ are not set.
    shell ${config.home.homeDirectory}/.local/state/nix/profiles/home-manager/home-path/bin/fish --login

    # When Kitty is launched from an existing Herdr session, macOS can inherit
    # HERDR_ENV. Remove multiplexer markers so a fresh Kitty window can start Herdr.
    env HERDR_ENV
    env TMUX
    env ZELLIJ


    # ┌──────────────────────────────────────────────────────────────────────────────┐
    # │                                  CURSOR                                      │
    # └──────────────────────────────────────────────────────────────────────────────┘

    cursor_shape          block
    cursor_blink_interval 0.5
    cursor_stop_blinking_after 0
    shell_integration     no-cursor


    # ┌──────────────────────────────────────────────────────────────────────────────┐
    # │                            NEOVIM OPTIMIZATIONS                              │
    # └──────────────────────────────────────────────────────────────────────────────┘

    term xterm-kitty
    undercurl_style thin-sparse
    scrollback_lines 10000
    repaint_delay    10
    input_delay      3
    sync_to_monitor  yes
    allow_remote_control yes
    listen_on unix:/tmp/kitty
    enable_audio_bell no


    # ┌──────────────────────────────────────────────────────────────────────────────┐
    # │                            INPUT / KEYBINDINGS                               │
    # └──────────────────────────────────────────────────────────────────────────────┘

    # macOS Alt key fix, matching Ghostty's left Option behavior.
    macos_option_as_alt left
    map alt+left no_op
    map alt+right no_op

    # Multiplexer-style shortcuts are intentionally not bound in Kitty.
    # Herdr owns Ctrl+a and pane/tab/workspace navigation inside the terminal.

    map cmd+k clear_terminal reset active
    map shift+enter send_text all \x1b\r

    # macOS-style command delete behavior.
    # On Apple keyboards the Backspace key is labeled Delete, so bind both names.
    map cmd+backspace send_text all \x15
    map cmd+delete send_text all \x0b

    # Ghostty's write_screen_file/write_scrollback_file actions do not have a direct
    # Kitty equivalent. Use Kitty scrollback tools manually when needed.


    # ┌──────────────────────────────────────────────────────────────────────────────┐
    # │                         GENTLEMAN BLUE THEME                                 │
    # └──────────────────────────────────────────────────────────────────────────────┘

    # --- Base Colors ---
    background            #05070F
    foreground            #DBE9FF
    cursor                #DBE9FF
    cursor_text_color     #05070F
    selection_background  #1C2C54
    selection_foreground  #DBE9FF
    url_color             #5CE1FF

    # --- Tabs ---
    active_tab_background   #347AFF
    active_tab_foreground   #05070F
    inactive_tab_background #070B1A
    inactive_tab_foreground #5CE1FF

    # --- Normal Colors ---
    color0  #05070F
    color1  #FF6B7A
    color2  #4DFF88
    color3  #FFD23D
    color4  #347AFF
    color5  #7C5CFF
    color6  #5CE1FF
    color7  #DBE9FF

    # --- Bright Colors ---
    color8  #4A5578
    color9  #FF6B7A
    color10 #4DFF88
    color11 #FFD23D
    color12 #347AFF
    color13 #7C5CFF
    color14 #5CE1FF
    color15 #DBE9FF
  '';
}
