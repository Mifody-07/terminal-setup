# Terminal Setup

Оформление Night Owl и Tokyo Night для Windows. Требуется PowerShell 7.5+ (`pwsh`). Для Windows Terminal и Preview поддерживаются пакетные версии из Microsoft Store. Перед установкой открой в них PowerShell 7 хотя бы один раз. Сохрани изменения настроек и закрой редакторы настроек.

1. Скачай Code > Download ZIP. Открой свойства доверенного архива, нажми «Разблокировать», если есть такой пункт, и распакуй.
2. Открой PowerShell 7 в папке с `install.ps1`. Запусти без прав администратора:

```powershell
pwsh -NoProfile -File .\install.ps1
```

3. Перезапусти терминалы. Если шрифт ещё не виден, выйди из Windows и войди снова.
4. В Termora 1.0.17 выбери Night Owl, JetBrains Mono 14, Local shell `pwsh.exe`. В Settings > Sync > Import выбери только `Termora-Highlights-v4.json`. Если правила уже есть в твоём Gist, можно загрузить их через Sync. Сначала проверь направление синхронизации, отключи My hosts и My keys.

Установщик добавляет `colors.ps1` в конец консольного профиля PowerShell текущего пользователя. Новое приглашение заменяет ранее заданное в сеансе. Если используешь Starship или Oh My Posh, проверь совместимость заранее. В Windows Terminal изменяются профили PowerShell Core, добавляется схема, JetBrains Mono 11 pt с высотой ячейки 1.3. JSON переформатируется, комментарии удаляются. Файлы отсутствующих терминалов пропускаются. Приложения и подключения не устанавливаются.

Шрифт регистрируется для текущего пользователя. При наличии собственного JetBrains Mono можно передать `-SkipFonts`. Исходник: [JetBrains Mono v2.304](https://github.com/JetBrains/JetBrainsMono/tree/cd5227bd1f61dff3bbd6c814ceaf7ffd95e947d9), четыре TTF без изменений, лицензия SIL OFL в `fonts/OFL.txt`.

## Откат

```powershell
pwsh -NoProfile -File .\install.ps1 -Undo
```

Повторная установка пропускается до отката. Резервные копии только изменяемых файлов остаются в `%LOCALAPPDATA%\TerminalSetup`. Храни их локально. Если настройки после установки изменились, откат остановится для ручного сравнения с `.bak`. Уже существовавшее оформление остаётся.

Termora управляется отдельно. Для возврата к v3 импортируй `Termora-Highlights-restore-v3.json`, для отключения набора `Termora-Highlights-off-v4.json`. Повторный импорт v4 снова включит набор. Перед импортом сохрани свой экспорт Highlight Sets, если менял их вручную.
