# Lector genérico de un .scx de VFP vía VFPOLEDB.
# VFPOLEDB.1 solo existe en 32 bits en esta máquina -> este script debe
# invocarse con el PowerShell de SysWOW64, no con el de 64 bits:
#   & "$env:WINDIR\SysWOW64\WindowsPowerShell\v1.0\powershell.exe" -NoProfile `
#       -ExecutionPolicy Bypass -File dump_scx.ps1 -Folder <carpeta> -FileName <archivo.scx> -OutJson <salida.json>
#
# Ver migracion-vfp-web.md sección 6 y migracion-vfp/objetos/esquema-extraccion.md
# para el detalle de por qué se necesita esta técnica (los .scx son tablas DBF).
param(
    [Parameter(Mandatory=$true)][string]$Folder,
    [Parameter(Mandatory=$true)][string]$FileName,
    [Parameter(Mandatory=$true)][string]$OutJson
)

$connStr = "Provider=VFPOLEDB.1;Data Source=$Folder;Collating Sequence=machine;"
$conn = New-Object -ComObject ADODB.Connection
$conn.Open($connStr)

$rs = New-Object -ComObject ADODB.Recordset
$rs.CursorType = 3  # adOpenStatic (necesario para poder recorrer y no solo streamear hacia adelante)
$rs.Open("SELECT * FROM $FileName", $conn)

$rows = @()
if (-not $rs.EOF) { $rs.MoveFirst() }
while (-not $rs.EOF) {
    $row = @{}
    for ($i = 0; $i -lt $rs.Fields.Count; $i++) {
        $f = $rs.Fields.Item($i)
        $val = $f.Value
        if ($val -eq $null) { $val = "" }
        $row[$f.Name] = "$val"
    }
    # descarta filas "tombstone" (borrados lógicos que VFPOLEDB no filtra solo)
    if ($row["objname"] -ne "" -or $row["baseclass"] -ne "") {
        $rows += New-Object PSObject -Property $row
    }
    $rs.MoveNext()
}
$rs.Close()
$conn.Close()

$rows | ConvertTo-Json -Depth 5 | Out-File -FilePath $OutJson -Encoding utf8
Write-Host "Wrote $($rows.Count) rows to $OutJson"
