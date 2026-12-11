# CLAUDE.md

## Проект

Табло (единичен HTML файл `index.html`) и PowerShell скриптове за проследяване и намиране на директни CDN линкове към инсталационни ISO/ZIP файлове на Veeam:
- **Veeam Backup & Replication (VBR)** – KB2680 (`download2.veeam.com/VBR/...`)
- **Veeam Backup for Microsoft 365 (VB365 / VBO)** – KB4106 (`download5.veeam.com/VBO/...`, `download2.veeam.com/VBO/...`)
- **Veeam Agent for Microsoft Windows (VAW)** – KB2683 (проверява се от `scripts/Check-VeeamBuilds.ps1`)

## Организация на файловете

- `index.html` – самостоятелно уеб табло с вградени JSON данни в `<script id="veeam-data" type="application/json">`. Поддържа светла и тъмна тема, търсене и копиране на `curl.exe` команди.
- `scripts/` – PowerShell скриптове за проверка, откриване и изтегляне на билдове.
- `data/` – CSV/TXT файлове с откритите билдове и URL адреси (`VBR-found.csv`, `VB365-found.csv`, `VBO-URLs.txt`).
- `assets/` – статични ресурси (`logo.ico`).
- `docs/` – екранна снимка (`screenshot.png`) за `README.md`.

## Правила за репозиторито

- Публично repo в GitHub (`svetlyobg/claude-artifact-veeam-new-versions`).
- Локалният git имейл трябва да остане GitHub no-reply адресът (`16277491+svetlyobg@users.noreply.github.com`).
- `README.md` е само на български език.
- Не се комитват изтеглени `.iso`/`.zip` файлове, логове (`veeam-check.log`) или локалното състояние (`veeam-builds.json`).
- Не се добавя дървовидна структура в `README.md` без изрично одобрение.
