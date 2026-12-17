# Starts a locally built engine saved as bin\larp-fw.exe, from the install folder this script is copied into.
# The desktop launcher pins bin\larp.exe by SHA-256 and will not start a modified engine; this script does not
# touch the stock engine or the launcher. The switch list is a snapshot of what the v0.6.3 desktop launcher set
# on one RTX 40 machine (PS5 Pro preset); adjust it to your own. See docs/frame-generation-rtx40-notes.md.
param([string]$Extra = '', [string]$Log = 'play-fw')
$ErrorActionPreference = 'Stop'
$root = $PSScriptRoot
$exe  = Join-Path $root 'bin\larp-fw.exe'
if (-not (Test-Path -LiteralPath $exe)) { throw "missing $exe" }
if (Get-Process larp, larp-fw, larp-znver5 -ErrorAction SilentlyContinue) { throw 'the game is already running' }
$title = Join-Path ((Get-Content -LiteralPath (Join-Path $root 'game-dir.txt') -TotalCount 1).Trim().Trim('"')) 'game_scarlett_master.exe'
if (-not (Test-Path -LiteralPath $title)) { throw "missing $title" }

# options.ini values the launcher turns into switches and that you may change there
$opt = @{}
foreach ($line in Get-Content -LiteralPath (Join-Path $root 'options.ini')) {
    $t = ($line -replace '[;#].*$', '').Trim()
    if ($t -match '^([A-Za-z_][A-Za-z0-9_]*)\s*=\s*(.*)$') { $opt[$Matches[1].ToLowerInvariant()] = $Matches[2].Trim() }
}
function Opt([string]$k, [string]$d) { if ($opt.ContainsKey($k) -and $opt[$k]) { $opt[$k] } else { $d } }

Get-ChildItem Env: | Where-Object Name -like 'LARP_*' | ForEach-Object { Remove-Item "Env:$($_.Name)" }
$bin = Join-Path $root 'bin'
$vars = [ordered]@{
    LARP_ANISO_16 = '1'; LARP_BOOST_CAP = '1'; LARP_BUDGET_ZERO_AT_CLOSE = '1'; LARP_BUFFER_SEQ_ISOLATE = '1'
    LARP_CACHE_DIR = (Join-Path $env:LOCALAPPDATA 'larp-epoch3-frontier/cache-v06')
    LARP_CARD_CLOCK = '0'; LARP_COPY_MEMO = '0'; LARP_CORES = 'free'; LARP_CS_S23_SINGLE_BANK = '1'; LARP_CS_SINGLE_ROOT = '1'
    LARP_DATA_DIR = (Join-Path $root 'data')
    LARP_DEEP_BARRIERS = '0'; LARP_DEFERRED_DRAIN = '1'; LARP_DESC_READ_YIELD = '1'; LARP_DESC_WAIT_ON_ADDR = '0'
    LARP_DISCARD_ZERO = 'auto'; LARP_DISPLAY_MODE = 'borderless'
    LARP_DLSS_PATH = "$bin/dlss"; LARP_DLSS_PRESET = (Opt 'dlss_preset' 'k'); LARP_DLSS_REACTIVE = '0'
    LARP_DRAW_BORROW_FED = '1'; LARP_DS_TRIGGER_STRENGTH = 'strong'; LARP_DSTORAGE_CACHE_GB = '2'
    LARP_DSTORAGE_FAST_EMPTY_PROBE = '1'; LARP_DSTORAGE_LOW_IO_PRIO = '1'; LARP_DSTORAGE_SKIP_EMPTY_WAKE = '1'
    LARP_DXCACHE_MAX_AGE_S = '95'; LARP_DXCACHE_WS_TRIM = 'once'
    LARP_FG_BACKEND = 'native'; LARP_FG_MIN_FPS = 'off'; LARP_FG_TARGET = 'off'
    LARP_FILL_AT_CLOSE = '0'; LARP_FIX_BOUND_SPLIT_RENDER_RES = '0'; LARP_FLM3 = '1'
    LARP_FRAME_WARP = 'on'; LARP_FRAME_WARP_BACKEND = 'native'; LARP_FRAME_WARP_WITH_FG = 'paired'
    LARP_FSR_PATH = "$bin/fsr"; LARP_GPU_UNTILE_SW4KB = '0'; LARP_GUEST_LARGE_PAGES = 'auto'
    LARP_HAIR_TILE_SHADOWS = '1'; LARP_HAPTICS_GAIN_DB = '8'
    LARP_HDR_SHOTS = (Join-Path $root 'hdrcalibration'); LARP_HDR_TONEMAP = (Opt 'hdr_tonemap' 'renodrt')
    LARP_HDR_PAPER_WHITE = (Opt 'hdr_paper_white' '150')
    LARP_HEAP_AHEAD = '0'; LARP_HELD_LATELY_64 = '1'; LARP_HOST_BOUNDED_REAP = '1'; LARP_HOST_OFFLOCK_PREP = '0'
    LARP_INFLATE_CACHE_MB = '192'; LARP_INPLACE = '0'; LARP_JOIN_WAKE = '1'; LARP_JOINWAKE_5DF640 = '1'
    LARP_KEEP_DRAWN_PIPELINES = '1'; LARP_KEEP_LASTING_PIPELINES = '0'; LARP_LIGHTING_SPLIT_4WAY = '1'
    LARP_LOD_SCALE_DEFAULT = '1.00'; LARP_MAIN_PRIO = '1'; LARP_MFG_UNLOCKER = '1'
    LARP_MIPS_FAST_EMPTY_DRAIN = '1'; LARP_NATIVE_FENCE_WAIT = '0'; LARP_PACKFILE_CACHE = '1'; LARP_PHASE_AWARE_SPIN = '1'
    LARP_PLANE_MAIN_HEAP = '1'; LARP_PREWARM_TIER = 'full'; LARP_PROMO_FAST_USE_AT = '1'; LARP_PSO_IDLE_HYDRATE = '1'
    LARP_READONLY_EXTENT_CACHE = '0'; LARP_RECOMP_TUPDATE_OPT = '0'; LARP_RECOMP = '0'; LARP_REGIONS_SEQLOCK = '1'
    LARP_REPLACE_SIG_GUARD = '1'; LARP_RT_EXPERIMENTAL = 'off'; LARP_RT_OWN_COMPACTION = '1'; LARP_RT_Q3_PROBES = '32'
    LARP_RT_ULTRA = 'off'; LARP_S3_FAST_CLEAR = '1'
    LARP_SCREENSHOTS = (Join-Path $root 'screenshots'); LARP_SDL_PATH = $bin
    LARP_SENDPREP = '0'; LARP_SHADER_D2 = '1'; LARP_SHADER_DENSE_USER_DATA = '1'; LARP_SHADER_REPLACE = 'off'
    LARP_SINGLE_READ_STAND = '1'; LARP_SKIP_INTRO = '1'; LARP_SMT_POLICY = 'prio'; LARP_STREAM_POOL_12G = '1'
    LARP_STREAMLINE_DIR = "$bin/streamline"; LARP_SUBMIT_PHASE_CLOCKS = '0'; LARP_SUBRENDER_UNLOCK_WAKE = '1'
    LARP_SUBRENDER_WORKERS = '8'; LARP_SWAPCHAIN_BUFFERS = '3'; LARP_SYSDEP_EXACT_WAKE = '1'; LARP_SYSDEP_LINKED_RECHECK = '1'
    LARP_TABLE_MEMO = '1'; LARP_TEXEVENTS_OURS_ASYNC = '1'; LARP_TEXTURE_BIAS = 'auto'; LARP_TTAS_SPIN_CAP = '1024'
    LARP_TUPDATE_JOB_TRACE = '0'; LARP_V2_ALLOC_RECYCLE = '1'; LARP_V2_BIND_DEDUP = '1'; LARP_V2_DESC_FAST = '1'
    LARP_V2_NARROW_RT_BARRIERS = '1'; LARP_W32_PRESSURE_HOIST = '1'; LARP_W4_GUEST_READ_FAST = '1'
    LARP_W4_PLACED_SRV_CACHE = '1'; LARP_W4_STAGE_ELIDE = '1'; LARP_WCDEMAND_FAST = '1'; LARP_WEATHER_FIX = '1'
    LARP_XMA_SIMD = '1'; LARP_XMEM_LAZY_COMMIT = '1'
}
if ((Opt 'hdr' 'off') -eq 'on') { $vars['LARP_HDR'] = '1' }
foreach ($k in $vars.Keys) { Set-Item -LiteralPath "Env:$k" -Value ([string]$vars[$k]) }

# env.ini wins last, as with the launcher (the frame generation multiplier lives there)
$envIni = Join-Path $root 'env.ini'
if (Test-Path -LiteralPath $envIni) {
    foreach ($line in Get-Content -LiteralPath $envIni) {
        $t = ($line -split '#', 2)[0].Trim()
        if ($t -cmatch '^([A-Za-z_][A-Za-z0-9_]*)\s*=\s*(.*)$') {
            if ($Matches[2].Trim()) { Set-Item -LiteralPath "Env:$($Matches[1])" -Value $Matches[2].Trim() }
            else { Remove-Item -LiteralPath "Env:$($Matches[1])" -ErrorAction SilentlyContinue }
        }
    }
}

# Test overrides given on the command line (NAME=value;NAME=value), applied last.
foreach ($pair in ($Extra -split ';')) {
    if ($pair -match '^\s*([A-Za-z_][A-Za-z0-9_]*)\s*=\s*(.*)$') {
        if ($Matches[2].Trim()) { Set-Item -LiteralPath "Env:$($Matches[1])" -Value $Matches[2].Trim() } else { Remove-Item -LiteralPath "Env:$($Matches[1])" -ErrorAction SilentlyContinue }
    }
}

$logs = Join-Path $root 'logs'
New-Item -ItemType Directory -Force $logs | Out-Null
$p = Start-Process -FilePath $exe -WorkingDirectory $root -PassThru `
    -ArgumentList @('run', "`"$title`"", '--execute', '--console', 'series-x', '--') `
    -RedirectStandardOutput (Join-Path $logs "$Log.log") -RedirectStandardError (Join-Path $logs "$Log.log.err")
"started larp-fw.exe (pid $($p.Id)); log: logs\$Log.log.err"
