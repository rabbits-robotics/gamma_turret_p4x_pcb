#!/usr/bin/env bash
# M5-Bus のフットプリントのパッドと穴の位置を、設計メモ 4 節の表（ベース基板を上から見た位置）と照合する。
# 使い方: bash docs/netcheck/check_footprint.sh
set -u
here="$(cd "$(dirname "$0")" && pwd)"
fp="$here/../../gamma_turret_p4x.pretty/CoreP4X_M5Bus_Base.kicad_mod"
[ -f "$fp" ] || { echo "NG: $fp が無い"; exit 1; }
awk '
function near(a, b) { d = a - b; if (d < 0) d = -d; return d < 0.005 }
/^\t\(pad / { name = $2; gsub(/"/, "", name); kind = $3; inpad = 1; next }
inpad && /^\t\t\(at / { l = $0; gsub(/[()]/, " ", l); split(l, a, " "); x = a[2] + 0; y = a[3] + 0 }
inpad && /^\t\t\(drill / { l = $0; gsub(/[()]/, " ", l); split(l, a, " "); drill = a[2] + 0 }
inpad && /^\t\)$/ {
  inpad = 0
  if (kind == "np_thru_hole") { hole[x "," y] = drill; holes++ }
  else { px[name] = x; py[name] = y; pads++ }
}
END {
  for (k = 1; k <= 30; k++) {
    ex = (k % 2 == 1) ? 47.32 : 44.78
    ey = 9.22 + 2.54 * int((k - 1) / 2)
    if (!(k in px)) { print "NG: パッド " k " が無い"; bad++; continue }
    if (!near(px[k], ex) || !near(py[k], ey)) { print "NG: パッド " k " が (" px[k] ", " py[k] ")。正しくは (" ex ", " ey ")"; bad++ }
  }
  if (pads != 30) { print "NG: パッドが " pads " 個（30 個のはず）"; bad++ }
  n = split("49,5 4.5,5 49,49 4.5,49", want, " ")
  for (i = 1; i <= n; i++) {
    if (!(want[i] in hole)) { print "NG: 取付穴 (" want[i] ") が無い"; bad++ }
    else if (!near(hole[want[i]], 3.5)) { print "NG: 取付穴 (" want[i] ") の径が " hole[want[i]]; bad++ }
  }
  if (holes != 4) { print "NG: 取付穴が " holes " 個（4 個のはず）"; bad++ }
  if (bad > 0) { print "NG: " bad " 件"; exit 1 }
  print "OK: footprint matches"
}' "$fp"
