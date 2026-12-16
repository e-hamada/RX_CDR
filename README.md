# RX_CDR

Nexys Video (Artix-7) の GTP トランシーバで 660 Mbps の信号を CDR するファームウェア。
設計の詳細は [firmware.md](firmware.md) と `docs/` を参照。

## Clone

SiTCP ライブラリはサブモジュール
(`src/SiTCP_XC7A_32K_BBT_V100_8_7CF098010920_8_7CF098010978`)として管理している。

    git clone --recurse-submodules git@github.com:e-hamada/RX_CDR.git

すでに clone 済みの場合は、リポジトリ内で次を実行する。

    git submodule update --init

SiTCP 本体を更新したときは、サブモジュールの最新版を取り込む。

    git submodule update --remote
