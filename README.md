# JMA Weather Maps Archive

Автоматический архив синоптических карт Японского метеорологического агентства (JMA).

## Что это

Репозиторий ежедневно скачивает актуальные карты с сайта JMA и сохраняет их в `maps_archive/` с разбивкой по датам. Запуск выполняется через GitHub Actions, файлы коммитятся обратно в репозиторий автоматически.

## Что скачивается

### PNG-карты (через `list.json`)

| Карта | Код | Описание |
|---|---|---|
| ASAS | `JCIasas` | Приземная карта Азиатско-Тихоокеанского региона |
| SPAS | `JCIspas` | Приземная карта Японии и окрестностей |

Эти карты доступны через `https://www.jma.go.jp/bosai/weather_map/data/list.json` и скачиваются в формате `{время_генерации}_0_Z__C_010000_{время_действия}_MET_CHT_{код}_JCP{размер}_JRcolor_Tjmahp_image.png`.

### PDF-карты (карты верхних слоёв)

| Карта | Код | Описание |
|---|---|---|
| AUAS85 | `auas85` | Азия, 850 hPa |
| AUAS50 | `auas50` | Азия, 500 hPa |
| AUAS70 | `auas70` | Азия, 700 hPa |
| FEAS50 | `feas50` | Азия, приземная + 850 + 500 hPa |
| AXFE578 | `auxfe5078` | Дальний Восток, 850/700/500 hPa |
| AUXT85/20 | `auxft8520` | Западная Пацифика, 850/200 hPa |
| FXAS504 | `fixas504` | Азия, 500 hPa, прогноз 48 ч |
| FXAS507 | `fixas507` | Азия, 500 hPa, прогноз 72 ч |
| FXAS787 | `fixas787` | Азия, 850/700 hPa, прогноз 72 ч |
| AUPQ35 | `aupq35` | Азия, 500/300 hPa |

## Структура репозитория
```
.
├── .github/
│   └── workflows/
│       └── download-jma.yml   # GitHub Actions workflow
├── download_jma.R             # R-скрипт загрузки
├── maps_archive/              # Архив карт по датам
│   └── YYYY-MM-DD/
│       ├── *.png
│       ├── *.pdf
│       └── download_log.txt
└── README.md
```


## Как это работает

1. GitHub Actions запускается по расписанию (`cron: '0 2 * * *'`, UTC 02:00).
2. Устанавливается R и пакеты `httr`, `jsonlite`, `stringr`.
3. Запускается `download_jma.R`:
   - получает список актуальных PNG-файлов из `list.json`;
   - скачивает ASAS и SPAS;
   - пытается скачать PDF-карты верхних слоёв по шаблону имён;
   - сохраняет всё в `maps_archive/YYYY-MM-DD/`.
4. Workflow коммитит новые файлы и пушит их обратно в репозиторий.

## Ручной запуск

Вкладка **Actions** → **Download JMA Charts** → **Run workflow**.

## Ограничения

- `list.json` содержит только ASAS и SPAS. Карты верхних слоёв (850/500/300 hPa и т.д.) в нём отсутствуют.
- PDF-карты верхних слоёв скачиваются по шаблону `{YYYYMMDD}_{код}_{00|12}.pdf`; часть из них может быть недоступна в момент запуска.
- Карта 100 hPa в официальном списке JMA отсутствует; ближайшая — 200 hPa (`AUXT8520`, PDF).
- GitHub Actions может задерживать запуск по расписанию на несколько минут.

## Источники

- [JMA Weather Maps](https://www.jma.go.jp/bosai/weather_map/)
- [JMA Numerical Forecast Maps](https://www.jma.go.jp/bosai/numericmap/)
- [Спецификация имён файлов JMA](https://www.jma.go.jp/jma/jma-eng/jma-center/rsmc-hp-pub-eg/Besttracks/e_format_bst.html) (формат `Z__C_RJTD_...`)

  ![Пример ASAS](maps_archive/2026-12-24/20261224023530_0_Z__C_010000_20261224000000_MET_CHT_JCIasas_JCP600x512_JRcolor_Tjmahp_image.png)
