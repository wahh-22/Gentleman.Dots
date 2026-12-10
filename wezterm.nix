 { config, pkgs, ... }:
 {
   home.file = {
     ".config/wezterm/wezterm.lua" = {
       text = ''
-- Import the wezterm API
local wezterm = require("wezterm")

-- Initialize an empty configuration table
local config = {}

config.color_schemes = {
	['Gentleman Blue'] = {
		background = '#05070F',
		foreground = '#DBE9FF',
		cursor_bg = '#DBE9FF',
		cursor_fg = '#05070F',
		cursor_border = '#DBE9FF',
		selection_bg = '#1C2C54',
		selection_fg = '#DBE9FF',
		ansi = {
			'#05070F', '#FF6B7A', '#4DFF88', '#FFD23D',
			'#347AFF', '#7C5CFF', '#5CE1FF', '#DBE9FF',
		},
		brights = {
			'#4A5578', '#FF6B7A', '#4DFF88', '#FFD23D',
			'#347AFF', '#7C5CFF', '#5CE1FF', '#DBE9FF',
		},
		tab_bar = {
			background = '#05070F',
			active_tab = { bg_color = '#347AFF', fg_color = '#05070F' },
			inactive_tab = { bg_color = '#070B1A', fg_color = '#5CE1FF' },
		},
	},
}
-- Previous built-in alternative: 'Kanagawa (Gogh)'
config.color_scheme = 'Gentleman Blue'
config.window_padding = {
	top = 0,
	right = 0,
	left = 0,
}

config.font = wezterm.font("IosevkaTerm NF")
config.hide_tab_bar_if_only_one_tab = true
config.max_fps = 240
config.enable_kitty_graphics = true

config.window_background_opacity = 0.85
config.macos_window_background_blur = 20
config.win32_system_backdrop = "Acrylic"

config.font_size = 16.0
config.enable_scroll_bar = false

return config
       '';
     };
   };
 }
