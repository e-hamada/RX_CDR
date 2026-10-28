Nexys Videoと「8-Port SMA / 34 Differential Pair FMC Module (Vita57.1)  」を使う
https://www.hitechglobal.com/FMCModules/FMC_SMA_LVDS.htm

FMC Module (Vita57.1)を通し、作動信号をNexys Video搭載のArtix-7に信号をGTトランシーバ入れる。
FMC_MGT_M2Cピンに信号を入れる。
GBTCLK0-M2Cピンにクロックを入れることになるが、ファンクションジェネレータからクロックを供給する。
ファンクションジェネレータは矩形波は120MHz、サイン波は240MHzまで信号を入れることができる。最適な周波数を選択して

・ファームウェアの機能
660Mbpsの信号をCDRするファームウェアを作成する。
入力信号をCDRし、クロックを復元する。
データを660MHzでサンプリングし、66bitのシリアルパラレル変換をする。
パラレル変換後のデータをILAで見れるようにする。ILAのクロックは任意で構わない。
復元したクロックを外部に出力する。
