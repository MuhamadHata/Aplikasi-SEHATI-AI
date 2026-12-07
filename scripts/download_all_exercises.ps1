# Script to download, trim, and compress workout exercise demonstration clips
# Target: Crisp ~5-second loops, H.264 (universal mobile compatibility), no audio, ~150KB-400KB per clip.

$ErrorActionPreference = "Continue"

$ytDlp = "$env:LOCALAPPDATA\Microsoft\WinGet\Links\yt-dlp.exe"
$ffmpeg = "$env:LOCALAPPDATA\Microsoft\WinGet\Links\ffmpeg.exe"

if (-not (Test-Path $ytDlp)) { $ytDlp = "yt-dlp" }
if (-not (Test-Path $ffmpeg)) { $ffmpeg = "ffmpeg" }

$outDir = "f:\SEHATI-AI\assets\exercises\videos"
if (-not (Test-Path $outDir)) {
    New-Item -ItemType Directory -Force -Path $outDir | Out-Null
}

# First, ensure child_pose and arm_circles are re-encoded to clean H.264
if (Test-Path "$outDir\child_pose.mp4") {
    Write-Host "Re-encoding child_pose.mp4 to H.264..."
    & $ffmpeg -y -i "$outDir\child_pose.mp4" -c:v libx264 -crf 23 -preset fast -pix_fmt yuv420p -an -movflags +faststart "$outDir\child_pose_temp.mp4"
    if (Test-Path "$outDir\child_pose_temp.mp4") {
        Move-Item -Force "$outDir\child_pose_temp.mp4" "$outDir\child_pose.mp4"
    }
}
if (Test-Path "$outDir\arm_circles_h264.mp4") {
    Move-Item -Force "$outDir\arm_circles_h264.mp4" "$outDir\arm_circles.mp4"
}

$exercises = @(
    @{
        name = "push_up"
        query = "ytsearch1:how to do a push up exercise demonstration short"
        section = "*00:00:04-00:00:09"
    },
    @{
        name = "plank"
        query = "ytsearch1:how to plank exercise demonstration form"
        section = "*00:00:03-00:00:08"
    },
    @{
        name = "squat"
        query = "ytsearch1:how to do bodyweight squat exercise demonstration form"
        section = "*00:00:04-00:00:09"
    },
    @{
        name = "jumping_jack"
        query = "ytsearch1:jumping jacks exercise demonstration form"
        section = "*00:00:03-00:00:08"
    },
    @{
        name = "lunge"
        query = "ytsearch1:how to do walking lunge exercise demonstration"
        section = "*00:00:04-00:00:09"
    },
    @{
        name = "bicep_curl"
        query = "ytsearch1:dumbbell bicep curl exercise demonstration form"
        section = "*00:00:03-00:00:08"
    },
    @{
        name = "shoulder_press"
        query = "ytsearch1:dumbbell overhead shoulder press exercise demonstration"
        section = "*00:00:03-00:00:08"
    },
    @{
        name = "lateral_raise"
        query = "ytsearch1:dumbbell lateral raise exercise demonstration form"
        section = "*00:00:03-00:00:08"
    },
    @{
        name = "crunch"
        query = "ytsearch1:abdominal crunches exercise demonstration form"
        section = "*00:00:03-00:00:08"
    },
    @{
        name = "glute_bridge"
        query = "ytsearch1:glute bridge exercise demonstration form"
        section = "*00:00:03-00:00:08"
    },
    @{
        name = "bench_press"
        query = "ytsearch1:dumbbell bench press exercise demonstration form"
        section = "*00:00:03-00:00:08"
    },
    @{
        name = "dumbbell_row"
        query = "ytsearch1:dumbbell bent over row exercise demonstration form"
        section = "*00:00:03-00:00:08"
    },
    @{
        name = "mountain_climber"
        query = "ytsearch1:mountain climbers exercise demonstration form"
        section = "*00:00:03-00:00:08"
    },
    @{
        name = "tricep_dips"
        query = "ytsearch1:bench triceps dips exercise demonstration form"
        section = "*00:00:03-00:00:08"
    }
)

foreach ($ex in $exercises) {
    $targetFile = Join-Path $outDir "$($ex.name).mp4"
    $rawFile = Join-Path $outDir "$($ex.name)_raw.mp4"
    
    if (Test-Path $targetFile) {
        Write-Host "[$($ex.name)] already exists, skipping."
        continue
    }

    Write-Host "=========================================="
    Write-Host "Downloading: $($ex.name) using $($ex.query)"
    Write-Host "=========================================="
    
    # 1. Download raw 5-second section
    & $ytDlp --ffmpeg-location $ffmpeg $($ex.query) `
        --download-sections $($ex.section) `
        -f "bestvideo[height<=720][ext=mp4]/best[height<=720]/best" `
        -o $rawFile `
        --force-overwrites

    if (Test-Path $rawFile) {
        # 2. Re-encode to clean, universally-compatible H.264
        Write-Host "Re-encoding $($ex.name) with ffmpeg (H.264 + crf 24 + no audio)..."
        & $ffmpeg -y -i $rawFile -vf "scale='min(720,iw)':-2" -c:v libx264 -crf 24 -preset fast -pix_fmt yuv420p -an -movflags +faststart $targetFile
        
        Remove-Item -Force $rawFile -ErrorAction SilentlyContinue

        if (Test-Path $targetFile) {
            $len = (Get-Item $targetFile).Length
            Write-Host "SUCCESS: $($ex.name).mp4 created ($([math]::Round($len/1024, 1)) KB)"
        } else {
            Write-Warning "Failed to re-encode $($ex.name)"
        }
    } else {
        Write-Warning "Failed to download raw section for $($ex.name)"
    }
}

Write-Host "All downloads and conversions complete!"
Get-ChildItem -Path $outDir -Filter "*.mp4" | Select-Object Name, @{Name="Size (KB)"; Expression={[math]::Round($_.Length/1024, 1)}}

