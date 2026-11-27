# Учебная практика ПМ.07 — Вариант 19 (Агентство недвижимости)

Автоматизация обслуживания базы данных и контроль журнала транзакций по маршруту **SQL Server Express · Windows**.

## Среда выполнения
* **ОС:** Windows Server 2019 Standard Evaluation
* **СУБД:** Microsoft SQL Server 2022 Express (экземпляр `.\SQLEXPRESS`)
* **Клиенты:** `sqlcmd` (ODBC 17), SQL Server Management Studio (SSMS)
* **Планировщик:** Планировщик заданий Windows (Task Scheduler), задача `PM07_V19`
* **Базы данных:** `pm07_v19` (исходная), `pm07_v19_restore` (проверочная)
* **Предметные таблицы:** `objects`, `agents`, `deals` (служебная таблица проверки прав — `access_probe`)

## Состав файлов
* `input.sql` — исходная схема и учебные данные варианта 19.
* `rights.sql` — скрипт создания баз `pm07_v19` / `pm07_v19_restore`, логинов и пользователей с разграничением прав (`admin`, `app_user`, `readonly`); реальные пароли заменены заглушками.
* `config.example.ps1` — открытый пример файла конфигурации (без секретов).
* `run.ps1` — итоговый PowerShell-скрипт операции варианта 19 (измерение журнала транзакций через `sys.databases` и `DBCC SQLPERF(LOGSPACE)`, выполнение `CHECKPOINT` для модели `SIMPLE` или `BACKUP LOG` для `FULL`/`BULK_LOGGED` без физического `SHRINK`) с индивидуальным дополнением: замером длительности выполнения операции (`elapsed_ms`).
* `PM07_V19.xml` — экспорт настроенной задачи Планировщика заданий Windows.

## Подготовка конфигурации
1. Скопируйте файлы проекта в рабочий каталог `C:\Practice07`.
2. Выдайте службе `NT Service\MSSQL$SQLEXPRESS` права на каталоги `C:\Practice07\backups` и `C:\Practice07\restore-data`.
3. Создайте рабочий файл конфигурации на основе примера:
   ```powershell
   Copy-Item -LiteralPath C:\Practice07\config.example.ps1 -Destination C:\Practice07\config.ps1
   ```
4. При необходимости актуализируйте пути и параметры экземпляра в `C:\Practice07\config.ps1` (используется Windows-аутентификация `-E`, парольный файл не требуется).

## Ручной запуск
```powershell
powershell.exe -NoProfile -File C:\Practice07\run.ps1
```

## Расписание и расположение журнала
* **Периодичность:** ежедневно в `03:00` (задача `PM07_V19`, период минимальной нагрузки на СУБД).
* **Журнал выполнения:** `C:\Practice07\logs\run.log`.
* **Отчёт операции:** `C:\Practice07\out\transaction-log.txt`.

## Ожидаемый результат
* Код завершения скрипта — `0`.
* В `C:\Practice07\out\transaction-log.txt` сохраняются `recovery_model_desc`, `log_reuse_wait_desc` и показатели `DBCC SQLPERF(LOGSPACE)` до и после допустимого действия (`CHECKPOINT` в режиме `SIMPLE` или создание `.trn`-копии журнала в `C:\Practice07\backups\` в режиме `FULL`/`BULK_LOGGED`).
* В `C:\Practice07\logs\run.log` фиксируются записи `START db=pm07_v19`, статус завершения операции, метрика длительности `elapsed_ms=...` и `END result=OK`.
* При ошибке (например, указании несуществующей базы в тестовой копии) возвращается ненулевой код `1` и записывается строка `[ERROR]`.