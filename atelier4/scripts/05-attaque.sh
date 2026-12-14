#!/usr/bin/env bash
# Atelier 4 · étape 5 · SIMULATION d'un rançongiciel sur le compte de stockage de démonstration.
# Ce script n'est pas un logiciel malveillant : il écrase 10 fichiers de test par du texte
# illisible, en supprime 10 autres et dépose une « demande de rançon ». Rien d'autre.
source "$(dirname "$0")/_commun.sh"
exiger_az
SA="$(lire sa)"
read -r -p "Simuler l'attaque sur $SA/$CONTENEUR (abonnement $(az account show --query name -o tsv)) ? (oui/non) " R
[ "$R" = "oui" ] || stop "Abandon"

T0="$(maintenant)"; memo t0 "$T0"
echo "T0 (début de l'attaque) : $T0"
sleep 2     # marge pour que T0 précède strictement la première modification

etape "« Chiffrement » de facture-01 à facture-10"
TMP="$(mktemp)"
for i in $(seq -w 1 10); do
  head -c 600 /dev/urandom | base64 > "$TMP"
  az storage blob upload --account-name "$SA" -c "$CONTENEUR" -n "facture-$i.txt" -f "$TMP" \
    --overwrite --auth-mode login -o none && echo "  écrasé : facture-$i.txt"
done

etape "Suppression de facture-11 à facture-20"
for i in $(seq 11 20); do
  az storage blob delete --account-name "$SA" -c "$CONTENEUR" -n "facture-$i.txt" --auth-mode login -o none \
    && echo "  supprimé : facture-$i.txt"
done

etape "Dépôt de la demande de rançon"
printf 'Vos fichiers sont chiffrés. (Simulation pédagogique INF250, aucune rançon à payer.)\n' > "$TMP"
az storage blob upload --account-name "$SA" -c "$CONTENEUR" -n "LISEZ-MOI-RANCON.txt" -f "$TMP" --overwrite --auth-mode login -o none

T1="$(maintenant)"; memo t1 "$T1"
ok "Attaque simulée de $T0 à $T1"
echo "Suivi : la règle s'exécute toutes les 5 minutes ; les journaux mettent quelques minutes à arriver."
echo "Comptez 10 à 20 minutes avant l'incident dans le portail Defender."
