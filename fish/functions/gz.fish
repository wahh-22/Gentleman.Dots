function gz --description 'Open a frequent folder (zoxide) as a Gentle Shell Desktop workspace'
    # zoxide remembers every folder you visit; -i opens an fzf picker over them,
    # ranked by frecency. Extra words filter first: `gz euro back`.
    set -l dir (zoxide query -i -- $argv)
    or return

    # Inside Gentle Shell terminals `gsd` is on PATH; elsewhere (Rex, Ghostty...)
    # call the app with --cwd, which is what `gsd <folder>` does.
    if command -q gsd
        gsd $dir
    else
        set -l app '/Applications/Gentle Shell.app/Contents/MacOS/gentle-shell-gpui'
        if not test -x $app
            echo "gz: Gentle Shell Desktop is not installed at $app" >&2
            return 1
        end
        $app --cwd $dir >/dev/null 2>&1 &
        disown
    end
end
