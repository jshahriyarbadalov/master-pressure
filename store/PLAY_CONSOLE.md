# Выкладка в Google Play — по шагам

## 0. Один раз: ключ загрузки (ключ подписи хранит Google — Play App Signing)
Ключ создаётся на компьютере владельца и попадает только в секреты GitHub:
`UPLOAD_KEYSTORE_BASE64`, `UPLOAD_KEYSTORE_PASSWORD`, `UPLOAD_KEY_ALIAS`.
Файл ключа и пароль хранить в менеджере паролей. В репозиторий не класть.

## 1. Сборка AAB
GitHub → Actions → release → Run workflow (ветка develop). Через ~8 минут в артефактах будет `pipe-pressure-1.0.0-dev.N.aab`.
Суффикс `-check` значит, что секретов нет и файл подписан временным ключом — такой не загружать.

## 2. Создать приложение
Play Console → Create app: имя «Pipe Pressure», язык по умолчанию — русский, Game, Free.

## 3. Настройка приложения (Dashboard → Set up your app)
| Раздел | Ответ |
|---|---|
| Privacy policy | URL из `store/ru-RU/listing.md` |
| App access | Всё доступно без входа |
| Ads | Нет рекламы |
| Content rating | Категория «Игры»; насилия, страха, азарта, нецензурной лексики, наркотиков, секса нет; пользователи не общаются, нет покупок, нет передачи местоположения. Ожидаемо: 3+ / PEGI 3 / Everyone |
| Target audience | 13+ (не выбирать возраст до 13 — иначе применяется программа «Для семьи» с доп. требованиями) |
| News app | Нет |
| Data safety | Не собирает и не передаёт данные. Шифрование при передаче — не применимо. Удаление данных — удаляются вместе с приложением |
| Government app | Нет |
| Financial features | Нет |
| Health | Нет |
| Category | Игры → Головоломки; контакты из `listing.md` |

## 4. Страница магазина
Тексты и графика — `store/ru-RU/listing.md`. Турецкий (1.0.12): Play Console → Store presence → Main store listing → Manage translations → Turkish – tr-TR, тексты из `store/tr-TR/listing.md`.

**Графика (обновлено 17.12, T-71, стиль «Стекло и медь»)** — по папке на язык `store/ru-RU`, `store/az-AZ`, `store/tr-TR` (с 1.0.12, T-73), `store/en-US`:
| Поле в Play Console | Файл | Размер |
|---|---|---|
| Значок приложения | `store/icon_512.png` (один на все языки) | 512×512, PNG с альфой |
| Картинка для описания (баннер) | `<язык>/feature_graphic.png` | 1024×500, без альфы |
| Скриншоты телефона | `<язык>/phone/1_game … 6_shop.png` | 1080×1920 |
| Скриншоты планшета 7″ | `<язык>/tablet7/…` | 1200×1920 |
| Скриншоты планшета 10″ | `<язык>/tablet10/…` | 1600×2560 |

Загружать по порядку 1→6. Пересобрать: `sh tools/store_shots.sh /tmp/raw` (кадры, нужен xvfb и godot) → `python3 tools/make_store_screens.py /tmp/raw store`; иконка — `tools/make_store_icon.py`, баннер — `tools/make_store_banner.py`.

## 5. Закрытый тест (обязателен для новых личных аккаунтов)
Testing → Closed testing → Create track → Testers: список email (≥ 12 человек; лучше 15–20 с запасом).
Загрузить AAB, выпустить на проверку. Тестеры заходят по ссылке «opt-in» и ставят игру из Play.
Условие доступа к продакшену: ≥ 12 тестеров непрерывно в тесте ≥ 14 дней. Потом — Apply for production и ответы на вопросы о тесте.

## 6. Обновления во время теста
Каждый запуск workflow даёт новый versionCode — загружать в тот же закрытый трек. Тестеров это не сбрасывает.
