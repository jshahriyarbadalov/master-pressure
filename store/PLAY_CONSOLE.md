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
| Privacy policy | https://jshahriyarbadalov.github.io/pipe-pressure-privacy/ (текст — `store/PRIVACY.md`) |
| App access | Всё доступно без входа |
| Ads | Нет рекламы |
| Content rating | Категория «Игры»; насилия, страха, азарта, нецензурной лексики, наркотиков, секса нет; пользователи не общаются, нет покупок, нет передачи местоположения. Ожидаемо: 3+ / PEGI 3 / Everyone |
| Target audience | 13+ (не выбирать возраст до 13 — иначе применяется программа «Для семьи» с доп. требованиями) |
| News app | Нет |
| Data safety | С 1.0.15 (Play Games) — ответы в конце раздела 7. «Не собирает данные» было верно только до 1.0.14.1 |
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
| Скриншоты телефона | `<язык>/phone/1_game … 7_cities.png` | 1080×1920 |
| Скриншоты планшета 7″ | `<язык>/tablet7/…` | 1200×1920 |
| Скриншоты планшета 10″ | `<язык>/tablet10/…` | 1600×2560 |

Загружать по порядку 1→7. Пересобрать: `sh tools/store_shots.sh /tmp/raw` (кадры, нужен xvfb и godot) → `python3 tools/make_store_screens.py /tmp/raw store`; иконка — `tools/make_store_icon.py`, баннер — `tools/make_store_banner.py`.

## 5. Закрытый тест (обязателен для новых личных аккаунтов)
Testing → Closed testing → Create track → Testers: список email (≥ 12 человек; лучше 15–20 с запасом).
Загрузить AAB, выпустить на проверку. Тестеры заходят по ссылке «opt-in» и ставят игру из Play.
Условие доступа к продакшену: ≥ 12 тестеров непрерывно в тесте ≥ 14 дней. Потом — Apply for production и ответы на вопросы о тесте.

## 6. Обновления во время теста
Каждый запуск workflow даёт новый versionCode — загружать в тот же закрытый трек. Тестеров это не сбрасывает.

## 7. Play Games Services (T-55, T-58, версия 1.0.15) — один раз
Всё в Play Console → игра → **Grow users → Play Games Services → Setup and management**.

1. **Configuration.** «No, my game doesn't use Google APIs» → создать проект. Язык по умолчанию — **английский (en-US)**. Скопировать **номер проекта (Game ID, 12 цифр)** — он вверху страницы под названием.
2. **Configuration → Edit properties.** Название «Pipe Pressure», категория «Головоломки», иконка `store/icon_512.png`, баннер `store/en-US/feature_graphic.png`. **Saved Games → ON.** Добавить переводы ru-RU, az-AZ, tr-TR (до импорта достижений). Включение Saved Games занимает до 24 часов.
3. **Configuration → Credentials.** Сначала Configure (экран согласия OAuth в Google Cloud: External, области `games` и `games_lite`, затем Publish). Потом Add credential → Android → Create OAuth client: пакет `com.davleniye.app`, SHA-1 — **App signing key certificate** из Test and release → Setup → App signing (не ключ загрузки: игроки получают игру, подписанную ключом Google). Потом проверить его по телефону — «Если вход не работает» ниже. После добавления ключа — снова **Publishing → Publish**.
4. **Achievements → Import achievements** → `store/play_games/achievements.zip` (основной язык в архиве — en-US). **Импорт уже сделан, повторять не нужно.** Затем **Get resources** — скопировать XML с номерами достижений.
5. **Testers.** Добавить свою почту Google.
6. Прислать Claude Game ID и XML из шага 4: он впишет их в `data/play_games.json`. Это не секреты, они есть внутри каждой игры.
7. Собрать AAB, загрузить в **Internal testing**, поставить из Google Play и проверить: вход, достижения, переустановка возвращает прогресс. Сборка мимо Google Play (APK из GitHub) в Play Games не войдёт.
8. Перед выпуском, в один день с 1.0.15:
   - **Publishing → Publish** (Play Games);
   - обновить **Data safety** (ниже);
   - политика: перенести текст `store/PRIVACY.md` в репозиторий `pipe-pressure-privacy` — в магазине ссылка на него;
   - в описаниях на 4 языках убрать «без сбора данных»: с Play Games это уже неправда.

### Если вход не работает (случай 26.12, версия 1.0.15)
В консоли всё было Published, а вход не проходил: в ключе стоял не тот SHA-1. Точный SHA-1 называет сам телефон.

1. Телефон с игрой **из Google Play** подключить к компьютеру (отладка по USB или Wi-Fi) и запустить:
   `adb logcat -c; adb logcat -v time | grep SignInAuthenticator`
2. Открыть игру → настройки → «Войти в Play Games». Ошибка настройки выглядит как `DEVELOPER_ERROR`, под ней строки `Package name`, `Cert SHA1 fingerprint`, `App ID from manifest`.
3. Сравнить `Cert SHA1 fingerprint` с SHA-1 в Configuration → Credentials → ключ → OAuth client. Не совпал — создать второй OAuth-клиент Android с SHA-1 из журнала (Google Cloud → Google Auth Platform → Clients), в Play Console добавить ключ с ним и опубликовать. Старый ключ не удалять, новая сборка не нужна.

SHA-1 (это не секреты):
| Ключ | SHA-1 |
|---|---|
| Игра на телефоне владельца, с ним вход заработал (`Pipe Pressure Play`) | `55:DF:5A:FD:A9:21:47:71:BE:C9:FD:F6:E3:F5:A8:CB:04:75:35:98` |
| Первый ключ Play Games (`Pipe Pressure`), с ним вход не проходил | `5C:F5:CC:EC:DD:7A:1B:DD:21:13:EC:8F:6F:FC:36:49:85:53:00:F9` |
| Ключ загрузки (в AAB), для Play Games не подходит | `D2:66:12:57:20:05:16:47:30:ED:EF:2E:D3:6F:F2:48:74:CD:81:3F` |

Не подтверждено: какой из первых двух стоит в App signing. Пока не проверено, держать оба.

### Data safety после включения Play Games
Google перечисляет, что собирает SDK: https://developer.android.com/games/pgs/data-collection . Ответы для формы (проверить по этой странице перед отправкой):
- Собирает данные: да. Шифруются при передаче: да. Игрок может удалить данные: да (в профиле Play Games).
- Идентификаторы пользователя (профиль игрока: имя и аватар), действия в приложении (достижения и облачное сохранение прогресса), аналитика и диагностика самого SDK. Google не говорит, какому пункту формы что соответствует, — это наше прочтение.
- Цели: работа приложения; аналитика (сам Google).
