# Нови версии на Veeam

![License](https://img.shields.io/github/license/svetlyobg/claude-artifact-veeam-new-versions)
![GitHub repo size](https://img.shields.io/github/repo-size/svetlyobg/claude-artifact-veeam-new-versions)
![GitHub top language](https://img.shields.io/github/languages/top/svetlyobg/claude-artifact-veeam-new-versions)
![GitHub language count](https://img.shields.io/github/languages/count/svetlyobg/claude-artifact-veeam-new-versions)
![GitHub pull requests](https://img.shields.io/github/issues-pr/svetlyobg/claude-artifact-veeam-new-versions)
![GitHub issues](https://img.shields.io/github/issues/svetlyobg/claude-artifact-veeam-new-versions)
![Twitter Follow](https://img.shields.io/twitter/follow/svkosev?style=social)
[![LinkedIn](https://img.shields.io/badge/LinkedIn-0A66C2)](https://www.linkedin.com/in/svetlozar-kosev-m-sc-it-278058144/)

![Нови версии на Veeam](docs/screenshot.png)

Уеб табло и набор от PowerShell скриптове за проследяване на нови версии и намиране на директни CDN линкове за изтегляне на **Veeam Backup & Replication (KB2680)**, **Veeam Backup for Microsoft 365 (KB4106)** и **Veeam Agent for Microsoft Windows (KB2683)** без вход в портала на Veeam.

## Възможности

- **Уеб табло (`index.html`)** – самостоятелен HTML файл без външни зависимости (освен Google Fonts), който показва:
  - карти с последните версии на VBR, VB365 и VAW, размер на файла, директен CDN линк и бутони за копиране на `curl.exe` команда или URL;
  - пълна таблица с всички известни билдове, превключване между **VBR**, **VB365 / VBO** и **VAW** и мигновено търсене по версия или билд;
  - автоматична поддръжка на светла и тъмна тема според настройките на системата.
- **Автоматична проверка за нови билдове (`scripts/Check-VeeamBuilds.ps1`)** – проверява KB страниците на Veeam (`kb2680`, `kb4106`, `kb2683`), потвърждава дали директният CDN линк отговаря с HTTP 200, записва лог, показва Windows известие и по избор изтегля новите версии чрез BITS.
- **Откриване на исторически и текущи билдове (`scripts/Find-VBRBuilds.ps1`, `scripts/Find-VB365Builds.ps1`, `scripts/Find-VAWBuilds.ps1`)** – обхожда известните билдове от KB списъците и тества шаблоните за имена на файлове в CDN на Veeam, като записва валидните линкове и размери в CSV файлове (`data/VBR-found.csv`, `data/VB365-found.csv`, `data/VAW-found.csv`).
- **Изтегляне на VBR ISO, VB365 ISO и VAW ZIP файлове (`scripts/Download-VBR.ps1`, `scripts/Download-VB365.ps1`, `scripts/Download-VAW.ps1`)** – проверява наличността или изтегля списък с билдове с `curl.exe` (с поддръжка за продължаване на прекъснато изтегляне) и изчислява SHA-256 хеш.

## Структура

```text
claude-artifact-veeam-new-versions/
├── assets/
│   └── logo.ico
├── data/
│   ├── VAW-found.csv
│   ├── VB365-found.csv
│   ├── VBO-URLs.txt
│   └── VBR-found.csv
├── docs/
│   └── screenshot.png
├── scripts/
│   ├── Check-VeeamBuilds.ps1
│   ├── Download-VAW.ps1
│   ├── Download-VB365.ps1
│   ├── Download-VBR.ps1
│   ├── Find-VAWBuilds.ps1
│   ├── Find-VB365Builds.ps1
│   └── Find-VBRBuilds.ps1
├── .gitignore
├── CLAUDE.md
├── index.html
├── LICENSE
└── README.md
```

## Изисквания

- **За уеб таблото (`index.html`):** всеки модерен браузър.
- **За PowerShell скриптовете (`scripts/`):**
  - Windows PowerShell 5.1 или PowerShell 7+ под Windows;
  - достъп до интернет (`www.veeam.com`, `download2.veeam.com`, `download5.veeam.com`);
  - `curl.exe` (вграден в Windows 10/11) – използва се при изтегляне от `Download-VBR.ps1`, `Download-VB365.ps1`, `Download-VAW.ps1`, `Find-VB365Builds.ps1`, `Find-VBRBuilds.ps1` и `Find-VAWBuilds.ps1`;
  - модул `BitsTransfer` (`Start-BitsTransfer`) – използва се при `Check-VeeamBuilds.ps1 -Download`.

## Употреба

### Уеб табло

Отворете `index.html` директно в браузър. Копирайте готовата `curl.exe` команда за желания билд и я изпълнете в PowerShell или CMD:

```powershell
curl.exe -L -C - --fail -o "VeeamBackup&Replication_13.2.0.193_20261126.iso" "https://download2.veeam.com/VBR/v13/VeeamBackup&Replication_13.2.0.193_20261126.iso"
```

Флагът `-C -` позволява продължаване на прекъснато изтегляне, което е особено полезно за големи ISO файлове (15–20 GB).

### Проверка за нови билдове

```powershell
# Проверка, запис в лог и известие при нов билд
.\scripts\Check-VeeamBuilds.ps1

# Проверка + автоматично изтегляне на новите билдове
.\scripts\Check-VeeamBuilds.ps1 -Download
```

> При първото стартиране скриптът само записва текущите версии в `veeam-builds.json` като базова линия (без известие и без изтегляне).

### Изтегляне или проверка на VBR ISO файлове

```powershell
# Проверка на наличност и размери без изтегляне
.\scripts\Download-VBR.ps1 -CheckOnly

# Изтегляне в избрана папка
.\scripts\Download-VBR.ps1 -Dir "D:\ISO\Veeam"
```

### Изтегляне или проверка на VB365 v8 ISO файлове

```powershell
# Проверка на наличност и размери без изтегляне
.\scripts\Download-VB365.ps1 -CheckOnly

# Изтегляне в избрана папка
.\scripts\Download-VB365.ps1 -Dir "D:\ISO\Veeam"
```

### Изтегляне или проверка на VAW v6/v13 ZIP файлове

```powershell
# Проверка на наличност и размери без изтегляне
.\scripts\Download-VAW.ps1 -CheckOnly

# Изтегляне в избрана папка
.\scripts\Download-VAW.ps1 -Dir "D:\ISO\Veeam"
```

### Търсене на налични билдове в CDN

```powershell
# VBR – проверка на v12 и v13 (по подразбиране)
.\scripts\Find-VBRBuilds.ps1

# VBR – проверка от v10 нагоре с по-широк времеви прозорец
.\scripts\Find-VBRBuilds.ps1 -MinMajor 10 -DaysBefore 60

# VB365 – проверка на всички известни билдове (v1..v8)
.\scripts\Find-VB365Builds.ps1

# VB365 – само v7 и v8 с автоматично изтегляне на намерените
.\scripts\Find-VB365Builds.ps1 -MinMajor 7 -Download

# VAW – проверка на всички известни билдове (v1..v13)
.\scripts\Find-VAWBuilds.ps1

# VAW – само v6 и v13 с автоматично изтегляне на намерените
.\scripts\Find-VAWBuilds.ps1 -MinMajor 6 -Download
```

## Параметри на скриптовете

### `scripts/Check-VeeamBuilds.ps1`

| Параметър | Тип | По подразбиране | Описание |
| --- | --- | --- | --- |
| `-Download` | `switch` | `$false` | Изтегля намерените нови билдове чрез `Start-BitsTransfer`. |
| `-Dir` | `string` | `$env:USERPROFILE\Downloads\Veeam` | Папка за състояние (`veeam-builds.json`), лог (`veeam-check.log`) и изтеглени файлове. |

### `scripts/Download-VBR.ps1`

| Параметър | Тип | По подразбиране | Описание |
| --- | --- | --- | --- |
| `-Dir` | `string` | `$env:USERPROFILE\Downloads\Veeam` | Папка за изтегляне на ISO файловете. |
| `-CheckOnly` | `switch` | `$false` | Само проверява HTTP HEAD и показва размера и URL адреса без изтегляне. |

### `scripts/Download-VB365.ps1`

| Параметър | Тип | По подразбиране | Описание |
| --- | --- | --- | --- |
| `-Dir` | `string` | `$env:USERPROFILE\Downloads\Veeam` | Папка за изтегляне на ISO файловете. |
| `-CheckOnly` | `switch` | `$false` | Само проверява HTTP HEAD и показва размера и URL адреса без изтегляне. |

### `scripts/Download-VAW.ps1`

| Параметър | Тип | По подразбиране | Описание |
| --- | --- | --- | --- |
| `-Dir` | `string` | `$env:USERPROFILE\Downloads\Veeam` | Папка за изтегляне на ZIP файловете. |
| `-CheckOnly` | `switch` | `$false` | Само проверява HTTP HEAD и показва размера и URL адреса без изтегляне. |

### `scripts/Find-VB365Builds.ps1`

| Параметър | Тип | По подразбиране | Описание |
| --- | --- | --- | --- |
| `-Dir` | `string` | `$env:USERPROFILE\Downloads\Veeam` | Папка за изходния файл `VB365-found.csv` и евентуалните изтегляния. |
| `-MinMajor` | `int` | `1` | Минимална основна версия за проверка (напр. `7` проверява само v7 и v8). |
| `-Download` | `switch` | `$false` | Изтегля намерените файлове с `curl.exe` (с продължаване при прекъсване). |

### `scripts/Find-VBRBuilds.ps1`

| Параметър | Тип | По подразбиране | Описание |
| --- | --- | --- | --- |
| `-Dir` | `string` | Папката на скрипта (или `$env:USERPROFILE\Downloads\Veeam`) | Папка за изходния файл `VBR-found.csv` и евентуалните изтегляния. |
| `-MinMajor` | `int` | `12` | Минимална основна версия за проверка. |
| `-DaysBefore` | `int` | `30` | Брой дни преди датата на изданието в KB2680 за търсене на ISO датата. |
| `-DaysAfter` | `int` | `3` | Брой дни след датата на изданието в KB2680 за търсене на ISO датата. |
| `-Download` | `switch` | `$false` | Изтегля намерените ISO файлове с `curl.exe`. |

### `scripts/Find-VAWBuilds.ps1`

| Параметър | Тип | По подразбиране | Описание |
| --- | --- | --- | --- |
| `-Dir` | `string` | `$env:USERPROFILE\Downloads\Veeam` | Папка за изходния файл `VAW-found.csv` и евентуалните изтегляния. |
| `-MinMajor` | `int` | `1` | Минимална основна версия за проверка (напр. `6` проверява само v6 и v13). |
| `-Download` | `switch` | `$false` | Изтегля намерените файлове с `curl.exe` (с продължаване при прекъсване). |

## Бележки

- Линковете сочат директно към официалния CDN на Veeam (`download2.veeam.com` и `download5.veeam.com`).
- Имената на VBR ISO файловете съдържат дата на компилация (`yyyyMMdd`), която обикновено е няколко дни преди официалната дата на пускане в KB2680.
- При работа в PowerShell може да се наложи временно разрешаване на изпълнението на скриптове за текущата сесия: `Set-ExecutionPolicy Bypass -Scope Process`.
- След изтегляне на ISO файлове е препоръчително да проверите контролната сума (SHA-256) спрямо официалната KB статия на Veeam.

## Лиценз

Този проект се разпространява под лиценз [MIT](LICENSE).
