#!/bin/bash
# Runs the built program as two pretend computers sharing one git repo.
# Package tools are stand-ins, so nothing outside a temporary folder changes.
set -euo pipefail
bin=$(realpath "${1:-./omarchy_roster}")
t=$(mktemp -d); trap 'rm -rf "$t"' EXIT
mkdir -p "$t/bin" "$t/desk" "$t/lap"
export GIT_CONFIG_GLOBAL="$t/gitconfig"
git config --global user.name Test; git config --global user.email test@example.com
git config --global init.defaultBranch main
git config --global url."$t/up/".insteadOf "https://plugins.test/"
git init -q --bare "$t/hub.git"
export OMARCHY_PATH="$t/stock"; mkdir -p "$t/stock/config/foot" "$t/stock/install"
echo plain >"$t/stock/config/foot/foot.ini"; echo stock-app >"$t/stock/install/omarchy-base.packages"

cat >"$t/bin/pacman" <<'S'
#!/bin/bash
case $1 in
-Qqen) cat "$HOME/pkgs" ;;
-Qqem) cat "$HOME/aur" 2>/dev/null || true ;;
-Q) grep -qx -- "$3" "$HOME/pkgs" "$HOME/aur" 2>/dev/null ;;
esac
S
cat >"$t/bin/omarchy-pkg-add" <<'S'
#!/bin/bash
for p in "$@"; do [[ $p == gone ]] && exit 1; done
printf '%s\n' "$@" >>"$HOME/pkgs"
S
cat >"$t/bin/omarchy-plugin-add" <<'S'
#!/bin/bash
git clone -q -- "$1" "$HOME/.config/omarchy/plugins/acme.music"
echo '{"bar":"changed by plugin add"}' >"$HOME/.config/omarchy/shell.json"
S
real=$(command -v git)
cat >"$t/bin/git" <<S
#!/bin/bash
# The check for public repos asks without any sign-in. Here addresses that end in /open are public, and /slow never answers.
if [[ \${GIT_CONFIG_GLOBAL:-} == /dev/null && \$1 == ls-remote ]]; then
	[[ \${!#} == */open ]] && exit 0
	[[ \${!#} == */slow ]] && echo "fatal: Connection timed out" >&2 || echo "fatal: Authentication failed" >&2
	exit 128
fi
exec $real "\$@"
S
cat >"$t/bin/gh" <<'S'
#!/bin/bash
case "$*" in
"auth status") ;;
"config get git_protocol") echo https ;;
"repo create"*) touch "$HOME/made" ;;
*visibility*) [[ -e $HOME/made ]] && echo "${VIS:-PRIVATE}" ;;
"repo view"*) echo https://plugins.test/data ;;
esac
S
chmod +x "$t"/bin/*; export PATH="$t/bin:$PATH"

on() { local h=$1; shift; HOME="$t/$h" "$bin" "$@"; }
has() { grep -qF -- "$2" <<<"$1" || { echo "MISSING: $2"; echo "--- in:"; echo "$1"; exit 1; }; }
none() { if grep -rqF --exclude-dir=.git -- "$1" "$2"; then echo "FOUND $1 in $2"; exit 1; fi; }
hasnt() { ! grep -qF -- "$2" <<<"$1" || { echo "UNEXPECTED: $2"; echo "$1"; exit 1; }; }

git init -q "$t/up/yt"; printf 'Color\nrest\n' >"$t/up/yt/W.qml"; echo '{"id":"acme.music"}' >"$t/up/yt/manifest.json"
git -C "$t/up/yt" add -A; git -C "$t/up/yt" commit -qm x

# Desktop
d=$t/desk/.config; mkdir -p "$d/hypr" "$d/omarchy/plugins/"{me.weather,acme.mixer} "$d/omarchy/hooks/post-boot.d" "$d/mise"
printf 'example-app\nexample-paint\nnvidia-example\ngone\nsudo\npython-example\nstock-app\n' >"$t/desk/pkgs"
git clone -q https://plugins.test/yt "$d/omarchy/plugins/acme.music"
git -C "$d/omarchy/plugins/acme.music" remote set-url origin https://me:tok3n@plugins.test/yt
echo '{"id":"me.weather"}' >"$d/omarchy/plugins/me.weather/manifest.json"
echo '{"id":"acme.mixer"}' >"$d/omarchy/plugins/acme.mixer/manifest.json"
echo '*.qml' >"$d/omarchy/plugins/me.weather/.gitignore"; echo 'Item {}' >"$d/omarchy/plugins/me.weather/W.qml"
echo '{"left":[{"id":"omarchy.menu"},{"id":"acme.music"},{"id":"acme.mixer"}]}' >"$d/omarchy/shell.json"
echo 'hl.monitor({})' >"$d/hypr/monitors.lua"
printf 'bt()\n-- roster: only desktop\ndictate()\n-- roster: end\n' >"$d/hypr/autostart.lua"
echo 'kb=us' >"$d/hypr/input.lua"
echo 'api_key = "abcd1234abcd1234"' >"$d/mise/config.toml"
printf '#!/bin/sh\n' >"$d/omarchy/hooks/post-boot.d/hi"; chmod +x "$d/omarchy/hooks/post-boot.d/hi"

sed -i s/Color/Commons.Color/ "$d/omarchy/plugins/acme.music/W.qml"; echo new >"$d/omarchy/plugins/acme.music/Extra.qml"
mkdir "$d/foot"; echo plain >"$d/foot/foot.ini"

on desk init desktop "$t/hub.git" >/dev/null
o=$(on desk publish --dry-run)
has "$o" "[x] package:example-app"; has "$o" "[ ] package:nvidia-example"; has "$o" "[ ] file:.config/hypr/monitors.lua"
has "$o" "Held back: file:.config/mise/config.toml"
has "$o" "[x] plugin:acme.music  (with your edits)"; has "$o" "[ ] package:python-example"; has "$o" "Not shown: 1 system"
mkdir -p "$t/desk/.local/share/applications"; printf '[Desktop Entry]\nName=Model Vault\nExec=omarchy-launch-webapp https://example.com\n[Desktop Action x]\nName=Wrong\n' >"$t/desk/.local/share/applications/vault.desktop"
[[ $(on desk publish --json | jq -c '[.by_hand[] | select(.what == "web app") | .name]') == '["Model Vault"]' ]]
[[ $(on desk publish --json | jq -c '[(.items[] | select(.id == "package:example-app") | .ticked), (.held | length > 0), .system]') == '[true,true,1]' ]]
hasnt "$o" package:sudo; hasnt "$o" stock-app; hasnt "$o" foot.ini; has "$(on desk publish --dry-run --all)" "[ ] package:sudo"
[[ $(git -C "$d/omarchy/plugins/acme.music" status --porcelain | wc -l) == 2 ]]
on desk publish --yes >/dev/null
hasnt "$(on desk publish --dry-run)" plugin:acme.music
on desk custom dictate 'test -e ~/dictate' 'touch ~/dictate' >/dev/null
s=$t/desk/.local/share/omarchy-roster
[[ -f $s/files/.config/omarchy/plugins/me.weather/W.qml ]]
git -C "$s" ls-files | grep -q W.qml
none tok3n "$s"; none abcd1234 "$s"

# Laptop: same starting settings as a fresh install, its own choices
l=$t/lap/.config; mkdir -p "$l/hypr" "$l/omarchy/plugins"
echo example-app >"$t/lap/pkgs"; echo 'kb=de' >"$l/hypr/input.lua"; echo '{}' >"$l/omarchy/shell.json"
on lap init laptop "$t/hub.git" >/dev/null
has "$(on lap status)" "package:example-paint: not decided"
j=$(on lap status --json); [[ $(jq -r '.computer, .fresh' <<<"$j" | xargs) == "laptop true" ]]
[[ $(jq -c '.items[] | select(.id == "package:example-paint") | [.want, .decided, .here, .todo]' <<<"$j") == '[false,false,false,""]' ]]
[[ $(jq -c '[.computers, (.items[] | select(.id == "package:example-paint") | .on)]' <<<"$j") == '[["desktop"],["desktop"]]' ]]
mv "$t/hub.git" "$t/away"; [[ $(on lap status --json 2>/dev/null | jq .fresh) == false ]]; mv "$t/away" "$t/hub.git"
has "$(on lap apply --yes)" "everything on its list"
on lap want package:example-paint package:gone plugin:acme.music folder:.config/omarchy/plugins/me.weather custom:dictate \
  file:.config/hypr/input.lua file:.config/hypr/autostart.lua file:.config/omarchy/shell.json \
  file:.config/omarchy/hooks/post-boot.d/hi >/dev/null
on lap skip custom:dictate folder:.config/omarchy/plugins/acme.mixer >/dev/null
[[ $(on lap status --json | jq -r '.items[] | select(.id == "package:example-paint") | .todo') == apply ]]
o=$(on lap apply --dry-run); has "$o" "Install  package:example-paint"; has "$o" "Replace  file:.config/hypr/input.lua"; hasnt "$o" dictate
[[ $(cat "$l/hypr/input.lua") == kb=de ]]
rc=0; o=$(on lap apply --yes) || rc=$?
[[ $rc == 1 ]]; has "$o" "package:gone: did not install"
grep -qx example-paint "$t/lap/pkgs"
[[ $(cat "$l/hypr/input.lua") == kb=us ]]
[[ $(cat "$t/lap/.local/state/omarchy-roster/backups/1/.config/hypr/input.lua") == kb=de ]]
[[ $(cat "$l/hypr/autostart.lua") == 'bt()' ]]
[[ -x $l/omarchy/hooks/post-boot.d/hi ]]; [[ ! -e $t/lap/dictate ]]
m=omarchy/plugins/acme.music; diff -r -x .git "$d/$m" "$l/$m"
grep -q acme.music "$l/omarchy/shell.json"; none mixer "$l/omarchy/shell.json"
on lap skip package:gone >/dev/null
has "$(on lap apply --yes)" "everything on its list"

# Newer edits to a plugin follow, and the old copy is kept
echo more >>"$d/$m/Extra.qml"; on desk publish --yes >/dev/null
has "$(on lap status)" "plugin:acme.music: newer copy available"
on lap apply --yes >/dev/null; diff -r -x .git "$d/$m" "$l/$m"
grep -rqx new "$t"/lap/.local/state/omarchy-roster/backups/*/.config/$m/Extra.qml
has "$(on lap status)" "plugin:acme.music: up to date"

# An edit on the laptop is never overwritten, and a partial file is never shared
echo 'kb=fr' >"$l/hypr/input.lua"; echo 'extra()' >>"$l/hypr/autostart.lua"
echo 'kb=uk' >"$d/hypr/input.lua"; on desk publish --yes >/dev/null
has "$(on lap status)" "file:.config/hypr/input.lua: edited here and elsewhere"
has "$(on lap apply --yes)" "Left     file:.config/hypr/input.lua"
[[ $(cat "$l/hypr/input.lua") == kb=fr ]]
has "$(on lap publish --dry-run)" "Held back: file:.config/hypr/autostart.lua"
on lap apply file:.config/hypr/input.lua --yes >/dev/null; [[ $(cat "$l/hypr/input.lua") == kb=uk ]]

# Undo puts the replaced file back, and apply then leaves it alone
on lap undo --yes >/dev/null; [[ $(cat "$l/hypr/input.lua") == kb=fr ]]
has "$(on lap apply --yes)" "Left     file:.config/hypr/input.lua"; [[ $(cat "$l/hypr/input.lua") == kb=fr ]]

# A tampered list is refused
cd "$s"; sed -i 's#.config/hypr/input.lua#../../etc/x#' catalog.json
if on desk status >/dev/null 2>&1; then echo "tampered list was accepted"; exit 1; fi

# A public repo is refused, and the GitHub route makes a private one
mkdir -p "$t/solo/.config/hypr"; echo example-app >"$t/solo/pkgs"; git init -q --bare "$t/up/data"
if o=$(on solo init solo https://github.com/me/open 2>&1); then echo "public repo was accepted"; exit 1; fi
has "$o" "is public"; [[ ! -e $t/solo/.config/omarchy-roster ]]
if o=$(on solo init solo https://github.com/me/slow 2>&1); then echo "unchecked repo was accepted"; exit 1; fi
has "$o" "could not check"; [[ ! -e $t/solo/.config/omarchy-roster ]]
on solo init solo >/dev/null; on solo publish --yes >/dev/null
touch "$t/solo/made"; if VIS=PUBLIC on solo connect >/dev/null 2>&1; then echo "public data repo was accepted"; exit 1; fi
rm "$t/solo/made"; on solo connect --yes >/dev/null; [[ -e $t/solo/made ]]
git -C "$t/up/data" show main:catalog.json | grep -q example-app

# Moving the list to another repo loses nothing, and the other computers can follow
bad() { local want=$1; shift; if o=$(on "$@" 2>&1); then echo "was accepted: $*"; exit 1; fi; has "$o" "$want"; }
mkdir -p "$t"/{one,two}/.config/hypr; echo example-app >"$t/one/pkgs"; : >"$t/two/pkgs"
for r in a b c d e; do git init -q --bare "$t/$r.git"; done
GIT_CONFIG_GLOBAL="$t/noname" on one init one "$t/a.git" >/dev/null
GIT_CONFIG_GLOBAL="$t/noname" on one publish --yes >/dev/null # works for someone who never told git a name
bad "already has a computer called one" two init one "$t/a.git"; [[ ! -e $t/two/.local/share/omarchy-roster ]]
on two init two "$t/a.git" >/dev/null; on two skip package:example-app >/dev/null
gone() { if git -C "$t/$1.git" show main:moved.json >/dev/null 2>&1; then echo "$1 still has the note"; exit 1; fi; }
seed() { git clone -q "$t/$1.git" "$t/seed-$1"; echo hi >"$t/seed-$1/$2"; git -C "$t/seed-$1" add -A; git -C "$t/seed-$1" commit -qm x; git -C "$t/seed-$1" push -q origin HEAD; }
seed b README.md; seed c notes.txt
before=$(git -C "$t/a.git" rev-parse main)
has "$(on one move "$t/b.git" --dry-run)" "will be copied"; [[ $(git -C "$t/a.git" rev-parse main) == "$before" ]]
bad "already uses that repo" one move "$t/a.git"; bad "has other files in it" one move "$t/c.git"
on one move "$t/b.git" --yes >/dev/null
git -C "$t/b.git" show main:catalog.json | grep -q example-app; git -C "$t/b.git" show main:README.md >/dev/null 2>&1 && { echo "kept a file that is not part of the list"; exit 1; }
git -C "$t/a.git" show main:catalog.json | grep -q example-app
gone b
bad "moved to $t/b.git" two publish --dry-run; [[ $(on two status --json | jq -r .moved) == "$t/b.git" ]]
bad "Use that address first" two move "$t/d.git"
on two move "$t/b.git" --yes >/dev/null; has "$(on two status)" "package:example-app"; [[ $(on two status --json | jq '.computers | length') == 2 ]]
echo second-app >>"$t/two/pkgs"; on two publish --yes >/dev/null; has "$(on one status)" "package:second-app"
# Back to the first repo, which has a note in it
on one move "$t/a.git" --yes >/dev/null; on two move "$t/a.git" --yes >/dev/null; has "$(on two status)" "package:second-app"
# A different list is never mixed in
mkdir -p "$t/far/.config"; echo far-app >"$t/far/pkgs"; on far init far "$t/e.git" >/dev/null; on far publish --yes >/dev/null
has "$(on two move "$t/e.git" --dry-run)" "different list, with 1 items"; on two move "$t/e.git" --yes >/dev/null
hasnt "$(on two status)" second-app; has "$(on one status)" second-app; [[ -e $t/two/.local/share/omarchy-roster.old-1/catalog.json ]]
# A repo that cannot be written to changes nothing
git init -q --bare "$t/f.git"; printf '#!/bin/sh\nexit 1\n' >"$t/f.git/hooks/pre-receive"; chmod +x "$t/f.git/hooks/pre-receive"
bad "still uses the old repo" one move "$t/f.git" --yes; on one status >/dev/null
[[ $(on one status --json | jq -r .address) == "$t/a.git" ]]; gone a
[[ ! -e $t/one/.local/share/omarchy-roster.new ]]
echo "two-computers: ok"
