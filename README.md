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

- 設計中で、発注した版はまだ無い
- CoreP4X にバッテリーを付けない。付けると、24V を切ってもマイコンが動き続ける
- CoreP4X の PORT.A（G16 / G18）は、上位コントローラなしでゲームモジュールをつなぐときのために空けてある。基板ではこの 2 本を使わない

## ライセンス

© Rabbits Robotics、[CERN-OHL-P-2.0](./LICENSE)。
