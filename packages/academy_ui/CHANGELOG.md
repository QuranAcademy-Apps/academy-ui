# История версий academy_ui

Правила версий и порядок выпуска: [README](README.md#версии-и-обновление).
Новая запись идёт первой; заголовок — номер версии из `pubspec.yaml`.

## 0.7.1

- На Android и iOS непрозрачное стекло после стабилизации размера кеширует тень, заливку и ободок вместе. Содержимое кнопки остаётся интерактивным.
- Для разработки и CI закреплён Flutter 3.47.9.

## 0.7.0

- Добавлена адаптация окон, страниц, вкладок, плавающих панелей и меню к iPhone Duo и складным Android с учётом системных областей и шарнира.
- При изменении размеров окна меню закрывается и может открыться у новой позиции кнопки.
- Минимальная версия Flutter снижена до 3.47.9.

## Сопутствующее обновление academy_islamic 0.8.4

- Опубликованные расписания загружаются из компактных файлов по городам.
  Исходные JSON сохранены в репозитории. API расчёта и выбора города прежний.

## 0.6.1

- `showAcademyModal` и `showAcademyModalRoute` принимают `placement`.
  `AcademyModalPlacement.center` открывает панель ограниченной ширины по центру
  со свайпом вниз для закрытия. По умолчанию открывается нижняя шторка.
- `AcademyStepper(label: ...)` показывает локализованное значение между
  круглыми кнопками и озвучивает его для обеих кнопок.

## 0.6.0

- `academyChromeContentGap` теперь 32, а не 16: содержимое страницы начинается
  там, где заканчивается затухание под панелью, а не внутри него. Страницы на
  `AcademyPage` сдвигаются вниз на 16; ничего менять не нужно, но стоит
  просмотреть экраны с плотной вёрсткой под панелью.

## 0.5.2

- `AcademyChromeMaterial.glassDensity`: непрозрачность стекла (по умолчанию
  прежние 0.94). При 1 фон под кнопками не размывается.
- Блик стеклянных кнопок растеризуется один раз, а не рисуется заново в каждом
  кадре прокрутки. Менять в приложении ничего не нужно.

## 0.5.1

- `AcademyChromeGroup`: действие с меню (`AcademyChromeAction.menu`) и
  включённое состояние (`selected`).
- `AcademyScrollingTabs`: плавающая полоса текстовых сегментов естественной
  ширины с горизонтальной прокруткой; выбранный сегмент сам попадает в видимую
  область. `AcademyFloatingTabBar.textContentWidth` — ширина для `contentWidth`.

## 0.5.0

### Ломающие изменения

- Нужен Flutter 3.50.0 или новее (раньше 3.47.2). Что сделать в приложении:
  перейти на Flutter 3.50 (в том числе в CI и в настройках fvm), затем
  обновить `ref`.

## 0.4.5

### Что нового

- `AcademyThemeData.modalWrapper` (а также параметр `academyTheme` и
  `copyWith`): оборачивает каждую шторку, включая подтверждения и вложенные
  страницы, чтобы приложение задало им свою тему, например приподняло шторки
  над чёрной страницей в тёмной теме. Возвращайте одну и ту же структуру
  виджетов при любой теме: смена структуры сбрасывает состояние открытой
  шторки. Без `modalWrapper` ничего не меняется.

Ломающих изменений нет.

## 0.4.4

### Что нового

- `AcademyReflowFit`: вписывает переносимый текст в отведённый блок, перенося
  его заново. В отличие от `FittedBox`, который сжимает уже свёрстанный блок и
  оставляет поля по бокам, он подбирает масштаб `s ≤ 1`, при котором текст,
  свёрстанный на ширину `width / s` и нарисованный в масштабе `s`, помещается
  по высоте и заполняет ширину. Не увеличивает. Пример — «Цвета, текст и
  иконки» в каталоге.

## 0.4.3

### Что нового

- `AcademyTableTheme.surfaceShadow`: тень под поверхностью каждой таблицы вне
  листов (например, мягкая тень карточки на светлой странице). Ленивая таблица
  (`lazyRows`, `AcademySliverGroupedTable`) отбрасывает её как одна карточка, без
  швов между строками. По умолчанию тени нет.

### Исправлено

- `AcademyTextButton` берёт цвет из `textStyle`, если он задан (раньше всегда
  был акцентным). Выключенная кнопка по-прежнему серая.

Ломающих изменений нет.

## 0.4.2

### Что нового

- `AcademySegmentedControl(showsLabel: true)` (и в `.compact`): вместе с
  `iconFor` показывает название пункта после иконки. По умолчанию `false`.
- `AcademyChromeColors.buttonForeground` принимает `CupertinoDynamicColor`:
  светлый или тёмный вариант выбирается по яркости темы academy.

Ломающих изменений нет.

## 0.4.1

### Что нового

- `AcademyModalSliverView` — `AcademyModalListView` для сливеров (те же
  отступы шторки): длинный список в шторке строит только видимые строки.
  Ломающих изменений нет.
- `AcademySliverDraggableTableSection<T>` — `AcademyDraggableTableSection` для
  длинных списков внутри `CustomScrollView`: строки строятся только на экране.
  Без `header` и `moveTargets`. Ломающих изменений нет.
- `AcademyChromeStyle.buttonStyles` (`flat`, `glass`) и
  `AcademyChromeStyle.buttonLabelFor(context)` — стили настройки «Стиль кнопок»
  («Обычные» / «Стекло»). Значение хранится в `AcademyAppearance.chromeStyle`
  и применяется ко всем кнопкам `AcademyChrome*`. Ломающих изменений нет.

## 0.4.0

### Что поменять в приложении

Из пакета убраны компоненты Quran и азкаров. Их код и тесты переехали в
каталог: `apps/academy_ui_catalog/lib/product`. Приложению, которое их
использует, нужно скопировать нужные файлы к себе (импорт
`package:academy_ui/academy_ui.dart` остаётся прежним) и убрать их из импортов пакета.

- `AcademyPrayerStrip`, `AcademyPrayerTime`, `AcademyResumeCapsule`.
- `AcademyCounterButton`, `AcademyCounterView`.
- `AcademyProgressCard`, `AcademyProgressTile`.
- `AcademyDotStripScroller`, `AcademyIndexBadge`, `AcademyTextBlock`.
- `AcademyDisclosureCard`, `AcademySettingsSquareButton`.
- `AcademyChecklist`, `AcademyChecklistEntry`, `AcademyCompletionMark`,
  `AcademyJourneyProgress`, `AcademyGuideStep`.

Новые публичные типы, нужные скопированному коду: `AcademyActionSemantics`
и `AcademyPressEffect`.

Импорты в пакете переведены с `package:flutter/cupertino.dart` на
`package:cupertino_ui/cupertino_ui.dart` (Flutter 3.50 объявил первый
устаревшим). Типы общие, приложению ничего менять не нужно.

## 0.3.0

### Что поменять в приложении

- Удалены устаревшие имена. Замены:
  - `AcademyApp(chromeBlurTintOpacity:)`, `AcademyChrome(blurTintOpacity:)`,
    `AcademyChromeTheme(blurTintOpacity:)` и `AcademyTokens.chromeBlurTintOpacity`
    → `chromeBlurToneStrength` / `blurToneStrength`.
  - `AcademyChrome.blurTintOf` удалён: слоя поверх blur нет.
  - `AcademyCompactSegment` → `AcademySegmentedControl` (параметры те же).
  - `AcademyButton(secondary: true)` → `AcademyButton(style: AcademyButtonStyle.tinted)`.
  - `AcademyChromeStyle.label` → `labelFor(context)`.
- Удалены `AcademyChromeCircle`, `AcademyMenuCheckmark`, `ModalSheetPinnedBody`
  и `modalSheetInsetForFraction`: ими никто не пользовался.
- Из публичного API убраны внутренние `RenderModalSheetMaskedFill`,
  `ModalSheetSurfaceScope`, `AcademyTableRowGeometry`, `AcademyTableRowLayout`
  и `AcademyTopInsetMemory`.

## 0.2.0

### Что поменять в приложении

- `AcademySizes.rowChevron` теперь 14 вместо 16. Чтобы вернуть прежний размер,
  задайте `sizes: const AcademySizes(rowChevron: 16)`.
- `AcademyTableSectionLayout.bodyVertical` теперь 0 вместо 4: это таблицы `.themed`.
  Чтобы вернуть прежний отступ, задайте
  `AcademyTableTheme(sectionLayout: AcademyTableSectionLayout(bodyVertical: 4))`.
- `AcademySliverGroupedTable.edgePadding` теперь `double?`: `null` означает отступ
  из темы. Код, который читает это поле как `double`, нужно поправить.
- Пустые секции таблиц `.themed` скрываются. Чтобы их показать, передайте
  `hideEmptySections: false`. Собственные отступы секции теперь важнее значений из layout.
- Шеврон строки по умолчанию теперь `AcademyChevron` цвета tertiary. Чтобы вернуть
  другой цвет или символ, задайте `chevronBuilder` в `AcademyTableTheme`.
- `AcademySegmentedControl.fitted` и `AcademySlidingSegments` занимают 44 pt высоты, а
  нажимаемый `AcademyRowAccessoryButton` получил область нажатия 44 pt. Проверьте
  плотные экраны: вёрстка могла сместиться.
- `onSubmitted` в полях больше не снимает фокус принудительно: это решает
  `textInputAction`. Если фокус нужно снять, сделайте это в обработчике.

### Устарело

Старые имена пока работают, но будут удалены:

- `AcademyApp.chromeBlurTintOpacity` (параметр и геттер) и
  `AcademyTokens.chromeBlurTintOpacity` → `chromeBlurToneStrength`;
- `AcademyCompactSegment` → `AcademySegmentedControl.compact`.

### Новое

- `AcademyApp`: `switchColor`, `checkmarkColor`, `feedbackLoadingIndicator`, `reduceTransparency`.
- `AcademySegmentedControl.minimumHeight`, `AcademyToastContent.messageVerticalPadding`,
  `AcademyActionStepper.semanticValue`, `AcademyLocalizations.more`.
- `AcademyGroupedTable.themed`: `hideEmptySections` (по умолчанию `true`).
- `AcademyRowAccessory`: `toggleValue`, `mergesIntoRow`, `hasTallTarget`, `movesUnderTitle`.
- `AcademyRowTrailingText.styleOf`, `academyRowSeparatorStart`.

### Исправлено

- Действие «Далее» на клавиатуре переводит фокус на следующее поле.
- Строки таблицы с ключами сохраняют состояние при перестановке и вставке.
- Перестроение родителя не сбрасывает picker во время перетаскивания.
- Встроенные загрузчики и предикаты сохраняют результаты выбора и диапазон.
- Замена только `loader` обновляет результаты на месте, без индикатора загрузки и очистки
  списка. Новый запрос по-прежнему показывает загрузку. Передавайте постоянную функцию:
  новое замыкание при каждом перестроении вызывает лишний запрос.
- Заголовок строки с темой сохраняет цвет своего тона.
- Завершённый счётчик реагирует на долгое нажатие.
- Ленивые таблицы и таблицы с темой учитывают настройки секций.
- Строка, брошенная на другую строку своей секции, занимает её место при любой высоте строк.
- Повторные тосты снова озвучиваются и правильно обходят клавиатуру.
- Трёхзначный `AcademyIndexBadge` остаётся в одну строку.
- `AcademyApp` передаёт оставшиеся значения темы и `reduceTransparency`.

### Интерфейс и доступность

- Действия степпера, тоста и аксессуаров строк подписаны для VoiceOver.
- Область нажатия тоста, аксессуаров строк и сегментов — 44 pt без роста строк.
- Исправлен RTL в ошибках полей и кнопке закрытия просмотра фото. `AcademyStepper.wide`
  и `.actions` в RTL прижимаются к концу строки, минус остаётся слева, плюс справа.
- При крупном тексте значение строки переходит под заголовок.
- Reduce Motion учитывается в прокрутке наверх, Increase Contrast — в навигации.
- В строках используется один шеврон.

## 0.1.0

Первая версия с тегом: состояние `main` на коммите `f94c887`, до исправлений
по итогам ревью. Отдельного списка изменений нет.
