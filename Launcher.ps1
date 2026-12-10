param([string]$Lang = '')

Add-Type -AssemblyName System.Windows.Forms, System.Drawing
[System.Windows.Forms.Application]::EnableVisualStyles()

Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
public static class Joy {
  [StructLayout(LayoutKind.Sequential)]
  public struct INFO { public int dwSize; public int dwFlags; public int X; public int Y; public int Z; public int R; public int U; public int V; public int Buttons; public int ButtonNumber; public int POV; public int r1; public int r2; }
  [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)]
  public struct CAPS {
    public ushort wMid; public ushort wPid;
    [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 32)] public string szPname;
    public int wXmin; public int wXmax; public int wYmin; public int wYmax; public int wZmin; public int wZmax;
    public int wNumButtons; public int wPeriodMin; public int wPeriodMax;
    public int wRmin; public int wRmax; public int wUmin; public int wUmax; public int wVmin; public int wVmax;
    public int wCaps; public int wMaxAxes; public int wNumAxes; public int wMaxButtons;
    [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 32)] public string szRegKey;
    [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 260)] public string szOEMVxD;
  }
  [DllImport("winmm.dll")] static extern int joyGetPosEx(int id, ref INFO i);
  [DllImport("winmm.dll", CharSet = CharSet.Unicode, EntryPoint = "joyGetDevCapsW")] static extern int joyGetDevCaps(IntPtr id, ref CAPS c, int size);
  public static bool Caps(int id, out CAPS c) { c = new CAPS(); return joyGetDevCaps((IntPtr)id, ref c, Marshal.SizeOf(typeof(CAPS))) == 0; }
  public static bool Read(int id, out INFO i) { i = new INFO(); i.dwSize = Marshal.SizeOf(typeof(INFO)); i.dwFlags = 0xFF; return joyGetPosEx(id, ref i) == 0; }
}
'@

$script:es = if ($Lang) { $Lang -eq 'es' } else { (Get-Culture).TwoLetterISOLanguageName -eq 'es' }
function T([string]$en, [string]$es) { if ($script:es) { $es } else { $en } }

$base   = Split-Path -Parent $MyInvocation.MyCommand.Path
$emuDir = Join-Path $base 'M2emulator_1.1a'
$exe    = Join-Path $emuDir 'emulator_multicpu.exe'
$ini    = Join-Path $emuDir 'EMULATOR.INI'
$roms   = Join-Path $emuDir 'ROMS'

$catalogo = @(
  @{d='daytona';    n='Daytona USA';                    p=''}
  @{d='daytonagtx'; n='Daytona USA GTX 2004';           p='daytona'}
  @{d='dayton93';   n="Daytona USA '93 Edition";        p='daytona'}
  @{d='daytonas';   n='Daytona USA (Saturn Ads)';       p='daytona'}
  @{d='daytonase';  n='Daytona USA Special Edition';    p='daytona'}
  @{d='daytonat';   n='Daytona USA Turbo';              p='daytona'}
  @{d='daytonata';  n='Daytona USA Turbo (Rev A)';      p='daytona'}
  @{d='daytonam';   n='Daytona USA: To The Maxx';       p='daytona'}
  @{d='srallyc';    n='Sega Rally Championship';        p=''}
  @{d='srallycb';   n='Sega Rally Championship (Rev B)';p='srallyc'}
  @{d='stcc';       n='Sega Touring Car Championship';  p=''}
  @{d='indy500';    n='Indianapolis 500';               p=''}
  @{d='sgt24h';     n='Super GT 24h';                   p=''}
  @{d='overrev';    n='Over Rev';                       p=''}
  @{d='manxtt';     n='Manx TT Superbike';              p=''}
  @{d='motoraid';   n='Motor Raid';                     p=''}
)

$encIni = [Text.Encoding]::GetEncoding(1252)
function Get-Ini([string]$k) {
  foreach ($l in [IO.File]::ReadAllLines($ini, $encIni)) { if ($l -match "^$k=([^\t;]*)") { return $matches[1].Trim() } }
  return ''
}
function Set-Ini([string]$k, [string]$v) {
  $lines = New-Object Collections.Generic.List[string]
  $lines.AddRange([IO.File]::ReadAllLines($ini, $encIni))
  $done = $false
  for ($i = 0; $i -lt $lines.Count; $i++) {
    if ($lines[$i] -match "^$k=") { $lines[$i] = [regex]::Replace($lines[$i], "^($k=)[^\t;]*", "`${1}$v"); $done = $true }
  }
  if (-not $done) {
    $pos = $lines.IndexOf('[Input]')
    if ($pos -ge 0) { $lines.Insert($pos + 1, "$k=$v") } else { $lines.Add("$k=$v") }
  }
  [IO.File]::WriteAllLines($ini, $lines.ToArray(), $encIni)
}

$ffBase = [ordered]@{ FE_CENTERING_Gain = 0.5; FE_CLUTCH_Gain = 1.0; FE_LEFT_Gain = 1.0; FE_RIGHT_Gain = 1.0; FE_UNCENTERING_Gain = 1.0 }
function Set-FFPct([int]$pct) {
  foreach ($k in $ffBase.Keys) { Set-Ini $k ([string]::Format([Globalization.CultureInfo]::InvariantCulture, '{0:0.00}', $ffBase[$k] * $pct / 100)) }
}
function Get-FFPct {
  $v = 0.0
  if ([double]::TryParse((Get-Ini 'FE_LEFT_Gain'), [Globalization.NumberStyles]::Float, [Globalization.CultureInfo]::InvariantCulture, [ref]$v)) { return [int][math]::Round($v * 100) }
  return 100
}

$bg   = [Drawing.Color]::FromArgb(18,18,24)
$bg2  = [Drawing.Color]::FromArgb(30,30,40)
$gris = [Drawing.Color]::FromArgb(50,50,65)
$fg   = [Drawing.Color]::WhiteSmoke
$acc  = [Drawing.Color]::FromArgb(230,60,40)
$ok   = [Drawing.Color]::FromArgb(60,190,90)

function New-Lbl($parent, $txt, $x, $y, $w, $h, $size) {
  $l = New-Object Windows.Forms.Label
  $l.Text = $txt; $l.Font = New-Object Drawing.Font('Segoe UI', $size)
  $l.Location = New-Object Drawing.Point($x,$y); $l.Size = New-Object Drawing.Size($w,$h)
  $parent.Controls.Add($l); return $l
}
function New-Btn($parent, $txt, $x, $y, $w, $h, $color) {
  $b = New-Object Windows.Forms.Button
  $b.Text = $txt; $b.FlatStyle = 'Flat'; $b.FlatAppearance.BorderSize = 0
  $b.BackColor = $color; $b.ForeColor = $fg
  $b.Font = New-Object Drawing.Font('Segoe UI Semibold', 11)
  $b.Location = New-Object Drawing.Point($x,$y); $b.Size = New-Object Drawing.Size($w,$h)
  $parent.Controls.Add($b); return $b
}

# ---------------- Control test / wizard ----------------
function Get-Dispositivos {
  $lista = @()
  for ($id = 0; $id -lt 16; $id++) {
    $info = New-Object Joy+INFO
    if (-not [Joy]::Read($id, [ref]$info)) { continue }
    $caps = New-Object Joy+CAPS
    [void][Joy]::Caps($id, [ref]$caps)
    $nombre = $caps.szPname
    $clave = 'VID_{0:X4}&PID_{1:X4}' -f $caps.wMid, $caps.wPid
    foreach ($raiz in 'HKCU:', 'HKLM:') {
      $p = "$raiz\System\CurrentControlSet\Control\MediaProperties\PrivateProperties\Joystick\OEM\$clave"
      $o = (Get-ItemProperty -Path $p -Name OEMName -ErrorAction SilentlyContinue).OEMName
      if ($o) { $nombre = $o; break }
    }
    $lista += ,@{ id = $id; nombre = $nombre; caps = $caps; vidpid = $clave }
  }
  return ,$lista
}

function New-InputDaytona($m) {
  $b = New-Object byte[] 104
  $j = [int]$m.joy
  $hat = { param($off, $code) $b[$off] = $code; $b[$off + 1] = [byte]$j }
  $eje = { param($off, $ax) if ($ax) { $b[$off] = [byte]$ax.code; $b[$off + 1] = [byte]($j + $(if ($ax.inv) { 16 } else { 0 })); $b[$off + 3] = 0xFF } }
  $bot = { param($off, $n) if ($n) { $v = [int]$n * 16; $b[$off] = [byte]($v -band 0xFF); $b[$off + 1] = [byte]($j + 16 * ($v -shr 8)) } }
  & $eje 16 $m.steer; & $eje 20 $m.accel; & $eje 24 $m.brake
  & $bot 48 $m.VR1; & $bot 52 $m.VR2; & $bot 56 $m.VR3; & $bot 60 $m.VR4
  & $bot 28 $m.Shift1; & $bot 32 $m.Shift2; & $bot 36 $m.Shift3; & $bot 40 $m.Shift4
  & $bot 64 $m.Start; & $bot 68 $m.Coin
  if ($m.Service) { & $bot 76 $m.Service } else { $b[76] = 0x3B }
  if ($m.Test)    { & $bot 80 $m.Test }    else { $b[80] = 0x3C }
  $b[96] = 1; $b[97] = 1; $b[98] = 1
  return ,$b
}

function Show-Prueba {
  $f = New-Object Windows.Forms.Form
  $f.Text = (T 'Control test' 'Prueba de controles')
  $f.Size = New-Object Drawing.Size(900,740)
  $f.StartPosition = 'CenterScreen'
  $f.BackColor = $bg; $f.ForeColor = $fg

  $t = New-Lbl $f (T 'CONTROL TEST' 'PRUEBA DE CONTROLES') 20 12 500 40 18
  $t.ForeColor = $acc; $t.Font = New-Object Drawing.Font('Segoe UI Black', 18)

  $combo = New-Object Windows.Forms.ComboBox
  $combo.DropDownStyle = 'DropDownList'
  $combo.Font = New-Object Drawing.Font('Segoe UI', 11)
  $combo.Location = New-Object Drawing.Point(20,60); $combo.Size = New-Object Drawing.Size(640,30)
  $f.Controls.Add($combo)
  $btnRef = New-Btn $f (T 'Refresh' 'Actualizar') 670 58 190 32 $gris

  $ejes = 'X','Y','Z','R','U','V'
  $barras = @{}; $vals = @{}; $actual = @{}
  $y = 110
  foreach ($e in $ejes) {
    [void](New-Lbl $f "$(T 'Axis' 'Eje') $e" 20 $y 70 26 11)
    $fondo = New-Object Windows.Forms.Panel
    $fondo.BackColor = $bg2
    $fondo.Location = New-Object Drawing.Point(95,$y); $fondo.Size = New-Object Drawing.Size(560,24)
    $relleno = New-Object Windows.Forms.Panel
    $relleno.BackColor = $acc
    $relleno.Location = New-Object Drawing.Point(0,0); $relleno.Size = New-Object Drawing.Size(0,24)
    $fondo.Controls.Add($relleno); $f.Controls.Add($fondo)
    $barras[$e] = $relleno; $actual[$e] = 0
    $vals[$e] = New-Lbl $f '' 665 $y 200 26 10
    $y += 36
  }

  [void](New-Lbl $f (T 'Buttons' 'Botones') 20 330 100 24 11)
  $cuadros = @()
  for ($i = 0; $i -lt 32; $i++) {
    $c = New-Object Windows.Forms.Label
    $c.Text = ($i + 1); $c.TextAlign = 'MiddleCenter'
    $c.Font = New-Object Drawing.Font('Segoe UI', 9)
    $c.BackColor = $bg2
    $c.Location = New-Object Drawing.Point((20 + ($i % 16) * 52), (358 + [math]::Floor($i / 16) * 36))
    $c.Size = New-Object Drawing.Size(46,30)
    $f.Controls.Add($c); $cuadros += $c
  }
  $ultimo = New-Lbl $f (T 'Last button: -     D-pad: -' 'Último botón: -     Cruceta: -') 20 432 600 24 11

  $paso = New-Lbl $f (T 'Press "Wizard" to detect your wheel, pedals and buttons.' 'Presiona "Asistente" para identificar timón, pedales y botones.') 20 470 640 60 12
  $paso.ForeColor = [Drawing.Color]::Gold
  $btnPaso = New-Btn $f (T 'Wizard' 'Asistente') 670 470 190 40 $acc
  $btnGen = New-Btn $f (T 'Save controls to Daytona' 'Guardar controles en Daytona') 470 660 390 36 $ok
  $btnGen.ForeColor = [Drawing.Color]::White
  $btnGen.Font = New-Object Drawing.Font('Segoe UI Semibold', 12)
  $res = New-Object Windows.Forms.TextBox
  $res.Multiline = $true; $res.ReadOnly = $true; $res.ScrollBars = 'Vertical'
  $res.BackColor = $bg2; $res.ForeColor = $fg; $res.BorderStyle = 'None'
  $res.Font = New-Object Drawing.Font('Consolas', 10)
  $res.Location = New-Object Drawing.Point(20,535); $res.Size = New-Object Drawing.Size(840,115)
  $f.Controls.Add($res)

  $st = @{ devs = @(); paso = -1; min = @{}; max = @{}; reposo = @{}; det = @{}; ultBtn = 0; prevBtns = 0; map = $null }
  $pasos = @(
    @{ t = 'eje'; k = '';       txt = (T 'Let go of the wheel and pedals, then press Next.' 'Suelta el timón y los pedales, y presiona Siguiente.') },
    @{ t = 'eje'; k = 'steer';  txt = (T 'Turn the wheel lock to lock (left and right), then press Next.' 'Gira el timón de tope a tope (izquierda y derecha) y presiona Siguiente.') },
    @{ t = 'eje'; k = 'accel';  txt = (T 'Floor the GAS pedal a couple of times, release it and press Next.' 'Pisa el ACELERADOR a fondo un par de veces, suéltalo y presiona Siguiente.') },
    @{ t = 'eje'; k = 'brake';  txt = (T 'Floor the BRAKE pedal a couple of times, release it and press Next.' 'Pisa el FRENO a fondo un par de veces, suéltalo y presiona Siguiente.') },
    @{ t = 'bot'; k = 'Start';  txt = (T 'Press the button you want for START (select / start race).' 'Presiona el botón que quieres para START (elegir / arrancar).') },
    @{ t = 'bot'; k = 'Coin';   txt = (T 'Press the button you want for COIN.' 'Presiona el botón que quieres para MONEDA (Coin).') },
    @{ t = 'bot'; k = 'VR1';    txt = (T 'Press the button for VIEW 1 (VR1).' 'Presiona el botón para VISTA 1 (VR1).') },
    @{ t = 'bot'; k = 'VR2';    txt = (T 'Press the button for VIEW 2 (VR2).' 'Presiona el botón para VISTA 2 (VR2).') },
    @{ t = 'bot'; k = 'VR3';    txt = (T 'Press the button for VIEW 3 (VR3).' 'Presiona el botón para VISTA 3 (VR3).') },
    @{ t = 'bot'; k = 'VR4';    txt = (T 'Press the button for VIEW 4 (VR4).' 'Presiona el botón para VISTA 4 (VR4).') },
    @{ t = 'bot'; k = 'Shift1'; txt = (T 'H-shifter: put it in GEAR 1. No shifter? Press Skip.' 'Palanca H: pon la PRIMERA. ¿No tienes palanca? Presiona Saltar.') },
    @{ t = 'bot'; k = 'Shift2'; txt = (T 'H-shifter: put it in GEAR 2.' 'Palanca H: pon la SEGUNDA.') },
    @{ t = 'bot'; k = 'Shift3'; txt = (T 'H-shifter: put it in GEAR 3.' 'Palanca H: pon la TERCERA.') },
    @{ t = 'bot'; k = 'Shift4'; txt = (T 'H-shifter: put it in GEAR 4.' 'Palanca H: pon la CUARTA.') },
    @{ t = 'bot'; k = 'Test';   txt = (T 'Press the button for TEST (service menu), or press Skip.' 'Presiona el botón para TEST (menú de servicio). Si no quieres, presiona Saltar.') },
    @{ t = 'bot'; k = 'Service';txt = (T 'Press the button for SERVICE, or press Skip.' 'Presiona el botón para SERVICE. Si no quieres, presiona Saltar.') }
  )

  $cargar = {
    $combo.Items.Clear()
    $st.devs = @(Get-Dispositivos)
    foreach ($d in $st.devs) { [void]$combo.Items.Add("[$($d.id + 1)] $($d.nombre)  ($($d.vidpid))") }
    if ($combo.Items.Count -gt 0) {
      $idx = 0
      for ($i = 0; $i -lt $st.devs.Count; $i++) { if ($st.devs[$i].nombre -match 'wheel|racing|volante|logitech|thrustmaster|fanatec|g2[79]|g9|t[0-9]{3}') { $idx = $i; break } }
      $combo.SelectedIndex = $idx
    } else { $paso.Text = (T 'Windows does not see any wheel or controller.' 'Windows no ve ningún timón ni control conectado.') }
  }
  $btnRef.Add_Click($cargar)

  $norm = {
    param($caps, $e, $raw)
    switch ($e) {
      'X' { $mn = $caps.wXmin; $mx = $caps.wXmax } 'Y' { $mn = $caps.wYmin; $mx = $caps.wYmax }
      'Z' { $mn = $caps.wZmin; $mx = $caps.wZmax } 'R' { $mn = $caps.wRmin; $mx = $caps.wRmax }
      'U' { $mn = $caps.wUmin; $mx = $caps.wUmax } 'V' { $mn = $caps.wVmin; $mx = $caps.wVmax }
    }
    if ($mx -le $mn) { $mn = 0; $mx = 65535 }
    return [int][math]::Max(0, [math]::Min(1000, ($raw - $mn) * 1000.0 / ($mx - $mn)))
  }

  $mayorEje = {
    $mejor = $null; $rango = 0
    foreach ($e in $ejes) {
      if ($st.min.ContainsKey($e)) { $r = $st.max[$e] - $st.min[$e]; if ($r -gt $rango) { $rango = $r; $mejor = $e } }
    }
    return ,@($mejor, $rango)
  }

  $mostrarPaso = {
    if ($st.paso -lt $pasos.Count) {
      $paso.Text = "$(T 'Step' 'Paso') $($st.paso + 1) $(T 'of' 'de') $($pasos.Count): $($pasos[$st.paso].txt)"
      $btnPaso.Text = $(if ($pasos[$st.paso].t -eq 'bot') { T 'Skip' 'Saltar' } else { T 'Next' 'Siguiente' })
    }
  }

  $terminar = {
    $paso.Text = (T 'Done. Check the result below and press "Save controls to Daytona".' 'Listo. Revisa el resultado y presiona "Guardar controles en Daytona".')
    $btnPaso.Text = (T 'Run again' 'Repetir asistente')
    $d = $st.devs[$combo.SelectedIndex]
    # axis order as the emulator numbers them: X, Y, Rz (R), Z/Slider, Rx/U, Ry/V
    $presentes = @('X','Y')
    if ($d.caps.wCaps -band 2) { $presentes += 'R' }
    if ($d.caps.wCaps -band 1) { $presentes += 'Z' }
    if ($d.caps.wCaps -band 4) { $presentes += 'U' }
    if ($d.caps.wCaps -band 8) { $presentes += 'V' }
    $o = New-Object Text.StringBuilder
    [void]$o.AppendLine("$(T 'Device' 'Dispositivo'): $($d.nombre)  [$($d.vidpid)]   Joy $($combo.SelectedIndex + 1) $(T 'in the emulator' 'en el emulador')")
    $map = @{ joy = $combo.SelectedIndex + 1 }
    $okEjes = $true
    foreach ($k in 'steer','accel','brake') {
      $nom = @{ steer = (T 'Wheel' 'Timón'); accel = (T 'Gas' 'Acelerador'); brake = (T 'Brake' 'Freno') }[$k]
      $e = $st.det[$k][0]; $r = $st.det[$k][1]
      if (-not $e -or $r -lt 150) { [void]$o.AppendLine(("{0,-11}: {1}" -f $nom, (T 'NOT DETECTED' 'NO DETECTADO'))); $okEjes = $false; continue }
      $inv = ($k -ne 'steer') -and ($st.reposo[$e] -gt 500)
      if ([array]::IndexOf($presentes, $e) -lt 0) { [void]$o.AppendLine(("{0,-11}: {2} {1} {3}" -f $nom, $e, (T 'axis' 'eje'), (T 'not reported by the driver' 'no reportado por el driver'))); $okEjes = $false; continue }
      $map[$k] = @{ code = [array]::IndexOf($presentes, $e); inv = $inv; eje = $e }
      [void]$o.AppendLine(("{0,-11}: {5} {1} (analog {2}{3}, {6} {4}/1000)" -f $nom, $e, $map[$k].code, $(if ($inv) { (T ', inverted' ', invertido') } else { '' }), $r, (T 'axis' 'eje'), (T 'travel' 'recorrido')))
    }
    if ($okEjes -and ($map.accel.eje -eq $map.brake.eje -or $map.accel.eje -eq $map.steer.eje -or $map.brake.eje -eq $map.steer.eje)) {
      [void]$o.AppendLine((T 'PROBLEM: two controls share the same axis (combined pedals). Enable separate pedals in your wheel software and run the wizard again.' 'PROBLEMA: dos controles van por el mismo eje (pedales combinados). Activa pedales separados en el software del timón y repite.'))
      $okEjes = $false
    }
    $txtB = @()
    foreach ($k in 'Start','Coin','VR1','VR2','VR3','VR4','Shift1','Shift2','Shift3','Shift4','Test','Service') {
      if ($st.det.ContainsKey($k)) { $map[$k] = $st.det[$k]; $txtB += "$k=$(T 'btn' 'botón') $($st.det[$k])" } else { $txtB += "$k=-" }
    }
    [void]$o.AppendLine(($txtB -join '  '))
    $st.map = $map
    $st.okEjes = $okEjes
    $res.Text = $o.ToString()
  }

  $timer = New-Object Windows.Forms.Timer
  $timer.Interval = 30
  $timer.Add_Tick({
    if ($combo.SelectedIndex -lt 0) { return }
    $d = $st.devs[$combo.SelectedIndex]
    $info = New-Object Joy+INFO
    if (-not [Joy]::Read($d.id, [ref]$info)) { $paso.Text = (T 'The device stopped responding. Check the USB cable and press Refresh.' 'El dispositivo dejó de responder. Revisa el USB y presiona Actualizar.'); return }
    $raw = @{ X = $info.X; Y = $info.Y; Z = $info.Z; R = $info.R; U = $info.U; V = $info.V }
    foreach ($e in $ejes) {
      $v = & $norm $d.caps $e $raw[$e]
      $actual[$e] = $v
      $barras[$e].Width = [int]($v * 560 / 1000)
      $vals[$e].Text = "$v / 1000"
      if ($st.paso -ge 0) {
        if (-not $st.min.ContainsKey($e) -or $v -lt $st.min[$e]) { $st.min[$e] = $v }
        if (-not $st.max.ContainsKey($e) -or $v -gt $st.max[$e]) { $st.max[$e] = $v }
      }
    }
    $nuevo = 0
    for ($i = 0; $i -lt 32; $i++) {
      $m = (1 -shl $i)
      if (($info.Buttons -band $m) -ne 0) {
        $cuadros[$i].BackColor = $ok; $st.ultBtn = $i + 1
        if (($st.prevBtns -band $m) -eq 0 -and -not $nuevo) { $nuevo = $i + 1 }
      } else { $cuadros[$i].BackColor = $bg2 }
    }
    $st.prevBtns = $info.Buttons
    $pov = if ($info.POV -eq 65535 -or $info.POV -lt 0) { T 'center' 'centro' } else { "$([int]($info.POV / 100))°" }
    $ultimo.Text = "$(T 'Last button' 'Último botón'): $(if ($st.ultBtn) { $st.ultBtn } else { '-' })     $(T 'D-pad' 'Cruceta'): $pov"
    if ($nuevo -and $st.paso -ge 0 -and $st.paso -lt $pasos.Count -and $pasos[$st.paso].t -eq 'bot') {
      $st.det[$pasos[$st.paso].k] = $nuevo
      $st.paso++
      if ($st.paso -ge $pasos.Count) { & $terminar } else { & $mostrarPaso }
    }
  })

  $btnPaso.Add_Click({
    if ($combo.SelectedIndex -lt 0) { return }
    if ($st.paso -lt 0 -or $st.paso -ge $pasos.Count) {
      $st.paso = 0; $st.det = @{}; $res.Text = ''; $st.map = $null; $st.okEjes = $false
    } else {
      $p = $pasos[$st.paso]
      if ($p.t -eq 'eje') {
        if ($p.k -eq '') { foreach ($e in $ejes) { $st.reposo[$e] = $actual[$e] } }
        else { $st.det[$p.k] = & $mayorEje }
      }
      $st.paso++
    }
    $st.min = @{}; $st.max = @{}
    if ($st.paso -lt $pasos.Count) { & $mostrarPaso } else { & $terminar }
  })

  $btnGen.Add_Click({
    if (-not $st.map) {
      [void][Windows.Forms.MessageBox]::Show((T "Run the whole wizard first:`n1. Press 'Wizard'.`n2. Follow the steps (axes with 'Next', buttons by pressing them).`n3. When it finishes, come back to this button." "Primero corre el asistente completo:`n1. Presiona 'Asistente'.`n2. Sigue los pasos (ejes con 'Siguiente', botones presionándolos).`n3. Cuando termine, vuelve a este botón."), (T 'Wizard needed' 'Falta el asistente'))
      return
    }
    if (-not $st.okEjes) {
      [void][Windows.Forms.MessageBox]::Show((T "The wizard could not read the wheel or pedals properly (see the result box). Run it again moving each control all the way." "El asistente no detectó bien el timón o los pedales (mira el cuadro de resultado). Repite el asistente moviendo cada control a fondo."), (T 'Check axes' 'Revisar ejes'))
      return
    }
    $cfgDir = Join-Path $emuDir 'CFG'
    if (-not (Test-Path $cfgDir)) { New-Item -ItemType Directory $cfgDir | Out-Null }
    $bytes = New-InputDaytona $st.map
    $previo = Join-Path $cfgDir 'daytona.input'
    if (Test-Path $previo) {
      $viejo = [IO.File]::ReadAllBytes($previo)
      if ($viejo.Length -ge 28 -and $viejo[19] -eq 0xFF) { for ($i = 16; $i -lt 28; $i++) { $bytes[$i] = $viejo[$i] } }
    }
    $saved = @()
    foreach ($g in $catalogo) {
      if ($g.d -ne 'daytona' -and $g.p -ne 'daytona') { continue }
      if (-not (Test-Path (Join-Path $roms "$($g.d).zip"))) { continue }
      $dest = Join-Path $cfgDir "$($g.d).input"
      if (Test-Path $dest) { Copy-Item $dest "$dest.bak" -Force }
      [IO.File]::WriteAllBytes($dest, $bytes)
      $saved += $g.n
    }
    Set-Ini 'XInput' '0'
    [void][Windows.Forms.MessageBox]::Show((T "Controls saved for:`n" "Controles guardados para:`n") + ($saved -join "`n") + (T "`n`nUse 'Map controls in the emulator' if you want to double-check them." "`n`nÁbrelo con 'Asignar controles a este juego' para revisarlos en el emulador."), (T 'Done' 'Listo'))
  })

  $f.Add_Shown({ & $cargar; $timer.Start() })
  $f.Add_FormClosing({ $timer.Stop() })
  [void]$f.ShowDialog()
}

# ---------------- Main window ----------------
$form = New-Object Windows.Forms.Form
$form.Text = 'Driving Wheel Classics'
$form.Size = New-Object Drawing.Size(1000,700)
$form.StartPosition = 'CenterScreen'
$form.BackColor = $bg; $form.ForeColor = $fg
$form.KeyPreview = $true

$titulo = New-Lbl $form 'DRIVING WHEEL CLASSICS' 24 14 600 50 24
$titulo.Font = New-Object Drawing.Font('Segoe UI Black', 24); $titulo.ForeColor = $acc

$lista = New-Object Windows.Forms.ListBox
$lista.Font = New-Object Drawing.Font('Segoe UI Semibold', 18)
$lista.BackColor = $bg2; $lista.ForeColor = $fg; $lista.BorderStyle = 'None'
$lista.Location = New-Object Drawing.Point(24,80); $lista.Size = New-Object Drawing.Size(560,520)
$form.Controls.Add($lista)

$panel = New-Object Windows.Forms.Panel
$panel.Location = New-Object Drawing.Point(610,80); $panel.Size = New-Object Drawing.Size(360,560)
$form.Controls.Add($panel)

$info = New-Lbl $panel '' 0 0 360 50 11

function New-Chk($txt, $y, $key) {
  $c = New-Object Windows.Forms.CheckBox
  $c.Text = $txt; $c.Font = New-Object Drawing.Font('Segoe UI', 11)
  $c.Location = New-Object Drawing.Point(0,$y); $c.Size = New-Object Drawing.Size(360,26)
  $c.Checked = ((Get-Ini $key) -eq '1')
  $c.Tag = $key
  $c.Add_CheckedChanged({ param($s) Set-Ini $s.Tag ($(if ($s.Checked) { '1' } else { '0' })) })
  $panel.Controls.Add($c); return $c
}
[void](New-Chk (T 'Start in fullscreen' 'Pantalla completa al iniciar')                   55 'AutoFull')
[void](New-Chk (T 'Widescreen 16:9' 'Pantalla ancha 16:9')                                82 'WideScreenWindow')
[void](New-Chk (T 'Antialiasing (FSAA)' 'Antialiasing (FSAA)')                           109 'FSAA')
[void](New-Chk (T 'Force feedback (wheel)' 'Force feedback (timón)')                      136 'EnableFF')
[void](New-Chk (T 'Back to neutral when releasing the shifter' 'Volver a neutro al soltar el cambio') 163 'HoldGears')
[void](New-Chk (T 'Sequential shifting (paddles)' 'Cambios secuenciales (paletas)')        190 'UpDownGears')

$lblFF = New-Lbl $panel '' 0 222 360 22 10
$track = New-Object Windows.Forms.TrackBar
$track.Minimum = 0; $track.Maximum = 100; $track.TickFrequency = 10; $track.SmallChange = 5; $track.LargeChange = 10
$track.Location = New-Object Drawing.Point(0,244); $track.Size = New-Object Drawing.Size(360,40)
$track.Value = [math]::Max(0, [math]::Min(100, (Get-FFPct)))
$lblFF.Text = "$(T 'Force feedback strength' 'Fuerza del force feedback'): $($track.Value)%"
$track.Add_ValueChanged({ $lblFF.Text = "$(T 'Force feedback strength' 'Fuerza del force feedback'): $($track.Value)%" })
$track.Add_MouseUp({ Set-FFPct $track.Value })
$track.Add_KeyUp({ Set-FFPct $track.Value })
$panel.Controls.Add($track)

$btnJugar  = New-Btn $panel (T 'PLAY  (Enter)' 'JUGAR  (Enter)') 0 295 360 52 $acc
$btnJugar.Font = New-Object Drawing.Font('Segoe UI Semibold', 14)
$btnPrueba = New-Btn $panel (T 'Test wheel and pedals' 'Probar timón y pedales') 0 357 360 42 $gris
$btnAsig   = New-Btn $panel (T 'Map controls in the emulator (no FF)' 'Asignar controles a este juego (sin FF)') 0 407 360 42 $gris
$btnConfig = New-Btn $panel (T 'Open emulator' 'Abrir emulador sin juego') 0 457 175 38 $gris
$btnRoms   = New-Btn $panel (T 'ROMS folder' 'Carpeta ROMS') 185 457 175 38 $gris

$ayuda = New-Lbl $form (T 'Enter: play   Esc: quit   In game: Alt shows the menu, Alt+F4 closes' 'Enter: jugar   Esc: salir   En el juego: Alt muestra el menú, Alt+F4 cierra') 24 615 900 22 9
$ayuda.ForeColor = [Drawing.Color]::Gray

$script:juegos = @()
function Cargar {
  $lista.Items.Clear(); $script:juegos = @()
  if (-not (Test-Path $roms)) { New-Item -ItemType Directory $roms | Out-Null }
  foreach ($g in $catalogo) {
    if (Test-Path (Join-Path $roms "$($g.d).zip")) {
      $falta = ($g.p -ne '') -and -not (Test-Path (Join-Path $roms "$($g.p).zip"))
      $script:juegos += ,@($g, $falta)
      [void]$lista.Items.Add($(if ($falta) { "$($g.n)  ($(T 'missing' 'falta') $($g.p).zip)" } else { $g.n }))
    }
  }
  if ($lista.Items.Count -gt 0) { $lista.SelectedIndex = 0 } else { $info.Text = (T 'No games found in the ROMS folder.' 'No hay juegos en la carpeta ROMS.') }
}

function Mostrar-Info {
  if ($lista.SelectedIndex -ge 0) {
    $g = $script:juegos[$lista.SelectedIndex][0]
    $cfg = Join-Path $emuDir "CFG\$($g.d).input"
    $estado = if (Test-Path $cfg) { T 'controls mapped' 'controles asignados' } else { T 'NO controls mapped' 'SIN controles asignados' }
    $info.Text = "$($g.n)`n$($g.d) - $estado"
  }
}
$lista.Add_SelectedIndexChanged({ Mostrar-Info })

function Lanzar([string]$arg) {
  if (-not (Test-Path $exe)) { [void][Windows.Forms.MessageBox]::Show("$(T 'Cannot find' 'No encuentro') $exe"); return }
  $form.Hide()
  if ($arg) { $p = Start-Process -FilePath $exe -ArgumentList $arg -WorkingDirectory $emuDir -PassThru }
  else      { $p = Start-Process -FilePath $exe -WorkingDirectory $emuDir -PassThru }
  $p.WaitForExit()
  $form.Show(); $form.Activate(); $lista.Focus()
  Mostrar-Info
}
function Get-Sel {
  if ($lista.SelectedIndex -lt 0) { return $null }
  $j = $script:juegos[$lista.SelectedIndex]
  if ($j[1]) { [void][Windows.Forms.MessageBox]::Show((T "$($j[0].n) needs $($j[0].p).zip in ROMS." "Para $($j[0].n) falta $($j[0].p).zip en ROMS.")); return $null }
  return $j[0]
}
function Jugar { $g = Get-Sel; if ($g) { Lanzar $g.d } }

$btnJugar.Add_Click({ Jugar })
$lista.Add_DoubleClick({ Jugar })
$btnPrueba.Add_Click({ Show-Prueba })
$btnAsig.Add_Click({
  $g = Get-Sel; if (-not $g) { return }
  $msg = if ($script:es) {
    "Se abre $($g.n) en ventana y sin force feedback.`n`n" +
    "1. Presiona Alt para ver el menú y entra a Game > Config Controls.`n" +
    "2. Haz clic en cada control y mueve o presiona lo que quieres usar.`n" +
    "   Steering = gira el timón, Accelerate = acelerador, Brake = freno.`n" +
    "   Doble clic sobre un eje analógico lo invierte (aparece (Inv)).`n" +
    "3. Asigna también Start, Coin, VR1-VR4 y los cambios a botones del timón.`n" +
    "4. Acepta y cierra el emulador con Alt+F4."
  } else {
    "$($g.n) opens in a window with force feedback off.`n`n" +
    "1. Press Alt to show the menu and go to Game > Config Controls.`n" +
    "2. Click each control and move or press what you want to use.`n" +
    "   Steering = turn the wheel, Accelerate = gas, Brake = brake.`n" +
    "   Double click an analog axis to invert it ((Inv) shows up).`n" +
    "3. Also map Start, Coin, VR1-VR4 and the gears to wheel buttons.`n" +
    "4. Accept and close the emulator with Alt+F4."
  }
  [void][Windows.Forms.MessageBox]::Show($msg, (T 'Map controls' 'Asignar controles'))
  $ffAntes = Get-Ini 'EnableFF'; $fullAntes = Get-Ini 'AutoFull'
  Set-Ini 'EnableFF' '0'; Set-Ini 'AutoFull' '0'
  try { Lanzar $g.d } finally { Set-Ini 'EnableFF' $ffAntes; Set-Ini 'AutoFull' $fullAntes }
})
$btnConfig.Add_Click({ Lanzar '' })
$btnRoms.Add_Click({ Start-Process explorer.exe $roms })
$form.Add_KeyDown({ param($s, $e)
  if ($e.KeyCode -eq 'Enter' -and $lista.Focused) { Jugar; $e.Handled = $true }
  if ($e.KeyCode -eq 'Escape') { $form.Close() }
})

Cargar
$form.Add_Shown({ $lista.Focus() })
[Windows.Forms.Application]::Run($form)
