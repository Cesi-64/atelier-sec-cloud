# INF250 · Ateliers sécurité du cloud

Site MkDocs et fichiers des quatre ateliers du module **INF250 · Sécurité du cloud** (CESI, MICSI, 2 jours). Les démonstrations utilisent **Azure** uniquement.

| Atelier | Format | Dossier |
|---|---|---|
| 1 · Qui protège quoi ? | Papier, en groupes | `docs/atelier1-responsabilite.md`, `docs/ressources/` |
| 2 · Évaluer un fournisseur | Recherche documentaire | `docs/atelier2-fournisseur.md`, `docs/ressources/` |
| 3 · Du code vulnérable au code conforme | Démonstration Azure | `atelier3/` |
| 4 · Détecter, réagir, restaurer | Démonstration Azure | `atelier4/` |

## Consulter le site en local

```bash
pip install -r requirements.txt
mkdocs serve        # http://127.0.0.1:8000
```

## Publier le site

Le workflow `.github/workflows/pages.yml` publie le site sur GitHub Pages à chaque push sur `main`, avec `mkdocs gh-deploy`.

## Avant toute démonstration

Lisez `docs/preparation.md`. Elle détaille :

- les droits nécessaires : Owner sur un abonnement de démonstration ;
- les outils : Azure CLI 2.90 ou plus, Terraform, Checkov, Trivy (vérifié) ;
- les coûts et le nettoyage.

## Enseignant

Le dossier `enseignant/` contient les éléments de correction des quatre ateliers. Il n'est **pas** publié par MkDocs. **Retirez-le avant de rendre le dépôt public.**
