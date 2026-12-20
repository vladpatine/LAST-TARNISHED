# Сборка

Откройте `project.godot` в Godot 4.7.2. Для экспорта нужны шаблоны **той же точной версии**, что редактор. Команды запускаются из корня репозитория.

```sh
godot --headless --path . --editor --import
godot --headless --path . --quit-after 120 --fixed-fps 60
```

## Windows x86-64

```sh
mkdir -p build/windows
godot --headless --path . --export-debug "Windows PC" "$PWD/build/windows/LAST_TARNISHED.exe"
```

Для запуска перенесите EXE и соседний PCK вместе. Данная команда делает тестовую сборку исходников **0.30.2**, не Windows-версию Preview 0.31.0.

## Android ARM64

Установите JDK и Android SDK по [инструкции Godot](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_android.html), укажите их пути в Editor Settings. Исходный архив содержит только Windows-пресет. Для Android добавьте отдельный debug-пресет с ARM64 и тестовым package ID либо используйте временный пресет CI. Не используйте идентификатор и ключ от оригинальной Preview без подтверждённого процесса подписи.

Тестовый APK подписывается debug-ключом и предназначен только для проверки. Оригинальный APK 0.31.0 нельзя воспроизвести из этой версии исходников. Никогда не удаляйте установленную игру ради смены подписи без резервной копии сохранений.
