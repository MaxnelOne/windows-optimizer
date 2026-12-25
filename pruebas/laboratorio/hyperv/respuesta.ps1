# Arma el archivo de respuesta (autounattend.xml) y la ISO chica que lo lleva. Lo carga crear-vm.ps1.
# Todo es codigo propio o de Windows: el XML se escribe a mano y la ISO la arma IMAPI2FS, que viene con
# Windows. Solo ASCII.

# Lee la lista de imagenes de un install.wim sin DISM (que pide administrador): el encabezado WIM guarda
# en el byte 72 donde esta el XML de imagenes, sin comprimir y en UTF-16.
function Get-ImagenesWim([Parameter(Mandatory)][string]$Ruta) {
    $f = [IO.File]::OpenRead($Ruta)
    try {
        $b = New-Object byte[] 208
        if ($f.Read($b, 0, 208) -ne 208 -or [Text.Encoding]::ASCII.GetString($b, 0, 5) -cne 'MSWIM') { throw "no es un WIM: $Ruta" }
        $largo = [BitConverter]::ToInt64($b, 72) -band 0x00FFFFFFFFFFFFFF
        $desde = [BitConverter]::ToInt64($b, 80)
        if ($largo -le 0 -or $largo -gt 16MB) { throw "el XML del WIM tiene un largo raro: $largo" }
        $x = New-Object byte[] $largo
        $f.Position = $desde
        if ($f.Read($x, 0, $largo) -ne $largo) { throw 'no se pudo leer el XML del WIM' }
    }
    finally { $f.Dispose() }
    $xml = [xml]([Text.Encoding]::Unicode.GetString($x).TrimStart([char]0xFEFF))
    foreach ($i in $xml.WIM.IMAGE) {
        [pscustomobject]@{ Indice = [int]$i.INDEX; Nombre = $i.NAME; Edicion = $i.WINDOWS.EDITIONID; Build = [int]$i.WINDOWS.VERSION.BUILD; Idioma = "$($i.WINDOWS.LANGUAGES.LANGUAGE)"; Instalacion = "$($i.WINDOWS.INSTALLATIONTYPE)" }
    }
}

# El XML de respuesta. Todos los valores salen de los parametros: misma entrada, mismo texto.
function New-Respuesta {
    param(
        [Parameter(Mandatory)][int]$Indice,
        [Parameter(Mandatory)][string]$Usuario,
        [Parameter(Mandatory)][string]$Clave,
        [Parameter(Mandatory)][string]$Equipo,
        [Parameter(Mandatory)][string]$Marca,
        # Idioma de la imagen (tiene que estar en ella): es-MX, es-ES o en-US
        [ValidateSet('es-MX', 'es-ES', 'en-US')][string]$Idioma = 'es-MX',
        # Clave de instalacion; vacia para las ediciones de evaluacion, que no piden clave
        [string]$ClaveProducto = ''
    )
    foreach ($v in $Usuario, $Clave, $Equipo, $Marca) { if ($v -notmatch '^[A-Za-z0-9-]+$') { throw "valor no admitido en el archivo de respuesta: $v" } }
    if ($ClaveProducto -and $ClaveProducto -notmatch '^([A-Z0-9]{5}-){4}[A-Z0-9]{5}$') { throw "clave de producto con forma rara: $ClaveProducto" }
    $idioma = $Idioma
    $teclado = @{ 'es-MX' = '080a:0000080a'; 'es-ES' = '040a:0000040a'; 'en-US' = '0409:00000409' }[$Idioma]
    $grupo = if ($Idioma -like 'es-*') { 'Administradores' } else { 'Administrators' }
    $claveXml = if ($ClaveProducto) { "<ProductKey><Key>$ClaveProducto</Key><WillShowUI>Never</WillShowUI></ProductKey>" } else { '<ProductKey><Key></Key><WillShowUI>OnError</WillShowUI></ProductKey>' }
    $c = 'processorArchitecture="amd64" publicKeyToken="31bf3856ad364e35" language="neutral" versionScope="nonSxS"'
    # Comandos del paso specialize, como SYSTEM y antes de la primera sesion
    $comandos = @(
        # La marca que el control del laboratorio busca para saber que esta es nuestra VM de Hyper-V
        "reg.exe add HKLM\SOFTWARE\OptLabHyperV /v Id /t REG_SZ /d $Marca /f",
        # Por si la configuracion inicial insiste con la red: la instalacion es sin internet
        'reg.exe add HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\OOBE /v BypassNRO /t REG_DWORD /d 1 /f',
        # La VM no se suspende sola en medio de una prueba. La hibernacion queda como viene
        'powercfg.exe /change standby-timeout-ac 0',
        'powercfg.exe /change monitor-timeout-ac 0'
    )
    $orden = 0
    $sync = ($comandos | ForEach-Object {
            $orden++
            "        <RunSynchronousCommand wcm:action=`"add`"><Order>$orden</Order><Path>$_</Path></RunSynchronousCommand>"
        }) -join "`n"
    @"
<?xml version="1.0" encoding="utf-8"?>
<unattend xmlns="urn:schemas-microsoft-com:unattend" xmlns:wcm="http://schemas.microsoft.com/WMIConfig/2002/State">
  <settings pass="windowsPE">
    <component name="Microsoft-Windows-International-Core-WinPE" $c>
      <SetupUILanguage><UILanguage>$idioma</UILanguage></SetupUILanguage>
      <InputLocale>$teclado</InputLocale>
      <SystemLocale>$idioma</SystemLocale>
      <UILanguage>$idioma</UILanguage>
      <UserLocale>$idioma</UserLocale>
    </component>
    <component name="Microsoft-Windows-Setup" $c>
      <DynamicUpdate><Enable>false</Enable><WillShowUI>Never</WillShowUI></DynamicUpdate>
      <DiskConfiguration>
        <WillShowUI>OnError</WillShowUI>
        <Disk wcm:action="add">
          <DiskID>0</DiskID>
          <WillWipeDisk>true</WillWipeDisk>
          <CreatePartitions>
            <CreatePartition wcm:action="add"><Order>1</Order><Type>EFI</Type><Size>100</Size></CreatePartition>
            <CreatePartition wcm:action="add"><Order>2</Order><Type>MSR</Type><Size>16</Size></CreatePartition>
            <CreatePartition wcm:action="add"><Order>3</Order><Type>Primary</Type><Extend>true</Extend></CreatePartition>
          </CreatePartitions>
          <ModifyPartitions>
            <ModifyPartition wcm:action="add"><Order>1</Order><PartitionID>1</PartitionID><Format>FAT32</Format><Label>Sistema</Label></ModifyPartition>
            <ModifyPartition wcm:action="add"><Order>2</Order><PartitionID>2</PartitionID></ModifyPartition>
            <ModifyPartition wcm:action="add"><Order>3</Order><PartitionID>3</PartitionID><Format>NTFS</Format><Label>Windows</Label><Letter>C</Letter></ModifyPartition>
          </ModifyPartitions>
        </Disk>
      </DiskConfiguration>
      <ImageInstall>
        <OSImage>
          <InstallFrom><MetaData wcm:action="add"><Key>/IMAGE/INDEX</Key><Value>$Indice</Value></MetaData></InstallFrom>
          <InstallTo><DiskID>0</DiskID><PartitionID>3</PartitionID></InstallTo>
          <WillShowUI>OnError</WillShowUI>
        </OSImage>
      </ImageInstall>
      <UserData>
        <AcceptEula>true</AcceptEula>
        $claveXml
      </UserData>
    </component>
  </settings>
  <settings pass="specialize">
    <component name="Microsoft-Windows-Shell-Setup" $c>
      <ComputerName>$Equipo</ComputerName>
      <TimeZone>UTC</TimeZone>
    </component>
    <component name="Microsoft-Windows-Deployment" $c>
      <RunSynchronous>
$sync
      </RunSynchronous>
    </component>
  </settings>
  <settings pass="oobeSystem">
    <component name="Microsoft-Windows-International-Core" $c>
      <InputLocale>$teclado</InputLocale>
      <SystemLocale>$idioma</SystemLocale>
      <UILanguage>$idioma</UILanguage>
      <UserLocale>$idioma</UserLocale>
    </component>
    <component name="Microsoft-Windows-Shell-Setup" $c>
      <OOBE>
        <HideEULAPage>true</HideEULAPage>
        <HideLocalAccountScreen>true</HideLocalAccountScreen>
        <HideOEMRegistrationScreen>true</HideOEMRegistrationScreen>
        <HideOnlineAccountScreens>true</HideOnlineAccountScreens>
        <HideWirelessSetupInOOBE>true</HideWirelessSetupInOOBE>
        <ProtectYourPC>3</ProtectYourPC>
      </OOBE>
      <UserAccounts>
        <AdministratorPassword><Value>$Clave</Value><PlainText>true</PlainText></AdministratorPassword>
        <LocalAccounts>
          <LocalAccount wcm:action="add">
            <Name>$Usuario</Name>
            <Group>$grupo</Group>
            <Password><Value>$Clave</Value><PlainText>true</PlainText></Password>
          </LocalAccount>
        </LocalAccounts>
      </UserAccounts>
    </component>
  </settings>
</unattend>
"@ -replace "`r`n", "`n"
}

# Escribe una ISO (ISO 9660 + Joliet) con el contenido de una carpeta, con IMAPI2FS de Windows.
function New-IsoDeCarpeta([Parameter(Mandatory)][string]$Carpeta, [Parameter(Mandatory)][string]$Destino, [string]$Volumen = 'OPTLAB') {
    if (-not ('OptLab.EscritorIso' -as [type])) {
        Add-Type -TypeDefinition @'
using System;
using System.IO;
using System.Runtime.InteropServices;
using System.Runtime.InteropServices.ComTypes;
namespace OptLab {
    public static class EscritorIso {
        // Vuelca el IStream que devuelve IMAPI2FS a un archivo
        public static void Guardar(object flujo, string ruta) {
            IStream s = (IStream)flujo;
            byte[] b = new byte[1 << 16];
            IntPtr leidos = Marshal.AllocHGlobal(4);
            try {
                using (FileStream f = new FileStream(ruta, FileMode.CreateNew, FileAccess.Write)) {
                    while (true) {
                        s.Read(b, b.Length, leidos);
                        int n = Marshal.ReadInt32(leidos);
                        if (n <= 0) break;
                        f.Write(b, 0, n);
                    }
                }
            } finally { Marshal.FreeHGlobal(leidos); }
        }
    }
}
'@
    }
    $fsi = New-Object -ComObject IMAPI2FS.MsftFileSystemImage
    $fsi.FileSystemsToCreate = 3   # ISO 9660 (1) + Joliet (2): Joliet guarda el nombre largo tal cual
    $fsi.VolumeName = $Volumen
    $fsi.Root.AddTree($Carpeta, $false)
    $r = $fsi.CreateResultImage()
    [OptLab.EscritorIso]::Guardar($r.ImageStream, $Destino)
}
