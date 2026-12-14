# Atelier 4 · Détecter, réagir, restaurer

**Durée** : 1 h 30 en séance (préparation la veille) · **Format** : démonstration commentée sur l'abonnement de l'enseignant · **Coût** : de quelques centimes à quelques euros · **Cours** : Jour 2, parties 5 et 6 « Superviser » et « Continuité et reprise »

## Objectifs

- **Journaliser** ce qui compte : le plan de données du stockage et le journal d'activité de l'abonnement.
- **Détecter** avec une règle d'analyse **KQL** dans Microsoft Sentinel.
- **Réagir** automatiquement avec un **playbook** Logic Apps.
- **Restaurer** après une attaque simulée de type rançongiciel, et **mesurer le RTO**.

```mermaid
flowchart LR
  ST["Compte de stockage<br/>versionnage + suppression réversible"] -- "journaux<br/>StorageBlobLogs" --> LAW["Log Analytics"]
  ACT["Journal d'activité<br/>de l'abonnement"] -- "AzureActivity" --> LAW
  LAW --> SEN["Microsoft Sentinel<br/>règle KQL / 5 min"]
  SEN -- incident --> AR["Règle d'automatisation"]
  AR --> PB["Playbook Logic App<br/>commentaire + courriel"]
  ATK["Attaque simulée"] -. écrase / supprime .-> ST
  ST -. "restauration<br/>à un instant donné" .-> ST
```

## Les fichiers

| Fichier | Rôle |
|---|---|
| `atelier4/scripts/01-preparer.sh` | Groupe, espace Log Analytics, activation de Sentinel, compte de stockage protégé |
| `atelier4/scripts/02-journaux.sh` | Paramètres de diagnostic du stockage et de l'abonnement, dépôt de 20 factures |
| `atelier4/scripts/03-regle.sh` | Crée la règle d'analyse Sentinel à partir de `kql/suppression-massive.kql` |
| `atelier4/scripts/04-droits-playbook.sh` | Donne au playbook et à Sentinel les rôles nécessaires |
| `atelier4/scripts/05-attaque.sh` | **Simulation** : écrase 10 fichiers, en supprime 10, dépose une « demande de rançon » |
| `atelier4/scripts/06-restaurer.sh` | État, versions, restauration fichier par fichier ou complète, mesure du RTO |
| `atelier4/scripts/99-nettoyage.sh` | Supprime tout, y compris le paramètre de diagnostic de l'abonnement |
| `atelier4/kql/` | La règle et quatre requêtes d'enquête ou d'exercice |

!!! info "Les scripts nécessitent bash"
    Ils tournent sous Linux, macOS, WSL ou **Azure Cloud Shell**. Cloud Shell est l'option la plus simple : Azure CLI, `jq` et `python3` y sont déjà installés.

## 1. Préparer (la veille, 10 min)

```bash
source scripts/env.sh
bash atelier4/scripts/01-preparer.sh
```

**Ce qu'on fait.** Le script crée :

- l'espace de travail **Log Analytics** `law-inf250-a4`, sur lequel il active **Microsoft Sentinel** ;
- un **compte de stockage** déjà durci (TLS 1.2, sans accès public, sans clé partagée), avec les protections du PRA :
    - **versionnage** des blobs ;
    - **flux de modifications** (change feed) ;
    - **suppression réversible** des blobs et des conteneurs (7 jours) ;
    - **restauration à un instant donné** (6 jours, obligatoirement moins que la suppression réversible).

**Ce qu'on doit voir.**

```text
== Activation de Microsoft Sentinel sur l'espace ==
✔ Sentinel activé
== Compte de stockage avec protections anti-destruction ==
✔ stinf250a4xxxxxx
✔ Versionnage, flux de modifications, suppression réversible (7 j), restauration à un instant donné (6 j)
✔ Storage Blob Data Contributor
```

!!! question "Question 1"
    Le versionnage et la restauration à un instant donné coûtent du stockage supplémentaire. Pour Verdalis, sur quelles données les activer en priorité ? Reliez votre réponse au **RPO**.

## 2. Journaliser (la veille, 5 min, puis attendre)

```bash
bash atelier4/scripts/02-journaux.sh
```

**Ce qu'on fait.** On crée deux paramètres de diagnostic :

- `diag-blob` : envoie les lectures, écritures et suppressions de blobs vers la table **StorageBlobLogs** ;
- `diag-inf250-activite` : envoie le **journal d'activité de l'abonnement** vers la table **AzureActivity**.

On dépose ensuite 20 factures de référence.

!!! warning "Sans ce paramètre, aucune trace"
    Par défaut, **aucun** journal de lecture ou de suppression de blob n'existe. Si Verdalis subit une fuite sans ce paramètre, elle ne pourra jamais dire **quels fichiers** ont été lus, ni **par qui**. Le journal d'activité, lui, ne trace que le plan de contrôle.

**Ce qu'on doit voir** (après 5 à 15 minutes), dans le portail : **Log Analytics › law-inf250-a4 › Journaux**.

```kusto
StorageBlobLogs
| summarize operations = count() by OperationName
```

```text
OperationName        operations
PutBlob              20
CreateContainer      1
GetBlobServiceProperties …
```

## 3. Détecter : la règle KQL (séance, 15 min)

Commencez par lire la règle en séance, ligne par ligne : `atelier4/kql/suppression-massive.kql`.

```kusto
StorageBlobLogs
| where OperationName == "DeleteBlob" and StatusText == "Success"
| extend IPClient = tostring(split(CallerIpAddress, ":")[0]),
         Compte = coalesce(RequesterUpn, RequesterObjectId, AuthenticationType)
| summarize Suppressions = count(),
            Fichiers = make_set(Uri, 20),
            Debut = min(TimeGenerated), Fin = max(TimeGenerated)
    by IPClient, Compte, AccountName, bin(TimeGenerated, 5m)
| where Suppressions >= 5
```

```bash
bash atelier4/scripts/03-regle.sh
```

**Ce qu'on fait.** Le script vérifie que la table existe : sinon, Sentinel refuserait la requête. Il crée ensuite une **règle planifiée** avec les paramètres suivants :

- exécution toutes les **5 minutes**, sur la **dernière heure** ;
- sévérité **High** ;
- tactique ATT&CK **Impact**, technique **T1485** ;
- **entités** IP et compte ;
- création d'un **incident** à chaque déclenchement.

**Ce qu'on doit voir** : dans le **portail Microsoft Defender** (security.microsoft.com), la règle « INF250 · Suppression massive de blobs » est activée, sous **Microsoft Sentinel › Configuration › Analytique**.

!!! info "Portail Defender ou portail Azure ?"
    Microsoft unifie Sentinel dans le **portail Defender**. L'expérience Sentinel du **portail Azure prend fin le 31 mars 2027**. Pour voir l'espace dans le portail Defender, il faut d'abord le connecter. Le chemin actuel est **Paramètres › Microsoft Sentinel › Espaces de travail**, mais les intitulés évoluent. D'ici le 31 mars 2027, les mêmes écrans existent aussi dans le portail Azure, sous **Microsoft Sentinel › law-inf250-a4**.

!!! question "Question 2"
    Pourquoi enlever le port de `CallerIpAddress` ? Que se passerait-il si on regroupait par `CallerIpAddress` brut ?

!!! question "Question 3"
    Le seuil est de 5 suppressions en 5 minutes. Proposez une méthode pour le régler en production, sans noyer l'équipe sous les **faux positifs**.

## 4. Réagir : le playbook (séance, 15 min)

Le playbook se construit **dans le portail**, parce que le concepteur visuel de Logic Apps est pédagogique : on y voit le déclencheur, les données de l'incident et les actions.

**4.1 Créer la Logic App**

1. Dans le portail Azure, ouvrez **Créer une ressource › Logic App**, puis choisissez le plan **Consommation**.
2. Renseignez :
    - groupe de ressources : `rg-inf250-a4` ;
    - nom : `la-inf250-notifier` ;
    - région : celle de l'atelier.
3. Une fois la ressource créée, ouvrez **Identité › Affectée par le système** et passez l'état à **Activé**.

**4.2 Donner les droits**

```bash
bash atelier4/scripts/04-droits-playbook.sh la-inf250-notifier
```

Le script attribue deux rôles sur le groupe :

- à l'identité managée de la Logic App : **Microsoft Sentinel Responder**, pour commenter l'incident ;
- au service Sentinel : **Microsoft Sentinel Automation Contributor**, pour qu'il puisse lancer le playbook.

**4.3 Concevoir le flux** (dans **Concepteur d'application logique**)

1. Déclencheur : **Microsoft Sentinel › Incident Microsoft Sentinel**. Pour la connexion, choisissez **Se connecter avec une identité managée**.
2. Action : **Microsoft Sentinel › Ajouter un commentaire à l'incident (V3)**.
    - *ID ARM de l'incident* : contenu dynamique **Incident ARM ID** ;
    - *Message* : `Playbook INF250 : incident pris en charge à @{utcNow()}. À faire : 1) identifier le compte, 2) révoquer ses sessions, 3) restaurer (atelier 4, étape 6).`
3. Action : **Office 365 Outlook › Envoyer un e-mail (V2)**, avec un compte Outlook.com si vous êtes sur un compte personnel.
    - *À* : votre adresse ;
    - *Objet* : `[INF250] Incident Sentinel : ` suivi de **Incident Title** ;
    - *Corps* : **Severity**, **Incident URL**.
4. Cliquez sur **Enregistrer**.

**4.4 La règle d'automatisation**

Dans **Microsoft Sentinel › Configuration › Automatisation**, cliquez sur **Créer › Règle d'automatisation** et renseignez :

- nom : `INF250 · notifier` ;
- déclencheur : **Lors de la création d'un incident** ;
- condition : **Nom de la règle d'analyse** contient `INF250` ;
- action : **Exécuter un playbook**, puis choisissez `la-inf250-notifier`.

Si le playbook est grisé, utilisez **Gérer les autorisations des playbooks**, ou relancez le script de l'étape 4.2.

!!! warning "Notifier d'abord, contenir ensuite"
    On pourrait ajouter une action qui **désactive** le compte de l'appelant dans Entra ID. On ne le fait pas ici. Une contention automatique sur un faux positif peut bloquer un administrateur en pleine intervention. On l'automatise une fois le taux de faux positifs mesuré.

## 5. Attaquer : la simulation (séance, 5 min + attente)

```bash
bash atelier4/scripts/05-attaque.sh
```

**Ce qu'on fait.** Le script note l'heure de début de l'attaque (**T0**), puis :

- écrase `facture-01` à `facture-10` par du texte illisible (le « chiffrement ») ;
- supprime `facture-11` à `facture-20` ;
- dépose `LISEZ-MOI-RANCON.txt`.

!!! info "Simulation, pas logiciel malveillant"
    Le script n'utilise que des commandes Azure CLI légitimes, sur le compte de démonstration. C'est d'ailleurs le point clé du cas Storm-0501 : un rançongiciel cloud **n'a pas besoin de logiciel malveillant**. Les API du fournisseur et un compte trop puissant lui suffisent.

**Ce qu'on doit voir.**

```text
T0 (début de l'attaque) : 2026-12-15T14:02:11Z
== « Chiffrement » de facture-01 à facture-10 ==
  écrasé : facture-01.txt
  ...
== Suppression de facture-11 à facture-20 ==
  supprimé : facture-11.txt
  ...
✔ Attaque simulée de 2026-12-15T14:02:11Z à 2026-12-15T14:03:05Z
```

```bash
bash atelier4/scripts/06-restaurer.sh etat
```

```text
Fichier               Taille    Modifie
--------------------  --------  -------------------------
LISEZ-MOI-RANCON.txt  84        2026-12-15T14:03:04+00:00
facture-01.txt        812       2026-12-15T14:02:14+00:00
...                   (10 fichiers seulement, illisibles)
```

**Pendant l'attente (10 à 20 minutes)**, enquêtez avec `atelier4/kql/chronologie.kql` dans **Journaux**. Vous voyez apparaître la séquence `PutBlob` × 10, `DeleteBlob` × 10, `PutBlob`, avec l'IP et l'identité de l'appelant.

!!! question "Question 4"
    Lancez `atelier4/kql/ecrasement-massif.kql`. Pourquoi se déclenche-t-elle **aussi** sur le dépôt initial des 20 factures ? Proposez une amélioration de la requête.

**Ce qu'on doit voir ensuite**, dans le portail Defender, sous **Incidents et alertes › Incidents** : un incident « INF250 · Suppression massive de blobs », de sévérité élevée, avec les entités **IP** et **compte**. Il porte un **commentaire** ajouté par le playbook, et un courriel est arrivé dans votre boîte.

## 6. Restaurer et mesurer (séance, 15 min)

### Un fichier à la main : comprendre le versionnage

```bash
bash atelier4/scripts/06-restaurer.sh versions facture-03.txt
bash atelier4/scripts/06-restaurer.sh manuel facture-03.txt
```

**Ce qu'on doit voir** : deux versions de `facture-03.txt`, l'originale et la « chiffrée », qui est la version courante. Après restauration, le contenu d'origine est revenu.

```text
Contenu de la version 2026-12-14T18:41:07.1234567Z :
Facture F2026-03
Client : Coopérative du Lauragais
Montant HT : 4217,00 EUR
✔ facture-03.txt restauré depuis la version 2026-12-14T18:41:07.1234567Z
```

### Tout le compte : restauration à un instant donné

```bash
bash atelier4/scripts/06-restaurer.sh instant
bash atelier4/scripts/06-restaurer.sh etat
bash atelier4/scripts/06-restaurer.sh mesure
```

**Ce qu'on fait.** On remet tous les blobs du compte dans l'état où ils étaient à **T0** : les fichiers écrasés retrouvent leur contenu, les fichiers supprimés réapparaissent, la demande de rançon disparaît.

**Ce qu'on doit voir.**

```text
Restauration de TOUT le compte stinf250a4xxxxxx à l'état du 2026-12-15T14:02:11Z …
Status    RestoreId ...
Complete  …
✔ Restauration terminée à 2026-12-15T14:31:40Z

Début de l'attaque          : 2026-12-15T14:02:11Z
Fin de l'attaque            : 2026-12-15T14:03:05Z
Incident créé (détection)   : 2026-12-15T14:14:52Z  → délai de détection 12 min 41 s
Restauration terminée       : 2026-12-15T14:31:40Z  → RTO mesuré 29 min 29 s
```

!!! question "Question 5"
    Décomposez le RTO mesuré : délai de **détection**, délai de **décision** humaine, durée de **restauration**. Lequel réduiriez-vous en premier, et comment ?

!!! question "Question 6"
    Storm-0501 avait des droits **Owner**. Avec ces droits, aurait-il pu **désactiver** le versionnage et la suppression réversible avant d'attaquer ? Quelles protections du cours l'en auraient empêché (immuabilité verrouillée, MUA, alerte) ? Laquelle la règle `kql/diagnostic-desactive.kql` illustre-t-elle ?

## Nettoyage

```bash
bash atelier4/scripts/99-nettoyage.sh
```

Le script supprime :

- le paramètre de diagnostic de l'**abonnement** : il ne disparaît **pas** avec le groupe ;
- le groupe, avec Sentinel, la Logic App et ses connexions, et le compte de stockage ;
- les fichiers d'état locaux.

## Ce qu'il faut retenir

- On ne détecte que ce qu'on **journalise** : les journaux du plan de données s'**activent**.
- Une règle de détection, c'est une **requête**, un **seuil** et une **fréquence**. Le réglage se fait sur des données réelles.
- Le SOAR **accélère** la réponse. La contention automatique se décide avec prudence.
- **Versionnage**, **suppression réversible** et **restauration à un instant donné** ramènent les données en minutes. Face à un attaquant Owner, il faut en plus l'**immuabilité verrouillée** et une **autorisation multi-utilisateur**.
- Le **RTO** se **mesure** en exercice : il ne se décrète pas.
