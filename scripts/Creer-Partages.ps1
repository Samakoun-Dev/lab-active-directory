# Creer-Partages.ps1 - Dossiers partages par service selon AGDLP
# Lab Active Directory - Samakoun Kamissoko
$base  = "DC=lab,DC=local"
$grpOU = "OU=Groupes,OU=LAB,$base"
$auth  = (New-Object Security.Principal.SecurityIdentifier "S-1-5-11").Translate([Security.Principal.NTAccount]).Value
$services = "Direction","Comptabilite","Informatique","Commercial"
$inh = "ContainerInherit,ObjectInherit"
New-Item C:\Partages -ItemType Directory -Force | Out-Null

foreach ($s in $services + "Commun") {
    $dl = "DL_Partage_${s}_RW"
    if (-not (Get-ADGroup -Filter "Name -eq '$dl'")) {
        New-ADGroup -Name $dl -GroupScope DomainLocal -GroupCategory Security -Path $grpOU
    }
    # A-G-DL : les groupes globaux des services deviennent membres du groupe domaine local
    if ($s -eq "Commun") { $services | ForEach-Object { Add-ADGroupMember $dl -Members "GG_$_" } }
    else { Add-ADGroupMember $dl -Members "GG_$s" }

    # Dossier + droits NTFS : SYSTEM et Administrateurs en controle total, le groupe DL en modification
    $path = "C:\Partages\$s"
    New-Item $path -ItemType Directory -Force | Out-Null
    $acl = Get-Acl $path
    $acl.SetAccessRuleProtection($true, $false)
    $acl.Access | ForEach-Object { $acl.RemoveAccessRule($_) | Out-Null }
    foreach ($sid in "S-1-5-18","S-1-5-32-544") {
        $acl.AddAccessRule((New-Object Security.AccessControl.FileSystemAccessRule((New-Object Security.Principal.SecurityIdentifier $sid),"FullControl",$inh,"None","Allow")))
    }
    $acl.AddAccessRule((New-Object Security.AccessControl.FileSystemAccessRule("LAB\$dl","Modify",$inh,"None","Allow")))
    Set-Acl $path $acl

    # Partage reseau : ouvert aux utilisateurs authentifies, NTFS fait le filtrage ;
    # l'enumeration basee sur l'acces masque les dossiers non autorises
    if (-not (Get-SmbShare -Name $s -ErrorAction SilentlyContinue)) {
        New-SmbShare -Name $s -Path $path -ChangeAccess $auth -FolderEnumerationMode AccessBased | Out-Null
    }
    Write-Host "Partage \\SRV-DC01\$s -> $dl" -ForegroundColor Green
}
