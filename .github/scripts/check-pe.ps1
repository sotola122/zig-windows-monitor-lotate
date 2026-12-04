<#
.SYNOPSIS
  Check the PE headers of a built ScreenRotate.exe.

.DESCRIPTION
  Requires a 64-bit x86 (AMD64) PE32+ image with the Windows GUI subsystem
  (no console window), and optionally a size budget. Reads the headers
  directly, so it works on any PowerShell without extra tools.
#>
[CmdletBinding()]
param(
  [Parameter(Mandatory = $true)][string] $Path,
  [int] $MaxBytes = 0
)

$ErrorActionPreference = 'Stop'
$file = (Resolve-Path -LiteralPath $Path).Path
$size = (Get-Item -LiteralPath $file).Length
$bytes = [IO.File]::ReadAllBytes($file)

if ($bytes.Length -lt 0x40 -or $bytes[0] -ne 0x4D -or $bytes[1] -ne 0x5A) { throw "$file is not an MZ executable." }
$pe = [BitConverter]::ToInt32($bytes, 0x3C)
if ($pe -lt 0 -or $pe + 0x5E -gt $bytes.Length) { throw "$file has an invalid PE header offset ($pe)." }
if ([BitConverter]::ToUInt32($bytes, $pe) -ne 0x00004550) { throw "$file has no PE signature at offset $pe." }

$machine = [BitConverter]::ToUInt16($bytes, $pe + 4)
$magic = [BitConverter]::ToUInt16($bytes, $pe + 0x18)
# Subsystem is at offset 68 (0x44) of the optional header, which starts at PE + 0x18.
$subsystem = [BitConverter]::ToUInt16($bytes, $pe + 0x18 + 0x44)

Write-Host ("{0}: {1} bytes, machine=0x{2:X4}, optional-header magic=0x{3:X3}, subsystem={4}" -f $file, $size, $machine, $magic, $subsystem)

if ($machine -ne 0x8664) { throw ("Machine is 0x{0:X4}, expected 0x8664 (x64)." -f $machine) }
if ($magic -ne 0x20B) { throw ("Optional header magic is 0x{0:X3}, expected 0x20B (PE32+)." -f $magic) }
if ($subsystem -ne 2) { throw "Subsystem is $subsystem, expected 2 (Windows GUI)." }
if ($MaxBytes -gt 0 -and $size -gt $MaxBytes) { throw "$file is $size bytes, over the budget of $MaxBytes bytes." }
Write-Host 'PE check passed.'
