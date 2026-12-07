# B3 Messung

Stand: `{"rev": "520c55f9fa", "rev_dirty": false, "daten": "cb71a848f3", "code": "d9463327ff", "bot": "01c245e4e9", "b3_catalog": "93e18dab921f0287e729fe5ac937c5e1774f6e47a42867bd3b75e2daddc93921", "b3_runner": "3b4ecd576f6c4fe794f6046f1206f82e11ce0480aec9a904a4cc01076b8da76d", "b3_catalog_version": 2}`

Echte Kampfmethoden, feste 60-Hz-Schritte. Zielsekunden sind summierte lebende Gegnersekunden in Reichweite.
D0/D1 behalten ihre Rolle; beim Platztausch werden ihre Koordinaten getauscht. Keine Balancefreigabe.

| Szenario/Fall | Layout/Plätze | Profil | Variante | n | Durchbrüche Median | Austritts-HP | Schaden D* | Schaden Quellen |
|---|---|---|---|---:|---:|---:|---:|---:|
| S01/0 | corner/original | dense | control_0 | 8 | 20 | 7601.34 | 398.66 | 0.00 |
| S01/0 | corner/original | dense | damage | 8 | 20 | 7528.19 | 471.81 | 0.00 |
| S01/0 | corner/original | dense | support | 8 | 20 | 7620.20 | 379.80 | 0.00 |
| S01/0 | corner/original | sparse | control_0 | 8 | 10 | 6996.84 | 1003.16 | 0.00 |
| S01/0 | corner/original | sparse | damage | 8 | 10 | 6734.88 | 1265.12 | 0.00 |
| S01/0 | corner/original | sparse | support | 8 | 10 | 7014.94 | 985.06 | 0.00 |
| S01/0 | corner/swapped_D0_D1 | dense | control_0 | 8 | 20 | 7560.05 | 439.95 | 0.00 |
| S01/0 | corner/swapped_D0_D1 | dense | damage | 8 | 20 | 7528.19 | 471.81 | 0.00 |
| S01/0 | corner/swapped_D0_D1 | dense | support | 8 | 20 | 7579.96 | 420.04 | 0.00 |
| S01/0 | corner/swapped_D0_D1 | sparse | control_0 | 8 | 10 | 6961.71 | 1038.29 | -0.00 |
| S01/0 | corner/swapped_D0_D1 | sparse | damage | 8 | 10 | 6734.88 | 1265.12 | 0.00 |
| S01/0 | corner/swapped_D0_D1 | sparse | support | 8 | 10 | 6982.72 | 1017.28 | -0.00 |
| S01/0 | straight/original | dense | control_0 | 8 | 20 | 7617.10 | 382.90 | 0.00 |
| S01/0 | straight/original | dense | damage | 8 | 20 | 7583.50 | 416.50 | 0.00 |
| S01/0 | straight/original | dense | support | 8 | 20 | 7617.70 | 382.30 | 0.00 |
| S01/0 | straight/original | sparse | control_0 | 8 | 10 | 7017.97 | 982.03 | 0.00 |
| S01/0 | straight/original | sparse | damage | 8 | 10 | 6793.37 | 1206.63 | 0.00 |
| S01/0 | straight/original | sparse | support | 8 | 10 | 7017.97 | 982.03 | 0.00 |
| S01/0 | straight/swapped_D0_D1 | dense | control_0 | 8 | 20 | 7618.61 | 381.39 | 0.00 |
| S01/0 | straight/swapped_D0_D1 | dense | damage | 8 | 20 | 7583.50 | 416.50 | 0.00 |
| S01/0 | straight/swapped_D0_D1 | dense | support | 8 | 20 | 7639.75 | 360.25 | 0.00 |
| S01/0 | straight/swapped_D0_D1 | sparse | control_0 | 8 | 10 | 7015.42 | 984.58 | 0.00 |
| S01/0 | straight/swapped_D0_D1 | sparse | damage | 8 | 10 | 6793.37 | 1206.63 | 0.00 |
| S01/0 | straight/swapped_D0_D1 | sparse | support | 8 | 10 | 7036.18 | 963.82 | 0.00 |
| S03/0 | corner/original | boss | control_0 | 8 | 1 | 16422.87 | 1472.13 | 105.00 |
| S03/0 | corner/original | boss | crafted | 8 | 1 | 15981.23 | 1913.77 | 105.00 |
| S03/0 | corner/original | boss | ingredients | 8 | 1 | 14829.37 | 1921.58 | 1244.26 |
| S03/0 | corner/original | dense | control_0 | 8 | 16.5 | 5679.11 | 2163.39 | 157.50 |
| S03/0 | corner/original | dense | crafted | 8 | 15 | 5059.73 | 2782.77 | 157.50 |
| S03/0 | corner/original | dense | ingredients | 8 | 12 | 3369.52 | 2849.68 | 1786.67 |
| S03/0 | straight/original | boss | control_0 | 8 | 1 | 16657.28 | 1237.72 | 105.00 |
| S03/0 | straight/original | boss | crafted | 8 | 1 | 16285.96 | 1609.04 | 105.00 |
| S03/0 | straight/original | boss | ingredients | 8 | 1 | 15420.43 | 1542.92 | 1041.57 |
| S03/0 | straight/original | dense | control_0 | 8 | 17 | 5737.02 | 2105.48 | 157.50 |
| S03/0 | straight/original | dense | crafted | 8 | 16 | 5134.54 | 2707.96 | 157.50 |
| S03/0 | straight/original | dense | ingredients | 8 | 13 | 3799.70 | 2640.42 | 1548.86 |
| S04/0 | straight/original | armor0 | control_0 | 8 | 9 | 16403.12 | 4284.63 | 3342.52 |
| S04/0 | straight/original | armor0 | crafted | 8 | 8 | 14898.30 | 4799.12 | 4135.50 |
| S04/0 | straight/original | armor0 | ingredients | 8 | 9.5 | 19569.90 | 4209.01 | 210.89 |
| S04/0 | straight/original | armor12 | control_0 | 8 | 9 | 19492.76 | 2502.17 | 2004.70 |
| S04/0 | straight/original | armor12 | crafted | 8 | 9 | 18755.90 | 2802.92 | 2390.07 |
| S04/0 | straight/original | armor12 | ingredients | 8 | 10 | 21424.36 | 2447.10 | 124.34 |
| S04/0 | straight/original | armor2 | control_0 | 8 | 9 | 17074.20 | 3842.39 | 3003.27 |
| S04/0 | straight/original | armor2 | crafted | 8 | 8.5 | 15626.41 | 4436.89 | 3904.82 |
| S04/0 | straight/original | armor2 | ingredients | 8 | 10 | 20044.55 | 3758.05 | 190.95 |
| S06/0 | straight/original | boss | both | 8 | 1 | 15979.44 | 1806.36 | 214.20 |
| S06/0 | straight/original | boss | damage_only | 8 | 1 | 16195.85 | 1607.45 | 196.70 |
| S06/0 | straight/original | boss | neither | 8 | 1 | 16592.00 | 1236.50 | 171.50 |
| S06/0 | straight/original | boss | speed_only | 8 | 1 | 16421.49 | 1389.51 | 189.00 |
| S06/0 | straight/original | dense | both | 8 | 15 | 4639.04 | 3046.35 | 321.30 |
| S06/0 | straight/original | dense | damage_only | 8 | 16 | 5051.24 | 2644.96 | 303.80 |
| S06/0 | straight/original | dense | neither | 8 | 17 | 5659.61 | 2074.39 | 266.00 |
| S06/0 | straight/original | dense | speed_only | 8 | 16 | 5358.71 | 2357.79 | 283.50 |
| S08/0 | corner/original | fast | control_0 | 8 | 8 | 7561.01 | 438.99 | 0.00 |
| S08/0 | corner/original | fast | full | 8 | 8 | 7558.68 | 441.32 | 0.00 |
| S08/0 | corner/original | slow_floor | control_0 | 8 | 8 | 7430.22 | 569.78 | 0.00 |
| S08/0 | corner/original | slow_floor | full | 8 | 8 | 7430.22 | 569.78 | 0.00 |
| S08/0 | corner/swapped_D0_D1 | fast | control_0 | 8 | 8 | 7545.52 | 454.48 | 0.00 |
| S08/0 | corner/swapped_D0_D1 | fast | full | 8 | 8 | 7544.19 | 455.81 | 0.00 |
| S08/0 | corner/swapped_D0_D1 | slow_floor | control_0 | 8 | 8 | 7371.40 | 628.60 | 0.00 |
| S08/0 | corner/swapped_D0_D1 | slow_floor | full | 8 | 8 | 7371.40 | 628.60 | 0.00 |
| S08/0 | straight/original | fast | control_0 | 8 | 8 | 7583.67 | 416.33 | 0.00 |
| S08/0 | straight/original | fast | full | 8 | 8 | 7583.67 | 416.33 | 0.00 |
| S08/0 | straight/original | slow_floor | control_0 | 8 | 8 | 7472.89 | 527.11 | 0.00 |
| S08/0 | straight/original | slow_floor | full | 8 | 8 | 7472.89 | 527.11 | 0.00 |
| S08/0 | straight/swapped_D0_D1 | fast | control_0 | 8 | 8 | 7582.37 | 417.63 | 0.00 |
| S08/0 | straight/swapped_D0_D1 | fast | full | 8 | 8 | 7601.21 | 398.79 | 0.00 |
| S08/0 | straight/swapped_D0_D1 | slow_floor | control_0 | 8 | 8 | 7465.01 | 534.99 | 0.00 |
| S08/0 | straight/swapped_D0_D1 | slow_floor | full | 8 | 8 | 7465.01 | 534.99 | 0.00 |

## Einzelne Tower

Je Zelle: Schaden / Angriffe / Gegnersekunden / aktive Sekunden mit mindestens einem Ziel (Median). Weitere Quellen und Boni vollständig in JSONL.

| Szenario/Fall | Layout/Plätze | Profil | Variante | D0 | D1 |
|---|---|---|---|---|---|
| S01/0 | corner/original | dense | control_0 | 210.57 / 11 / 44.667 / 5.083 | 188.72 / 10 / 140.667 / 9.883 |
| S01/0 | corner/original | dense | damage | 210.11 / 11 / 44.667 / 5.083 | 263.87 / 14 / 75.333 / 6.617 |
| S01/0 | corner/original | dense | support | 185.93 / 10 / 46.467 / 4.833 | 194.38 / 10 / 147.050 / 9.883 |
| S01/0 | corner/original | sparse | control_0 | 600.63 / 32 / 22.333 / 15.733 | 403.95 / 21 / 70.333 / 20.533 |
| S01/0 | corner/original | sparse | damage | 604.11 / 32 / 22.333 / 15.733 | 661.04 / 35 / 37.667 / 17.267 |
| S01/0 | corner/original | sparse | support | 587.19 / 31 / 22.883 / 15.417 | 399.18 / 21 / 73.750 / 20.667 |
| S01/0 | corner/swapped_D0_D1 | dense | control_0 | 262.95 / 14 / 75.333 / 6.617 | 176.07 / 9 / 117.333 / 8.717 |
| S01/0 | corner/swapped_D0_D1 | dense | damage | 263.87 / 14 / 75.333 / 6.617 | 210.11 / 11 / 44.667 / 5.083 |
| S01/0 | corner/swapped_D0_D1 | dense | support | 246.60 / 13 / 79.417 / 6.250 | 174.79 / 9 / 122.367 / 8.717 |
| S01/0 | corner/swapped_D0_D1 | sparse | control_0 | 662.08 / 35 / 37.667 / 17.267 | 376.70 / 20 / 58.667 / 19.367 |
| S01/0 | corner/swapped_D0_D1 | sparse | damage | 661.04 / 35 / 37.667 / 17.267 | 604.11 / 32 / 22.333 / 15.733 |
| S01/0 | corner/swapped_D0_D1 | sparse | support | 641.66 / 34 / 39.600 / 16.833 | 378.96 / 20 / 61.317 / 19.450 |
| S01/0 | straight/original | dense | control_0 | 208.16 / 11 / 44.667 / 5.083 | 173.93 / 9 / 111.667 / 8.433 |
| S01/0 | straight/original | dense | damage | 208.01 / 11 / 44.667 / 5.083 | 207.44 / 11 / 44.667 / 5.083 |
| S01/0 | straight/original | dense | support | 209.41 / 11 / 45.867 / 5.017 | 173.93 / 9 / 116.417 / 8.433 |
| S01/0 | straight/original | sparse | control_0 | 602.40 / 32 / 22.333 / 15.733 | 380.08 / 20 / 55.833 / 19.083 |
| S01/0 | straight/original | sparse | damage | 603.82 / 32 / 22.333 / 15.733 | 602.98 / 32 / 22.333 / 15.733 |
| S01/0 | straight/original | sparse | support | 602.40 / 32 / 22.900 / 15.667 | 380.08 / 20 / 58.833 / 19.350 |
| S01/0 | straight/swapped_D0_D1 | dense | control_0 | 207.47 / 11 / 44.667 / 5.083 | 177.26 / 9 / 111.667 / 8.433 |
| S01/0 | straight/swapped_D0_D1 | dense | damage | 207.44 / 11 / 44.667 / 5.083 | 208.01 / 11 / 44.667 / 5.083 |
| S01/0 | straight/swapped_D0_D1 | dense | support | 190.54 / 10 / 47.250 / 4.500 | 171.12 / 9 / 116.433 / 8.433 |
| S01/0 | straight/swapped_D0_D1 | sparse | control_0 | 606.19 / 32 / 22.333 / 15.733 | 378.34 / 20 / 55.833 / 19.083 |
| S01/0 | straight/swapped_D0_D1 | sparse | damage | 602.98 / 32 / 22.333 / 15.733 | 603.82 / 32 / 22.333 / 15.733 |
| S01/0 | straight/swapped_D0_D1 | sparse | support | 583.84 / 31 / 24.033 / 15.167 | 379.80 / 20 / 58.917 / 19.350 |
| S03/0 | corner/original | boss | control_0 | 622.73 / 8 / 3.833 / 3.833 | 849.94 / 11 / 5.133 / 5.133 |
| S03/0 | corner/original | boss | crafted | 809.55 / 8 / 3.833 / 3.833 | 1104.93 / 11 / 5.133 / 5.133 |
| S03/0 | corner/original | boss | ingredients | 846.29 / 11 / 3.833 / 3.833 | 1073.00 / 14 / 5.133 / 5.133 |
| S03/0 | corner/original | dense | control_0 | 1014.06 / 14 / 71.983 / 6.683 | 1158.14 / 16 / 92.875 / 7.983 |
| S03/0 | corner/original | dense | crafted | 1393.07 / 14 / 69.967 / 6.683 | 1397.75 / 16 / 89.000 / 7.983 |
| S03/0 | corner/original | dense | ingredients | 1342.77 / 18 / 61.867 / 6.533 | 1518.98 / 22 / 75.392 / 7.833 |
| S03/0 | straight/original | boss | control_0 | 617.76 / 8 / 3.650 / 3.650 | 618.64 / 8 / 3.667 / 3.667 |
| S03/0 | straight/original | boss | crafted | 803.08 / 8 / 3.650 / 3.650 | 804.23 / 8 / 3.667 / 3.667 |
| S03/0 | straight/original | boss | ingredients | 776.66 / 10 / 3.650 / 3.650 | 768.00 / 10 / 3.650 / 3.650 |
| S03/0 | straight/original | dense | control_0 | 1046.55 / 14 / 69.933 / 6.500 | 1059.71 / 14 / 66.483 / 6.467 |
| S03/0 | straight/original | dense | crafted | 1390.38 / 14 / 68.767 / 6.500 | 1306.29 / 14 / 63.783 / 6.383 |
| S03/0 | straight/original | dense | ingredients | 1346.86 / 18 / 65.817 / 6.500 | 1323.21 / 18 / 58.233 / 6.350 |
| S04/0 | straight/original | armor0 | control_0 | 2030.96 / 11 / 50.167 / 10.600 | 2176.45 / 11 / 48.933 / 10.617 |
| S04/0 | straight/original | armor0 | crafted | 2251.00 / 11 / 49.592 / 10.600 | 2489.35 / 11 / 47.217 / 10.617 |
| S04/0 | straight/original | armor0 | ingredients | 2179.72 / 11 / 52.000 / 10.600 | 2107.54 / 11 / 52.167 / 10.617 |
| S04/0 | straight/original | armor12 | control_0 | 1216.35 / 11 / 52.000 / 10.600 | 1252.48 / 11 / 51.950 / 10.617 |
| S04/0 | straight/original | armor12 | crafted | 1260.47 / 11 / 51.900 / 10.600 | 1501.72 / 11 / 50.733 / 10.617 |
| S04/0 | straight/original | armor12 | ingredients | 1267.28 / 11 / 52.000 / 10.600 | 1266.25 / 11 / 52.167 / 10.617 |
| S04/0 | straight/original | armor2 | control_0 | 1842.14 / 11 / 50.800 / 10.600 | 2000.76 / 11 / 49.550 / 10.617 |
| S04/0 | straight/original | armor2 | crafted | 2026.69 / 11 / 50.150 / 10.600 | 2312.11 / 11 / 48.508 / 10.617 |
| S04/0 | straight/original | armor2 | ingredients | 1946.18 / 11 / 52.000 / 10.600 | 1944.60 / 11 / 52.167 / 10.617 |
| S06/0 | straight/original | boss | both | 901.06 / 9 / 3.650 / 3.650 | 904.64 / 9 / 3.650 / 3.650 |
| S06/0 | straight/original | boss | damage_only | 802.27 / 8 / 3.650 / 3.650 | 808.74 / 8 / 3.650 / 3.650 |
| S06/0 | straight/original | boss | neither | 617.13 / 8 / 3.650 / 3.650 | 622.11 / 8 / 3.650 / 3.650 |
| S06/0 | straight/original | boss | speed_only | 693.12 / 9 / 3.650 / 3.650 | 695.88 / 9 / 3.650 / 3.650 |
| S06/0 | straight/original | dense | both | 1463.63 / 16 / 67.500 / 6.500 | 1573.42 / 16 / 61.233 / 6.350 |
| S06/0 | straight/original | dense | damage_only | 1403.91 / 14 / 68.817 / 6.500 | 1242.41 / 14 / 63.517 / 6.367 |
| S06/0 | straight/original | dense | neither | 1063.97 / 14 / 69.950 / 6.500 | 1005.14 / 14 / 66.183 / 6.433 |
| S06/0 | straight/original | dense | speed_only | 1203.12 / 16 / 69.000 / 6.500 | 1156.90 / 16 / 64.433 / 6.367 |
| S08/0 | corner/original | fast | control_0 | 244.54 / 13 / 11.200 / 6.300 | 195.08 / 10 / 35.200 / 9.300 |
| S08/0 | corner/original | fast | full | 245.05 / 13 / 11.550 / 6.100 | 195.08 / 10 / 36.933 / 9.367 |
| S08/0 | corner/original | slow_floor | control_0 | 305.09 / 16 / 22.400 / 7.700 | 267.52 / 14 / 70.400 / 13.700 |
| S08/0 | corner/original | slow_floor | full | 305.09 / 16 / 22.400 / 7.700 | 267.52 / 14 / 70.400 / 13.700 |
| S08/0 | corner/swapped_D0_D1 | fast | control_0 | 285.96 / 15 / 18.800 / 7.250 | 171.26 / 9 / 29.333 / 8.567 |
| S08/0 | corner/swapped_D0_D1 | fast | full | 284.11 / 15 / 19.733 / 7.067 | 168.75 / 9 / 30.633 / 8.700 |
| S08/0 | corner/swapped_D0_D1 | slow_floor | control_0 | 375.41 / 20 / 37.600 / 9.600 | 254.41 / 13 / 58.533 / 12.217 |
| S08/0 | corner/swapped_D0_D1 | slow_floor | full | 375.41 / 20 / 37.600 / 9.600 | 254.41 / 13 / 58.533 / 12.217 |
| S08/0 | straight/original | fast | control_0 | 244.91 / 13 / 11.067 / 6.283 | 171.56 / 9 / 28.000 / 8.400 |
| S08/0 | straight/original | fast | full | 244.91 / 13 / 11.433 / 6.250 | 171.56 / 9 / 29.350 / 8.483 |
| S08/0 | straight/original | slow_floor | control_0 | 303.11 / 16 / 22.267 / 7.683 | 225.14 / 12 / 55.867 / 11.883 |
| S08/0 | straight/original | slow_floor | full | 303.11 / 16 / 22.267 / 7.683 | 225.14 / 12 / 55.867 / 11.883 |
| S08/0 | straight/swapped_D0_D1 | fast | control_0 | 247.62 / 13 / 11.067 / 6.283 | 169.69 / 9 / 27.867 / 8.383 |
| S08/0 | straight/swapped_D0_D1 | fast | full | 223.32 / 12 / 11.800 / 5.883 | 177.35 / 9 / 29.267 / 8.483 |
| S08/0 | straight/swapped_D0_D1 | slow_floor | control_0 | 299.41 / 16 / 22.267 / 7.683 | 236.53 / 12 / 55.733 / 11.867 |
| S08/0 | straight/swapped_D0_D1 | slow_floor | full | 299.41 / 16 / 22.267 / 7.683 | 236.53 / 12 / 55.733 / 11.867 |

## Gepaarte Kontraste

Median [min; max] der Differenzen je identischem Seed. Keine Signifikanzbehauptung.

| Szenario/Fall | Layout/Plätze | Profil | Kontrast | n | Δ Gesamtschaden | Δ D0-Angriffe | Δ D0-Gegnersekunden | Δ D0-aktive Sekunden |
|---|---|---|---|---:|---|---|---|---|
| S01/0 | corner/original | dense | support − control_0 | 8 | -19.139 [-21.826; -9.042] | -1.000 [-1.000; -1.000] | +1.800 [+1.800; +1.800] | -0.250 [-0.250; -0.250] |
| S01/0 | corner/original | sparse | support − control_0 | 8 | -21.024 [-28.506; -13.485] | -1.000 [-1.000; -1.000] | +0.550 [+0.550; +0.550] | -0.317 [-0.317; -0.317] |
| S01/0 | corner/swapped_D0_D1 | dense | support − control_0 | 8 | -20.292 [-23.628; -16.159] | -1.000 [-1.000; -1.000] | +4.083 [+4.083; +4.083] | -0.367 [-0.367; -0.367] |
| S01/0 | corner/swapped_D0_D1 | sparse | support − control_0 | 8 | -21.291 [-30.904; -10.577] | -1.000 [-1.000; -1.000] | +1.933 [+1.933; +1.933] | -0.433 [-0.433; -0.433] |
| S01/0 | straight/original | dense | support − control_0 | 8 | +0.636 [-2.283; +5.600] | +0.000 [+0.000; +0.000] | +1.200 [+1.200; +1.200] | -0.067 [-0.067; -0.067] |
| S01/0 | straight/original | sparse | support − control_0 | 8 | +0.000 [+0.000; +0.000] | +0.000 [+0.000; +0.000] | +0.567 [+0.567; +0.567] | -0.067 [-0.067; -0.067] |
| S01/0 | straight/swapped_D0_D1 | dense | support − control_0 | 8 | -20.801 [-21.783; -17.653] | -1.000 [-1.000; -1.000] | +2.583 [+2.583; +2.583] | -0.583 [-0.583; -0.583] |
| S01/0 | straight/swapped_D0_D1 | sparse | support − control_0 | 8 | -19.753 [-24.370; -8.981] | -1.000 [-1.000; -1.000] | +1.700 [+1.700; +1.700] | -0.567 [-0.567; -0.567] |
| S03/0 | corner/original | boss | crafted − control_0 | 8 | +441.638 [+432.981; +447.118] | +0.000 [+0.000; +0.000] | +0.000 [+0.000; +0.000] | +0.000 [+0.000; +0.000] |
| S03/0 | corner/original | boss | crafted − ingredients | 8 | -1139.882 [-1196.181; -1100.203] | -3.000 [-3.000; -3.000] | +0.000 [+0.000; +0.000] | +0.000 [+0.000; +0.000] |
| S03/0 | corner/original | dense | crafted − control_0 | 8 | +613.049 [+604.549; +709.368] | +0.000 [+0.000; +0.000] | -2.017 [-2.017; -1.633] | +0.000 [+0.000; +0.000] |
| S03/0 | corner/original | dense | crafted − ingredients | 8 | -1675.475 [-1742.660; -1492.829] | -4.000 [-5.000; -4.000] | +8.100 [+6.783; +8.983] | +0.150 [+0.133; +0.150] |
| S03/0 | straight/original | boss | crafted − control_0 | 8 | +371.316 [+366.308; +377.455] | +0.000 [+0.000; +0.000] | +0.000 [+0.000; +0.000] | +0.000 [+0.000; +0.000] |
| S03/0 | straight/original | boss | crafted − ingredients | 8 | -854.314 [-975.670; -818.065] | -2.000 [-2.000; -2.000] | +0.000 [+0.000; +0.000] | +0.000 [+0.000; +0.000] |
| S03/0 | straight/original | dense | crafted − control_0 | 8 | +602.221 [+585.020; +628.075] | +0.000 [+0.000; +0.000] | -1.167 [-1.167; -1.167] | +0.000 [+0.000; +0.000] |
| S03/0 | straight/original | dense | crafted − ingredients | 8 | -1334.207 [-1499.608; -1205.607] | -4.000 [-4.000; -4.000] | +2.950 [+2.633; +3.300] | +0.000 [+0.000; +0.000] |
| S04/0 | straight/original | armor0 | crafted − control_0 | 8 | +1516.663 [+1199.557; +1707.575] | +0.000 [+0.000; +0.000] | -0.900 [-1.417; -0.350] | +0.000 [+0.000; +0.000] |
| S04/0 | straight/original | armor0 | crafted − ingredients | 8 | +4598.457 [+4338.074; +4888.778] | +0.000 [+0.000; +0.000] | -2.408 [-3.267; -1.850] | +0.000 [+0.000; +0.000] |
| S04/0 | straight/original | armor12 | crafted − control_0 | 8 | +666.972 [+433.270; +826.470] | +0.000 [+0.000; +0.000] | -0.100 [-0.850; +0.000] | +0.000 [+0.000; +0.000] |
| S04/0 | straight/original | armor12 | crafted − ingredients | 8 | +2523.984 [+2294.151; +2755.692] | +0.000 [+0.000; +0.000] | -0.100 [-0.850; +0.000] | +0.000 [+0.000; +0.000] |
| S04/0 | straight/original | armor2 | crafted − control_0 | 8 | +1447.783 [+1294.311; +1662.653] | +0.000 [+0.000; +0.000] | -0.883 [-1.000; -0.350] | +0.000 [+0.000; +0.000] |
| S04/0 | straight/original | armor2 | crafted − ingredients | 8 | +4247.817 [+3981.898; +4543.900] | +0.000 [+0.000; +0.000] | -1.850 [-2.817; -1.817] | +0.000 [+0.000; +0.000] |
| S06/0 | straight/original | boss | both − neither | 8 | +606.323 [+576.853; +625.833] | +1.000 [+1.000; +1.000] | +0.000 [+0.000; +0.000] | +0.000 [+0.000; +0.000] |
| S06/0 | straight/original | boss | speed_only − neither | 8 | +162.613 [+144.602; +182.174] | +1.000 [+1.000; +1.000] | +0.000 [+0.000; +0.000] | +0.000 [+0.000; +0.000] |
| S06/0 | straight/original | boss | damage_only − neither | 8 | +396.150 [+393.664; +403.410] | +0.000 [+0.000; +0.000] | +0.000 [+0.000; +0.000] | +0.000 [+0.000; +0.000] |
| S06/0 | straight/original | dense | both − neither | 8 | +1031.263 [+1000.320; +1041.599] | +2.000 [+2.000; +2.000] | -2.450 [-2.450; -2.383] | +0.000 [+0.000; +0.000] |
| S06/0 | straight/original | dense | speed_only − neither | 8 | +307.566 [+256.490; +330.971] | +2.000 [+2.000; +2.000] | -0.950 [-0.950; -0.283] | +0.000 [+0.000; +0.000] |
| S06/0 | straight/original | dense | damage_only − neither | 8 | +608.373 [+604.076; +626.233] | +0.000 [+0.000; +0.000] | -1.133 [-1.133; -1.133] | +0.000 [+0.000; +0.000] |
| S08/0 | corner/original | fast | full − control_0 | 8 | +0.710 [-4.632; +4.279] | +0.000 [+0.000; +0.000] | +0.350 [+0.350; +0.350] | -0.200 [-0.200; -0.200] |
| S08/0 | corner/original | slow_floor | full − control_0 | 8 | +0.000 [+0.000; +0.000] | +0.000 [+0.000; +0.000] | +0.000 [+0.000; +0.000] | +0.000 [+0.000; +0.000] |
| S08/0 | corner/swapped_D0_D1 | fast | full − control_0 | 8 | -1.070 [-4.093; +6.795] | +0.000 [+0.000; +0.000] | +0.933 [+0.933; +0.933] | -0.183 [-0.183; -0.183] |
| S08/0 | corner/swapped_D0_D1 | slow_floor | full − control_0 | 8 | +0.000 [+0.000; +0.000] | +0.000 [+0.000; +0.000] | +0.000 [+0.000; +0.000] | +0.000 [+0.000; +0.000] |
| S08/0 | straight/original | fast | full − control_0 | 8 | +0.000 [+0.000; +0.000] | +0.000 [+0.000; +0.000] | +0.367 [+0.367; +0.367] | -0.033 [-0.033; -0.033] |
| S08/0 | straight/original | slow_floor | full − control_0 | 8 | +0.000 [+0.000; +0.000] | +0.000 [+0.000; +0.000] | +0.000 [+0.000; +0.000] | +0.000 [+0.000; +0.000] |
| S08/0 | straight/swapped_D0_D1 | fast | full − control_0 | 8 | -17.358 [-24.040; -10.102] | -1.000 [-1.000; -1.000] | +0.733 [+0.733; +0.733] | -0.400 [-0.400; -0.400] |
| S08/0 | straight/swapped_D0_D1 | slow_floor | full − control_0 | 8 | +0.000 [+0.000; +0.000] | +0.000 [+0.000; +0.000] | +0.000 [+0.000; +0.000] | +0.000 [+0.000; +0.000] |

## S06: getrennte Ratenprobe und Wechselwirkung

Ratenprobe: ein unbewegliches Ziel mit 1 Milliarde HP, 30 Sekunden, keine Kills. Separater Spielknoten vor der Welle; danach neu aufgebaut und neu geseedet.
Nominale Empfängerrate: (1 + Tempo) × (1 + Schaden); beide Auren 1,56. Endlicher Team-Schaden muss nicht um 56 % steigen.

| Profil | Variante | n | D0 nomineller Faktor | D0 Probe-Angriffe | D0 Probe-DPS | D1 Probe-DPS |
|---|---|---:|---:|---:|---:|---:|
| boss | both | 8 | 1.560 | 71 | 236.89 | 236.73 |
| boss | damage_only | 8 | 1.300 | 60 | 199.34 | 201.18 |
| boss | neither | 8 | 1.000 | 60 | 153.34 | 154.76 |
| boss | speed_only | 8 | 1.200 | 71 | 182.22 | 182.10 |
| dense | both | 8 | 1.560 | 71 | 236.89 | 236.73 |
| dense | damage_only | 8 | 1.300 | 60 | 199.34 | 201.18 |
| dense | neither | 8 | 1.000 | 60 | 153.34 | 154.76 |
| dense | speed_only | 8 | 1.200 | 71 | 182.22 | 182.10 |

S06 boss, Empfänger: beide − Tempo − Schaden + ohne = +43.534 [+38.130; +49.402], n=8.

S06 boss, Team: beide − Tempo − Schaden + ohne = +43.534 [+38.130; +49.402], n=8.

S06 dense, Empfänger: beide − Tempo − Schaden + ohne = +112.563 [+63.283; +159.517], n=8.

S06 dense, Team: beide − Tempo − Schaden + ohne = +107.483 [+63.283; +166.368], n=8.

Technische Fehler/Zeitlimits: 0; geschrieben 552 von 552 Läufen.
