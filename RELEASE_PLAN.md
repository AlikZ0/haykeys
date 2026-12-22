# План релиза HayKeys

## 1. Состав архива
- [x] `project.pbxproj`: копировать `ArmenianFrequency.txt` в расширение
- [x] `archive_appstore.sh`: проверять наличие `ArmenianFrequency.txt`
- [x] `build-ipa.yml`: проверять все словарные файлы, запускаться на `pull_request`

## 2. Скорость и память
- [x] Скрипты словарей: отсортированный формат для двоичного поиска
- [x] `WordSuggestions.swift`: словари через mmap, без загрузки в память
- [x] Пробел не ждёт словарь: до готовности автокоррекция пропускается
- [x] Личный словарь: загрузка, запись и сохранение вне главного потока
- [x] `KeyboardViewController.swift`: меньше работы на каждое нажатие

## 3. Требования App Store и лицензии
- [x] `fetch_armenian_dictionary.sh`: зафиксировать SHA источников
- [x] `ContentView.swift`: экран «Источники и лицензии»
- [x] `App/Info.plist`: `ITSAppUsesNonExemptEncryption = false`

## 4. Чистота и локализация
- [x] Строки интерфейса и VoiceOver через `HKText`
- [x] `README_RU.md`: описание в начале, изменения 1.4.32
- [x] `.gitignore`: `__pycache__/`

## 5. Вручную
- [ ] CI на GitHub зелёный (Swift-код под iOS собирается только там)
- [ ] Носитель языка проверил армянские и немецкие переводы в `KeyboardSettings.swift`
- [ ] Опубликована политика конфиденциальности (URL нужен для архива)
- [x] Подняты версия и номер сборки: 1.4.34 (50), написан `CHANGES_1.4.34_RU.md`
- [ ] Поставлен git-тег
- [ ] Архив собран и проходит Validate в Organizer
- [ ] TestFlight: память клавиатуры, первый ввод, подсказки, автокоррекция, обучение, VoiceOver
- [ ] Заполнен App Store Connect
