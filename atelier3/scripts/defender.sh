#!/usr/bin/env bash
# Atelier 3 · étape 4 · lire les recommandations Defender for Cloud du groupe de l'atelier.
# Utilise Azure Resource Graph (l'extension resource-graph s'installe à la première utilisation).
source "$(dirname "$0")/_commun.sh"
exiger_az
etape "Recommandations Defender for Cloud non satisfaites pour $RG3"
az config set extension.use_dynamic_install=yes_without_prompt >/dev/null 2>&1 || true
az graph query --first 100 -o table -q "
securityresources
| where type == 'microsoft.security/assessments'
| where tolower(tostring(properties.resourceDetails)) contains tolower('$RG3')
| extend ressource = tostring(split(tostring(properties.resourceDetails.Id), '/')[-1]),
         etat = tostring(properties.status.code),
         recommandation = tostring(properties.displayName)
| where etat == 'Unhealthy'
| project recommandation, ressource
| order by ressource asc"
echo
echo "Score de sécurité de l'abonnement :"
az graph query -o table -q "
securityresources
| where type == 'microsoft.security/securescores'
| project score = properties.score.current, max = properties.score.max, pourcentage = properties.score.percentage"
alerte "Liste vide ? Defender peut mettre jusqu'à 24 h à évaluer de nouvelles ressources."
