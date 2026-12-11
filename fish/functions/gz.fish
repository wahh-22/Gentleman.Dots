function gz --description 'Open a frequent folder (zoxide) as a Gentle Shell Desktop workspace with an agent'
    # zoxide remembers every folder you visit; -i opens an fzf picker over them,
    # ranked by frecency. Extra words filter first: `gz euro back`.
    set -l dir (zoxide query -i -- $argv)
    or return

    # `gsd a` adds an agent tab to the current folder's workspace, creating the
    # workspace with that tab if needed. Run it from the chosen folder.
    # Inside Gentle Shell terminals `gsd` is on PATH; elsewhere (Rex, Ghostty...)
    # call the app with --tab a, which is what `gsd a` does.
    pushd $dir
    if command -q gsd
        gsd a
    else
        set -l app '/Applications/Gentle Shell.app/Contents/MacOS/gentle-shell-gpui'
        if test -x $app
            $app --tab a
        else
            echo "gz: Gentle Shell Desktop is not installed at $app" >&2
        end
    end
    popd
end
