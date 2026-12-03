# VisionX — application de gestion

VisionX est un logiciel de gestion complet pour un centre multiservices : impression, photocopie, saisie, formations, développement web et mobile, vente d’ordinateurs et accessoires.

L’application est écrite en Flutter et fonctionne sur Web/Chrome et Android. Elle est autonome : les données sont conservées localement, sans serveur obligatoire.

> Le site web VisionX existant reste dans le dossier racine du dépôt. Cette application Flutter se trouve uniquement dans `app/`.

## Démarrage

Prérequis : Flutter stable (SDK Dart inclus).

```bash
cd app
flutter pub get
flutter run -d chrome
```

Pour Android, la compilation release est réalisée par GitHub Actions afin de ne pas dépendre des licences SDK locales :

```bash
flutter build apk --release
flutter build apk --release --split-per-abi
flutter build web --release
```

Le workflow `.github/workflows/visionx-app.yml` à la racine du dépôt exécute :

1. `flutter pub get`
2. `flutter analyze`
3. `flutter test`
4. build APK release universel et par architecture
5. build Web release
6. publication des artefacts et d’une release GitHub `visionx-app-latest`

## Comptes fournis

Les comptes suivants sont créés automatiquement au premier lancement :

| Identifiant | Rôle | Mot de passe |
|---|---|---|
| `dg` | Directeur Général | `visionx` |
| `caisse` | Caissier | `visionx` |
| `travaux` | Chef des travaux | `visionx` |
| `secretariat` | Secrétaire permanent | `visionx` |
| `communication` | Porte-parole | `visionx` |

Tous les profils ont accès à tous les modules. Les différences de rôle servent à signer les actions dans le journal d’audit. Les mots de passe doivent être modifiés dans **Personnel** après la prise en main.

## Modules

- **Tableau de bord** : indicateurs du jour, actions rapides, commandes en cours, alertes stock, projets et activité récente.
- **Rapports & analyses** : recettes, dépenses, bénéfice, panier moyen, répartition par activité, moyen de paiement, catégorie de dépense, top prestations et produits ; export PDF.
- **Commandes** : devis et commandes multi-lignes, statuts, priorités, échéances, modification, suppression contrôlée, facture et encaissements.
- **Point de vente** : panier, remise, vente, stock décrémenté automatiquement, reçu PDF, annulation avec motif.
- **Catalogue & stock** : prestations, produits, seuils d’alerte, mouvements de stock, ajustements et archivage.
- **Formations** : sessions, formateurs, capacité, apprenants, frais, paiements, factures d’inscription et fiches PDF.
- **Projets numériques** : sites web, applications, logiciels, budget, statut, tâches, paiements et facturation.
- **Clients** : fiches clients, contacts, type, notes, activité et suppression protégée.
- **Caisse & dépenses** : encaissements, moyens de paiement, dépenses justifiées, clôture journalière, écart de caisse et rapports PDF.
- **Factures** : factures générées depuis chaque activité, suivi des soldes, génération groupée des factures manquantes, impression PDF et encaissement.
- **Personnel** : comptes, rôles, activation/suspension, réinitialisation des mots de passe ; suppression impossible sur son propre compte.
- **Journal d’audit** : qui a fait quoi et quand ; recherche, filtres par module/utilisateur/période, détail des entrées et export PDF.
- **Paramètres** : identité de l’entreprise, devise CDF/USD/EUR, taux de change, thème clair/sombre/système, démonstration, sauvegarde/restauration JSON et réinitialisations.

## Règles métier

- **Traçabilité** : chaque création, modification, paiement, annulation ou suppression ajoute une entrée au journal avec l’utilisateur connecté, la date et le détail de l’action.
- **Accès complet** : aucun module n’est verrouillé par rôle ; la responsabilité est assurée par l’identification des actions.
- **Suppressions sensibles** : refusées si une activité (paiement, facture, vente, inscription, mouvement de stock) en dépend ; sinon confirmation obligatoire et motif enregistré.
- **Paiements** : les montants libres ne sont autorisés que pour la source `Divers`. Pour une commande, une vente, une formation ou un projet, le montant est plafonné au solde restant.
- **Factures** : une seule facture active par source, synchronisée avec les modifications de la commande et annulée avec elle.
- **Devise** : CDF par défaut, avec équivalent USD calculé à partir d’un taux configurable (2 800 FC pour 1 USD au départ).
- **Caisse** : la clôture fige le fond, les recettes espèces, les dépenses, le montant théorique, le montant compté et l’écart.

## Architecture

```text
app/
├── lib/
│   ├── core/
│   │   ├── formatters.dart       # Dates, nombres et devises
│   │   ├── security.dart         # Hachage SHA-256 salé des mots de passe
│   │   └── theme.dart            # Thèmes clair et sombre
│   ├── data/
│   │   ├── app_store.dart        # État, règles métier, persistance et audit
│   │   └── seed_data.dart        # Comptes, catalogue, produits et formations
│   ├── models/
│   │   └── models.dart           # Modèles, enums et sérialisation JSON
│   ├── pages/                    # 13 écrans métier
│   ├── services/
│   │   └── pdf_service.dart      # Factures, reçus, bons et rapports PDF
│   ├── widgets/
│   │   ├── app_shell.dart        # Navigation responsive
│   │   ├── common.dart           # Cartes, champs, tableaux et dialogues
│   │   ├── forms.dart            # Grilles de formulaire, dates et motifs
│   │   └── payment_dialog.dart   # Encaissement et reçu
│   └── main.dart
├── test/
│   └── app_store_test.dart       # 13 tests métier
└── pubspec.yaml
```

La persistance utilise `shared_preferences`. Les PDF sont générés en mémoire avec `pdf` et ouverts via `printing`, ce qui fonctionne sur mobile sans écrire de fichier temporaire.

## Tests

```bash
flutter test
```

Les tests couvrent l’authentification, le journal d’audit, les commandes et paiements, la limitation des montants, les factures, le stock et les ventes, les annulations, la clôture de caisse, la sauvegarde/restauration, la démonstration et la réinitialisation.

## Sauvegarde

 utilisez **Paramètres → Données & sauvegarde → Exporter** pour copier une sauvegarde JSON complète. Conservez cette copie hors de l’appareil. La restauration remplace toutes les données et ferme la session : reconnectez-vous avec un compte présent dans la sauvegarde.

La démonstration peut être chargée une seule fois depuis **Paramètres**. Pour repartir de zéro sans perdre les comptes et le catalogue, utilisez **Réinitialiser les opérations**. La **réinitialisation totale** restaure le contenu d’origine.
