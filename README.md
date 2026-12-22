# Lab Active Directory sous Hyper-V

Infrastructure Windows d'une petite entreprise fictive, entièrement virtualisée sur un poste personnel : contrôleur de domaine Windows Server 2022 (AD DS, DNS, DHCP), poste client Windows 11 joint au domaine, comptes et partages créés par scripts PowerShell, droits selon la méthode AGDLP et stratégies de groupe.

> **Projet personnel de laboratoire**, réalisé en décembre 2026 en complément de mon Bachelor 3 Administrateur Systèmes, Réseaux et Cybersécurité (IMIE Paris). Les utilisateurs sont fictifs.

📄 **[Rapport complet du projet (PDF, 26 pages)](docs/rapport-lab-active-directory.pdf)** : architecture, mise en œuvre, sécurité, tests et dépannage.

![Architecture du lab](docs/architecture.svg)

## Ce que fait le lab

| Domaine | Réalisation |
|---|---|
| Virtualisation | Hyper-V, 2 VM de génération 2, commutateur interne `LAB-NAT` + NAT, TPM virtuel, points de contrôle |
| Services réseau | Adresse fixe du DC, DNS intégré à AD avec redirecteurs, étendue DHCP `192.168.10.100–200` |
| Annuaire | Forêt `lab.local`, OU par service (Direction, Comptabilité, Informatique, Commercial), `redircmp` vers l'OU Ordinateurs |
| Automatisation | 8 comptes créés depuis un CSV, 5 partages créés avec groupes et droits NTFS |
| Sécurité | AGDLP, héritage NTFS coupé, énumération basée sur l'accès, mots de passe de 12 caractères, verrouillage après 5 erreurs |
| GPO | `U_Lecteurs_Reseau` (S: commun + T: du service par ciblage de groupe), `U_Restriction_PanneauConfig` (services non IT) |

## Plan d'adressage

| Élément | Adresse |
|---|---|
| Réseau | 192.168.10.0/24 |
| Passerelle (hôte) | 192.168.10.1 |
| SRV-DC01 — DC, DNS, DHCP | 192.168.10.10 (fixe) |
| Plage DHCP | 192.168.10.100 à 192.168.10.200 |
| Domaine | `lab.local` (NetBIOS `LAB`) |

## Scripts

| Fichier | Rôle |
|---|---|
| [`scripts/Creer-Utilisateurs.ps1`](scripts/Creer-Utilisateurs.ps1) | Lit `utilisateurs.csv`, crée chaque compte dans l'OU de son service, crée au besoin le groupe global `GG_<Service>` et y ajoute le compte. Identifiant `p.nom`, changement de mot de passe imposé, aucun doublon si le script est relancé. |
| [`scripts/Creer-Partages.ps1`](scripts/Creer-Partages.ps1) | Pour chaque service et pour `Commun` : groupe de domaine local `DL_Partage_<Service>_RW`, imbrication des groupes globaux, dossier avec droits NTFS redéfinis (SIDs, indépendant de la langue), partage SMB avec énumération basée sur l'accès. |
| [`scripts/utilisateurs.csv`](scripts/utilisateurs.csv) | Liste des 8 salariés fictifs (`Prenom;Nom;Service;Fonction`). |

Utilisation, sur le contrôleur de domaine, dans PowerShell administrateur (les OU `LAB`, `Utilisateurs`, `Groupes`, `Ordinateurs` et les OU de service doivent exister) :

```powershell
& C:\Scripts\Creer-Utilisateurs.ps1 -Csv C:\Scripts\utilisateurs.csv   # demande le mot de passe initial (masqué)
& C:\Scripts\Creer-Partages.ps1
```

<p>
  <img src="docs/captures/utilisateurs.png" alt="Exécution de Creer-Utilisateurs.ps1" width="49%">
  <img src="docs/captures/partages.png" alt="Exécution de Creer-Partages.ps1" width="49%">
</p>

## Tests de validation

Compte de test : `LAB\s.dubois` (Comptabilité), connecté sur PC-CLIENT01.

| Test | Résultat |
|---|---|
| Ouverture de session domaine | ✅ `whoami` → `lab\s.dubois` |
| Lecteurs réseau | ✅ uniquement `Commun (S:)` et `Comptabilite (T:)` |
| Restriction GPO | ✅ Panneau de configuration bloqué |
| Cloisonnement AGDLP | ✅ accès refusé à `\\SRV-DC01\Direction` |
| Verrouillage de compte | ✅ `BadLogonCount : 5`, `LockedOut : True` |

<p>
  <img src="docs/captures/test-lecteurs.png" alt="Lecteurs S: et T: de Sophie Dubois" width="49%">
  <img src="docs/captures/mappages.png" alt="Mappages de lecteurs dans la GPO" width="49%">
</p>
<p>
  <img src="docs/captures/test-restriction.png" alt="Panneau de configuration bloqué" width="49%">
  <img src="docs/captures/test-refus.png" alt="Accès refusé au dossier Direction" width="49%">
</p>

## Journal de dépannage

1. **Ping vers Internet OK mais TCP en échec depuis `LAB-NAT`** — isolé en testant un second chemin (Default Switch) qui fonctionne : problème propre au NAT du lab, contourné pour activer Windows. Non bloquant pour AD.
2. **Mot de passe refusé, compte verrouillé** — `BadLogonCount : 5` sur le DC : les tentatives arrivaient, la saisie était faussée par une disposition de clavier différente entre hôte et VM. Déverrouillage et réinitialisation depuis le serveur.

   <img src="docs/captures/verrouillage.png" alt="Compte verrouillé après 5 tentatives" width="60%">

3. **Poste introuvable dans AD** — joint sous un nom automatique (`DESKTOP-…`) : identifié avec `Get-ADComputer -Filter *`, renommé avec `Rename-Computer -DomainCredential`.
4. **Connexion refusée par les Services Bureau à distance** — la session étendue Hyper-V passe par RDP, réservé par défaut aux administrateurs : passage en session de base.

## Pistes d'amélioration

Second contrôleur de domaine et basculement DHCP · résolution du NAT puis WSUS · sauvegarde et restauration de l'état système · pare-feu pfSense · collecte des journaux de sécurité.

## Auteur

**Samakoun Kamissoko** — étudiant en Bachelor 3 Administrateur Systèmes, Réseaux et Cybersécurité · [Portfolio](https://samakoun-dev.github.io) · [LinkedIn](https://www.linkedin.com/in/samakoun-kamissoko)
