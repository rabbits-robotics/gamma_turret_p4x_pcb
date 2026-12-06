# CoreP4X ベース基板 回路図 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** gamma_turret v1.0 の回路図を元に、CoreP4X を M5-Bus で載せるベース基板の回路図（KiCad 8）を作り、レイアウトに渡せる状態にする。

**Architecture:** gamma_turret v1.0 の `gamma_turret.kicad_sch` を複製し、マイコンまわり（Stamp-P4 のソケット、BNO055、デバッグ LED、BOOT / RESET）を外して、M5-Bus の 2 × 15 ピンのコネクタに置き換える。CAN、サーボ、ESC、上位 UART、7.4V の中継は触らない。外した部品につながっていた配線は切り口にネットラベルを付け、新しいコネクタの各ピンにも同じ名前のラベルを置いてつなぐ（配線を引き回し直さない）。結線は、先に書いた正解表と kicad-cli のネットリストを照合して確かめる。

**Tech Stack:** KiCad 8.0（`kicad-cli` は `C:\Program Files\KiCad\8.0\bin\kicad-cli.exe`）、Git Bash（照合スクリプトは bash と awk）。

**Spec:** [docs/2026-12-06-corep4x-base-design.md](../../2026-12-06-corep4x-base-design.md)

**作成後の変更:** 予備ピンのランド `SPARE1` は、作ったあとのレビューで外した。M5-Bus の 13、14、23 番は未接続。下のタスクにある `SPARE1` と `SPARE_G34` / `SPARE_G37` / `SPARE_G38` の記述は、作ったときの内容。 電源 LED（`R8.1`）は、`+5V` からレギュレータの側（`+5V_REG`）へ移した。 CAN の終端の切替（`JP1`、`JP2`）は外し、120 Ω は gamma_turret v1.0 と同じ固定にした。

## Global Constraints

- ピンの割り当ては、設計メモ 5 節の表のとおりにする
- M5-Bus の 19 番（G18）と 20 番（G16）には何もつながない。PORT.A のために空ける
- M5-Bus の 6、7、9、11、13、14、17、18、23、25、27、29、30 番は未接続にする
- ストラップピン（G34、G37、G38）は未接続にする。配線を引き出さない
- CAN、サーボの合流回路、ESC、上位 UART、7.4V の中継は、gamma_turret v1.0 の部品番号と結線を変えない
- 部品はスルーホール。新しく足す部品番号は `M5BUS1`、`D7`
- スクリプトに Python を使わない
- コミットは、ユーザーが内容を見て承認してから行う。メッセージは 1 行
- コミットの前に、ステージした差分の個人情報の検査をする

## Review Focus

- M5-Bus のピン番号の向き: フットプリントは、CoreP4X を底から見た図を左右に反転して作る。反転を忘れるか、1 番ピンの端を取り違えると、全ピンが入れ替わる。Task 5 で、設計メモ 4 節の「ベース基板を上から見た位置」の列をそのまま使い、1 番ピンの位置は発注の前に実機で確かめる（設計メモ 8 節の 8）
- 逆流防止の向き: `D7` のアノードが M78AR05-1 の側、カソードが `+5V` の側。逆だと 5V が出ない。Task 3 の正解表で `D7.2`（A）を `+5V_REG`、`D7.1`（K）を `+5V` に固定する
- PORT.A の 2 本への誤接続: ラベルの付け間違いで G16 / G18 に信号がつながると、ゲームモジュールとぶつかる。照合スクリプトが「未接続のはずのピン」を検査する
- CAN の TX と RX の入れ替わり: `M5BUS1` の 24 / 8 番と 26 / 2 番。正解表で MCP2562 の 1 番（TXD）と 4 番（RXD）に固定する
- 外した部品の配線の残り: 切れた配線が別のネットに触れたまま残る。照合スクリプトが「正解表に無い接続」を検査し、ERC の結果も見る

---

## ファイル構成

| ファイル | 役割 |
|---|---|
| `gamma_turret_p4x.kicad_pro` / `gamma_turret_p4x.kicad_sch` | KiCad プロジェクトと回路図。gamma_turret v1.0 から複製して直す |
| `gen.kicad_sym` / `sym-lib-table` | プロジェクト固有のシンボル（M78AR05）。`STAMP_P4` は消す |
| `docs/netcheck/expected_nets.csv` | 結線の正解表 |
| `docs/netcheck/check_nets.sh` | 正解表とネットリストの照合 |
| `gamma_turret_p4x.pretty/CoreP4X_M5Bus_Base.kicad_mod` / `fp-lib-table` | M5-Bus のピンヘッダと、CoreP4X を留める M3 の穴 4 個のフットプリント |
| `gamma_turret_p4x.pdf` | 回路図の PDF |
| `docs/回路図リファレンス.md` | 完成した回路図の部品、結線、フットプリントの一覧 |

基板（`.kicad_pcb`）は複製しない。レイアウトは人が行う。

### Task 1: プロジェクトの複製と、結線の照合

**Files:**
- Create: `gamma_turret_p4x.kicad_pro`、`gamma_turret_p4x.kicad_sch`、`gen.kicad_sym`、`sym-lib-table`（`../gamma_turret_pcb/` から複製）
- Create: `docs/netcheck/expected_nets.csv`、`docs/netcheck/check_nets.sh`

**Interfaces:**
- Produces: `bash docs/netcheck/check_nets.sh [--subset]`。合えば `OK: all nets match` を出して終了コード 0、合わなければ違いを 1 行ずつ出して終了コード 1

- [ ] **Step 1: 複製する**

`gamma_turret.kicad_pro` と `gamma_turret.kicad_sch` を新しい名前で複製し、`.kicad_pro` の中のファイル名を直す。回路図のタイトルを `CoreP4X Base (gamma_turret_p4x)`、日付を `2026-12-06`、版を `A` にする。

- [ ] **Step 2: 正解表を書く**

`docs/netcheck/expected_nets.csv`。1 行が 1 ネットで、`ネット名,部品番号.ピン 部品番号.ピン ...`。`NC` の行は、どのネットにもつながらないピン。

```csv
GND,24Vin1.1 C1.2 C2.2 C3.2 C4.2 C5.2 D1.1 DCDCin.1 DCDCout.1 FireLeft1.2 FirePower1.2 FirePower2.2 FireRight1.2 PC1.3 SRV1.3 U2.2 U5.2 U5.8 U6.2 U6.8 M5BUS1.1 M5BUS1.3 M5BUS1.5 SPARE1.4
+3V3,R3.1 R4.1 R12.1 R13.1 R14.1 U5.5 U6.5 M5BUS1.12
+5V,C1.1 C2.1 R8.1 U5.3 U6.3 M5BUS1.28 D7.1
+5V_REG,U2.3 C3.1 D7.2
+24V,24Vin1.2 C4.1 C5.1 DCDCout.2 U2.1
+7.5V,DCDCin.2 FirePower1.1 FirePower2.1 SRV1.1
SRV_DATA,R1.2 R2.1 R3.2 SRV1.2
SRV_TX,D6.1 R2.2 M5BUS1.21
SRV_RX,R1.1 M5BUS1.22
CAN1_TX,D4.1 U6.1 M5BUS1.24
CAN1_RX,U6.4 M5BUS1.8
CAN2_TX,D5.1 U5.1 M5BUS1.26
CAN2_RX,U5.4 M5BUS1.2
CAN1H,CAN1.1 R19.1 U6.7
CAN1L,CAN1.2 JP1.2 U6.6
CAN1_TERM,R19.2 JP1.1
CAN2H,CAN2.1 R9.1 U5.7
CAN2L,CAN2.2 JP2.2 U5.6
CAN2_TERM,R9.2 JP2.1
PC_TX,R5.1 M5BUS1.16
PC_RX,R6.1 M5BUS1.15
PC_TX_CONN,PC1.1 R4.2 R5.2
PC_RX_CONN,PC1.2 R6.2
FIRE_RIGHT_MOTOR,FireRight1.1 M5BUS1.4
FIRE_LEFT_MOTOR,FireLeft1.1 M5BUS1.10
SPARE_G38,M5BUS1.13 SPARE1.1
SPARE_G37,M5BUS1.14 SPARE1.2
SPARE_G34,M5BUS1.23 SPARE1.3
LED_PWR,D1.2 R8.2
LED_CAN1,D4.2 R12.2
LED_CAN2,D5.2 R13.2
LED_SRV,D6.2 R14.2
NC,M5BUS1.6 M5BUS1.7 M5BUS1.9 M5BUS1.11 M5BUS1.17 M5BUS1.18 M5BUS1.19 M5BUS1.20 M5BUS1.25 M5BUS1.27 M5BUS1.29 M5BUS1.30
```

- [ ] **Step 3: 照合スクリプトを書く**

`docs/netcheck/check_nets.sh`。`kicad-cli sch export netlist --format kicadxml` でネットリストを作り、正解表と比べる。調べるのは 3 つ。

1. 正解表の各行のピンが、ネットリストで 1 つのネットにまとまっていて、そのネットにほかのピンが無い（ネット名は比べない）
2. `NC` の行のピンが、ほかのピンと同じネットに入っていない
3. ネットリストにあるピンが、すべて正解表のどこかに載っている

`--subset` を付けたときは 3 を調べず、1 も「正解表のピンのうち、回路図にある部品のものだけ」で比べる（部品を足している途中に使う）。

- [ ] **Step 4: 落ちることを確かめる**

Run: `bash docs/netcheck/check_nets.sh`
Expected: 終了コード 1。`U1`、`U3`、`BOOT_SW1` などが「正解表に無い」と出て、`M5BUS1` のピンが「回路図に無い」と出る

- [ ] **Step 5: ユーザーの承認を得てコミットする**

メッセージ: `KiCad プロジェクトを gamma_turret v1.0 から複製し、結線の照合を追加`

### Task 2: マイコンまわりを M5-Bus に置き換える

**Files:**
- Modify: `gamma_turret_p4x.kicad_sch`、`gen.kicad_sym`

- [ ] **Step 1: 部品を外す**

`U1`（Stamp-P4 のソケット）、`U3`（BNO055）、`R7`、`D2`、`D3`、`R10`、`R11`、`R17`、`R18`、`BOOT_SW1`、`RESET_SW1` と、これらだけにつながる配線を消す。残す部品へ伸びる配線は、切り口にネットラベル（正解表のネット名）を付ける。`gen.kicad_sym` から `STAMP_P4` を消す。

- [ ] **Step 2: `M5BUS1` と `SPARE1` を足す**

`M5BUS1` は `Connector_Generic:Conn_02x15_Odd_Even`、値は `M5-Bus`。`SPARE1` は `Connector_Generic:Conn_01x04`、値は `SPARE`。シンボルの定義は KiCad 付属のライブラリから `lib_symbols` に写す。各ピンに、設計メモ 5 節の表のとおりのネットラベルを置く。未接続のピンには未接続の印を置く。

- [ ] **Step 3: 途中の照合**

Run: `bash docs/netcheck/check_nets.sh --subset`
Expected: `D7`、`JP1`、`JP2` に関わる行（`+5V`、`+5V_REG`、`CAN1L`、`CAN1_TERM`、`CAN2L`、`CAN2_TERM`）だけが違いとして出る

- [ ] **Step 4: 図で確かめる**

Run: `kicad-cli sch export svg -o <出力先> gamma_turret_p4x.kicad_sch`
Expected: 図を開いて、宙に浮いた配線と、重なったラベルが無い

- [ ] **Step 5: ユーザーの承認を得てコミットする**

メッセージ: `マイコンを Stamp-P4 から M5-Bus のコネクタに置き換え`

### Task 3: 逆流防止と CAN の終端の切替

**Files:**
- Modify: `gamma_turret_p4x.kicad_sch`

- [ ] **Step 1: `D7` を足す**

`Device:D_Schottky`。M78AR05-1 の出力（`U2.3`、`C3.1`）を `+5V_REG` として切り離し、`D7` のアノード（2 番）を `+5V_REG`、カソード（1 番）を `+5V` につなぐ。値は `SBD or 0R`。

- [ ] **Step 2: `JP1`、`JP2` を足す**

`Connector_Generic:Conn_01x02`、値は `TERM`。`R19` の 2 番と CAN1 の L の間に `JP1`、`R9` の 2 番と CAN2 の L の間に `JP2` を入れる。

- [ ] **Step 3: 照合**

Run: `bash docs/netcheck/check_nets.sh`
Expected: `OK: all nets match`

- [ ] **Step 4: ERC**

Run: `kicad-cli sch erc --severity-all -o <出力先> gamma_turret_p4x.kicad_sch`
Expected: エラーは電源の未駆動（`+24V`、`GND`、`+7.5V`、`+3V3`、`+5V`、`+5V_REG` のうち出るもの）だけ。ほかのエラーと警告は、原因を調べて直すか、残す理由を `docs/回路図リファレンス.md` に書く

- [ ] **Step 5: ユーザーの承認を得てコミットする**

メッセージ: `5V の逆流防止と CAN の終端の切替を追加`

### Task 4: 出力とリファレンス

**Files:**
- Create: `gamma_turret_p4x.pdf`、`docs/回路図リファレンス.md`

- [ ] **Step 1: PDF を出す**

Run: `kicad-cli sch export pdf -o gamma_turret_p4x.pdf gamma_turret_p4x.kicad_sch`
Expected: PDF を開いて、全部の部品とラベルが読める

- [ ] **Step 2: リファレンスを書く**

`docs/回路図リファレンス.md`。章は「M5BUS1 のピン対応」「部品一覧」「結線一覧」「検証のしかた」。結線一覧はネットリストから作り、正解表と同じ内容になっていることを確かめる。検証のしかたには、照合と ERC のコマンドと、ERC で許容したエラーを書く。

- [ ] **Step 3: ユーザーの承認を得てコミットする**

メッセージ: `回路図の PDF とリファレンスを追加`

### Task 5: フットプリントの割り当て

**Files:**
- Modify: `gamma_turret_p4x.kicad_sch`、`docs/回路図リファレンス.md`

- [ ] **Step 1: 引き継ぐ部品を確かめる**

gamma_turret v1.0 から残した部品のフットプリントが、複製のあとも付いていることを確かめる（v1.0 の対応表は gamma_turret_pcb の `docs/回路図作成リファレンス.md` 5 節）。

- [ ] **Step 2: 新しい部品に割り当てる**

| 部品番号 | フットプリント |
|---|---|
| `JP1`、`JP2` | `Connector_PinHeader_2.54mm:PinHeader_1x02_P2.54mm_Vertical` |
| `SPARE1` | `Connector_PinHeader_2.54mm:PinHeader_1x04_P2.54mm_Vertical`（部品は付けない） |
| `D7` | `Diode_THT:D_DO-201AD_P15.24mm_Horizontal`（DO-41 の部品も、0 Ω の代わりの線も載る） |
| `M5BUS1` | `gamma_turret_p4x:CoreP4X_M5Bus_Base`（自作。下の Step 3） |

- [ ] **Step 3: `M5BUS1` のフットプリントを作る**

`gamma_turret_p4x.pretty/CoreP4X_M5Bus_Base.kicad_mod` と `fp-lib-table`。原点は CoreP4X の外形の左上の角（基板を上から見て）。パッドの位置は、設計メモ 4 節の表の「ベース基板を上から見た位置」の列のとおりにする。

- パッド 1〜30: スルーホール、ドリル 1.0 mm、パッド 1.7 mm。奇数番が x = 47.32、偶数番が x = 44.78、y = 9.22 + 2.54 × (行 − 1)。1 番だけ四角
- 取付穴 × 4: ドリル 3.5 mm、めっきなし。(49.0, 5.0)、(5.0, 5.0)、(49.0, 49.0)、(5.0, 49.0)
- シルクに、CoreP4X の外形（54 × 54 mm）、1 番ピンの印、USB-C の辺と RJ45 の辺の文字を入れる
- 部品の高さの制限を示すため、外形の内側を配置禁止の目安としてシルクかコメントの層に描く

- [ ] **Step 4: リファレンスにフットプリントの表を足し、1 番ピンの位置が実機での確認待ちであることを書く**

- [ ] **Step 5: 照合と ERC をやり直す**

Run: `bash docs/netcheck/check_nets.sh`
Expected: `OK: all nets match`

- [ ] **Step 6: ユーザーの承認を得てコミットする**

メッセージ: `フットプリントを割り当て、M5-Bus のフットプリントを追加`

## この計画に入れていないもの

- M5-Bus の 1 番ピンの位置の確認と、ピンヘッダの高さの決定（実機が届いてから。発注の前に行う）
- 外形、部品の配置、配線（レイアウトは人が行う）
- BOM、発注、README の書き直し（発注のとき）
- `D7` に載せる部品の決定（設計メモ 8 節の 3 と 9 の結果で決める）
