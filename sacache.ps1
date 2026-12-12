[console]::OutputEncoding = [System.Text.Encoding]::UTF-8

function buscar-duplicado{
    write-host "buscando archivos duplicados en descargas..."
    Write-host "esto puede tarda unos minutos..."

    $ruta = "$env:USERPROFILE\Downloads"
    if (-not (Test-Path $ruta)){
        write-host "no se encontro la carpeta descargas." foregroundcolor Red
        return
    }

    $archivos = Get-ChildItem -path $ruta -File -ErrorAction silentlyContinue
    $archivos = $archivos | Group-Object length | Where-Object { $_.Count -gt 1 } | foreach-Object { $_.Group }
    $vistos = @{}
    $duplicados = @()

    foreach ($archivo in $archivos) {
        $hash = (Get-FileHash -path  $archivo.FullName -algorithm MD5 -ErrorAction SilentlyContinue).Hash

        if ($hash) {
            if ($vistos.ContainsKey($Hash)){
                $duplicados += $archivo 

            }else {
                $vistos[$hash] = $archivo.FullName
            }
        }
    }

    if ($duplicados.count -eq 0) {
        Write-host "no se encontraron archivos duplicados"
        return
    }
    write-host "copias duplicadas encontradas:" -Foregroundcolor cyan
    for ($i = 0; $i -lt $duplicados.Count; $i++){
        Write-host "$($i + 1). $($duplicados[$i].Name)  ($($duplicados[$i].fullname))" -foregroundcolor White
    }


    $confirmar = read-host "queres eliminar TODAS estas copias duplicadas? (s/n)"
    if ($confirmar -eq "s"){
        foreach ($dup  in $duplicados) {
            Remove-Item -Path $dup.Fullname -Force -ErrorAction SilentlyContinue 
        }
        write-host "copias duplicadas eliminidas con exito :D" -foregroundcolor Green

    }else{
        write-host "cancelado. no borro nada." -foregroundcolor yellow
    }
}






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

    #sixsevennn676767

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


function diagnostico-red {
    clear-host
    write-host "=== DIAGNOSTICO Y REPARACION DE RED ===" -foregroundcolor cyan
    
    
    write-host "[+] obteniendo datos de red local..." -foregroundcolor yellow
    $iplocal = (Get-NetIPAddress -AddressFamily IPv4 | where-object { $_.InterfaceAlias -notlike "*Loopback*" -and $_.IPAddress -notlike "169.254.*"} | select-object -first 1).IPAddress
    write-host "     tu ip local (IPv4): $iplocal"

    write-host "probando latencia(ping contra 8.8.8.8...)" -foregroundcolor yellow
    $pings = Test-Connection -ComputerName 8.8.8.8 -count 4 -ErrorAction SilentlyContinue

    if ($pings) {
        $promedio = [math]::Round(($pings | measure-Object ResponseTime -Average).Average, 1)
        $colorPing = if ($promedio -lt 50) { "Green" }elseif ($promedio -lt 120) {"yellow"} else { "red" }
        write-host "    ping promedio: $promedio ms (4 paquetes recibidos)" -foregroundcolor $colorPing
    } else {
        write-host "     sin conexion a internet o ping bloqueado." -foregroundcolor red
    }

    $limpiar = read-host "queres limpiar la cache de DNS para  acelerar/destrabar la red? (s/n)"
    if ($limpiar -eq "s") {
        ipconfig /flushdns | Out-null
        write-host "    cache de DNS limpiada con exito" -foregroundcolor green
    }
}





function Mostrar-Menuflechas {
    param([string[]]$opciones)
    $seleccionado = 0

    do{
        Clear-host
        Write-host "==========================================" -foregroundcolor cyan
        write-host "         SACACHE-WINDOWS CLEANER          " -foregroundcolor cyan
        Write-host "==========================================" -foregroundcolor cyan
        Write-host "espacio libre en C:\ : $(Ver-Espaciolibre) GB" -foregroundcolor white
        write-host "usa las flechas (arriba/abajo) y ENTER: " -foregroundcolor gray

        for ($i = 0; $i -lt $opciones.count; $i++) {
            if ($i -eq $seleccionado) {
                write-host " > $($opciones[$i]) " -foregroundcolor black -backgroundcolor cyan
            }else{
                write-host "     $($opciones[$i])" -foregroundcolor white
            }

        } 

        $tecla = $host.UI.RawUI.Readkey("NoEcho,IncludeKeyDown").VirtualKeyCode
        
        if ($tecla -eq 38){
            $seleccionado--
            if ($seleccionado -lt 0) { $seleccionado = $opciones.count - 1 }
        }
        elseif ($tecla -eq 40){
            $seleccionado++
            if ($seleccionado -ge $opciones.count){ $seleccionado = 0 }

        }
    } while ($tecla -ne 13)


    return $seleccionado
}

function limpieza-profunda{
    clear-host 
    Write-host "=== LIMPIEZA PROFUNDA DE WINDOWS Y APPS ===" -foregroundcolor cyan
    write-host "escaneando y limpiando carpetas ocultas del sistema..." -foregroundcolor yellow

    write-host "[1/5] limpiando archivos prefetch..." 
    Remove-Item -Path "C:\Windows\Prefetch\*" -Force -ErrorAction SilentlyContinue 

    write-host "[2/5] limpiando residuos de windows update..."
    Remove-Item -Path "C:\Windows\SoftwareDistribution\Download\*" -Recurse -Force -ErrorAction SilentlyContinue

    write-host "[3/5] limpiando cache de miniaturas(Thumbnails)..."
    Remove-Item -Path "$env:LOCALAPPDATA\Microsoft\Windows\Explorer\thumbcache_*.db" -Force -ErrorAction SilentlyContinue
    
    write-host "[4/5] limpiando volcado de errores (crashDumps)..."
    Remove-Item -Path "$env:LOCALAPPDATA\CrashDumps\*" -Recurse -Force -ErrorAction SilentlyContinue
    
    write-host "[5/5] limpiando cache oculta de discord y spotify..."
    Remove-Item -Path "$env:APPDATA\discord\Cache\Cache_Data\*" -Recurse -Force -ErrorAction SilentlyContinue
    Remove-Item -Path "$env:LOCALAPPDATA\Spotify\Storage\*" -Recurse -Force -ErrorAction SilentlyContinue

    write-host "limpieza profunda completada con exito" -foregroundColor green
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

function herramientas-extras {
    Clear-Host
    write-host "=== HERRAMIENTAS EXTRAS ==="
    write-host "1. Vaciar paperalera de reciclaje"
    write-host "2. abrir liberador de espacio en disco (de windows)"
    write-host "3. ver tiempo prendida de la PC y CPU"
    write-host "0. Volver menu"

    $op = Read-host "elegi una opcion (0-3)"

    switch ($op) {
        "1"{
            Write-host "vaciando papelera..." -foreground yellow
            clear-Recyclebin -confirm:$false -ErrorAction SilentlyContinue
            write-host "papelera limpia " -foregroundcolor green
        }
        "2"{
            write-host "abriendo herramientas de windows" -foregroundcolor yellow
            cleanmgr /lowdisk
        }
        "3"{
            $cpu = (Get-CimInstance Win32_Processor).Name
            $os = Get-CimInstance Win32_OperatingSystem
            $encendida = (Get-date) - $os.LastbootUpTime
            write-host "procesador: $cpu" 
            write-host "tiempo encendida: $($encendida.Days) dias, $($encendida.Hours) horas y $($encendida.Minutes) minutos" -foregroundcolor green
        }
        "0"{ return }
        Default { write-host "opcion invalida" -foregroundcolor Red }
    }
}

#menu principal    
$espacioinicial = Ver-espaciolibre
$listaopciones = @(
    "limpiar archivos temporales",
    "limpiar cache de navegadores",
    "buscar y borrar archivos pesados (+100MB)",
    "monitor y optimizador de RAM",
    "hacer limpieza completa",
    "buscar archivos duplicados",
    "diagnostico de reparacion de Red",
    "limpieza profunda de almacenamiento"
    "salir"
)

do {
    $elegido = Mostrar-Menuflechas -opciones $listaopciones

    switch ($elegido) {
        0 { limpiar-temporales}
        1 { limpiar-navegadores}
        2 { Buscar-archivos-pesados}
        3 { monitor-sistema}
        4 { 
            limpiar-temporales
            limpiar-navegadores
        }
        5{ buscar-duplicado}
        6{ diagnostico-red}
        7{ limpieza-profunda}
        8{ 
            $espacioFinal = Ver-espaciolibre
            $ahorrado = [math]::Round($espacioFinal - $espacioInicial, 2)
            if ($ahorrado -lt 0) { $ahorrado = 0 }
            write-host "listo liberaste $ahorrado GB en total. chau" -foregroundcolor cyan


        }

            
    }

    if ($elegido -ne 8) { 
        Read-host "presiona ENTER para volver al menu..."

    }

}while ($elegido -ne 8)

    