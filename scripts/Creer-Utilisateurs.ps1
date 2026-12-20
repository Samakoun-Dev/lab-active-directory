# Creer-Utilisateurs.ps1 - Cree les comptes AD a partir d'un CSV (Prenom;Nom;Service;Fonction)
# Lab Active Directory - Samakoun Kamissoko
param([string]$Csv = "C:\Scripts\utilisateurs.csv")
Import-Module ActiveDirectory
$base = "DC=lab,DC=local"
$mdp  = Read-Host -AsSecureString "Mot de passe initial des comptes"

Import-Csv $Csv -Delimiter ';' | ForEach-Object {
    $login = ($_.Prenom.Substring(0,1) + "." + $_.Nom).ToLower()
    $ou    = "OU=$($_.Service),OU=Utilisateurs,OU=LAB,$base"
    $grp   = "GG_$($_.Service)"

    # Groupe du service : cree s'il n'existe pas encore
    if (-not (Get-ADGroup -Filter "Name -eq '$grp'")) {
        New-ADGroup -Name $grp -GroupScope Global -GroupCategory Security -Path "OU=Groupes,OU=LAB,$base"
    }
    # Compte deja present : on ne l'ecrase pas
    if (Get-ADUser -Filter "SamAccountName -eq '$login'") {
        Write-Host "Existe deja : $login" -ForegroundColor Yellow; return
    }
    New-ADUser -Name "$($_.Prenom) $($_.Nom)" -GivenName $_.Prenom -Surname $_.Nom `
        -SamAccountName $login -UserPrincipalName "$login@lab.local" `
        -Title $_.Fonction -Department $_.Service -Path $ou `
        -AccountPassword $mdp -ChangePasswordAtLogon $true -Enabled $true
    Add-ADGroupMember -Identity $grp -Members $login
    Write-Host "Cree : $login ($($_.Service))" -ForegroundColor Green
}
