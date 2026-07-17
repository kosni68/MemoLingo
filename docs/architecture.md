# Architecture et périmètre du MVP

## Choix techniques

| Besoin | Choix | Motivation |
|---|---|---|
| Interface multiplateforme | Flutter / Dart | Une base de code pour Windows, macOS, Linux et futures cibles mobiles. |
| État | Riverpod sans génération | Dépendances explicites, surcharge facile en test, peu de fichiers générés. |
| API locale | Dio | Délais configurables, client injectable et simulation simple en test. |
| Persistance | SQLite via `sqflite` et `sqflite_common_ffi` | Transactions, contraintes, migrations et fonctionnement hors ligne. |
| Identifiants | UUID v4 | Création locale sans serveur central. |
| Fichiers | `file_selector` | Sélecteurs natifs desktop pour sauvegarde et restauration. |

## Périmètre livré

Le MVP livre le parcours vertical prioritaire :

1. configurer l’adresse, le port et le modèle LM Studio ;
2. vérifier `/v1/models`, la compatibilité et une inférence courte ;
3. choisir les langues et traduire un texte de longueur limitée ;
4. valider la réponse structurée et l’enregistrer ;
5. rechercher et archiver les éléments de la bibliothèque ;
6. lancer une session de 5, 10 ou 20 cartes ;
7. enregistrer chaque résultat et calculer la prochaine échéance ;
8. afficher les compteurs, le taux de réussite, la durée et la série ;
9. exporter/restaurer toutes les tables en JSON et exporter la bibliothèque en CSV.

Les diagnostics A1–C2, conversations guidées, exercices générés, reconnaissance vocale et statistiques avancées sont volontairement hors du MVP. Les contrats et prompts nécessaires à leur ajout sont déjà séparés.

## Flux principal

```mermaid
flowchart LR
  UI[Écran Flutter] --> P[Providers Riverpod]
  P --> TE[TranslationEngine]
  P --> LR[LearningRepository]
  TE --> LM[LM Studio /v1]
  LM --> V[Extraction + validation JSON]
  V --> UI
  LR --> DB[(SQLite v2)]
  DB --> S[Statistiques et cartes dues]
  S --> UI
```

## Responsabilités des couches

### Présentation

Les écrans ne construisent ni SQL ni requête HTTP. Ils orchestrent les contrats via les providers, affichent les états chargement/erreur et invalident les données dérivées après une écriture.

### Domaine

- `TranslationResult` valide les champs du modèle et normalise les valeurs optionnelles.
- `LearningItem` porte les données de maîtrise, d’intervalle et de priorité.
- `TranslationEngine` découple les écrans de LM Studio.
- `SpacedRepetitionScheduler` reste pur et déterministe lorsqu’une date est injectée.
- Les repositories définissent les opérations de persistance utilisées par l’UI.

### Données

- `LmStudioClient` gère `/models` et `/chat/completions`, les délais, erreurs réseau et deux essais JSON maximum.
- `AppDatabase` sélectionne `sqflite` sur mobile et FFI sur desktop, crée la version 1 puis applique la migration 2.
- `LearningRepositoryImpl` regroupe les écritures d’une réponse dans une transaction.
- `BackupService` valide tout le document avant d’ouvrir la transaction de restauration.

## Modèles de données

### Utilisateur

Profil facultatif, langue principale, langues étudiées, niveaux, préférences, objectif quotidien et date de création. Le MVP crée la table mais n’impose pas d’onboarding.

### Élément d’apprentissage

Texte, traduction, paire de langues, explication, exemples, alternatives, thème, difficulté, dates de révision, compteurs, maîtrise, priorité, statut, facteur de facilité, intervalle et nombre d’oublis.

La contrainte unique `(source_text, translation, source_language, target_language)` empêche les doublons exacts.

### Session et réponse

Chaque évaluation de carte produit une courte session et une réponse reliée à l’élément. Cette granularité simplifie le MVP et conserve toutes les données requises pour regrouper de vraies sessions dans une version ultérieure.

### Paramètres

Le document JSON `AppSettings` est stocké sous la clé `app`. Ce choix permet d’ajouter des préférences sans migration à chaque nouveau champ, tout en gardant les tables métier strictement typées.

## Répétition espacée

L’algorithme part de SM‑2 et adapte qualité, facilité, intervalle, maîtrise et priorité :

1. la note utilisateur produit une qualité de base de 1 à 5 ;
2. un temps supérieur à 10 ou 20 secondes réduit la qualité ;
3. chaque indice ajoute une pénalité plafonnée ;
4. la difficulté réduit légèrement le facteur de facilité ;
5. un oubli ramène l’intervalle à un jour et réduit la maîtrise ;
6. les réponses correctes multiplient l’intervalle par la facilité, avec un coefficient selon `difficile/correct/facile` ;
7. la priorité augmente lorsque la maîtrise baisse ou que les oublis se répètent ;
8. un élément atteint `mastered` lorsque la maîtrise vaut au moins 0,85 et l’intervalle au moins 21 jours.

Les éléments échus, en échec et prioritaires sont sélectionnés avant les nouvelles cartes.

## Validation des sorties LM Studio

Le prompt système exige un objet JSON et traite le texte utilisateur entre balises comme une donnée. Le client :

1. retire éventuellement une clôture Markdown ;
2. tente de décoder l’intégralité de la réponse ;
3. à défaut, extrait le premier bloc allant de `{` au dernier `}` ;
4. valide la présence de `translation` et normalise listes/difficulté ;
5. demande une unique réparation de format ;
6. refuse l’enregistrement si cette réparation reste invalide.

Les prompts complets de traduction, correction et génération se trouvent dans `lib/data/services/prompt_templates.dart`.

## Sécurité et confidentialité

- URL par défaut limitée à `localhost` ; aucune découverte réseau ni service cloud.
- Longueur d’entrée, délai, tokens et tentatives bornés.
- Les erreurs utilisateur ne contiennent ni prompt complet ni contenu sensible.
- Clés étrangères et contraintes SQLite activées.
- Sauvegarde validée avant suppression et restauration transactionnelle.
- Les imports arbitraires, versions futures et types de tables incorrects sont rejetés.

## Évolution

- Nouveau moteur local : implémenter `TranslationEngine` et remplacer son provider.
- Nouveau stockage : implémenter les repositories et remplacer leurs providers.
- Web : fournir une implémentation IndexedDB/SQLite WASM dans la branche conditionnelle de la factory.
- TTS/STT : ajouter des interfaces de domaine analogues à `TranslationEngine`.
- Exercices : valider le schéma décrit dans `PromptTemplates.exerciseSystem`, puis toujours prévoir un générateur local déterministe de secours.
