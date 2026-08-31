# Weatherly

Application Flutter full-stack — **authentification JWT**, **données météo réelles**,
**cache local**, **mode hors-ligne** et **gestion d'erreurs réseau**.

Projet réalisé dans le cadre de la certification *App connectée avec backend réel*.

---

## Sommaire

- [Fonctionnalités](#fonctionnalités)
- [APIs utilisées](#apis-utilisées)
- [Architecture](#architecture)
- [Authentification & gestion du token](#authentification--gestion-du-token)
- [Cache local & mode hors-ligne](#cache-local--mode-hors-ligne)
- [Gestion des erreurs](#gestion-des-erreurs)
- [Installation & configuration](#installation--configuration)
- [Tests](#tests)
- [Structure du projet](#structure-du-projet)
- [Limites connues / pistes d'amélioration](#limites-connues--pistes-damélioration)

---

## Fonctionnalités

- **Authentification** : login / register / logout via JWT, session persistée
  (l'utilisateur reste connecté après un redémarrage de l'app).
- **3 écrans de données** issues d'une API REST :
  1. **Accueil** — météo actuelle d'une ville recherchée.
  2. **Prévisions** — prévisions à 5 jours.
  3. **Villes suivies** — liste de villes sauvegardées par l'utilisateur, avec leur météo.
- **Cache local** (Hive) de toutes les réponses météo/prévisions.
- **Mode hors-ligne** : si le réseau est indisponible, l'app affiche automatiquement
  les dernières données mises en cache, avec un bandeau explicite indiquant la date
  de fraîcheur des données.
- **Gestion d'erreurs réseau** : messages utilisateur clairs (ville introuvable,
  pas de connexion, erreur serveur, clé API invalide...), jamais de crash silencieux.

## APIs utilisées

| Domaine | API | Pourquoi |
|---|---|---|
| Authentification | [reqres.in](https://reqres.in) | API REST publique de test qui simule un vrai flux JWT (`POST /login`, `POST /register` renvoient un token). Pratique pour valider une architecture d'auth sans avoir à héberger un backend. |
| Données météo | [OpenWeatherMap](https://openweathermap.org/api) | API météo réelle et gratuite (clé requise), utilisée pour `/weather` (météo actuelle) et `/forecast` (prévisions 5 jours / 3h). |

> Le code est volontairement écrit pour que remplacer reqres.in par un vrai
> backend (avec un vrai refresh token) ne touche que
> `lib/features/auth/data/datasources/auth_remote_datasource.dart` — le
> reste de l'app (repository, provider, écrans, intercepteur) n'a pas besoin
> de changer.

## Architecture

Architecture **Clean / Feature-First**, avec pour chaque feature (`auth`, `weather`)
trois couches strictement séparées :

```
lib/
├── core/                     # Code transverse, indépendant des features
│   ├── constants/            # URLs, clés API
│   ├── error/                # Exceptions (data) + Failures (domain) + Result<T>
│   ├── network/               # DioClient, AuthInterceptor, TokenStorage, NetworkInfo
│   └── di/                   # service_locator.dart (get_it) — câblage de toute l'app
│
├── features/
│   ├── auth/
│   │   ├── domain/           # Entités, contrats de repository, use cases
│   │   ├── data/              # Models (JSON), datasources (remote/local), repository impl
│   │   └── presentation/     # Provider (state), écrans, widgets
│   │
│   └── weather/
│       ├── domain/
│       ├── data/
│       └── presentation/
│
├── app.dart                  # MaterialApp + AuthGate (routage selon l'état de connexion)
└── main.dart                 # Point d'entrée, initialise Hive + DI
```

**Règle de dépendance** : `presentation` → `domain` ← `data`. La couche
`domain` ne connaît ni Dio, ni Hive, ni Flutter — elle ne dépend que d'entités
et d'interfaces (`Repository` abstraits). Ça permet de tester les
`RepositoryImpl` avec des mocks, sans jamais toucher au réseau ou au disque
réel (voir [Tests](#tests)).

**Repository pattern** : chaque repository (`AuthRepositoryImpl`,
`WeatherRepositoryImpl`) orchestre un datasource **remote** (API) et un
datasource **local** (cache), et décide seul de la stratégie
online/offline. Les use cases et les providers ne savent pas d'où vient la
donnée — ils manipulent uniquement des `Result<T>` (succès/échec).

**State management** : `provider` (ChangeNotifier) — volontairement simple
et suffisant pour la taille du projet, câblé via `get_it` pour l'injection
de dépendances (chaque provider reçoit ses use cases dans son constructeur,
donc testable indépendamment de l'UI).

## Authentification & gestion du token

- Le token JWT est stocké via `flutter_secure_storage` (Keychain sur iOS,
  Keystore sur Android) — jamais en clair dans Hive ou `SharedPreferences`.
- `AuthInterceptor` (Dio) :
  - Injecte automatiquement `Authorization: Bearer <token>` sur chaque
    requête (sauf celles marquées `requiresAuth: false`, comme login/register).
  - Intercepte les réponses **401**, appelle `onRefreshToken`, puis **rejoue
    automatiquement** la requête d'origine une seule fois (garde-fou
    `retried` pour éviter les boucles infinies).
  - Si le refresh échoue, déclenche `onRefreshFailed` qui vide la session
    locale (déconnexion propre).
- `AuthGate` (dans `app.dart`) restaure la session au démarrage
  (`AuthProvider.restoreSession()`) et bascule automatiquement entre l'écran
  de connexion et l'écran principal.

> Limite assumée : reqres.in ne fournissant pas de vrai refresh token
> distinct de l'access token, `refreshToken()` y est simulé (rejoue un
> login). Le mécanisme d'intercepteur, lui, est générique et prêt pour un
> vrai couple access/refresh token.

## Cache local & mode hors-ligne

Persistance via **Hive** (NoSQL, rapide, pas besoin de génération de code
pour ce projet) dans 4 box :

| Box | Contenu |
|---|---|
| `user_box` | Utilisateur courant (email, id) |
| `weather_cache_box` | Dernière météo connue par ville (clé = ville en minuscules) |
| `forecast_cache_box` | Dernières prévisions connues par ville |
| `saved_cities_box` | Liste des villes suivies par l'utilisateur |

Stratégie appliquée dans `WeatherRepositoryImpl` (**online-first, cache
fallback**) :

1. Si le réseau est disponible → appel API, mise à jour du cache, retour de
   la donnée fraîche.
2. Si le réseau est indisponible, **ou** si l'appel API échoue pour une
   raison réseau → repli automatique sur le cache local, avec
   `Result.isFromCache = true`.
3. Si ni réseau ni cache ne sont disponibles → `Failure` explicite affichée
   à l'utilisateur.
4. Cas particulier : une erreur **404** (ville introuvable) n'est **pas**
   traitée comme un problème réseau — c'est une vraie erreur métier, donc
   pas de repli sur le cache dans ce cas précis.

Quand les données affichées viennent du cache, un bandeau
`OfflineBanner` apparaît en haut de l'écran avec l'heure de dernière
synchronisation.

## Gestion des erreurs

- **Couche data** : les datasources lèvent des `Exception` typées
  (`NetworkException`, `ServerException`, `CacheException`,
  `UnauthorizedException`).
- **Couche domain** : les repositories transforment ces exceptions en
  `Failure` (`NetworkFailure`, `ServerFailure`, `AuthFailure`,
  `CacheFailure`, `ValidationFailure`), jamais d'exception brute qui remonte
  jusqu'à l'UI.
- **Couche presentation** : les providers exposent `errorMessage` (String
  lisible), affiché directement dans les écrans avec une icône et une
  couleur adaptées — pas de stack trace visible pour l'utilisateur.

## Installation & configuration

### Prérequis

- Flutter 3.22+ / Dart 3.3+
- Une clé API gratuite [OpenWeatherMap](https://home.openweathermap.org/users/sign_up)

### Étapes

```bash
git clone <url-du-repo>
cd weatherly
flutter pub get
```

Lancer l'app en fournissant ta clé API météo (elle n'est **pas** commitée dans le repo) :

```bash
flutter run --dart-define=OWM_API_KEY=ta_clé_openweathermap
```

Pour un build release :

```bash
flutter build apk --dart-define=OWM_API_KEY=ta_clé_openweathermap
```

> Sans clé fournie, l'app utilise un placeholder et les écrans météo
> afficheront un message d'erreur clair ("Clé API météo invalide ou
> manquante") plutôt que de crasher — voir `weather_remote_datasource.dart`.

### Comptes de test (auth)

L'écran de connexion est pré-rempli avec un couple valide sur reqres.in :

- Email : `eve.holt@reqres.in`
- Mot de passe : `cityslicka`

(reqres.in n'accepte que quelques emails précis pour `/register`, voir sa
[documentation](https://reqres.in/api-docs/) si tu veux tester d'autres cas.)

## Tests

```bash
flutter test
```

Tests unitaires fournis (couche repository, avec `mocktail`) :

- `test/features/auth/data/repositories/auth_repository_impl_test.dart`
  — login réussi (+ sauvegarde de session), échec réseau, échec 400 (auth
  invalide), logout, restauration de session.
- `test/features/weather/data/repositories/weather_repository_impl_test.dart`
  — appel API + mise en cache, repli sur cache hors-ligne, échec sans cache,
  repli sur cache si l'API plante en étant "connecté", pas de repli sur 404,
  gestion des villes suivies.
- `test/features/weather/domain/usecases/get_current_weather_usecase_test.dart`
  — validation métier (ville vide rejetée sans appeler le repository).

Aucun test ne touche au réseau ou au disque réel : tout est mocké au niveau
des datasources / repositories abstraits.

## Structure du projet

```
weatherly/
├── lib/
│   ├── core/
│   ├── features/
│   │   ├── auth/
│   │   └── weather/
│   ├── app.dart
│   └── main.dart
├── test/
├── pubspec.yaml
└── README.md
```

## Limites connues / pistes d'amélioration

- reqres.in ne délivre pas de vrai refresh token distinct — à remplacer par
  un backend perso (ou Supabase Auth) pour un vrai cycle access/refresh.
- Pas de recherche de ville par autocomplete (l'API géocoding
  OpenWeatherMap `geo/1.0` est référencée dans les constantes mais pas
  encore branchée à un écran dédié).
- Pas de pagination sur les prévisions (5 jours fixes).
- `get_it` est utilisé en mode simple (singletons/factories) ; sur un
  projet plus gros on isolerait un module par feature (`injectable` par
  exemple) pour éviter que `service_locator.dart` grossisse trop.
