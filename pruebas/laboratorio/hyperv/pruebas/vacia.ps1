# Corrida vacia: solo pasa el control. Sirve para medir lo que tarda el laboratorio por si mismo. Solo ASCII.
$ErrorActionPreference = 'Stop'
Import-Module "$PSScriptRoot\..\..\vm\control.psm1" -Force
Assert-Laboratorio
exit 0
