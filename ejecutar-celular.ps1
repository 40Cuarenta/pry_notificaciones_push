param([string]$Dispositivo)

$ErrorActionPreference = 'Stop'
$adb = (Get-Command adb.exe).Source
if (-not $Dispositivo) {
    $lista = @(& $adb devices -l | ForEach-Object {
        if ($_ -match '^(?!emulator-)(\S+)\s+device\s+.*\busb:') { $Matches[1] }
    })
    # Algunas versiones de ADB en Windows omiten el campo usb.
    if ($lista.Count -eq 0) {
        $lista = @(& $adb devices | ForEach-Object {
            if ($_ -match '^(?!emulator-)([a-zA-Z0-9]+)\s+device\s*$') { $Matches[1] }
        })
    }
    if ($lista.Count -ne 1) {
        throw 'Conecta y desbloquea un solo celular, activa la depuracion USB y acepta el aviso. Si hay varios, usa -Dispositivo con el ID de adb devices.'
    }
    $Dispositivo = $lista[0]
}

try {
    $salud = Invoke-RestMethod 'http://127.0.0.1:8080/salud' -TimeoutSec 3
    if ($salud.estado -ne 'ok') { throw 'Respuesta inesperada.' }
} catch {
    throw 'Primero inicia la API en otra terminal: cd api y npm run iniciar.'
}

& $adb -s $Dispositivo reverse tcp:8080 tcp:8080
if ($LASTEXITCODE -ne 0) { throw 'No se pudo conectar el celular con la API por USB.' }
Push-Location $PSScriptRoot
try {
    & flutter run -d $Dispositivo --dart-define=API_URL=http://127.0.0.1:8080
    exit $LASTEXITCODE
} finally {
    Pop-Location
}
