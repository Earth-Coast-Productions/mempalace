#!/usr/bin/env bash
# scripts/mempalace-auto-update with a stand-in for pip, systemctl and the patches script. Touches nothing outside its own temp dir.
set -uo pipefail
here=$(cd "$(dirname "$0")/.." && pwd); fails=0
ok() { if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "FAIL $1: want [$2], got [$3]"; fails=$((fails+1)); fi; }
setup() { # $1 installed, $2 latest, $3 what the floors would install, $4 "badcheck"|"badstart"|"badinstall"|""
  T=$(mktemp -d); mkdir -p "$T/venv/bin" "$T/palace" "$T/bin"; echo data > "$T/palace/x"; echo 'urllib3>=2' > "$T/floors.txt"; : > "$T/log"; echo up > "$T/state"
  cat > "$T/venv/bin/pip" <<P
#!/usr/bin/env bash
echo "pip \$*" >> "$T/log"
case "\$*" in
  "show mempalace") echo "Version: $1" ;;
  "index versions mempalace") echo "mempalace ($2)" ;;
  *--dry-run*) [ "$4" = nodry ] && exit 1; [ -n "$3" ] && echo "Would install $3"; exit 0 ;;
  freeze*) echo "urllib3==1" ;;
  check) [ "$4" != badcheck ] || [ -e "$T/back" ] ;;
  *--no-deps*) : > "$T/back"; echo up > "$T/state" ;;
  *"-r $T/floors.txt"*) [ "$4" = badinstall ] && exit 1; [ "$4" = badstart ] && echo down > "$T/state"; exit 0 ;;
esac
P
  printf '#!/usr/bin/env bash\necho "systemctl $*" >> "%s/log"\ncase "$*" in *is-active*) grep -q up "%s/state" ;; esac\n' "$T" "$T" > "$T/bin/systemctl"
  printf '#!/usr/bin/env bash\nexit 0\n' > "$T/bin/patches"; chmod +x "$T"/bin/* "$T/venv/bin/pip"
  PATH="$T/bin:$PATH" MEMPALACE_VENV="$T/venv" MEMPALACE_PALACE="$T/palace" MEMPALACE_FLOORS="$T/floors.txt" MEMPALACE_PATCHER="$T/bin/patches" \
    MEMPALACE_FREEZE_DIR="$T/freeze" MEMPALACE_WAIT=0 bash "$here/scripts/mempalace-auto-update" > "$T/out" 2>&1; rc=$?; }
n() { grep -c -- "$1" "$T/log"; }
setup 3.12.0 3.12.0 "" "";                 ok "nothing to do: rc" 0 $rc; ok "nothing to do: no restart" 0 "$(n 'systemctl restart')"; ok "nothing to do: no copy" 0 "$(ls -d "$T"/palace.bak* 2>/dev/null | wc -l)"
setup 3.12.0 3.12.0 "urllib3-2.8.0" "";    ok "floor only: rc" 0 $rc; ok "floor only: one restart" 1 "$(n 'systemctl restart')"; ok "floor only: copy first" 1 "$(ls -d "$T"/palace.bak* | wc -l)"
  ok "floor only: mempalace itself stays" 0 "$(n 'install --upgrade')"; ok "floor only: installed" 1 "$(grep -v dry-run "$T/log" | grep -c "install -q -r\|install -r")"; ok "floor only: versions saved" 1 "$(ls "$T/freeze" | wc -l)"
setup 3.11.0 3.12.0 "" "";                 ok "new version: rc" 0 $rc; ok "new version: upgraded" 1 "$(n 'install --upgrade mempalace==3.12.0')"; ok "new version: one restart" 1 "$(n 'systemctl restart')"
setup 3.12.0 3.12.0 "urllib3-2.8.0" badcheck;   ok "they do not fit: rc" 5 $rc; ok "they do not fit: old ones back" 1 "$(n '--no-deps')"; ok "they do not fit: running server untouched" 0 "$(n 'systemctl restart')"
setup 3.12.0 3.12.0 "urllib3-2.8.0" badinstall; ok "install fails: rc" 5 $rc; ok "install fails: old ones back" 1 "$(n '--no-deps')"; ok "install fails: running server untouched" 0 "$(n 'systemctl restart')"
setup 3.12.0 3.12.0 "urllib3-2.8.0" badstart;   ok "does not start: rc" 2 $rc; ok "does not start: old ones back" 1 "$(n '--no-deps')"; ok "does not start: started again" 2 "$(n 'systemctl restart')"; ok "does not start: it runs" up "$(cat "$T/state")"
setup 3.12.0 3.12.0 "" nodry;              ok "floors cannot be asked: said" 1 "$(grep -c 'ERROR.*floors' "$T/out")"; ok "floors cannot be asked: rc" 6 $rc
echo "$fails failed"; [ $fails -eq 0 ]
