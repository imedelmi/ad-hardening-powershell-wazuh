# Durcissement d'Active Directory avec PowerShell et supervision Wazuh

Projet d'intégration réalisé à l'ISET Zaghouan (2025/2026) dans un
laboratoire virtuel isolé.

## Objectif
Vérifier si un domaine Active Directory ne fait que détecter une attaque
par force brute ou s'il la bloque, puis le durcir avec un script PowerShell.

## Architecture
- DC01 : Windows Server 2019 (AD DS, DNS), domaine lab-soc.local
- CLIENT01 : poste Windows 10 membre du domaine
- Serveur Wazuh : supervision (Amazon Linux 2023)

## Mesures de durcissement
| Mesure | Avant | Après |
|---|---|---|
| LLMNR | Actif | Désactivé |
| SMBv1 | Désactivé | Désactivé (vérifié) |
| Longueur minimale du mot de passe | 7 | 12 |
| Seuil de verrouillage | 0 (aucun) | 5 échecs |
| Durée de verrouillage | 10 min | 15 min |

## Utilisation
Sur le contrôleur de domaine, en PowerShell administrateur (le dossier
`C:\Projet` doit exister, le journal y est écrit) :

    powershell -ExecutionPolicy Bypass -File Hardening.ps1 -Mode Audit
    powershell -ExecutionPolicy Bypass -File Hardening.ps1 -Mode Apply

Le mode Audit ne modifie rien. Le mode Apply applique les mesures et
écrit un journal horodaté dans `C:\Projet\hardening_log.txt`.

## Détection Wazuh
Deux règles dans `wazuh/local_rules.xml` : 100110 (échec Kerberos,
événement 4771) et 100111 (5 échecs en 2 minutes, MITRE T1110).

## Résultats
Avant : attaque détectée, compte non verrouillé.
Après : compte verrouillé (événement 4740), attaque toujours détectée.

## Limites
- Test lancé depuis le contrôleur de domaine lui-même
- Un seul compte testé, un seul contrôleur de domaine
- Pas de règle Wazuh dédiée à l'événement 4740

## Avertissement
Ce script modifie la configuration du domaine. À utiliser uniquement dans
un laboratoire isolé ou sur des systèmes que tu administres, et à tester
d'abord sur une copie.
