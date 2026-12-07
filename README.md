# gamma_turret_p4x_pcb

## 役割

砲塔側の制御基板。M5Stack CoreP4X（ESP32-P4）を M5-Bus で載せるベース基板で、CAN 2 系統、射出 ESC の PWM 2ch、装填サーボの半二重 UART、上位コントローラとの UART を 1 枚にまとめる。

## 主要部品

| 部品 | 型番 | 用途 |
|---|---|---|
| マイコン | M5Stack CoreP4X（ESP32-P4） | 制御、液晶、IMU。M5-Bus と M3 のねじ 4 本で載せる |
| CAN トランシーバ | MCP2562FD-E/P × 2 | CAN1（砲塔・ジンバル系）、CAN2（車体系） |
| レギュレータ | M78AR05-1 | 24V → 5V（CoreP4X、CAN トランシーバ用） |

設計時の検討は [docs/](./docs/) に残している。

## 運用上の注意

- v1.0 は、CoreP4X の実機での確認（[設計メモ](./docs/2026-12-06-corep4x-base-design.md) の 8 節）より先に発注した。CoreP4X を載せる前に、M5-Bus の 1 番ピンの位置と、5V だけで起動することを確かめる
- v1.0 のシルクのリファレンスは、回路図と `bom.csv` のものと一部違う。シルクの `PC`、`SRV`、`24Vin`、`FireLeft`、`FireRight`、`DCDCout` は、それぞれ `PC1`、`SRV1`、`24Vin1`、`FireLeft1`、`FireRight1`、`DCDCout1` のこと
- v1.0 の裏面の XT30（`DCDCin1`、`DCDCout`）は、「−」のシルクが 90° 回っていて縦棒に見える。四角いパッド（1 番）が GND、基板の端に近い丸いパッド（2 番）が +
- v1.0 は、表と裏のロゴのシルクが、M5-Bus のパッドの一部に少しかかっている。パッドにシルクが乗っていたら、はんだ付けの前に削る
- CoreP4X にバッテリーを付けない。付けると、24V を切ってもマイコンが動き続ける
- CoreP4X の PORT.A（G16 / G18）は、上位コントローラなしでゲームモジュールをつなぐときのために空けてある。基板ではこの 2 本を使わない

## ライセンス

© Rabbits Robotics、[CERN-OHL-P-2.0](./LICENSE)。
