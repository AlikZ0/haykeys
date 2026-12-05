# Улучшение 01: удаление с ускорением в Armenian Keyboard

15 ноября 2026 года · HayKeys 1.3.2, сборка 8 · основа: проект HayKeys 1.3.1 из последнего доступного архива.

При длительном удержании Backspace можно быстрее стереть длинный фрагмент. В 1.3.1 после паузы 0,4 секунды использовался постоянный интервал 75 мс. В 1.3.2 первые 16 повторов сохраняют этот темп, затем интервал сокращается до 40 мс. Ускорение начинается примерно через 1,5 секунды; при загрузке интерфейса оно может наступить позже. Короткое нажатие по-прежнему вызывает одно удаление.

| Этап | Поведение |
| --- | --- |
| Касание | Одно немедленное удаление |
| Первые 0,4 секунды | Пауза до начала повтора |
| Первые 16 повторов | Интервал 75 мс, заданный темп около 13 удалений в секунду |
| Дальнейшее удержание | Интервал 40 мс, заданный темп до 25 удалений в секунду |
| Отпускание или отмена | Таймер и состояние удержания сбрасываются |

Числа в таблице описывают настройки, а не измеренную скорость на iPhone. По расчёту расписания, 100 последовательных удалений занимают 4,845 секунды вместо 7,750. Это расчёт для незагруженного обработчика, а не результат испытания устройства. Общую скорость набора эта правка не измеряет.

Слова автоматически не удаляются: обработчик вызывает стандартный deleteBackward(). Если в поле выделен фрагмент, его удаление остаётся поведением самого поля ввода.

## Что изменено

- Core/KeyboardState.swift: добавлено состояние удержания с двумя интервалами и уникальным номером каждого нажатия. Поздний обработчик отменённого нажатия не может продолжить новое удержание.
- Keyboard/KeyboardViewController.swift: одноразовый таймер включён в RunLoop.main в режиме common. Повтор отменяется при отпускании, уходе пальца с клавиши, скрытии клавиатуры, повороте экрана и деактивации приложения. Перед повтором проверяется, что поле ввода не сменилось.
- Tests/main.swift: добавлены проверки отмены, старых обработчиков, сброса ускорения при новом нажатии и расчётного времени удаления.
- HayKeys.xcodeproj/project.pbxproj: версия 1.3.2, сборка 8. Идентификаторы приложения и расширения сохранены.

Новый файл Swift подключать к Xcode-проекту не требуется. Полный доступ для этого улучшения не нужен.

## Код

Состояние повторения в Core/KeyboardState.swift:

```swift
/// One hold owns one session; a callback from an old hold must never delete text.
/// The repeat count avoids reading a device uptime API just to change cadence.
struct BackspaceRepeatState {
    static let initialDelay: TimeInterval = 0.4
    static let normalInterval: TimeInterval = 0.075
    static let acceleratedInterval: TimeInterval = 0.04
    static let repeatsBeforeAcceleration = 16

    private var generation: UInt64 = 0
    private var activeSession: UInt64?
    private var completedRepeats = 0

    mutating func begin() -> UInt64 {
        generation &+= 1
        activeSession = generation
        completedRepeats = 0
        return generation
    }

    func isActive(session: UInt64) -> Bool { activeSession == session }

    mutating func delayAfterRepeat(session: UInt64) -> TimeInterval? {
        guard isActive(session: session) else { return nil }
        completedRepeats = min(completedRepeats + 1, Self.repeatsBeforeAcceleration)
        return completedRepeats < Self.repeatsBeforeAcceleration
            ? Self.normalInterval : Self.acceleratedInterval
    }

    mutating func cancel() {
        activeSession = nil
        completedRepeats = 0
    }
}
```

Обработчики в Keyboard/KeyboardViewController.swift. Свойства deleteRepeat и deleteDocumentIdentifier, обработчик деактивации и остановка при повороте уже подключены в полном проекте и в патче:

```swift
    @objc private func startDeleting() {
        stopDeleting()
        let session = deleteRepeat.begin()
        deleteDocumentIdentifier = textDocumentProxy.documentIdentifier
        deleteOneCharacter()
        scheduleDeletion(after: BackspaceRepeatState.initialDelay, session: session)
    }

    private func scheduleDeletion(after delay: TimeInterval, session: UInt64) {
        guard deleteRepeat.isActive(session: session) else { return }
        let timer = Timer(timeInterval: delay, repeats: false) { [weak self] _ in
            guard let self, self.deleteRepeat.isActive(session: session) else { return }
            guard self.isViewLoaded, self.view.window != nil,
                  self.textDocumentProxy.documentIdentifier == self.deleteDocumentIdentifier else {
                self.stopDeleting()
                return
            }
            self.deleteOneCharacter()
            if let nextDelay = self.deleteRepeat.delayAfterRepeat(session: session) {
                self.scheduleDeletion(after: nextDelay, session: session)
            }
        }
        deleteTimer = timer
        RunLoop.main.add(timer, forMode: .common)
    }

    private func deleteOneCharacter() {
        playKeyClick()
        textDocumentProxy.deleteBackward()
    }

    @objc private func stopDeleting() {
        deleteRepeat.cancel()
        deleteTimer?.invalidate()
        deleteTimer = nil
        deleteDocumentIdentifier = nil
    }

    @objc private func extensionHostWillResignActive(_ notification: Notification) {
        stopDeleting()
    }
```

## Как обновить без Mac

1. Распакуй HayKeys_iPhone_Keyboard.zip. Внутри находится папка HayKeys с обновлённым проектом и файлом HayKeys-1.3.2-code.patch.
2. Обнови исходники своего GitHub-репозитория. Если в репозитории есть более свежие изменения, сначала проверь патч командами ниже. Свой Config/Personal.xcconfig и существующие Bundle ID оставь прежними.
3. В GitHub открой Actions → Build HayKeys IPA → Run workflow. Workflow уже включает шаг Check core behavior и сборку обоих targets без подписи. Для этого локальный Mac не нужен.
4. Дождись зелёного статуса обоих шагов. Скачай Artifact HayKeys-unsigned-IPA и распакуй его: нужен HayKeys-unsigned.ipa.
5. На iPhone включи Wi-Fi и VPN, который использует твой SideStore. Установи обновлённый IPA через SideStore с тем же Apple Account. При предложении удалить расширения оставь HayKeysKeyboard.appex.
6. В HayKeys проверь номер 1.3.2. В «Заметках» переключись через глобус на другую клавиатуру и обратно. Подпись обновления и установка на твой iPhone при подготовке архива не выполнялись.

Проверка и применение патча из корня своего существующего репозитория. После распаковки укажи фактический путь к файлу вместо PATCH_FILE:

```bash
git apply --check PATCH_FILE
git apply PATCH_FILE
git diff --check
```

Если проверка патча сообщает о несовпадении строк, не применяй его принудительно: текущий репозиторий отличается от основы 1.3.1. Используй изменённые функции из полного проекта для переноса правки.

## Критерии готовности

- GitHub Actions успешно выполняет Check core behavior и Build unsigned iPhone IPA; приложение показывает 1.3.2.
- Десять коротких нажатий без выделения удаляют ровно десять обычных символов.
- Длительное удержание заметно ускоряется после первой части удержания. Ускорение при новом нажатии начинается заново.
- После отпускания или ухода пальца с клавиши текст не меняется сам по себе в течение двух секунд. Повторить десять раз, включая отпускание около момента ускорения.
- После поворота, скрытия клавиатуры, ухода из приложения или смены поля старое удержание не продолжает удаление. Новое нажатие работает.
- На строке из 100 цифр целевой результат — удаление не дольше шести секунд в обычных условиях. Это цель проверки, не гарантия: если она не достигнута, запиши фактическое время и приложение, где проверял.
- Буквы, Shift/Caps Lock, цифры, обе темы, звук и перемещение курсора удержанием пробела работают после проверки удаления.

## Проверка на физическом iPhone

Начни в отдельной тестовой заметке, без выделенного текста. Курсор поставь в конец строки. Включи запись экрана, если будешь сравнивать время.

| Сценарий | Действие | Ожидаемый результат |
| --- | --- | --- |
| Короткое нажатие | Введи 1234567890, нажми Backspace один раз и подожди 2 секунды | Остаётся 123456789; новых удалений нет |
| Быстрые нажатия | Вставь 30 цифр, сделай 10 отдельных коротких нажатий | Остаётся 20 цифр; отложенное удаление не начинается |
| Ускорение | Вставь 100 цифр из строки ниже и непрерывно удерживай Backspace | После первого этапа удаление идёт быстрее; измерь время до пустой строки |
| Остановка | На длинной строке удерживай 2 секунды, отпусти и подожди ещё 2 секунды | После отпускания оставшийся текст не меняется |
| Уход с клавиши | Удерживай Backspace, сдвинь палец за его границу, затем отпусти | Повтор прекращается и сам не возобновляется |
| Новое удержание | Ускорь удаление, отпусти, затем снова зажми Backspace | Новое удержание начинается с паузы и обычной скорости |
| Поворот | Во время удержания поверни iPhone | Старый повтор прекращается; после отпускания клавиша снова работает |
| Деактивация | Во время удержания вторым пальцем открой переключатель приложений; затем вернись | Самопроизвольного удаления после возврата нет |
| Смена поля | На форме с двумя обычными текстовыми полями удерживай удаление в первом, вторым пальцем перейди во второе | Старое удержание не удаляет текст во втором поле |
| Армянский и эмодзи | Введи բարև🙂; удаляй короткими нажатиями | Удаление соответствует обычному поведению поля; оставшиеся символы не повреждаются |
| Регрессии | Повтори короткое и длинное нажатие в светлой/тёмной теме, затем проверь Shift, цифры и пробел | Нет пропусков, зависшего повтора и изменений оформления |

Строка из 100 цифр:

```text
1234567890123456789012345678901234567890123456789012345678901234567890123456789012345678901234567890
```

Для сравнения с 1.3.1 используй ту же строку, приложение и положение курсора. Сделай три попытки на каждой версии, сравни среднее время. Если старая версия уже заменена, фиксируй только результат новой версии и не делай вывод об измеренном ускорении.

## Что проверено при подготовке

- Все 10 файлов Swift разобраны синтаксическим парсером без ошибок. Это не проверка типов Apple Swift-компилятором.
- Xcode-проект разобран; существующие ссылки на исходники сохранены, обе конфигурации имеют версию 1.3.2.
- Проверены plist, манифест конфиденциальности и синтаксис shell-скриптов сборки.
- Проверены структура архива, применимость патча к исходной 1.3.1 и совпадение патча с новыми исходниками.
- В этой среде нет Xcode и iPhone. Swift-проверки в Tests/main.swift, сборка IPA и ручные сценарии на устройстве ещё не выполнены. Следующий проверяемый шаг — зелёный GitHub Actions, затем сценарии выше.

## Документация

Проверена 15 ноября 2026 года:

- Apple: удаление текста из Custom Keyboard — https://developer.apple.com/documentation/uikit/handling-text-interactions-in-custom-keyboards
- Apple: режим common — https://developer.apple.com/documentation/foundation/runloop/mode/common
- Apple: таймеры и их ограничения по времени — https://developer.apple.com/library/archive/documentation/Cocoa/Conceptual/Multithreading/RunLoopManagement/RunLoopManagement.html
- Apple: деактивация приложения-хоста — https://developer.apple.com/documentation/foundation/nsnotification/name-swift.struct/nsextensionhostwillresignactive
- SideStore: требования и подготовка — https://docs.sidestore.io/docs/installation/prerequisites
- SideStore: настройка на iPhone — https://docs.sidestore.io/docs/installation/install
