#!/usr/bin/env bash
# 回路図のネットリストを、正解表（expected_nets.csv）と照合する。
# 使い方: bash docs/netcheck/check_nets.sh [--subset]
#   --subset: 部品を足している途中に使う。回路図に無い部品のピンは比べず、正解表に無いピンも調べない。
# kicad-cli の場所は、環境変数 KICAD_CLI で変えられる。
set -u

here="$(cd "$(dirname "$0")" && pwd)"
root="$(cd "$here/../.." && pwd)"
sch="$root/gamma_turret_p4x.kicad_sch"
expected="$here/expected_nets.csv"
subset=0
[ "${1:-}" = "--subset" ] && subset=1

kicad_cli="${KICAD_CLI:-}"
if [ -z "$kicad_cli" ]; then
  if command -v kicad-cli > /dev/null 2>&1; then
    kicad_cli="kicad-cli"
  else
    kicad_cli="/c/Program Files/KiCad/8.0/bin/kicad-cli.exe"
  fi
fi

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
if ! "$kicad_cli" sch export netlist --format kicadxml -o "$tmp/netlist.xml" "$sch" > "$tmp/export.log" 2>&1; then
  cat "$tmp/export.log"
  echo "NG: ネットリストを書き出せない"
  exit 1
fi

awk -v subset="$subset" '
FNR == 1 { file++ }
# 1 つ目のファイル: ネットリスト（XML）
file == 1 && /<net / { split($0, q, "\""); code = q[2] }
file == 1 && /<node / {
  split($0, q, "\"")
  pin = q[2] "." q[4]
  net_of[pin] = code
  size[code]++
  has_ref[q[2]] = 1
}
# 2 つ目のファイル: 正解表
file == 2 && NF > 0 {
  comma = index($0, ",")
  name = substr($0, 1, comma - 1)
  n = split(substr($0, comma + 1), pins, " ")
  if (name == "NC") {
    for (i = 1; i <= n; i++) {
      listed[pins[i]] = 1
      if ((pins[i] in net_of) && size[net_of[pins[i]]] > 1) {
        print "NG: 未接続のはずの " pins[i] " が、ほかのピンとつながっている"; bad++
      }
    }
    next
  }
  first = ""; want = 0
  for (i = 1; i <= n; i++) {
    listed[pins[i]] = 1
    ref = pins[i]; sub(/\..*/, "", ref)
    if (!(pins[i] in net_of)) {
      if (subset && !(ref in has_ref)) continue
      print "NG: " name " の " pins[i] " が回路図に無い"; bad++
      continue
    }
    want++
    if (first == "") { first = pins[i]; continue }
    if (net_of[pins[i]] != net_of[first]) {
      print "NG: " name " の " pins[i] " が " first " と別のネットにある"; bad++
    }
  }
  if (first != "" && size[net_of[first]] != want) {
    print "NG: " name " に、正解表に無いピンがつながっている（回路図 " size[net_of[first]] " 本、正解表 " want " 本）"; bad++
  }
}
END {
  if (!subset) {
    for (pin in net_of) {
      if (!(pin in listed)) { print "NG: " pin " が正解表に無い"; bad++ }
    }
  }
  if (bad > 0) { print "NG: " bad " 件"; exit 1 }
  print "OK: all nets match"
}
' "$tmp/netlist.xml" "$expected" | sort
exit "${PIPESTATUS[0]}"
