# HayKeys

Армянская клавиатура для iPhone: приложение-контейнер и keyboard extension. Swift 5, UIKit (клавиатура), SwiftUI (приложение), iOS 16+, только iPhone, без сторонних зависимостей. Папка называется «Google Chrome extension», но к Chrome проект не относится.

## Карта
- `Core/`: логика без UIKit, компилируется в оба таргета и в тесты
  - `WordSuggestions.swift` (1707 строк): подсказки, автокоррекция, `PersonalVocabulary` и его фоновое хранилище, `MappedTable` (поиск в файлах словарей). Большая часть файла — таблицы слов. Целиком не читать: сначала `grep -n "func \|static let"`, затем нужный диапазон.
  - `KeyboardState.swift` (shift, удаление, двойной пробел), `KeyboardLayout.swift` (ряды, геометрия, `KeyboardFieldPolicy`)
  - `KeyboardSettings.swift` (настройки и переводы `HKText` ru/en/hy/de), `ClipboardHistory.swift` (история и предпросмотр буфера)
- `Keyboard/KeyboardViewController.swift` (1504 строк): весь UI и ввод клавиатуры. `KeyButton.swift`: клавиша.
- `App/ContentView.swift`: инструкция, политика, история буфера (`ClipboardStore`)
- `Tests/main.swift`: тесты ядра, самописный `expect`, без XCTest
- `scripts/`: сборка, загрузка и слияние словарей
- `Config/Personal.xcconfig`: bundle ID и App Group

## Команды
- Python-тесты (работают на Windows): `python -B -X utf8 scripts/test_dictionary_merge.py`
- Тесты ядра (нужен swiftc): `bash scripts/test_core.sh`
- Тесты и сборка для симулятора (macOS): `bash scripts/check_macos.sh`
- Unsigned IPA (macOS): `bash scripts/build_unsigned_ipa.sh artifacts`
- Архив для App Store (macOS): `bash scripts/archive_appstore.sh TEAM_ID HTTPS_PRIVACY_URL`
- CI: `.github/workflows/build-ipa.yml`, запускается на каждый push в `main`

На этой машине (Windows) нет swiftc и Xcode. Swift-код проверяет только CI: не утверждать, что он собирается, без его результата.

## Как устроены словари
В репозитории их нет: `fetch_armenian_dictionary.sh` скачивает источники по закреплённым SHA при сборке. Расширение отображает файлы в память (mmap) и ищет двоичным поиском, поэтому строки должны быть отсортированы по байтам ключа:
- `ArmenianWords.txt`: `слово[⇥ранг]`
- `ArmenianContext.tsv`: `1–3 предыдущих слова⇥следующее слово⇥счётчик`, внутри контекста по убыванию
- `ArmenianFrequency.txt`: слова по убыванию частоты (порядок не алфавитный)

В IPA файлы кладёт `build_unsigned_ipa.sh`, в архив App Store — shell-фаза в `project.pbxproj`. Новый файл добавлять в оба места и в `check_dictionary_files.sh`.

## Правила
- Версия задана в `project.pbxproj` дважды (Debug и Release): `MARKETING_VERSION` и `CURRENT_PROJECT_VERSION`. К релизу добавлять `CHANGES_<версия>_RU.md`.
- Новый файл в `Core/` добавлять в оба таргета `project.pbxproj` и в `scripts/test_core.sh`.
- Логику класть в `Core/` с тестом, а не в `KeyboardViewController`.
- Новые строки интерфейса — через `HKText.t` с переводами en/hy/de.
- Расширение ограничено по памяти: словари не загружать целиком. На главном потоке не ждать словарь и не сохранять личный словарь.

## Не менять без явной просьбы
- Ключи хранения `haykeys.*`: иначе пользователи потеряют настройки и личный словарь
- `HAYKEYS_BUNDLE_ID`, `LICENSE`, `ARMENIAN_DICTIONARY_NOTICE.txt`
- Приватность: обучение и предпросмотр буфера по умолчанию выключены, сети в приложении нет

## Экономия контекста
Не читать `*.patch`, `INSTALL_RU.html`, картинки, `IMPROVEMENT_*`, старые `CHANGES_*` (нужен только последний). `README_RU.md` (54 КБ) — по заголовкам и диапазонам.
