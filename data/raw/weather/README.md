# DWD weather source archives

These are the original DWD Climate Data Center (CDC) station archives used for the evidence review. They were copied byte-for-byte on 17 December 2026; SHA-256 hashes are included to verify their contents.

| Archive | Contents and coverage | Project use |
|---|---|---|
| [`stundenwerte_N_01691_akt.zip`](stundenwerte_N_01691_akt.zip) | Hourly cloudiness, Göttingen station 01691. Product file: `produkt_n_stunde_20250615_20261216_01691.txt`; timestamps UTC; total cloud cover `V_N` in eighths. | Contains the full project window. The study-window values have `QN_8=1` (formal control only); DWD's `recent` archive has not completed quality control. Treat as provisional. |
| [`stundenwerte_SD_01691_akt.zip`](stundenwerte_SD_01691_akt.zip) | Hourly station sunshine. Product file: `produkt_sd_stunde_20250615_20260615_01691.txt`; timestamps UTC; coverage ends before the project window. | Included to document that station sunshine observations are unavailable for the project dates. Do not use it as study-window sunshine data. |

## Integrity

The archive bytes match the downloaded sources:

- `stundenwerte_N_01691_akt.zip`: SHA-256 `8B31540B7371F504CFFBA93353D6B4FD28D8799610ECA6EE0C7F97AF56489AF5`
- `stundenwerte_SD_01691_akt.zip`: SHA-256 `4424A4B8103F9EBBEDE8C5791D96210EA3DAD21451028A9CA7F0D2CBB95BF338`

## Attribution and reuse

Source: Deutscher Wetterdienst (DWD), Climate Data Center (CDC), hourly station observations of cloudiness and sunshine for Germany. DWD CDC OpenData is provided under [Creative Commons Attribution 4.0 (CC BY 4.0)](https://opendata.dwd.de/climate_environment/CDC/Terms_of_use.pdf). Cite the relevant DWD dataset description when reusing the observations:

- [Hourly station observations of cloudiness for Germany](https://opendata.dwd.de/climate_environment/CDC/observations_germany/climate/hourly/cloudiness/DESCRIPTION_obsgermany_climate_hourly_cloudiness_en.pdf)
- [Hourly station observations of sunshine for Germany](https://opendata.dwd.de/climate_environment/CDC/observations_germany/climate/hourly/sun/DESCRIPTION_obsgermany_climate_hourly_sun_en.pdf)

Keep these source archives unchanged. Extract working copies outside `data/raw/` for analysis.
