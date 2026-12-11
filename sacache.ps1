[console]::OutputEncoding = [System.Text.Encoding]::UTF-8

function monitor-sistema {
    clear-host
    write-host "=== MONITOR DE SALUD ===" -ForegroundColor Cyan

    $os = Get-CimInstance Win32_OperatingSystem
    $ramtotalGB = [math]::Round($os.TotalVisibleMemorySize / 1MB, 2)
    $ramlibreGB = [math]::Round($os.FreePhysicalMemory / 1MB, 2)
    $ramusadaGB = [math]::Round($ramtotalGB - $ramlibreGB, 2)
    $porcentajeRam = [math]::Round(($ramusadaGB / $ramtotalGB) * 100, 1)
    $ramAntes = $ramlibreGB


    write-host "memoria RAM: $ramusadaGB GB / $ramtotalGB GB ($porcentajeRam% en uso)" -ForegroundColor yellow

    $bloquesllenos = [math]::Round(($porcentajeRam / 100) * 20)
    $bloquesvacios = 20 - $bloquesllenos
    $barra = "[" + ("#" * $bloquesllenos) + ("-" * $bloquesvacios)

    $colorbarra = "Green"
    if ($porcentajeRam -gt 80) { $colorbarra = "Red" }
    elseIf ($porcentajeRam -gt 60) { $colorbarra = "Yellow" }
    
    



    
    write-host "top 7 programas que mas memoria consumen:" -ForegroundColor cyan
    $grupos = @(get-process | group-object processname | ForEach-object {
        [PSCustomObject]@{
            Nombre = $_.Name
            instancias = $_.count
            memoriaMB = [math]::Round(($_.group | Measure-Object -Property WorkingSet64 -Sum).Sum / 1MB, 1)
        }
        
    
    } | sort-Object MemoriaMB -Descending | select-object -first 7)

    for ($i = 0; $i -lt $grupos.Count; $i++) {
        $g = $grupos[$i]
        Write-host "$($i + 1). $($g.Nombre) ($($g.instancias) procesos) - [$($g.memoriaMB) MB]" -ForegroundColor White
    }

    write-host "[1-7] cerrar todas las ventanas de ese programa" -foregroundcolor yellow
    write-host "[8] liberar memoria inactiva (modo boost)" -foreground  Green
    write-host "[0] volver al menu principal" -foregroundcolor Gray

    $accion = read-host "elegi una accion"

    if ($accion -match '^[1-7]$'){
        $elegido = $grupos[[int]$accion - 1]
        $conf = read-host "seguro que queres cerrar todo '$($elegido.Nombre)'? (s/n)"
        if ($conf -eq "s"){
            Stop-Process -Name $elegido.Nombre -force -ErrorAction silentlyContinue
            Start-Sleep -Seconds 1
            $ramahora = [math]::Round((Get-CimInstance Win32_OperatingSystem).FreePhysicalMemory / 1MB, 2)
            $ahorrado = [math]::Round($ramahora - $ramAntes, 2)
            if ($ahorrado -lt 0){ $ahorrado = 0}
            Write-host "-programa cerrado liberaste $ahorrado GB de RAM-" -foregroundcolor Green
            
        }
    }elseif ($accion -eq "8"){
        write-host "optimizando memoria del sistema..." -foregroundcolor yellow
        [System.GC]::Collect()
        [System.GC]::waitforpendingfinalizers()
        write-host "memoria optimizada" -foregroundcolor green
    }
}





function Ver-espaciolibre {

    $disco = Get-PSDrive C
    return [math]::Round($disco.Free / 1GB, 2)    

}

function limpiar-temporales {    
    write-host "limpiando archivos temporales..." -ForegroundColor Yellow
    remove-item -Path "$env:TEMP\*" -Recurse -Force -ErrorAction SilentlyContinue
    remove-item -Path "C:\Windows\Temp\*" -Recurse -Force -ErrorAction SilentlyContinue
    write-host "      archivos temporales eliminados" -ForegroundColor Green

}

function Buscar-archivos-pesados {
    write-host "buscando archivos mayores a 100MB en descargas ..." -ForegroundColor Yellow
    
    $pesados = @(Get-ChildItem -Path "$HOME\Downloads" -Recurse -File -ErrorAction SilentlyContinue | Where-Object { $_.Length -gt 100MB })
  
    if ($pesados.count -eq 0) {
        write-host "      no se encontraron archivos mayores a 100MB" -ForegroundColor Green
        return
    } 
    write-host "archivos encontrados:" -ForegroundColor cyan
    for ( $i = 0; $i -lt $pesados.Count; $i++) {
        $tamanoMB = [math]::Round($pesados[$i].Length / 1MB, 2)
        write-host "$($i + 1). $($pesados[$i].Name) - [$tamanoMB MB]" -ForegroundColor white
    }
    write-host "volver al menu principal sin borrar nada " -ForegroundColor gray
    $eleccion = Read-Host "escribi el numero del archivo que queres eliminar"


    if ($eleccion -match '^\d+$' -and [int]$eleccion -gt 0 -and [int]$eleccion -le $pesados.count){
        $archivoelegido = $pesados[[int]$eleccion - 1]
        $confirmar =read-host "estas seguro de que queres eliminar '$($archivoelegido.Name)' para siempre? (s/n)"
        
        if ($confirmar -eq "s") {
            Remove-Item -Path $archivoelegido.FullName -Force -ErrorAction SilentlyContinue
            write-host "archivo eliminado con exito" -ForegroundColor Green
        } else {
            write-host "cancelado. no se borro nada" -ForegroundColor Red
        }
    
    }elseif ($eleccion -ne "0") {
        write-host "numero invalido." -ForegroundColor Red
       
    }


}
function limpiar-navegadores {
    write-host "limpiando cache de chrome y edge..." -ForegroundColor Yellow
    $chrome = "$env:LOCALAPPDATA\Google\Chrome\User Data\Default\Cache\Cache_Data\*"
    $edge = "$env:LOCALAPPDATA\Microsoft\Edge\User Data\Default\Cache\Cache_Data\*"

    Remove-Item -Path "$chrome\*" -Recurse -Force -ErrorAction SilentlyContinue
    Remove-Item -Path "$edge\*" -Recurse -Force -ErrorAction SilentlyContinue
    write-host "cache de navegadores eliminada" -ForegroundColor Green
}



#menu principal    
Clear-Host
$espacioInicial = Ver-espaciolibre

do {
    Write-Host "====================================================" -ForegroundColor Cyan
    Write-Host "             SACACHE - Liberador de espacio         " -ForegroundColor Cyan
    Write-Host "====================================================" -ForegroundColor Cyan

    Write-Host "1. Limpiar archivos temporales"
    Write-Host "2. limpiar cache de navegadores"
    Write-Host "3. buscar archivos pesados en descargas(+100MB)"
    Write-Host "4. Monitor de RAM y procesos pesados"
    write-Host "5. hacer limpieza COMPLETA(todo lo anterior)"
    Write-Host "6. Salir"

    $opcion = Read-Host "elegi una opcion (1-6)"

    switch ($opcion) {
        1 { limpiar-temporales}
        2 { limpiar-navegadores}
        3 { buscar-archivos-pesados}
        4 { monitor-sistema}
        5 { 
         limpiar-temporales
         limpiar-navegadores
         buscar-archivos-pesados
         }
        6 { 
            $espacioFinal = Ver-espaciolibre
            $espacioAhorrado = [math]::Round($espacioFinal - $espacioInicial, 2)
            if ($espacioAhorrado -lt 0) { $espacioAhorrado = 0 }
                Write-Host "listo liberaste $espacioAhorrado GB en total ¡chau!" -ForegroundColor cyan
        
        }
        default { Write-Host "Opción no válida. Intente nuevamente." -ForegroundColor Red }
    }

} while ($opcion -ne 6)



#QUE ES SACACHE?
#SACACHE es un script en PowerShell que permite liberar espacio en disco de manera sencilla
#tiene varias funciones que ayudan a liberar espacio, como limpiar archivos temporales, limpiar la cache de navegadores y buscar archivos pesados en la carpeta de descargas.
#REQUISITOS
#sistema operativo: Windows 10 o superior
#PowerShell 5.1 o superior(ya viene preinstalado en Windows)
#INSTALACION
#1. abri poweershell en la carpeta donde descargaste el script
#2.si es tu primera vez corriendo scripts, ejecuta: set-executionpolicy -scope currentuser -executionpolicy remotesigned
#3. ejecuta el script con: .\sacache.ps1