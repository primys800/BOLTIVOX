# BOLTIVOX — Firebase Spark

Підготовлений проєкт: boltivox. Android application ID: com.boltivox.game.

## 1. Постійний підпис Android
Власник створює або використовує власне наявне сховище ключів Android. Не створювати новий ключ, якщо вже є підпис, який потрібно зберегти.
Зробити резервну копію ключа і пароля поза репозиторієм. Не публікувати їх у чаті, логах, комітах чи артефактах.
У GitHub Settings → Secrets and variables → Actions:
- Secrets: BOLTIVOX_KEYSTORE_BASE64 (base64 вміст JKS/PKCS12), BOLTIVOX_KEYSTORE_PASSWORD.
- Variable: BOLTIVOX_KEYSTORE_ALIAS.
Паролі сховища та ключа для експорту Godot мають збігатися.
Запустити workflow Godot Android APK. У signing-fingerprints.txt має бути Persistent owner-managed signing: true.
Тимчасові debug-підписи не реєструвати в Firebase.

## 2. Firebase
Project settings → General → Your apps → Add Android app.
Package name: com.boltivox.game.
Додати SHA-1 та SHA-256 із signing-fingerprints.txt стабільної збірки.
Завантажити оновлений google-services.json. З нього потрібні current_key та OAuth client_id з client_type=3.
GitHub Actions repository variables:
- BOLTIVOX_FIREBASE_API_KEY — публічний клієнтський ключ Firebase.
- BOLTIVOX_GOOGLE_WEB_CLIENT_ID — веб OAuth client ID, а не Android OAuth client ID.
Не потрібні service account key, OAuth client secret чи пароль Google.
Повторно запустити збірку.

## 3. Правила Firestore
У Firestore Database → Rules замінити правила на вміст server/firestore.spark.rules і опублікувати.
Не змінювати на allow read, write: if true.
Альтернативно власник може використати авторизований Firebase CLI:
firebase deploy --project boltivox --config firebase.spark.json --only firestore:rules,firestore:indexes
Не використовувати старий firebase.json для Spark — він містить Cloud Functions.
Spark API доступні напряму; розгортання Hosting не потрібне для нативного входу.
Бюджет і платіжний акаунт не змінювати.

## 4. Приймання
На реальному Android перевірити вибір Google-акаунта, відмову від входу, ручне збереження та відновлення, конфлікт версій на двох пристроях, вихід з акаунта, роботу без мережі.
Таблиця Spark є непідтвердженою; повноцінний серверний античіт потребує довіреного бекенду.
