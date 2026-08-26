# Library API — сервис управления библиотекой книг

Library API — небольшой JSON REST-сервис для учёта книг: создание, просмотр, обновление и удаление записей, а также пометка доступности экземпляра. Состояние хранится в памяти (in-memory) и защищено от гонок через STM.


| Часть | Технологии |
|---|---|
| `src/Lib.hs` | Чистая доменная логика: `Book`, `Library`, операции. Тестируется отдельно |
| `app/Main.hs` | HTTP-слой на Scotty, состояние в `TVar`, JSON-валидация, коды ошибок 400/404 |
| `test/Spec.hs` | Юнит-тесты чистой логики (hspec) |
| `library-api.cabal` | Сборка: library / executable / test-suite |


## Структура репозитория


```
library-api/
  src/Lib.hs     — доменные типы и чистые функции (без IO)
  app/Main.hs    — HTTP-сервер (Scotty + STM)
  test/Spec.hs   — тесты на чистую логику (hspec)
  library-api.cabal — описание пакета и зависимостей
```


## Документация


- [README.md](README.md) — этот файл
- Исходники и тесты — единственный источник правды, см. разделы выше


## Быстрый старт


### 1. Установка инструментов


Скачай и установи Haskell Toolchain через [GHCup](https://www.haskell.org/ghcup/) (GHC + Cabal, профиль "Recommended"). Проверь:

```bash
ghc --version
cabal --version
```


### 2. Сборка и запуск


```bash
cd library-api
cabal update
cabal build
cabal run library-api
```


Сервер применяет пустую in-memory библиотеку и слушает порт `3000` (`http://localhost:3000`).


### 3. Тесты


```bash
cabal test
```


## Эндпоинты


| Метод | Путь | Описание | Тело запроса |
|---|---|---|---|
| `GET` | `/books` | Список всех книг | — |
| `GET` | `/books/:id` | Книга по `id` (404, если нет) | — |
| `POST` | `/books` | Добавить книгу (201) | `{"title": "...", "author": "...", "year": 1949}` |
| `PUT` | `/books/:id` | Обновить книгу (400 при невалидных полях) | `{"title": "...", "author": "...", "year": 1949, "available": false}` |
| `DELETE` | `/books/:id` | Удалить книгу (404, если нет) | — |


Примеры:

```bash
curl -X POST localhost:3000/books -H "Content-Type: application/json" \
  -d "{\"title\":\"1984\",\"author\":\"Orwell\",\"year\":1949}"

curl localhost:3000/books
curl -X PUT localhost:3000/books/1 -H "Content-Type: application/json" \
  -d "{\"title\":\"1984\",\"author\":\"George Orwell\",\"year\":1949,\"available\":false}"
curl -X DELETE localhost:3000/books/1
```


## Валидация и ошибки


- `title` и `author` не могут быть пустыми — `400 InvalidBook`.
- `year` должен быть положительным — `400 InvalidBook`.
- Неизвестный `id` — `404 Book not found`.

Ответы с ошибкой — текстовые с соответствующим HTTP-статусом.


## Памятка по конкурентности


Состояние `Library` лежит в `TVar`, все мутации выполняются атомарно через `atomically` (STM), поэтому сервис корректно обрабатывает параллельные запросы без блокировок на уровне приложения.
