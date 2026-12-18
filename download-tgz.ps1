$ErrorActionPreference = 'Stop'
$exitCode = 0

try {
    $inputPath = Read-Host '请输入 package-lock.json 的文件路径'
    $inputPath = $inputPath.Trim().Trim('"').Trim("'")

    if (-not (Test-Path -LiteralPath $inputPath -PathType Leaf)) {
        throw "文件不存在：$inputPath"
    }

    $lockPath = (Resolve-Path -LiteralPath $inputPath).Path
    $json = Get-Content -LiteralPath $lockPath -Raw -Encoding UTF8
    $json = $json -replace '("packages"\s*:\s*\{\s*)""\s*:', '$1"__root__":'
    $lock = $json | ConvertFrom-Json

    if (-not $lock.packages) {
        throw '当前脚本需要包含 packages 字段的 package-lock.json（lockfileVersion 2 或 3）。'
    }

    $outputDir = Join-Path $PSScriptRoot 'tgz-packages'
    New-Item -ItemType Directory -Path $outputDir -Force | Out-Null

    $urls = @(
        $lock.packages.PSObject.Properties |
            ForEach-Object { $_.Value.resolved } |
            Where-Object { $_ } |
            Sort-Object -Unique
    )

    if ($urls.Count -eq 0) {
        Write-Host '锁文件中没有找到可下载的 TGZ 地址。'
        return
    }

    $downloaded = 0
    $skipped = 0
    $failed = @()
    $index = 0

    Write-Host "输出目录：$outputDir"
    Write-Host "共找到 $($urls.Count) 个 TGZ 包"

    foreach ($url in $urls) {
        $index++
        $uri = [System.Uri]$url
        $fileName = [System.IO.Path]::GetFileName($uri.LocalPath)
        $filePath = Join-Path $outputDir $fileName

        Write-Progress -Activity '下载 npm TGZ 包' -Status "$index / $($urls.Count)：$fileName" -PercentComplete ($index / $urls.Count * 100)

        if ((Test-Path -LiteralPath $filePath -PathType Leaf) -and (Get-Item -LiteralPath $filePath).Length -gt 0) {
            Write-Host "[$index/$($urls.Count)] 跳过已存在：$fileName"
            $skipped++
            continue
        }

        for ($attempt = 1; $attempt -le 3; $attempt++) {
            try {
                Write-Host "[$index/$($urls.Count)] 下载：$fileName（第 $attempt 次）"
                Invoke-WebRequest -Uri $url -OutFile $filePath -UseBasicParsing
                $downloaded++
                break
            }
            catch {
                Remove-Item -LiteralPath $filePath -Force -ErrorAction SilentlyContinue

                if ($attempt -lt 3) {
                    Start-Sleep -Seconds 2
                }
                else {
                    $failed += [PSCustomObject]@{
                        Url   = $url
                        Error = $_.Exception.Message
                    }
                    Write-Warning "下载失败：$url"
                }
            }
        }
    }

    Write-Progress -Activity '下载 npm TGZ 包' -Completed
    Write-Host ''
    Write-Host "处理完成：新下载 $downloaded 个，跳过 $skipped 个，失败 $($failed.Count) 个。"
    Write-Host "保存位置：$outputDir"

    if ($failed.Count -gt 0) {
        Write-Host ''
        Write-Host '失败列表：'
        $failed | ForEach-Object { Write-Host "- $($_.Url)" }
        $exitCode = 1
    }
}
catch {
    Write-Host ''
    Write-Host "运行失败：$($_.Exception.Message)" -ForegroundColor Red
    $exitCode = 1
}
finally {
    Write-Host ''
    Read-Host '按 Enter 键关闭窗口' | Out-Null
}

exit $exitCode
