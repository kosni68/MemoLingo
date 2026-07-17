# MemoLingo

MemoLingo est une application Flutter d’apprentissage des langues qui utilise un modèle local servi par LM Studio. Les traductions, cartes mémoire, résultats et paramètres restent sur la machine de l’utilisateur.

Le dépôt contient un MVP fonctionnel pour Windows, macOS et Linux :

- configuration et diagnostic de LM Studio ;
- traduction structurée avec validation JSON et tentative de réparation limitée ;
- bibliothèque locale SQLite avec recherche, thèmes et archivage ;
- cartes mémoire et auto-évaluation ;
- répétition espacée adaptée au temps de réponse, aux indices et à la difficulté ;
- tableau de bord simple ;
- sauvegarde/restauration JSON et export CSV ;
- thèmes clair, sombre et système, mise en page adaptative et taille de texte réglable.

Les projets Android, iOS et web sont générés. SQLite est déjà abstrait pour permettre une autre implémentation web ; la version web n’est pas incluse dans le périmètre exécutable de ce MVP.

## Architecture

Le code suit une architecture en couches sans génération de code :

```text
Présentation (Flutter + Riverpod)
          │
          ▼
Domaine (entités, contrats, répétition espacée)
          │
          ▼
Données (repositories, SQLite, sauvegardes)
          │
          ├── LM Studio, API OpenAI-compatible
          └── SQLite local
```

Les contrats `TranslationEngine`, `LearningRepository` et `SettingsRepository` permettent de remplacer LM Studio ou le stockage sans réécrire les écrans. Le détail des décisions, du flux et du modèle de données se trouve dans [docs/architecture.md](docs/architecture.md). Le schéma de référence est dans [docs/schema.sql](docs/schema.sql).

## Arborescence

```text
MemoLingo/
├── android/                         cible Android générée
├── integration_test/
│   └── app_test.dart                navigation vers la configuration
├── ios/                             cible iOS générée
├── lib/
│   ├── core/
│   │   ├── constants/languages.dart
│   │   └── errors/app_exception.dart
│   ├── data/
│   │   ├── database/
│   │   │   ├── app_database.dart
│   │   │   ├── database_factory_io.dart
│   │   │   ├── database_factory_provider.dart
│   │   │   └── database_factory_stub.dart
│   │   ├── repositories/
│   │   │   ├── learning_repository_impl.dart
│   │   │   └── settings_repository_impl.dart
│   │   └── services/
│   │       ├── backup_service.dart
│   │       ├── lm_studio_client.dart
│   │       └── prompt_templates.dart
│   ├── domain/
│   │   ├── entities/
│   │   │   ├── app_settings.dart
│   │   │   ├── dashboard_stats.dart
│   │   │   ├── learning_item.dart
│   │   │   ├── review_outcome.dart
│   │   │   └── translation_result.dart
│   │   ├── repositories/
│   │   │   ├── learning_repository.dart
│   │   │   └── settings_repository.dart
│   │   └── services/
│   │       ├── spaced_repetition.dart
│   │       └── translation_engine.dart
│   ├── presentation/
│   │   ├── screens/
│   │   │   ├── app_shell.dart
│   │   │   ├── dashboard_screen.dart
│   │   │   ├── library_screen.dart
│   │   │   ├── review_screen.dart
│   │   │   ├── settings_screen.dart
│   │   │   └── translation_screen.dart
│   │   ├── theme/app_theme.dart
│   │   ├── widgets/page_header.dart
│   │   ├── app.dart
│   │   └── providers.dart
│   └── main.dart
├── linux/                           cible Linux générée
├── macos/                           cible macOS générée
├── test/
│   ├── app_widget_test.dart
│   ├── backup_service_test.dart
│   ├── database_migration_test.dart
│   ├── lm_studio_client_test.dart
│   ├── spaced_repetition_test.dart
│   └── translation_validation_test.dart
├── web/                             cible web préparée
├── windows/                         cible Windows générée
├── analysis_options.yaml
├── pubspec.lock
└── pubspec.yaml
```

## Prérequis

- Flutter stable compatible avec Dart 3.10 ou ultérieur ;
- LM Studio installé, ou son service `llmster` ;
- pour Windows : Visual Studio 2022 avec **Desktop development with C++** et le mode développeur Windows activé (nécessaire aux liens symboliques des plugins Flutter) ;
- pour macOS : Xcode et CocoaPods ;
- pour Linux : la chaîne Flutter desktop, CMake, Ninja, GTK 3 et SQLite.

Vérifier l’environnement :

```bash
flutter doctor -v
flutter pub get
```

## Préparer LM Studio

### Depuis l’interface

1. Télécharger un modèle instruct adapté à la mémoire disponible.
2. Charger le modèle depuis **Chat** ou **Developer**.
3. Ouvrir **Developer** et activer **Start server**.
4. Garder l’écoute locale sur `127.0.0.1` et le port `1234` pour la configuration par défaut.
5. Dans MemoLingo, ouvrir **Paramètres**, saisir le modèle si nécessaire et cliquer sur **Tester la connexion**.

### Depuis la ligne de commande LM Studio

```bash
lms load
lms server start --port 1234
lms server status
```

Vérification manuelle de l’API OpenAI-compatible :

```bash
curl http://localhost:1234/v1/models
```

LM Studio documente le démarrage depuis l’onglet Developer ou via `lms server start`, le port par défaut `1234`, ainsi que les endpoints `/v1/models` et `/v1/chat/completions` :

- https://lmstudio.ai/docs/developer/core/server
- https://lmstudio.ai/docs/developer/openai-compat
- https://lmstudio.ai/docs/cli/serve/server-start

N’activez pas l’écoute sur `0.0.0.0` sauf besoin explicite. Cela expose le serveur au réseau local et nécessite des mesures d’authentification adaptées. Le MVP est conçu pour une API locale sans authentification.

## Lancer l’application

À la racine du dépôt :

```bash
flutter pub get
flutter run -d windows
```

Sur les autres systèmes :

```bash
flutter run -d macos
flutter run -d linux
```

La première ouverture crée automatiquement la base et applique les migrations. L’adresse LM Studio par défaut est `http://localhost:1234/v1`. Si le nom du modèle reste vide, l’application utilise le premier modèle retourné par `/v1/models`.

## Compiler une version release

Chaque cible desktop doit être compilée depuis son système d’exploitation :

```bash
# Windows
flutter build windows --release

# macOS, à exécuter sur macOS
flutter build macos --release

# Linux, à exécuter sur Linux
flutter build linux --release
```

Les sorties se trouvent sous `build/<plateforme>/`. Flutter ne permet pas de produire nativement les bundles macOS et Linux depuis Windows.

## Tests et qualité

```bash
flutter analyze
flutter test --concurrency=1
flutter test integration_test/app_test.dart -d windows
```

La concurrence est fixée à `1` dans l’exemple afin d’éviter une condition de course connue de la copie de l’asset natif SQLite sous certaines installations Flutter/Windows.

La suite couvre : validation et récupération JSON, limite de texte, serveur LM Studio simulé, répétition espacée, migrations SQLite, sauvegarde/restauration et rendu du tableau de bord.

## Données et confidentialité

- La base SQLite est créée dans le dossier de support applicatif renvoyé par le système.
- Aucun contenu n’est envoyé vers un service externe par MemoLingo.
- Les requêtes partent uniquement vers l’URL LM Studio configurée.
- Le texte source est traité comme une donnée délimitée dans le prompt, pas comme une instruction.
- Deux réponses JSON invalides consécutives interrompent l’opération ; aucune donnée mal formée n’est enregistrée.
- La longueur maximale, le délai, la température et le nombre de tokens sont configurables.
- Les restaurations sont validées avant transaction. Une restauration JSON remplace les données locales actuelles.

## Dépannage

**« Serveur inaccessible »** : vérifier que LM Studio est lancé, que le serveur est démarré et que l’adresse/port correspondent.

**« Aucun modèle n’est chargé »** : charger un modèle dans LM Studio ou activer le chargement JIT côté serveur.

**« Deux réponses JSON invalides »** : essayer un modèle instruct plus fiable, réduire le texte ou diminuer la température.

**Flutter demande le mode développeur sous Windows** : ouvrir `ms-settings:developers`, activer le mode développeur, puis relancer `flutter pub get`.

**Base impossible à ouvrir** : vérifier les permissions du dossier de données local. L’application affiche une page de diagnostic sans écraser la base.

## Prochaines améliorations

1. exercices écrits, inversés, QCM, textes à trous, associations et construction de phrases ;
2. synthèse vocale native, dictée et architecture de reconnaissance vocale ;
3. diagnostic adaptatif A1–C2 et recommandations continues ;
4. graphiques 7/30/90 jours et calendrier d’activité ;
5. import CSV avec prévisualisation et résolution interactive des doublons ;
6. moteur de génération/correction d’exercices basé sur les prompts déjà définis ;
7. chiffrement optionnel des sauvegardes ;
8. stockage web (IndexedDB/SQLite WASM) et PWA ;
9. localisation complète de l’interface ;
10. support optionnel des jetons d’authentification LM Studio.
