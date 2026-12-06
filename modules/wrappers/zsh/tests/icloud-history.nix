{
  hostname,
  runCommand,
  wlibEvalPackage,
  zsh,
}:
let
  shell = wlibEvalPackage [
    ../../zsh.nix
    {
      iCloudHistory.enable = true;
      zshenv.content = "unsetopt GLOBAL_RCS";
      zshrc.content = ''
        HISTFILE="$HOME/.zsh_history"
      '';
      history.size = 100;
      history.save = 100;
      history.options = {
        EXTENDED_HISTORY = true;
        APPEND_HISTORY = true;
      };
    }
  ];
in
runCommand "test-zsh-icloud-history" { nativeBuildInputs = [ hostname ]; } ''
  host=$(hostname -s | tr '[:upper:]' '[:lower:]')
  cases="$PWD"

  # Every shell below syncs on exit, so each case gets its own throwaway HOME.
  fresh_home() {
    export HOME="$cases/$1"
    cloud="$HOME/Library/Mobile Documents/com~apple~CloudDocs/Terminal/history"
    mkdir -p "$cloud"
  }

  check_synced() {
    if grep -Ev '^: [0-9]+:[0-9]+;.' "$HOME/.zsh_history"; then
      echo "malformed history lines" >&2
      exit 1
    fi
    cmp "$HOME/.zsh_history" "$cloud/$host.zsh-history"
  }

  fresh_home concurrent
  for i in 1 2 3 4 5; do
    ${shell}/bin/zsh -ic '
      print -s -- "concurrent entry $1"
      : >"$HOME/ready.$1"
      zmodload zsh/zselect
      until [[ -e $HOME/go ]]; do zselect -t 1; done
    ' zsh "$i" >"concurrent.$i.log" 2>&1 &
  done
  until [[ $(find "$HOME" -maxdepth 1 -name 'ready.*' | wc -l) -eq 5 ]]; do sleep 0.05; done
  touch "$HOME/go"
  wait
  for i in 1 2 3 4 5; do grep -Fx '...syncing history' "concurrent.$i.log"; done
  check_synced

  fresh_home sequential
  for i in 1 2 3; do
    ${shell}/bin/zsh -ic 'print -s -- "sequential entry $1"' zsh "$i"
  done
  for i in 1 2 3; do [[ $(grep -c "sequential entry $i" "$HOME/.zsh_history") -eq 1 ]]; done
  check_synced

  fresh_home held
  lock="$HOME/.zsh_history_sync.lock"
  : >>"$lock"
  ${zsh}/bin/zsh -fc '
    zmodload zsh/system
    zsystem flock -f fd "$1"
    : >"$2"
    sleep 3
    zsystem flock -u $fd
  ' zsh "$lock" "$HOME/held" &
  holder=$!
  until [[ -e $HOME/held ]]; do sleep 0.05; done
  ${shell}/bin/zsh -ic 'print -s -- "held entry"' >held.log 2>&1 &
  waiter=$!
  sleep 1
  # The sync must still be blocked on the lock.
  [[ ! -e "$cloud/$host.zsh-history" ]]
  wait "$holder"
  wait "$waiter"
  grep -Fx '...syncing history' held.log
  grep -F 'held entry' "$cloud/$host.zsh-history"
  check_synced

  touch "$out"
''
